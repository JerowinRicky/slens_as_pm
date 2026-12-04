from datetime import datetime, timedelta, timezone
from typing import Optional, List
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from uuid import UUID
from fastapi import HTTPException, status
import jwt

from app.repositories.device_repository import DeviceRepository
from app.schemas.device import DeviceRegister, DeviceApprove, DeviceBulkApprove
from app.models.device import Device, Policy, AgentBuild, AgentConfig
from app.models.user import Organization, Team
from app.auth.jwt import decode_enrollment_token, create_access_token
from app.core.config import settings
import app.audit as audit

class DeviceService:
    def __init__(self, db: AsyncSession):
        self.device_repo = DeviceRepository(db)

    async def register_device(self, register_in: DeviceRegister) -> Device:
        db = self.device_repo.db

        org_id: Optional[UUID] = None
        build_id_str: Optional[str] = None
        if register_in.enrollment_token:
            token_data = decode_enrollment_token(register_in.enrollment_token)
            if token_data:
                try:
                    token_org_uuid = UUID(token_data["org_id"])
                    # Lock the organization row to serialize concurrent enrollments and avoid quota races
                    org_res = await db.execute(
                        select(Organization).where(Organization.id == token_org_uuid).with_for_update()
                    )
                    token_org = org_res.scalar_one_or_none()
                    if token_org:
                        org_id = token_org.id
                        build_id_str = token_data.get("build_id")
                except ValueError:
                    pass

        # Require a valid enrollment token associated with an existing organization
        if not org_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid or missing enrollment token. A valid organization enrollment token is required to register a device."
            )

        agent_build: Optional[AgentBuild] = None
        if build_id_str:
            try:
                build_uuid = UUID(build_id_str)
            except ValueError:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Invalid agent build identifier in enrollment token."
                )
            build_res = await db.execute(
                select(AgentBuild)
                .where(AgentBuild.id == build_uuid, AgentBuild.organization_id == org_id)
                .with_for_update()
            )
            agent_build = build_res.scalar_one_or_none()
            if not agent_build:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="This agent installer build is no longer recognized by the server. Please download a new build."
                )

        cfg_res = await db.execute(
            select(AgentConfig).where(AgentConfig.organization_id == org_id).with_for_update()
        )
        agent_config = cfg_res.scalar_one_or_none()

        # Check if device already registered for any organization (by MAC address)
        device = await self.device_repo.get_by_mac_any_org(register_in.mac_address)

        needs_org_slot = (
            (device is None)
            or (device.status == "Deleted")
            or (device.organization_id != org_id)
        )
        needs_build_slot = (
            (agent_build is not None)
            and (
                (device is None)
                or (device.status == "Deleted")
                or (device.organization_id != org_id)
                or (device.build_id != agent_build.id)
            )
        )

        # 1. Enforce per-build device limit (Pending + Approved + Blocked count; Deleted frees a slot)
        if needs_build_slot and agent_build.max_devices is not None:
            build_count_res = await db.execute(
                select(func.count(Device.id)).where(
                    Device.build_id == agent_build.id,
                    Device.status != "Deleted",
                )
            )
            build_count = int(build_count_res.scalar() or 0)
            if build_count >= agent_build.max_devices:
                await audit.record(
                    db,
                    user_id=None,
                    action="DEVICE_REGISTER_LIMIT_REACHED",
                    entity_affected="AgentBuild",
                    details={
                        "scope": "build",
                        "build_id": str(agent_build.id),
                        "organization_id": str(org_id),
                        "active_devices": build_count,
                        "max_devices": agent_build.max_devices,
                        "hostname": register_in.hostname,
                        "mac_address": register_in.mac_address,
                    },
                )
                await db.commit()
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail=f"Device limit reached for this agent installer ({build_count}/{agent_build.max_devices} devices used). Contact your Super Admin."
                )

        # 2. Enforce organization-wide device limit (prevents bypassing via multiple builds)
        if needs_org_slot and agent_config and agent_config.max_devices is not None:
            org_count_res = await db.execute(
                select(func.count(Device.id)).where(
                    Device.organization_id == org_id,
                    Device.status != "Deleted",
                )
            )
            org_count = int(org_count_res.scalar() or 0)
            if org_count >= agent_config.max_devices:
                await audit.record(
                    db,
                    user_id=None,
                    action="DEVICE_REGISTER_LIMIT_REACHED",
                    entity_affected="Organization",
                    details={
                        "scope": "organization",
                        "build_id": str(agent_build.id) if agent_build else None,
                        "organization_id": str(org_id),
                        "active_devices": org_count,
                        "max_devices": agent_config.max_devices,
                        "hostname": register_in.hostname,
                        "mac_address": register_in.mac_address,
                    },
                )
                await db.commit()
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail=f"Organization device limit reached ({org_count}/{agent_config.max_devices} devices used). Remove an existing device or ask your Super Admin to increase the limit."
                )

        if device:
            # If already registered, update version, hardware info, and organization/build linkage
            update_data = register_in.model_dump(exclude={"enrollment_token"})
            update_data["organization_id"] = org_id
            if agent_build is not None:
                update_data["build_id"] = agent_build.id
            if device.status == "Deleted":
                update_data["status"] = "Pending"
            device = await self.device_repo.update(device, update_data)
            await db.commit()
            return await self.device_repo.get_with_status(device.id)

        # Create new device with status "Pending"
        device_data = register_in.model_dump(exclude={"enrollment_token"})
        device_data["organization_id"] = org_id
        device_data["build_id"] = agent_build.id if agent_build else None
        device_data["status"] = "Pending"
        
        new_device = await self.device_repo.create(device_data)
        
        # Create initial status
        await self.device_repo.update_device_status(
            new_device.id,
            is_online=False,
            public_ip=None
        )

        await db.commit()
        return await self.device_repo.get_with_status(new_device.id)

    async def authenticate_agent(self, device_id: UUID, mac_address: str) -> str:
        """Issue access tokens for an approved agent"""
        device = await self.device_repo.get(device_id)
        if not device:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Device not registered"
            )
            
        if device.mac_address.strip().lower() != mac_address.strip().lower():
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Hardware address mismatch"
            )
            
        if device.status != "Approved":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Device enrollment is not active. Status: {device.status}"
            )
            
        # Issue a custom JWT for the device (10-year validity so agents remain active without manual re-enrollment)
        # Note: device status is verified on every request in dependencies.py, so revoking a device is instant
        expire = datetime.now(timezone.utc) + timedelta(days=3650)
        to_encode = {
            "exp": expire,
            "sub": str(device.id),
            "type": "device"
        }
        encoded_jwt = jwt.encode(to_encode, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)
        return encoded_jwt

    async def _resolve_policy_and_team(
        self,
        organization_id: UUID,
        policy_id: Optional[UUID],
        team_id: Optional[UUID],
        auto_assign_team: bool = True,
    ) -> tuple[Optional[UUID], Optional[UUID], bool]:
        """Validate policy & team for org; auto-resolve matching team from policy when requested."""
        resolved_policy_id: Optional[UUID] = None
        if policy_id:
            policy = await self.device_repo.get_policy(policy_id)
            if not policy or policy.organization_id != organization_id:
                raise HTTPException(status_code=400, detail="Invalid policy specified")
            resolved_policy_id = policy_id

        if team_id:
            team = await self.device_repo.get_team(team_id)
            if not team or team.organization_id != organization_id:
                raise HTTPException(status_code=400, detail="Invalid team specified")
            return resolved_policy_id, team_id, True

        if auto_assign_team and resolved_policy_id:
            org_teams = await self.device_repo.get_teams_by_org(organization_id)
            matching = next((t for t in org_teams if t.policy_id == resolved_policy_id), None)
            if matching:
                return resolved_policy_id, matching.id, True

        return resolved_policy_id, None, False

    async def approve_device(self, device_id: UUID, approval_data: DeviceApprove, org_id: Optional[UUID] = None) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
        if org_id and device.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to approve this device")

        resolved_policy_id, resolved_team_id, should_set_team = await self._resolve_policy_and_team(
            device.organization_id,
            approval_data.policy_id,
            approval_data.team_id,
            approval_data.auto_assign_team,
        )

        device.status = "Approved"
        device.updated_at = datetime.now(timezone.utc)
        if resolved_policy_id:
            device.policy_id = resolved_policy_id
        if should_set_team:
            device.team_id = resolved_team_id

        await self.device_repo.db.commit()
        return await self.device_repo.get_with_status(device.id)

    async def bulk_approve_devices(
        self,
        payload: DeviceBulkApprove,
        org_id: Optional[UUID] = None,
    ) -> List[Device]:
        """Approve multiple devices at once with optional policy and automatic/selected team assignment."""
        approved_devices: List[Device] = []
        now = datetime.now(timezone.utc)
        cache_by_org: dict[UUID, tuple[Optional[UUID], Optional[UUID], bool]] = {}

        for dev_id in payload.device_ids:
            device = await self.device_repo.get_by_id(dev_id)
            if not device:
                raise HTTPException(status_code=404, detail=f"Device not found: {dev_id}")
            if org_id and device.organization_id != org_id:
                raise HTTPException(status_code=403, detail="Not authorized to approve one or more selected devices")

            if device.organization_id not in cache_by_org:
                cache_by_org[device.organization_id] = await self._resolve_policy_and_team(
                    device.organization_id,
                    payload.policy_id,
                    payload.team_id,
                    payload.auto_assign_team,
                )

            resolved_policy_id, resolved_team_id, should_set_team = cache_by_org[device.organization_id]
            device.status = "Approved"
            device.updated_at = now
            if resolved_policy_id:
                device.policy_id = resolved_policy_id
            if should_set_team:
                device.team_id = resolved_team_id

        await self.device_repo.db.commit()
        for dev_id in payload.device_ids:
            loaded = await self.device_repo.get_with_status(dev_id)
            if loaded:
                approved_devices.append(loaded)
        return approved_devices

    async def block_device(self, device_id: UUID) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
            
        device.status = "Blocked"
        device.updated_at = datetime.now(timezone.utc)
        await self.device_repo.db.commit()
        return await self.device_repo.get_with_status(device.id)

    async def get_device_policy(self, device_id: UUID) -> Policy:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
            
        # 1. Device-specific assigned policy
        if device.policy_id:
            policy = await self.device_repo.get_policy(device.policy_id)
            if policy:
                return policy

        # 2. Team-level assigned policy
        if device.team_id:
            team = await self.device_repo.get_team(device.team_id)
            if team and team.policy_id:
                policy = await self.device_repo.get_policy(team.policy_id)
                if policy:
                    return policy
                
        # 3. Organization default policy search or creation
        policies = await self.device_repo.get_policies_by_org(device.organization_id)
        if policies:
            return policies[0]
            
        # Create automatic default policy if none exists (seed input toggles from AgentConfig if saved)
        from sqlalchemy import select
        from app.models.device import AgentConfig
        cfg_res = await self.device_repo.db.execute(
            select(AgentConfig).where(AgentConfig.organization_id == device.organization_id)
        )
        saved_cfg = cfg_res.scalar_one_or_none()

        default_policy = await self.device_repo.create_policy(
            organization_id=device.organization_id,
            name="Default Enrollment Policy",
            settings={
                "screenshot_interval_minutes": 10,
                "screenshot_quality": 80,
                "capture_screenshots": True,
                "idle_threshold_seconds": 300,
                "blacklisted_websites": [],
                "blacklisted_applications": [],
                "track_input_activity": saved_cfg.track_input_activity if saved_cfg else False,
                "keyboard_tracked_apps": list(saved_cfg.keyboard_tracked_apps) if saved_cfg else [],
                "track_mouse_movement": saved_cfg.track_mouse_movement if saved_cfg else False,
                "detect_mouse_jiggler": saved_cfg.detect_mouse_jiggler if saved_cfg else False,
            }
        )
        
        device.policy_id = default_policy.id
        await self.device_repo.db.commit()
        return default_policy

    async def list_devices(self, org_id: UUID) -> List[Device]:
        await self.device_repo.sync_stale_devices(org_id)
        return await self.device_repo.get_by_org(org_id)

    async def get_device(self, device_id: UUID, org_id: Optional[UUID] = None) -> Optional[Device]:
        if org_id:
            await self.device_repo.sync_stale_devices(org_id)
        device = await self.device_repo.get_by_id(device_id)
        if not device or (org_id and device.organization_id != org_id):
            return None
        return device

    async def delete_device(self, device_id: UUID, org_id: Optional[UUID] = None) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
        if org_id and device.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to delete this device")
        
        device.status = "Deleted"
        status_state = await self.device_repo.get_or_create_status(device.id)
        status_state.is_online = False
        await self.device_repo.db.commit()
        return device

    async def list_deleted_devices(self, org_id: Optional[UUID] = None) -> List[Device]:
        return await self.device_repo.get_deleted_by_org(org_id)

    async def create_policy(self, org_id: UUID, name: str, settings_dict: dict) -> Policy:
        # Sync unproductive lists with blacklisted lists for backward compatibility
        if "unproductive_applications" in settings_dict and not settings_dict.get("blacklisted_applications"):
            settings_dict["blacklisted_applications"] = settings_dict["unproductive_applications"]
        elif "blacklisted_applications" in settings_dict and not settings_dict.get("unproductive_applications"):
            settings_dict["unproductive_applications"] = settings_dict["blacklisted_applications"]

        if "unproductive_websites" in settings_dict and not settings_dict.get("blacklisted_websites"):
            settings_dict["blacklisted_websites"] = settings_dict["unproductive_websites"]
        elif "blacklisted_websites" in settings_dict and not settings_dict.get("unproductive_websites"):
            settings_dict["unproductive_websites"] = settings_dict["blacklisted_websites"]

        return await self.device_repo.create_policy(org_id, name, settings_dict)

    async def list_policies(self, org_id: UUID) -> List[Policy]:
        return await self.device_repo.get_policies_by_org(org_id)

    async def update_policy(self, policy_id: UUID, org_id: Optional[UUID], update_data: dict) -> Policy:
        policy = await self.device_repo.get_policy(policy_id)
        if not policy:
            raise HTTPException(status_code=404, detail="Policy not found")
        if org_id and policy.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to edit this policy")

        # Sync unproductive lists with blacklisted lists
        if "unproductive_applications" in update_data and "blacklisted_applications" not in update_data:
            update_data["blacklisted_applications"] = update_data["unproductive_applications"]
        elif "blacklisted_applications" in update_data and "unproductive_applications" not in update_data:
            update_data["unproductive_applications"] = update_data["blacklisted_applications"]

        if "unproductive_websites" in update_data and "blacklisted_websites" not in update_data:
            update_data["blacklisted_websites"] = update_data["unproductive_websites"]
        elif "blacklisted_websites" in update_data and "unproductive_websites" not in update_data:
            update_data["unproductive_websites"] = update_data["blacklisted_websites"]

        return await self.device_repo.update_policy(policy, update_data)

    async def delete_policy(self, policy_id: UUID, org_id: Optional[UUID]) -> bool:
        policy = await self.device_repo.get_policy(policy_id)
        if not policy:
            raise HTTPException(status_code=404, detail="Policy not found")
        if org_id and policy.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to delete this policy")
        return await self.device_repo.delete_policy(policy_id)

    async def change_device_policy(
        self,
        device_id: UUID,
        policy_id: Optional[UUID],
        org_id: Optional[UUID] = None,
        team_id: Optional[UUID] = None,
        auto_assign_team: bool = True,
    ) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
        if org_id and device.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to modify this device")

        resolved_policy_id, resolved_team_id, should_set_team = await self._resolve_policy_and_team(
            device.organization_id,
            policy_id,
            team_id,
            auto_assign_team,
        )
        device.policy_id = resolved_policy_id
        if should_set_team:
            device.team_id = resolved_team_id

        device.updated_at = datetime.now(timezone.utc)
        await self.device_repo.db.commit()
        return await self.device_repo.get_with_status(device.id)

    async def assign_device_team(self, device_id: UUID, team_id: Optional[UUID], org_id: Optional[UUID] = None) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
        if org_id and device.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to modify this device")
        
        if team_id:
            team = await self.device_repo.get_team(team_id)
            if not team or team.organization_id != device.organization_id:
                raise HTTPException(status_code=400, detail="Invalid team specified")
            device.team_id = team_id
            # If the team has an assigned policy and the device has no explicit policy, inherit team policy
            if team.policy_id and not device.policy_id:
                device.policy_id = team.policy_id
        else:
            device.team_id = None

        device.updated_at = datetime.now(timezone.utc)
        await self.device_repo.db.commit()
        return await self.device_repo.get_with_status(device.id)

    async def list_teams(self, org_id: Optional[UUID] = None) -> List[Team]:
        return await self.device_repo.get_teams_by_org(org_id)

    async def get_team(self, team_id: UUID, org_id: Optional[UUID] = None) -> Optional[Team]:
        team = await self.device_repo.get_team(team_id)
        if not team or (org_id and team.organization_id != org_id):
            return None
        return team

    async def create_team(self, org_id: UUID, name: str, policy_id: Optional[UUID] = None, device_ids: Optional[List[UUID]] = None) -> Team:
        if policy_id:
            policy = await self.device_repo.get_policy(policy_id)
            if not policy or policy.organization_id != org_id:
                raise HTTPException(status_code=400, detail="Invalid policy specified")
        team = await self.device_repo.create_team(org_id, name, policy_id)
        if device_ids:
            await self.device_repo.assign_devices_to_team(team.id, device_ids, sync_policy_id=policy_id)
        return await self.device_repo.get_team(team.id)

    async def update_team(self, team_id: UUID, org_id: Optional[UUID], update_data: dict, apply_policy_to_devices: bool = True) -> Team:
        team = await self.device_repo.get_team(team_id)
        if not team:
            raise HTTPException(status_code=404, detail="Team not found")
        if org_id and team.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to edit this team")

        new_policy_id = update_data.get("policy_id")
        device_ids = update_data.pop("device_ids", None)
        
        if new_policy_id:
            policy = await self.device_repo.get_policy(new_policy_id)
            if not policy or policy.organization_id != team.organization_id:
                raise HTTPException(status_code=400, detail="Invalid policy specified")

        updated_team = await self.device_repo.update_team(team, update_data)
        
        if device_ids is not None:
            current_ids = [d.id for d in team.devices]
            removed_ids = [did for did in current_ids if did not in device_ids]
            if removed_ids:
                await self.device_repo.assign_devices_to_team(None, removed_ids)
            if device_ids:
                sync_policy = new_policy_id if (apply_policy_to_devices and new_policy_id) else None
                await self.device_repo.assign_devices_to_team(team.id, device_ids, sync_policy_id=sync_policy)
        elif apply_policy_to_devices and new_policy_id and team.devices:
            from sqlalchemy import update
            await self.device_repo.db.execute(
                update(Device).where(Device.team_id == team.id).values(policy_id=new_policy_id)
            )
            await self.device_repo.db.commit()

        return await self.device_repo.get_team(team.id)

    async def delete_team(self, team_id: UUID, org_id: Optional[UUID] = None) -> bool:
        team = await self.device_repo.get_team(team_id)
        if not team:
            raise HTTPException(status_code=404, detail="Team not found")
        if org_id and team.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to delete this team")
        return await self.device_repo.delete_team(team_id)

    async def add_devices_to_team(self, team_id: UUID, device_ids: List[UUID], org_id: Optional[UUID] = None) -> Team:
        team = await self.device_repo.get_team(team_id)
        if not team:
            raise HTTPException(status_code=404, detail="Team not found")
        if org_id and team.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized")
        await self.device_repo.assign_devices_to_team(team.id, device_ids, sync_policy_id=team.policy_id)
        return await self.device_repo.get_team(team.id)

    async def remove_device_from_team(self, team_id: UUID, device_id: UUID, org_id: Optional[UUID] = None) -> Team:
        team = await self.device_repo.get_team(team_id)
        if not team:
            raise HTTPException(status_code=404, detail="Team not found")
        if org_id and team.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized")
        await self.device_repo.assign_devices_to_team(None, [device_id])
        return await self.device_repo.get_team(team.id)

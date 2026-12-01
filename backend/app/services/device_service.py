from datetime import datetime, timedelta, timezone
from typing import Optional, List
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from fastapi import HTTPException, status
import jwt

from app.repositories.device_repository import DeviceRepository
from app.schemas.device import DeviceRegister, DeviceApprove
from app.models.device import Device, Policy
from app.models.user import Organization, Team
from app.auth.jwt import verify_enrollment_token, create_access_token
from app.core.config import settings

class DeviceService:
    def __init__(self, db: AsyncSession):
        self.device_repo = DeviceRepository(db)

    async def register_device(self, register_in: DeviceRegister) -> Device:
        from sqlalchemy import select
        from app.models.user import Organization

        org_id = None
        # Validate enrollment token to find associated Organization ID
        if register_in.enrollment_token:
            org_id_str = verify_enrollment_token(register_in.enrollment_token)
            if org_id_str:
                try:
                    token_org_uuid = UUID(org_id_str)
                    token_org = await self.device_repo.db.get(Organization, token_org_uuid)
                    if token_org:
                        org_id = token_org.id
                except ValueError:
                    pass

        # Require a valid enrollment token associated with an existing organization
        if not org_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid or missing enrollment token. A valid organization enrollment token is required to register a device."
            )

        # Check if device already registered for any organization (by MAC address)
        device = await self.device_repo.get_by_mac_any_org(register_in.mac_address)
        if device:
            # If already registered, update version, hardware info, and re-assign organization
            update_data = register_in.model_dump(exclude={"enrollment_token"})
            update_data["organization_id"] = org_id
            if device.status == "Deleted":
                update_data["status"] = "Pending"
            device = await self.device_repo.update(device, update_data)
            await self.device_repo.db.commit()
            return await self.device_repo.get_with_status(device.id)

        # Create new device with status "Pending"
        device_data = register_in.model_dump(exclude={"enrollment_token"})
        device_data["organization_id"] = org_id
        device_data["status"] = "Pending"
        
        new_device = await self.device_repo.create(device_data)
        
        # Create initial status
        await self.device_repo.update_device_status(
            new_device.id,
            is_online=False,
            public_ip=None
        )

        await self.device_repo.db.commit()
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

    async def approve_device(self, device_id: UUID, approval_data: DeviceApprove) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
            
        device.status = "Approved"
        device.updated_at = datetime.now(timezone.utc)
        if approval_data.policy_id:
            policy = await self.device_repo.get_policy(approval_data.policy_id)
            if not policy or policy.organization_id != device.organization_id:
                raise HTTPException(status_code=400, detail="Invalid policy specified")
            device.policy_id = approval_data.policy_id
            
        await self.device_repo.db.commit()
        return await self.device_repo.get_with_status(device.id)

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

    async def change_device_policy(self, device_id: UUID, policy_id: Optional[UUID], org_id: Optional[UUID] = None) -> Device:
        device = await self.device_repo.get_by_id(device_id)
        if not device:
            raise HTTPException(status_code=404, detail="Device not found")
        if org_id and device.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Not authorized to modify this device")
        
        if policy_id:
            policy = await self.device_repo.get_policy(policy_id)
            if not policy or policy.organization_id != device.organization_id:
                raise HTTPException(status_code=400, detail="Invalid policy specified")
            device.policy_id = policy_id
        else:
            device.policy_id = None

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

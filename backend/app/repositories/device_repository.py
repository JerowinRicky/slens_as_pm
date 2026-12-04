from typing import Optional, List
from sqlalchemy import select, func, or_
from sqlalchemy.orm import selectinload, attributes
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from datetime import datetime, timezone, timedelta

from app.repositories.base_repository import BaseRepository
from app.models.device import Device, Policy, DeviceStatus
from app.models.user import Team

class DeviceRepository(BaseRepository[Device]):
    def __init__(self, db: AsyncSession):
        super().__init__(Device, db)

    async def get_by_id(self, device_id: UUID) -> Optional[Device]:
        query = select(Device).options(selectinload(Device.status_state), selectinload(Device.team)).where(Device.id == device_id)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_by_mac(self, mac_address: str, organization_id: UUID) -> Optional[Device]:
        query = select(Device).options(selectinload(Device.status_state), selectinload(Device.team)).where(
            func.lower(Device.mac_address) == mac_address.strip().lower(), 
            Device.organization_id == organization_id
        )
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_by_mac_any_org(self, mac_address: str) -> Optional[Device]:
        query = select(Device).options(selectinload(Device.status_state), selectinload(Device.team)).where(
            func.lower(Device.mac_address) == mac_address.strip().lower()
        )
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_by_org(self, organization_id: Optional[UUID] = None) -> List[Device]:
        query = (
            select(Device)
            .options(selectinload(Device.status_state), selectinload(Device.team))
            .where(Device.status != "Deleted")
        )
        if organization_id:
            query = query.where(Device.organization_id == organization_id)
        query = query.order_by(Device.created_at.desc())
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def get_deleted_by_org(self, organization_id: Optional[UUID] = None) -> List[Device]:
        query = (
            select(Device)
            .options(selectinload(Device.status_state), selectinload(Device.team))
            .where(Device.status == "Deleted")
        )
        if organization_id:
            query = query.where(Device.organization_id == organization_id)
        query = query.order_by(Device.updated_at.desc())
        result = await self.db.execute(query)
        return list(result.scalars().all())
    
    async def get_with_status(self, device_id: UUID) -> Optional[Device]:
        query = (
            select(Device)
            .options(selectinload(Device.status_state), selectinload(Device.team))
            .where(Device.id == device_id)
        )
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    # Policy operations
    async def create_policy(self, organization_id: UUID, name: str, settings: dict) -> Policy:
        policy = Policy(organization_id=organization_id, name=name, **settings)
        self.db.add(policy)
        await self.db.commit()
        await self.db.refresh(policy)
        return policy

    async def get_policy(self, policy_id: UUID) -> Optional[Policy]:
        return await self.db.get(Policy, policy_id)

    async def get_policies_by_org(self, organization_id: UUID) -> List[Policy]:
        query = select(Policy).where(Policy.organization_id == organization_id)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def update_policy(self, policy: Policy, update_data: dict) -> Policy:
        ARRAY_FIELDS = {
            "productive_applications", "productive_websites",
            "neutral_applications", "neutral_websites",
            "unproductive_applications", "unproductive_websites",
            "blacklisted_applications", "blacklisted_websites",
        }
        for field, value in update_data.items():
            if hasattr(policy, field):
                setattr(policy, field, value)
                # Force SQLAlchemy to detect ARRAY column mutation
                if field in ARRAY_FIELDS:
                    attributes.flag_modified(policy, field)
        policy.updated_at = datetime.now(timezone.utc)
        self.db.add(policy)
        await self.db.commit()
        await self.db.refresh(policy)
        return policy

    async def delete_policy(self, policy_id: UUID) -> bool:
        policy = await self.db.get(Policy, policy_id)
        if policy:
            await self.db.delete(policy)
            await self.db.commit()
            return True
        return False

    # Team operations
    async def get_team(self, team_id: UUID) -> Optional[Team]:
        query = select(Team).options(selectinload(Team.policy), selectinload(Team.devices)).where(Team.id == team_id)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_teams_by_org(self, organization_id: Optional[UUID] = None) -> List[Team]:
        query = select(Team).options(selectinload(Team.policy), selectinload(Team.devices))
        if organization_id:
            query = query.where(Team.organization_id == organization_id)
        query = query.order_by(Team.created_at.desc())
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def create_team(self, organization_id: UUID, name: str, policy_id: Optional[UUID] = None) -> Team:
        team = Team(organization_id=organization_id, name=name, policy_id=policy_id)
        self.db.add(team)
        await self.db.commit()
        return await self.get_team(team.id)

    async def update_team(self, team: Team, update_data: dict) -> Team:
        for field, value in update_data.items():
            if value is not None and hasattr(team, field):
                setattr(team, field, value)
        self.db.add(team)
        await self.db.commit()
        return await self.get_team(team.id)

    async def delete_team(self, team_id: UUID) -> bool:
        team = await self.get_team(team_id)
        if team:
            from sqlalchemy import update
            await self.db.execute(update(Device).where(Device.team_id == team_id).values(team_id=None))
            await self.db.delete(team)
            await self.db.commit()
            return True
        return False

    async def assign_devices_to_team(self, team_id: Optional[UUID], device_ids: List[UUID], sync_policy_id: Optional[UUID] = None) -> None:
        from sqlalchemy import update
        values_dict = {"team_id": team_id}
        if sync_policy_id is not None:
            values_dict["policy_id"] = sync_policy_id
        await self.db.execute(
            update(Device).where(Device.id.in_(device_ids)).values(**values_dict)
        )
        await self.db.commit()

    # Device Status & Heartbeat sync
    async def get_or_create_status(self, device_id: UUID) -> DeviceStatus:
        status = await self.db.get(DeviceStatus, device_id)
        if not status:
            status = DeviceStatus(device_id=device_id)
            self.db.add(status)
            await self.db.flush()
        return status

    async def update_device_status(
        self, 
        device_id: UUID, 
        is_online: bool, 
        current_user: Optional[str] = None,
        cpu_usage: Optional[float] = None,
        ram_usage: Optional[float] = None,
        disk_usage: Optional[float] = None,
        public_ip: Optional[str] = None,
        stop_reason: Optional[str] = None,
    ) -> DeviceStatus:
        status = await self.get_or_create_status(device_id)
        status.is_online = is_online
        status.last_seen_at = datetime.now(timezone.utc)
        if stop_reason:
            status.last_stop_reason = stop_reason
            status.last_stop_at = datetime.now(timezone.utc)
        elif is_online:
            status.last_stop_reason = None
            status.last_stop_at = None
        if current_user is not None:
            status.current_user = current_user
        if cpu_usage is not None:
            status.cpu_usage_percent = cpu_usage
        if ram_usage is not None:
            status.ram_usage_percent = ram_usage
        if disk_usage is not None:
            status.disk_usage_percent = disk_usage
        if public_ip is not None:
            status.public_ip = public_ip
            
        self.db.add(status)
        await self.db.flush()
        return status

    async def sync_stale_devices(self, organization_id: Optional[UUID] = None, timeout_minutes: int = 3) -> None:
        """Mark devices offline if they haven't sent a heartbeat within the timeout window."""
        cutoff = datetime.now(timezone.utc) - timedelta(minutes=timeout_minutes)
        if organization_id:
            # Join with Device to filter by organization
            stale_query = (
                select(DeviceStatus)
                .join(Device, DeviceStatus.device_id == Device.id)
                .where(
                    Device.organization_id == organization_id,
                    DeviceStatus.is_online == True,
                    or_(DeviceStatus.last_seen_at < cutoff, DeviceStatus.last_seen_at.is_(None))
                )
            )
        else:
            stale_query = select(DeviceStatus).where(
                DeviceStatus.is_online == True,
                or_(DeviceStatus.last_seen_at < cutoff, DeviceStatus.last_seen_at.is_(None))
            )
            
        stale_statuses = (await self.db.execute(stale_query)).scalars().all()
        for s in stale_statuses:
            s.is_online = False
        if stale_statuses:
            await self.db.flush()


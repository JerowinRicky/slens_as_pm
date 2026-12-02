from typing import Optional, List, Dict
from sqlalchemy import select, update, func
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from datetime import datetime, timezone

from app.repositories.base_repository import BaseRepository
from app.models.user import User, RefreshToken, Session, Organization, Department, Team, CustomRole


class UserRepository(BaseRepository[User]):
    def __init__(self, db: AsyncSession):
        super().__init__(User, db)

    async def get_by_email(self, email: str) -> Optional[User]:
        query = select(User).options(selectinload(User.custom_role)).where(User.email == email)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_with_role(self, user_id: UUID) -> Optional[User]:
        query = (
            select(User)
            .options(
                selectinload(User.custom_role),
                selectinload(User.organization),
                selectinload(User.team),
            )
            .where(User.id == user_id)
        )
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_organization(self, org_id: UUID) -> Optional[Organization]:
        return await self.db.get(Organization, org_id)

    async def create_organization(self, name: str) -> Organization:
        org = Organization(name=name)
        self.db.add(org)
        await self.db.flush()
        return org

    async def get_organizations(self) -> List[Organization]:
        result = await self.db.execute(select(Organization))
        return list(result.scalars().all())

    async def list_users_by_org(self, org_id: UUID) -> List[User]:
        query = (
            select(User)
            .options(selectinload(User.custom_role), selectinload(User.organization))
            .where(User.organization_id == org_id, User.is_deleted == False)
            .order_by(User.created_at.desc())
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def list_all_users(self) -> List[User]:
        query = (
            select(User)
            .options(selectinload(User.custom_role), selectinload(User.organization))
            .where(User.is_deleted == False)
            .order_by(User.created_at.desc())
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def list_deleted_users_by_org(self, org_id: UUID) -> List[User]:
        query = (
            select(User)
            .options(selectinload(User.custom_role), selectinload(User.organization))
            .where(User.organization_id == org_id, User.is_deleted == True)
            .order_by(User.deleted_at.desc(), User.updated_at.desc())
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def list_all_deleted_users(self) -> List[User]:
        query = (
            select(User)
            .options(selectinload(User.custom_role), selectinload(User.organization))
            .where(User.is_deleted == True)
            .order_by(User.deleted_at.desc(), User.updated_at.desc())
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def soft_delete_user(self, user_id: UUID) -> Optional[User]:
        user = await self.db.get(User, user_id)
        if user:
            user.is_deleted = True
            user.is_active = False
            user.deleted_at = datetime.now(timezone.utc)
            self.db.add(user)
            await self.db.flush()
        return user

    async def set_active(self, user_id: UUID, is_active: bool) -> Optional[User]:
        user = await self.db.get(User, user_id)
        if user:
            user.is_active = is_active
            self.db.add(user)
            await self.db.flush()
        return user

    async def update_profile(self, user_id: UUID, first_name: str, last_name: str) -> Optional[User]:
        user = await self.get_with_role(user_id)
        if user:
            user.first_name = first_name
            user.last_name = last_name
            self.db.add(user)
            await self.db.flush()
        return user

    async def update_password_hash(self, user_id: UUID, password_hash: str) -> Optional[User]:
        user = await self.db.get(User, user_id)
        if user:
            user.password_hash = password_hash
            self.db.add(user)
            await self.db.flush()
        return user

    async def list_user_sessions(self, user_id: UUID, limit: int = 10) -> List[Session]:
        query = (
            select(Session)
            .where(Session.user_id == user_id)
            .order_by(Session.login_time.desc())
            .limit(limit)
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    # ──────────────────────────────────────────
    # Custom Role CRUD
    # ──────────────────────────────────────────

    async def create_custom_role(
        self,
        org_id: UUID,
        name: str,
        description: Optional[str],
        permissions: Dict[str, bool],
    ) -> CustomRole:
        role = CustomRole(
            organization_id=org_id,
            name=name,
            description=description,
            permissions=permissions,
        )
        self.db.add(role)
        await self.db.flush()
        return role

    async def get_custom_role(self, role_id: UUID) -> Optional[CustomRole]:
        return await self.db.get(CustomRole, role_id)

    async def list_custom_roles(self, org_id: UUID) -> List[CustomRole]:
        query = select(CustomRole).where(CustomRole.organization_id == org_id).order_by(CustomRole.name)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def update_custom_role(
        self,
        role_id: UUID,
        name: Optional[str],
        description: Optional[str],
        permissions: Optional[Dict[str, bool]],
    ) -> Optional[CustomRole]:
        role = await self.db.get(CustomRole, role_id)
        if not role:
            return None
        if name is not None:
            role.name = name
        if description is not None:
            role.description = description
        if permissions is not None:
            role.permissions = permissions
        self.db.add(role)
        await self.db.flush()
        return role

    async def delete_custom_role(self, role_id: UUID) -> bool:
        role = await self.db.get(CustomRole, role_id)
        if not role:
            return False
        await self.db.delete(role)
        await self.db.flush()
        return True

    async def count_users_with_role(self, role_id: UUID) -> int:
        query = select(func.count()).where(User.custom_role_id == role_id, User.is_deleted == False)
        result = await self.db.execute(query)
        return result.scalar_one()

    # ──────────────────────────────────────────
    # Refresh Token operations
    # ──────────────────────────────────────────

    async def create_refresh_token(self, user_id: UUID, token: str, expires_at: datetime) -> RefreshToken:
        refresh_token = RefreshToken(user_id=user_id, token=token, expires_at=expires_at)
        self.db.add(refresh_token)
        await self.db.flush()
        return refresh_token

    async def get_refresh_token(self, token: str) -> Optional[RefreshToken]:
        query = select(RefreshToken).where(RefreshToken.token == token, RefreshToken.is_revoked == False)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def revoke_refresh_token(self, token: str) -> None:
        query = update(RefreshToken).where(RefreshToken.token == token).values(is_revoked=True)
        await self.db.execute(query)

    async def revoke_all_user_refresh_tokens(self, user_id: UUID) -> None:
        query = update(RefreshToken).where(RefreshToken.user_id == user_id, RefreshToken.is_revoked == False).values(is_revoked=True)
        await self.db.execute(query)

    # Session Management
    async def create_session(self, user_id: UUID, ip_address: Optional[str], user_agent: Optional[str]) -> Session:
        session = Session(user_id=user_id, ip_address=ip_address, user_agent=user_agent)
        self.db.add(session)
        await self.db.flush()
        return session

    async def end_session(self, session_id: UUID) -> Optional[Session]:
        session = await self.db.get(Session, session_id)
        if session:
            session.logout_time = datetime.now()
            self.db.add(session)
            await self.db.flush()
        return session

    async def create_department(self, organization_id: UUID, name: str) -> Department:
        dept = Department(organization_id=organization_id, name=name)
        self.db.add(dept)
        await self.db.flush()
        return dept

    async def create_team(self, department_id: UUID, name: str) -> Team:
        team = Team(department_id=department_id, name=name)
        self.db.add(team)
        await self.db.flush()
        return team

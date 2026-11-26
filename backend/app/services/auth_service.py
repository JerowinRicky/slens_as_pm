from datetime import datetime, timedelta, timezone
from typing import Optional, Dict, List
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from fastapi import HTTPException, status

from app.repositories.user_repository import UserRepository
from app.auth.jwt import hash_password, verify_password, create_access_token, create_refresh_token
from app.schemas.auth import UserCreate, LoginRequest
from app.schemas.role import CustomRoleCreate, CustomRoleUpdate, DEFAULT_PERMISSIONS
from app.models.user import User, Organization, Department, Team, CustomRole
from app.core.config import settings


class AuthService:
    def __init__(self, db: AsyncSession):
        self.user_repo = UserRepository(db)

    async def authenticate_user(self, login_data: LoginRequest) -> Optional[User]:
        user = await self.user_repo.get_by_email(login_data.email)
        if not user:
            return None
        if not verify_password(login_data.password, user.password_hash):
            return None
        return user

    async def register_user(self, user_in: UserCreate, caller: Optional[User] = None) -> User:
        """
        Register a new user.
        - SuperAdmin: can create in any org with any role (including Admin).
        - Admin: can only create users in their own org; cannot create SuperAdmin or Admin.
        - Unauthenticated (None): BLOCKED — require at least SuperAdmin.
        """
        if caller is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication required to register users.",
            )

        if caller.role == "Admin":
            # Admin can only create users in their own org
            if user_in.organization_id != caller.organization_id:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Admin can only create users within their own organization.",
                )
            if user_in.role in ("SuperAdmin", "Admin"):
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Admin cannot create SuperAdmin or Admin accounts.",
                )
        elif caller.role != "SuperAdmin":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Insufficient permissions to create user accounts.",
            )

        existing_user = await self.user_repo.get_by_email(user_in.email)
        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="A user with this email already exists.",
            )

        org = await self.user_repo.get_organization(user_in.organization_id)
        if not org:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Organization not found.",
            )

        hashed = hash_password(user_in.password)
        user_dict = user_in.model_dump(exclude={"password"})
        user_dict["password_hash"] = hashed
        return await self.user_repo.create(user_dict)

    async def issue_tokens(
        self,
        user_id: UUID,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
    ) -> Dict[str, str]:
        await self.user_repo.create_session(user_id, ip_address, user_agent)
        access = create_access_token(user_id)
        refresh = create_refresh_token(user_id)
        expires_at = datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)
        await self.user_repo.create_refresh_token(user_id, refresh, expires_at)
        return {"access_token": access, "refresh_token": refresh}

    async def refresh_tokens(self, refresh_token: str) -> Dict[str, str]:
        db_token = await self.user_repo.get_refresh_token(refresh_token)
        if not db_token or db_token.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid or expired refresh token",
            )
        await self.user_repo.revoke_refresh_token(refresh_token)
        return await self.issue_tokens(db_token.user_id)

    async def logout_user(self, refresh_token: str) -> None:
        await self.user_repo.revoke_refresh_token(refresh_token)

    # ──────────────────────────────────────────
    # Organization management (SuperAdmin only)
    # ──────────────────────────────────────────

    async def create_organization(self, name: str) -> Organization:
        return await self.user_repo.create_organization(name)

    async def list_organizations(self, caller: Optional[User] = None) -> list[Organization]:
        all_orgs = await self.user_repo.get_organizations()
        if caller and caller.role == "Admin":
            # Admin only sees their own org
            return [o for o in all_orgs if o.id == caller.organization_id]
        return all_orgs

    async def create_department(self, organization_id: UUID, name: str) -> Department:
        return await self.user_repo.create_department(organization_id, name)

    async def create_team(self, department_id: UUID, name: str) -> Team:
        return await self.user_repo.create_team(department_id, name)

    # ──────────────────────────────────────────
    # User management (org-scoped)
    # ──────────────────────────────────────────

    async def list_org_users(self, org_id: UUID) -> List[User]:
        return await self.user_repo.list_users_by_org(org_id)

    async def list_all_users(self) -> List[User]:
        return await self.user_repo.list_all_users()

    async def list_users(self, caller: User) -> List[User]:
        if caller.role == "SuperAdmin":
            return await self.user_repo.list_all_users()
        return await self.user_repo.list_users_by_org(caller.organization_id)

    async def set_user_active(self, user_id: UUID, is_active: bool, caller: User) -> User:
        target = await self.user_repo.get_with_role(user_id)
        if not target:
            raise HTTPException(status_code=404, detail="User not found.")
        if target.id == caller.id:
            raise HTTPException(status_code=400, detail="Cannot deactivate your own account.")
        
        if target.role == "SuperAdmin" and caller.role != "SuperAdmin":
            raise HTTPException(status_code=403, detail="Only SuperAdmin can modify SuperAdmin accounts.")
            
        if caller.role == "Admin":
            if target.organization_id != caller.organization_id:
                raise HTTPException(status_code=403, detail="Cannot modify users outside your organization.")
            if target.role in ("SuperAdmin", "Admin"):
                raise HTTPException(status_code=403, detail="Admin cannot modify other Admin or SuperAdmin accounts.")
        elif caller.role != "SuperAdmin":
            raise HTTPException(status_code=403, detail="Insufficient permissions to modify user status.")

        updated = await self.user_repo.set_active(user_id, is_active)
        return updated

    # ──────────────────────────────────────────
    # Custom Role management
    # ──────────────────────────────────────────

    async def create_custom_role(self, org_id: UUID, payload: CustomRoleCreate) -> CustomRole:
        # Merge provided permissions over defaults so all keys are always present
        merged = dict(DEFAULT_PERMISSIONS)
        merged.update(payload.permissions)
        return await self.user_repo.create_custom_role(
            org_id, payload.name, payload.description, merged
        )

    async def list_custom_roles(self, org_id: UUID) -> List[CustomRole]:
        return await self.user_repo.list_custom_roles(org_id)

    async def get_custom_role(self, role_id: UUID) -> CustomRole:
        role = await self.user_repo.get_custom_role(role_id)
        if not role:
            raise HTTPException(status_code=404, detail="Role not found.")
        return role

    async def update_custom_role(self, role_id: UUID, org_id: UUID, payload: CustomRoleUpdate) -> CustomRole:
        role = await self.user_repo.get_custom_role(role_id)
        if not role:
            raise HTTPException(status_code=404, detail="Role not found.")
        if role.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Role does not belong to your organization.")

        updated_perms = None
        if payload.permissions is not None:
            updated_perms = dict(DEFAULT_PERMISSIONS)
            updated_perms.update(payload.permissions)

        result = await self.user_repo.update_custom_role(
            role_id, payload.name, payload.description, updated_perms
        )
        return result

    async def delete_custom_role(self, role_id: UUID, org_id: UUID) -> None:
        role = await self.user_repo.get_custom_role(role_id)
        if not role:
            raise HTTPException(status_code=404, detail="Role not found.")
        if role.organization_id != org_id:
            raise HTTPException(status_code=403, detail="Role does not belong to your organization.")
        count = await self.user_repo.count_users_with_role(role_id)
        if count > 0:
            raise HTTPException(
                status_code=400,
                detail=f"Cannot delete role: {count} user(s) are currently assigned to it.",
            )
        await self.user_repo.delete_custom_role(role_id)

from datetime import datetime, timedelta, timezone
import asyncio
import hashlib
import hmac
import json
import secrets
import time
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
from app.services import email_service

RESET_CODE_TTL_SECONDS = 120
MAX_RESET_ATTEMPTS = 5
# In-memory fallback when Redis is unavailable
_IN_MEMORY_RESET_CODES: Dict[str, Dict[str, object]] = {}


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

    async def logout_user(self, refresh_token: str) -> Optional[UUID]:
        db_token = await self.user_repo.get_refresh_token(refresh_token)
        user_id = db_token.user_id if db_token else None
        await self.user_repo.revoke_refresh_token(refresh_token)
        return user_id

    async def update_profile(self, user: User, first_name: str, last_name: str) -> User:
        clean_first = first_name.strip()
        clean_last = last_name.strip()
        if not clean_first or not clean_last:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="First name and last name cannot be empty.",
            )
        updated = await self.user_repo.update_profile(user.id, clean_first, clean_last)
        if not updated:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found.")
        return updated

    async def change_password(self, user: User, current_password: str, new_password: str) -> None:
        if not verify_password(current_password, user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Current password is incorrect.",
            )
        if verify_password(new_password, user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="New password must be different from your current password.",
            )
        new_hash = hash_password(new_password)
        await self.user_repo.update_password_hash(user.id, new_hash)

    async def list_user_sessions(self, user_id: UUID, limit: int = 10) -> List:
        return await self.user_repo.list_user_sessions(user_id, limit=limit)

    # ──────────────────────────────────────────
    # Forgot / Reset Password (2-minute email OTP)
    # ──────────────────────────────────────────

    @staticmethod
    def _hash_reset_code(email: str, code: str) -> str:
        msg = f"{email.strip().lower()}:{code.strip()}".encode("utf-8")
        return hmac.new(settings.JWT_SECRET_KEY.encode("utf-8"), msg, hashlib.sha256).hexdigest()

    @staticmethod
    def _reset_cache_key(email: str) -> str:
        return f"pwd_reset:{email.strip().lower()}"

    async def _store_reset_entry(
        self,
        email: str,
        entry: Dict[str, object],
        ttl: int = RESET_CODE_TTL_SECONDS,
    ) -> None:
        key = self._reset_cache_key(email)
        try:
            import redis.asyncio as aioredis
            client = aioredis.from_url(settings.REDIS_URL, socket_connect_timeout=1.5, socket_timeout=1.5)
            try:
                await client.set(key, json.dumps(entry), ex=ttl)
                return
            finally:
                await client.aclose()
        except Exception:
            _IN_MEMORY_RESET_CODES[key] = entry

    async def _load_reset_entry(self, email: str) -> Optional[Dict[str, object]]:
        key = self._reset_cache_key(email)
        try:
            import redis.asyncio as aioredis
            client = aioredis.from_url(settings.REDIS_URL, socket_connect_timeout=1.5, socket_timeout=1.5)
            try:
                raw = await client.get(key)
                if raw is not None:
                    return json.loads(raw)
            finally:
                await client.aclose()
        except Exception:
            pass
        return _IN_MEMORY_RESET_CODES.get(key)

    async def _delete_reset_entry(self, email: str) -> None:
        key = self._reset_cache_key(email)
        _IN_MEMORY_RESET_CODES.pop(key, None)
        try:
            import redis.asyncio as aioredis
            client = aioredis.from_url(settings.REDIS_URL, socket_connect_timeout=1.5, socket_timeout=1.5)
            try:
                await client.delete(key)
            finally:
                await client.aclose()
        except Exception:
            pass

    async def request_password_reset(self, email: str) -> User:
        clean_email = email.strip()
        user = await self.user_repo.get_by_email(clean_email)
        if not user:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="No account found with this email address.",
            )
        if not user.is_active:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="This account is inactive. Contact your administrator.",
            )

        code = f"{secrets.randbelow(1_000_000):06d}"
        now = time.time()
        entry = {
            "code_hash": self._hash_reset_code(clean_email, code),
            "expires_at": now + RESET_CODE_TTL_SECONDS,
            "attempts": 0,
        }
        await self._store_reset_entry(clean_email, entry)

        html_content = f"""
        <html>
          <body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; padding: 24px; margin: 0;">
            <div style="max-width: 520px; margin: 0 auto; background: #ffffff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 32px;">
              <h2 style="color: #0f172a; margin: 0 0 8px 0; font-size: 20px; font-weight: 700;">Password Reset Code</h2>
              <p style="font-size: 14px; color: #475569; line-height: 1.6; margin: 0 0 20px 0;">
                Hello <strong>{user.first_name}</strong>, use the verification code below to reset your SAMPAT password.
                This code expires in <strong>2 minutes</strong>.
              </p>
              <div style="background: #eff6ff; border: 1px solid #dbeafe; border-radius: 8px; padding: 18px; text-align: center; margin: 20px 0;">
                <span style="font-family: monospace; font-size: 30px; font-weight: 800; letter-spacing: 6px; color: #2563eb;">{code}</span>
              </div>
              <p style="font-size: 12px; color: #64748b; line-height: 1.5; margin: 16px 0 0 0;">
                If you did not request a password reset, you can safely ignore this email.
              </p>
            </div>
          </body>
        </html>
        """
        text_content = (
            f"Hello {user.first_name},\n\n"
            f"Your SAMPAT password reset code is: {code}\n"
            f"This code expires in 2 minutes.\n\n"
            f"If you did not request this, please ignore this email."
        )

        try:
            await asyncio.to_thread(
                email_service.send_email,
                user.email,
                "[SAMPAT] Password Reset Verification Code",
                html_content,
                text_content,
            )
        except ValueError as exc:
            await self._delete_reset_entry(clean_email)
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))
        except Exception as exc:
            await self._delete_reset_entry(clean_email)
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail=f"Failed to send verification email: {str(exc)}",
            )
        return user

    async def reset_password_with_code(self, email: str, code: str, new_password: str) -> User:
        clean_email = email.strip()
        clean_code = code.strip()
        entry = await self._load_reset_entry(clean_email)
        if not entry:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="No active reset code found or code has expired. Please request a new code.",
            )

        expires_at = float(entry.get("expires_at", 0))
        if time.time() > expires_at:
            await self._delete_reset_entry(clean_email)
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Verification code has expired (2-minute limit). Please request a new code.",
            )

        expected_hash = str(entry.get("code_hash", ""))
        provided_hash = self._hash_reset_code(clean_email, clean_code)
        if not hmac.compare_digest(expected_hash, provided_hash):
            attempts = int(entry.get("attempts", 0)) + 1
            if attempts >= MAX_RESET_ATTEMPTS:
                await self._delete_reset_entry(clean_email)
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Too many invalid attempts. Please request a new verification code.",
                )
            remaining_ttl = max(1, int(expires_at - time.time()))
            entry["attempts"] = attempts
            await self._store_reset_entry(clean_email, entry, ttl=remaining_ttl)
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid verification code.",
            )

        user = await self.user_repo.get_by_email(clean_email)
        if not user or not user.is_active:
            await self._delete_reset_entry(clean_email)
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Active user account not found.",
            )

        new_hash = hash_password(new_password)
        await self.user_repo.update_password_hash(user.id, new_hash)
        await self.user_repo.revoke_all_user_refresh_tokens(user.id)
        await self._delete_reset_entry(clean_email)
        return user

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

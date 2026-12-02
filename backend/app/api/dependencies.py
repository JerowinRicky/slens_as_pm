from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
import jwt
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from app.core.config import settings
from app.db.session import get_db
from app.models.user import User
from app.models.device import Device
from app.repositories.user_repository import UserRepository
from app.repositories.device_repository import DeviceRepository

oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.API_V1_STR}/auth/login")

async def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db),
) -> User:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        user_id: str = payload.get("sub")
        token_type: str = payload.get("type")
        if user_id is None or token_type != "access":
            raise credentials_exception
    except (jwt.PyJWTError, ValueError):
        raise credentials_exception

    user_repo = UserRepository(db)
    user = await user_repo.get_with_role(UUID(user_id))
    if user is None:
        raise credentials_exception
    if getattr(user, "is_deleted", False):
        raise HTTPException(status_code=401, detail="User account has been deleted")
    if not user.is_active:
        raise HTTPException(status_code=400, detail="Inactive user")
    return user


async def get_current_active_user(current_user: User = Depends(get_current_user)) -> User:
    return current_user


class RoleChecker:
    """Allow access only to users whose tier role is in the allowed list."""
    def __init__(self, allowed_roles: list[str]):
        self.allowed_roles = allowed_roles

    def __call__(self, current_user: User = Depends(get_current_active_user)) -> User:
        if current_user.role == "SuperAdmin":
            return current_user
        if current_user.role in self.allowed_roles:
            return current_user
        if current_user.custom_role and current_user.custom_role.name in self.allowed_roles:
            return current_user
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have permission to access this resource",
        )


class SuperAdminChecker:
    """Restrict endpoint to SuperAdmin only."""
    def __call__(self, current_user: User = Depends(get_current_active_user)) -> User:
        if current_user.role != "SuperAdmin":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="This action requires SuperAdmin privileges.",
            )
        return current_user


class AdminOrAboveChecker:
    """Allow Admin and SuperAdmin."""
    def __call__(self, current_user: User = Depends(get_current_active_user)) -> User:
        if current_user.role not in ("SuperAdmin", "Admin"):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="This action requires Admin or SuperAdmin privileges.",
            )
        return current_user


class PermissionChecker:
    """
    Check a named permission key on the user's custom_role.
    SuperAdmin and Admin bypass all permission checks.
    """
    def __init__(self, permission_key: str):
        self.permission_key = permission_key

    def __call__(self, current_user: User = Depends(get_current_active_user)) -> User:
        # SuperAdmin & Admin always pass
        if current_user.role in ("SuperAdmin", "Admin"):
            return current_user
        # Custom role permission check
        if current_user.custom_role and current_user.custom_role.permissions.get(self.permission_key):
            return current_user
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Missing required permission: {self.permission_key}",
        )



# Agent Token verification
async def get_current_device(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db),
) -> Device:
    device_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid agent credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        device_id: str = payload.get("sub")
        token_type: str = payload.get("type")
        if device_id is None or token_type != "device":
            raise device_exception
    except (jwt.PyJWTError, ValueError):
        raise device_exception

    device_repo = DeviceRepository(db)
    device = await device_repo.get(UUID(device_id))
    if device is None:
        raise device_exception
    if device.status != "Approved":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Device authorization state is: {device.status}",
        )
    return device

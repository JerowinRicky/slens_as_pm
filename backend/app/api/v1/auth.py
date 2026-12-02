from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List
from uuid import UUID

from app.db.session import get_db
from app.services.auth_service import AuthService
from app.schemas.auth import (
    LoginRequest, RefreshRequest, TokenResponse,
    UserCreate, UserResponse, UserDeactivate,
    ProfileUpdateRequest, ChangePasswordRequest, UserSessionResponse,
    ForgotPasswordRequest, ResetPasswordRequest,
    OrgCreate, OrgResponse, DepartmentCreate, DepartmentResponse, TeamCreate, TeamResponse,
)
from app.api.dependencies import get_current_active_user, SuperAdminChecker, AdminOrAboveChecker
from app.models.user import User
import app.audit as audit

router = APIRouter(prefix="/auth", tags=["auth"])

_superadmin = SuperAdminChecker()
_admin_or_above = AdminOrAboveChecker()


@router.post("/login", response_model=TokenResponse)
async def login(request: Request, login_data: LoginRequest, db: AsyncSession = Depends(get_db)):
    auth_service = AuthService(db)
    ip_addr = request.client.host if request.client else None
    user = await auth_service.authenticate_user(login_data)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    user_agent = request.headers.get("user-agent")
    tokens = await auth_service.issue_tokens(user.id, ip_address=ip_addr, user_agent=user_agent)
    await audit.record(db, user_id=user.id, action="USER_LOGIN", entity_affected="User",
                       details={"email": user.email, "user_agent": user_agent}, ip_address=ip_addr)
    return tokens


@router.post("/refresh", response_model=TokenResponse)
async def refresh(refresh_data: RefreshRequest, db: AsyncSession = Depends(get_db)):
    auth_service = AuthService(db)
    return await auth_service.refresh_tokens(refresh_data.refresh_token)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(request: Request, refresh_data: RefreshRequest, db: AsyncSession = Depends(get_db)):
    auth_service = AuthService(db)
    user_id = await auth_service.logout_user(refresh_data.refresh_token)
    ip_addr = request.client.host if request.client else None
    if user_id:
        await audit.record(
            db,
            user_id=user_id,
            action="USER_LOGOUT",
            entity_affected="User",
            details={"user_id": str(user_id)},
            ip_address=ip_addr,
        )
    return None


@router.post("/forgot-password")
async def forgot_password(
    request: Request,
    payload: ForgotPasswordRequest,
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    user = await auth_service.request_password_reset(payload.email)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=user.id,
        action="PASSWORD_RESET_REQUESTED",
        entity_affected="User",
        details={"email": user.email},
        ip_address=ip_addr,
    )
    return {
        "status": "success",
        "message": "A 6-digit verification code has been sent to your email. It expires in 2 minutes.",
        "expires_in_seconds": 120,
    }


@router.post("/reset-password")
async def reset_password(
    request: Request,
    payload: ResetPasswordRequest,
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    user = await auth_service.reset_password_with_code(
        payload.email,
        payload.code,
        payload.new_password,
    )
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=user.id,
        action="PASSWORD_RESET_COMPLETED",
        entity_affected="User",
        details={"email": user.email},
        ip_address=ip_addr,
    )
    return {
        "status": "success",
        "message": "Password reset successfully. You can now sign in with your new password.",
    }


def _serialize_user(user: User) -> UserResponse:
    """Build UserResponse with resolved organization, team, custom role, and permissions."""
    data = UserResponse.model_validate(user)
    data.permissions = user.custom_role.permissions if user.custom_role else {}
    data.organization_name = user.organization.name if user.organization else None
    data.team_name = user.team.name if user.team else None
    data.custom_role_name = user.custom_role.name if user.custom_role else None
    return data


@router.get("/me", response_model=UserResponse)
async def get_me(current_user: User = Depends(get_current_active_user)):
    return _serialize_user(current_user)


@router.patch("/me", response_model=UserResponse)
async def update_my_profile(
    request: Request,
    payload: ProfileUpdateRequest,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    updated = await auth_service.update_profile(current_user, payload.first_name, payload.last_name)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="PROFILE_UPDATED",
        entity_affected="User",
        details={"first_name": updated.first_name, "last_name": updated.last_name},
        ip_address=ip_addr,
    )
    return _serialize_user(updated)


@router.post("/change-password")
async def change_password(
    request: Request,
    payload: ChangePasswordRequest,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    await auth_service.change_password(current_user, payload.current_password, payload.new_password)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="PASSWORD_CHANGED",
        entity_affected="User",
        details={"email": current_user.email},
        ip_address=ip_addr,
    )
    return {"status": "success", "message": "Password updated successfully."}


@router.get("/sessions", response_model=List[UserSessionResponse])
async def get_my_sessions(
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    return await auth_service.list_user_sessions(current_user.id, limit=10)


# ──────────────────────────────────────────────
# User registration — requires SuperAdmin or Admin
# ──────────────────────────────────────────────

@router.post("/register", response_model=UserResponse)
async def register(
    request: Request,
    user_data: UserCreate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """
    SuperAdmin: can create any user in any org (including Admin accounts).
    Admin: can only create users in their own org; role must not be SuperAdmin/Admin.
    """
    auth_service = AuthService(db)
    user = await auth_service.register_user(user_data, caller=current_user)
    ip_addr = request.client.host if request.client else None
    await audit.record(db, user_id=current_user.id, action="USER_CREATED", entity_affected="User",
                       details={"new_user_email": user.email, "role": user.role}, ip_address=ip_addr)
    return user


# ──────────────────────────────────────────────
# List users in caller's organization
# ──────────────────────────────────────────────

def _serialize_user_list(users: List[User]) -> List[UserResponse]:
    result = []
    for u in users:
        item = UserResponse.model_validate(u)
        item.permissions = u.custom_role.permissions if u.custom_role else {}
        item.organization_name = u.organization.name if u.organization else None
        result.append(item)
    return result


@router.get("/users", response_model=List[UserResponse])
async def list_org_users(
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Returns all non-deleted users belonging to the caller's organization (or all users for SuperAdmin)."""
    auth_service = AuthService(db)
    users = await auth_service.list_users(caller=current_user)
    return _serialize_user_list(users)


@router.get("/users/history", response_model=List[UserResponse])
async def list_deleted_users(
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Returns deleted users belonging to the caller's organization (or all deleted users for SuperAdmin)."""
    auth_service = AuthService(db)
    users = await auth_service.list_deleted_users(caller=current_user)
    return _serialize_user_list(users)


@router.patch("/users/{user_id}/status", response_model=UserResponse)
async def set_user_status(
    request: Request,
    user_id: UUID,
    payload: UserDeactivate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Activate or deactivate a user account within the caller's org."""
    auth_service = AuthService(db)
    user = await auth_service.set_user_active(user_id, payload.is_active, caller=current_user)
    ip_addr = request.client.host if request.client else None
    action = "USER_ACTIVATED" if payload.is_active else "USER_DEACTIVATED"
    await audit.record(db, user_id=current_user.id, action=action, entity_affected="User",
                       details={"target_user_id": str(user_id), "target_email": user.email}, ip_address=ip_addr)
    return user


@router.delete("/users/{user_id}")
async def delete_user(
    request: Request,
    user_id: UUID,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Soft-delete a user account and move it to deleted history."""
    auth_service = AuthService(db)
    user = await auth_service.delete_user(user_id, caller=current_user)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="USER_DELETED",
        entity_affected="User",
        details={"target_user_id": str(user_id), "target_email": user.email},
        ip_address=ip_addr,
    )
    return {"status": "success", "message": "User deleted"}


# ──────────────────────────────────────────────
# Organizations — SuperAdmin only for create/list all
# ──────────────────────────────────────────────

@router.post("/organizations", response_model=OrgResponse)
async def create_organization(
    request: Request,
    org_data: OrgCreate,
    current_user: User = Depends(_superadmin),
    db: AsyncSession = Depends(get_db),
):
    """Only SuperAdmin can create new organizations."""
    auth_service = AuthService(db)
    org = await auth_service.create_organization(org_data.name)
    ip_addr = request.client.host if request.client else None
    await audit.record(db, user_id=current_user.id, action="ORG_CREATED", entity_affected="Organization",
                       details={"org_name": org_data.name, "org_id": str(org.id)}, ip_address=ip_addr)
    return org


@router.get("/organizations", response_model=List[OrgResponse])
async def list_organizations(
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    """
    SuperAdmin sees all organizations.
    Admin sees only their own organization.
    """
    auth_service = AuthService(db)
    return await auth_service.list_organizations(caller=current_user)


# ──────────────────────────────────────────────
# Departments & Teams
# ──────────────────────────────────────────────

@router.post("/departments", response_model=DepartmentResponse)
async def create_department(
    request: Request,
    dept_data: DepartmentCreate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    # Admin can only create departments in their own org
    org_id = dept_data.organization_id
    if current_user.role == "Admin" and org_id != current_user.organization_id:
        raise HTTPException(status_code=403, detail="Cannot create departments in another organization.")
    dept = await auth_service.create_department(org_id, dept_data.name)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEPARTMENT_CREATED",
        entity_affected="Department",
        details={"department_id": str(dept.id), "name": dept.name, "organization_id": str(org_id)},
        ip_address=ip_addr,
    )
    return dept


@router.post("/teams", response_model=TeamResponse)
async def create_team(
    request: Request,
    team_data: TeamCreate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    team = await auth_service.create_team(team_data.department_id, team_data.name)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="TEAM_CREATED",
        entity_affected="Team",
        details={"team_id": str(team.id), "name": team.name},
        ip_address=ip_addr,
    )
    return team

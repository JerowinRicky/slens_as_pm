from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Dict
from uuid import UUID

from app.db.session import get_db
from app.services.auth_service import AuthService
from app.schemas.role import CustomRoleCreate, CustomRoleUpdate, CustomRoleResponse, PERMISSION_CATALOGUE
from app.api.dependencies import get_current_active_user, AdminOrAboveChecker
from app.models.user import User

router = APIRouter(prefix="/roles", tags=["roles"])

_admin_or_above = AdminOrAboveChecker()


@router.get("/permissions", response_model=Dict[str, str])
async def list_permission_catalogue(
    _: User = Depends(get_current_active_user),
):
    """Returns the full static permission key catalogue with descriptions."""
    return PERMISSION_CATALOGUE


@router.post("/", response_model=CustomRoleResponse, status_code=status.HTTP_201_CREATED)
async def create_role(
    payload: CustomRoleCreate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Create a custom role scoped to the caller's organization."""
    auth_service = AuthService(db)
    role = await auth_service.create_custom_role(current_user.organization_id, payload)
    resp = CustomRoleResponse.model_validate(role)
    resp.user_count = 0
    return resp


@router.get("/", response_model=List[CustomRoleResponse])
async def list_roles(
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """List all custom roles for the caller's organization."""
    auth_service = AuthService(db)
    org_id = current_user.organization_id
    roles = await auth_service.list_custom_roles(org_id)
    result = []
    for r in roles:
        resp = CustomRoleResponse.model_validate(r)
        resp.user_count = await auth_service.user_repo.count_users_with_role(r.id)
        result.append(resp)
    return result


@router.get("/{role_id}", response_model=CustomRoleResponse)
async def get_role(
    role_id: UUID,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    role = await auth_service.get_custom_role(role_id)
    if role.organization_id != current_user.organization_id and current_user.role != "SuperAdmin":
        raise HTTPException(status_code=403, detail="Role does not belong to your organization.")
    resp = CustomRoleResponse.model_validate(role)
    resp.user_count = await auth_service.user_repo.count_users_with_role(role_id)
    return resp


@router.put("/{role_id}", response_model=CustomRoleResponse)
async def update_role(
    role_id: UUID,
    payload: CustomRoleUpdate,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    role = await auth_service.update_custom_role(role_id, current_user.organization_id, payload)
    resp = CustomRoleResponse.model_validate(role)
    resp.user_count = await auth_service.user_repo.count_users_with_role(role_id)
    return resp


@router.delete("/{role_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_role(
    role_id: UUID,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    await auth_service.delete_custom_role(role_id, current_user.organization_id)
    return None

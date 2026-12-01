from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional
from uuid import UUID

from app.db.session import get_db
from app.services.device_service import DeviceService
from app.schemas.team import TeamCreate, TeamUpdate, TeamResponse, TeamAddDevices
from app.api.dependencies import get_current_active_user, AdminOrAboveChecker
from app.models.user import User
import app.audit as audit

router = APIRouter(prefix="/teams", tags=["teams"])

@router.get("/", response_model=List[TeamResponse])
async def list_teams(
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    return await device_service.list_teams(org_id)

@router.post("/", response_model=TeamResponse)
async def create_team(
    request: Request,
    payload: TeamCreate,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    target_org_id = payload.organization_id if (current_user.role == "SuperAdmin" and payload.organization_id) else current_user.organization_id
    if not target_org_id:
        raise HTTPException(status_code=400, detail="Organization ID is required")
        
    team = await device_service.create_team(
        org_id=target_org_id,
        name=payload.name,
        policy_id=payload.policy_id,
        device_ids=payload.device_ids
    )
    
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_TEAM_CREATED",
        entity_affected="Team",
        details={"team_id": str(team.id), "name": team.name, "policy_id": str(payload.policy_id) if payload.policy_id else None},
        ip_address=ip_addr
    )
    return team

@router.get("/{team_id}", response_model=TeamResponse)
async def get_team(
    team_id: UUID,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    team = await device_service.get_team(team_id, org_id)
    if not team:
        raise HTTPException(status_code=404, detail="Team not found")
    return team

@router.put("/{team_id}", response_model=TeamResponse)
async def update_team(
    request: Request,
    team_id: UUID,
    payload: TeamUpdate,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    update_data = payload.model_dump(exclude_unset=True)
    apply_policy = payload.apply_policy_to_devices
    update_data.pop("apply_policy_to_devices", None)

    team = await device_service.update_team(team_id, org_id, update_data, apply_policy_to_devices=apply_policy)
    
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_TEAM_UPDATED",
        entity_affected="Team",
        details={"team_id": str(team.id), "name": team.name, "policy_id": str(team.policy_id) if team.policy_id else None},
        ip_address=ip_addr
    )
    return team

@router.delete("/{team_id}")
async def delete_team(
    request: Request,
    team_id: UUID,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    await device_service.delete_team(team_id, org_id)
    
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_TEAM_DELETED",
        entity_affected="Team",
        details={"team_id": str(team_id)},
        ip_address=ip_addr
    )
    return {"status": "success", "message": "Team deleted successfully"}

@router.post("/{team_id}/devices", response_model=TeamResponse)
async def add_devices_to_team(
    request: Request,
    team_id: UUID,
    payload: TeamAddDevices,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    team = await device_service.add_devices_to_team(team_id, payload.device_ids, org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="TEAM_DEVICES_ADDED",
        entity_affected="Team",
        details={"team_id": str(team_id), "device_ids": [str(d) for d in payload.device_ids]},
        ip_address=ip_addr,
    )
    return team

@router.delete("/{team_id}/devices/{device_id}", response_model=TeamResponse)
async def remove_device_from_team(
    request: Request,
    team_id: UUID,
    device_id: UUID,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    team = await device_service.remove_device_from_team(team_id, device_id, org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="TEAM_DEVICE_REMOVED",
        entity_affected="Team",
        details={"team_id": str(team_id), "device_id": str(device_id)},
        ip_address=ip_addr,
    )
    return team

from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, distinct, func
from typing import List, Dict
from uuid import UUID

from app.db.session import get_db
from app.services.device_service import DeviceService
from app.schemas.policy import PolicyCreate, PolicyUpdate, PolicyResponse
from app.api.dependencies import get_current_active_user, get_current_device, RoleChecker, AdminOrAboveChecker
from app.models.user import User
from app.models.device import Device
from app.models.log import ApplicationLog, BrowserLog
import app.audit as audit

router = APIRouter(prefix="/policies", tags=["policies"])


@router.get("/discovered-activities", response_model=Dict[str, List[str]])
async def get_discovered_activities(
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    """
    Returns unique applications and website domains observed from enrolled client machines
    in the organization, combined with standard common software for quick autocomplete selection.
    """
    # Query distinct client applications
    app_query = (
        select(distinct(ApplicationLog.app_name))
        .join(Device, ApplicationLog.device_id == Device.id)
        .where(Device.organization_id == current_user.organization_id)
        .order_by(ApplicationLog.app_name)
        .limit(200)
    )
    app_res = await db.execute(app_query)
    client_apps = [r[0] for r in app_res.all() if r[0]]

    # Query distinct client website domains
    site_query = (
        select(distinct(BrowserLog.domain))
        .join(Device, BrowserLog.device_id == Device.id)
        .where(Device.organization_id == current_user.organization_id)
        .order_by(BrowserLog.domain)
        .limit(200)
    )
    site_res = await db.execute(site_query)
    client_sites = [r[0] for r in site_res.all() if r[0]]

    # Seed baseline common items so dropdown is helpful even before high client usage
    baseline_apps = [
        "explorer.exe", "chrome.exe", "msedge.exe", "Code.exe", "slack.exe",
        "Teams.exe", "EXCEL.EXE", "WINWORD.EXE", "POWERPNT.EXE", "notepad.exe",
        "powershell.exe", "cmd.exe", "Discord.exe", "Spotify.exe", "Steam.exe",
        "Postman.exe", "git.exe", "zoom.exe", "Outlook.exe"
    ]
    baseline_sites = [
        "google.com", "github.com", "gitlab.com", "stackoverflow.com",
        "atlassian.net", "slack.com", "microsoft.com", "office.com",
        "aws.amazon.com", "youtube.com", "facebook.com", "instagram.com",
        "twitter.com", "x.com", "linkedin.com", "reddit.com", "netflix.com"
    ]

    # Combine unique, keeping client-observed first
    combined_apps = list(dict.fromkeys(client_apps + baseline_apps))
    combined_sites = list(dict.fromkeys(client_sites + baseline_sites))

    return {
        "applications": combined_apps,
        "websites": combined_sites
    }


@router.post("/", response_model=PolicyResponse)
async def create_policy(
    request: Request,
    payload: PolicyCreate,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    policy = await device_service.create_policy(
        current_user.organization_id, 
        payload.name, 
        payload.model_dump(exclude={"name"})
    )
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="POLICY_CREATED",
        entity_affected="Policy",
        details={"policy_id": str(policy.id), "name": policy.name},
        ip_address=ip_addr,
    )
    return policy

@router.get("/device-config", response_model=PolicyResponse)
async def get_my_device_config(
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    policy = await device_service.get_device_policy(current_device.id)
    return policy

@router.get("/", response_model=List[PolicyResponse])
async def list_policies(
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    policies = await device_service.list_policies(current_user.organization_id)
    return policies

@router.put("/{policy_id}", response_model=PolicyResponse)
async def update_policy(
    request: Request,
    policy_id: UUID,
    payload: PolicyUpdate,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    update_data = payload.model_dump(exclude_unset=True)
    policy = await device_service.update_policy(policy_id, org_id, update_data)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="POLICY_UPDATED",
        entity_affected="Policy",
        details={"policy_id": str(policy_id), "name": policy.name},
        ip_address=ip_addr,
    )
    return policy

@router.delete("/{policy_id}")
async def delete_policy(
    request: Request,
    policy_id: UUID,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    await device_service.delete_policy(policy_id, org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="POLICY_DELETED",
        entity_affected="Policy",
        details={"policy_id": str(policy_id)},
        ip_address=ip_addr,
    )
    return {"status": "success", "message": "Policy deleted successfully"}

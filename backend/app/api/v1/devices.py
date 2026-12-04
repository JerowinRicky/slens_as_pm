from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, desc, and_, case
from datetime import datetime, timedelta, timezone
from typing import List, Optional
from uuid import UUID
from pydantic import BaseModel

from app.db.session import get_db
from app.services.device_service import DeviceService
from app.services.tracking_service import evaluate_app_status, evaluate_site_status, build_power_sessions
from app.schemas.device import (
    DeviceRegister, DeviceApprove, DeviceBulkApprove, DeviceResponse, DeviceUpdateUserName,
    DeviceInventoryPayload, DevicePolicyAssign, DeviceAssignTeam
)
from app.schemas.log import AlertResponse
from app.models.log import ApplicationLog, BrowserLog, Alert, InputActivityLog, Heartbeat
from app.models.device import Device
from app.api.dependencies import get_current_active_user, RoleChecker, PermissionChecker, AdminOrAboveChecker, get_current_device
from app.models.user import User
from app.auth.jwt import create_enrollment_token
import app.audit as audit

router = APIRouter(prefix="/devices", tags=["devices"])

@router.get("/enrollment-token")
async def get_enrollment_token(
    org_id: Optional[UUID] = None,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    if current_user.role == "Admin" and org_id and org_id != current_user.organization_id:
        raise HTTPException(status_code=403, detail="Cannot get enrollment token for another organization.")
    target_org_id = (org_id if current_user.role == "SuperAdmin" else None) or current_user.organization_id
    token = create_enrollment_token(target_org_id)
    return {"enrollment_token": token}

class AgentTokenRequest(BaseModel):
    device_id: UUID
    mac_address: str

class AgentTokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"

@router.post("/register", response_model=DeviceResponse)
async def register_device(
    request: Request,
    payload: DeviceRegister,
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.register_device(payload)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=None,
        action="DEVICE_REGISTERED",
        entity_affected="Device",
        details={"device_id": str(device.id), "hostname": device.hostname, "os_family": device.os_family},
        ip_address=ip_addr,
    )
    return device

@router.post("/token", response_model=AgentTokenResponse)
async def authenticate_agent(
    payload: AgentTokenRequest,
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    token = await device_service.authenticate_agent(payload.device_id, payload.mac_address)
    return {"access_token": token}

@router.post("/inventory")
async def update_device_inventory(
    payload: DeviceInventoryPayload,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    if payload.os_version:
        current_device.os_version = payload.os_version
    if payload.cpu_model:
        current_device.cpu_model = payload.cpu_model
    if payload.ram_bytes:
        current_device.ram_bytes = payload.ram_bytes
    if payload.agent_version:
        current_device.agent_version = payload.agent_version
    if payload.hostname:
        current_device.hostname = payload.hostname
    current_device.updated_at = datetime.now(timezone.utc)

    device_service = DeviceService(db)
    status_state = await device_service.device_repo.get_or_create_status(current_device.id)
    if payload.active_user:
        status_state.current_user = payload.active_user
    status_state.is_online = True
    status_state.last_seen_at = datetime.now(timezone.utc)
    if payload.local_ip:
        status_state.public_ip = payload.local_ip

    await db.commit()
    return {"status": "success", "message": "Inventory recorded"}

@router.get("/", response_model=List[DeviceResponse])
async def list_devices(
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    devices = await device_service.list_devices(current_user.organization_id)
    return devices

@router.get("/history", response_model=List[DeviceResponse])
async def list_deleted_devices(
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    deleted_devices = await device_service.list_deleted_devices(org_id)
    return deleted_devices

@router.put("/bulk-approve", response_model=List[DeviceResponse])
async def bulk_approve_devices(
    request: Request,
    payload: DeviceBulkApprove,
    current_user: User = Depends(PermissionChecker("approve_devices")),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    devices = await device_service.bulk_approve_devices(payload, org_id=org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICES_BULK_APPROVED",
        entity_affected="Device",
        details={
            "device_ids": [str(d.id) for d in devices],
            "count": len(devices),
            "policy_id": str(payload.policy_id) if payload.policy_id else None,
            "team_id": str(payload.team_id) if payload.team_id else None,
        },
        ip_address=ip_addr,
    )
    return devices

@router.put("/{device_id}/approve", response_model=DeviceResponse)
async def approve_device(
    request: Request,
    device_id: UUID,
    payload: DeviceApprove,
    current_user: User = Depends(PermissionChecker("approve_devices")),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    device = await device_service.approve_device(device_id, payload, org_id=org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(db, user_id=current_user.id, action="DEVICE_APPROVED", entity_affected="Device",
                       details={"device_id": str(device_id), "hostname": device.hostname, "policy_id": str(payload.policy_id) if payload.policy_id else None, "team_id": str(device.team_id) if device.team_id else None},
                       ip_address=ip_addr)
    return device

@router.put("/{device_id}/block", response_model=DeviceResponse)
async def block_device(
    request: Request,
    device_id: UUID,
    current_user: User = Depends(PermissionChecker("block_devices")),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.block_device(device_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(db, user_id=current_user.id, action="DEVICE_BLOCKED", entity_affected="Device",
                       details={"device_id": str(device_id), "hostname": device.hostname},
                       ip_address=ip_addr)
    return device


@router.put("/{device_id}/user-name", response_model=DeviceResponse)
async def update_device_user_name(
    request: Request,
    device_id: UUID,
    payload: DeviceUpdateUserName,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")
    device.custom_user_name = payload.custom_user_name
    device.updated_at = datetime.now(timezone.utc)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_RENAMED",
        entity_affected="Device",
        details={"device_id": str(device_id), "hostname": device.hostname, "custom_user_name": payload.custom_user_name},
        ip_address=ip_addr,
    )
    await db.commit()
    return await device_service.device_repo.get_with_status(device.id)

@router.put("/{device_id}/policy", response_model=DeviceResponse)
async def update_device_policy(
    request: Request,
    device_id: UUID,
    payload: DevicePolicyAssign,
    current_user: User = Depends(PermissionChecker("approve_devices")),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    device = await device_service.change_device_policy(
        device_id,
        payload.policy_id,
        org_id,
        team_id=payload.team_id,
        auto_assign_team=payload.auto_assign_team,
    )
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_POLICY_UPDATED",
        entity_affected="Device",
        details={
            "device_id": str(device_id),
            "hostname": device.hostname,
            "policy_id": str(payload.policy_id) if payload.policy_id else None,
            "team_id": str(device.team_id) if device.team_id else None,
        },
        ip_address=ip_addr
    )
    return device

@router.put("/{device_id}/team", response_model=DeviceResponse)
async def update_device_team(
    request: Request,
    device_id: UUID,
    payload: DeviceAssignTeam,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    device = await device_service.assign_device_team(device_id, payload.team_id, org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_TEAM_ASSIGNED",
        entity_affected="Device",
        details={"device_id": str(device_id), "hostname": device.hostname, "team_id": str(payload.team_id) if payload.team_id else None},
        ip_address=ip_addr
    )
    return device


@router.delete("/{device_id}")
async def delete_device(
    request: Request,
    device_id: UUID,
    current_user: User = Depends(AdminOrAboveChecker()),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    org_id = current_user.organization_id if current_user.role != "SuperAdmin" else None
    device = await device_service.delete_device(device_id, org_id)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="DEVICE_DELETED",
        entity_affected="Device",
        details={"device_id": str(device_id), "hostname": device.hostname},
        ip_address=ip_addr
    )
    return {"status": "success", "message": f"Device {device.hostname} deleted successfully"}


@router.get("/{device_id}", response_model=DeviceResponse)
async def get_device(
    device_id: UUID,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.get_device(device_id, current_user.organization_id)
    if not device:
        raise HTTPException(status_code=404, detail="Device not found")
    return device


@router.get("/{device_id}/top-apps")
async def get_device_top_apps(
    device_id: UUID,
    hours: int = 24,
    limit: int = 10,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)

    rows = await db.execute(
        select(
            ApplicationLog.app_name,
            ApplicationLog.category,
            ApplicationLog.productivity_status,
            func.sum(ApplicationLog.duration_seconds).label("total_seconds")
        )
        .where(
            ApplicationLog.device_id == device_id,
            ApplicationLog.start_time >= since,
            ApplicationLog.start_time <= until,
        )
        .group_by(
            ApplicationLog.app_name,
            ApplicationLog.category,
            ApplicationLog.productivity_status,
        )
    )
    policy = await device_service.get_device_policy(device_id)

    merged: dict[str, dict] = {}
    for r in rows:
        raw_name = (r.app_name or "Unknown Application").strip() or "Unknown Application"
        key = raw_name.lower()
        dur = int(r.total_seconds or 0)
        prod_status = evaluate_app_status(policy, raw_name)
        entry = merged.get(key)
        if entry is None:
            merged[key] = {
                "app_name": raw_name,
                "category": r.category or "General",
                "productivity": prod_status,
                "total_seconds": dur,
                "_max_dur": dur,
            }
        else:
            entry["total_seconds"] += dur
            if dur > entry["_max_dur"]:
                entry["_max_dur"] = dur
                entry["app_name"] = raw_name
                entry["productivity"] = prod_status
                if r.category and r.category != "General":
                    entry["category"] = r.category
            elif entry["category"] == "General" and r.category and r.category != "General":
                entry["category"] = r.category

    sorted_apps = sorted(merged.values(), key=lambda x: x["total_seconds"], reverse=True)[:limit]
    return [
        {
            "app_name": item["app_name"],
            "category": item["category"],
            "productivity": item["productivity"],
            "total_seconds": item["total_seconds"],
        }
        for item in sorted_apps
    ]


@router.get("/{device_id}/top-sites")
async def get_device_top_sites(
    device_id: UUID,
    hours: int = 24,
    limit: int = 10,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)

    rows = await db.execute(
        select(
            BrowserLog.domain,
            BrowserLog.productivity_status,
            func.sum(BrowserLog.duration_seconds).label("total_seconds")
        )
        .where(
            BrowserLog.device_id == device_id,
            BrowserLog.start_time >= since,
            BrowserLog.start_time <= until,
        )
        .group_by(BrowserLog.domain, BrowserLog.productivity_status)
    )
    policy = await device_service.get_device_policy(device_id)

    merged: dict[str, dict] = {}
    for r in rows:
        raw_domain = (r.domain or "unknown").strip() or "unknown"
        key = raw_domain.lower()
        dur = int(r.total_seconds or 0)
        prod_status = evaluate_site_status(policy, raw_domain)
        entry = merged.get(key)
        if entry is None:
            merged[key] = {
                "domain": raw_domain,
                "productivity": prod_status,
                "total_seconds": dur,
                "_max_dur": dur,
            }
        else:
            entry["total_seconds"] += dur
            if dur > entry["_max_dur"]:
                entry["_max_dur"] = dur
                entry["domain"] = raw_domain
                entry["productivity"] = prod_status

    sorted_sites = sorted(merged.values(), key=lambda x: x["total_seconds"], reverse=True)[:limit]
    return [
        {
            "domain": item["domain"],
            "productivity": item["productivity"],
            "total_seconds": item["total_seconds"],
        }
        for item in sorted_sites
    ]


@router.get("/{device_id}/recent-apps")
async def get_device_recent_apps(
    device_id: UUID,
    limit: int = 50,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    policy = await device_service.get_device_policy(device_id)

    rows = await db.execute(
        select(ApplicationLog)
        .where(ApplicationLog.device_id == device_id)
        .order_by(desc(ApplicationLog.start_time))
        .limit(limit)
    )
    return [
        {
            "id": r.id,
            "user_identity": r.user_identity,
            "app_name": r.app_name,
            "window_title": r.window_title,
            "executable_path": r.executable_path,
            "start_time": r.start_time.isoformat(),
            "end_time": r.end_time.isoformat(),
            "duration_seconds": r.duration_seconds,
            "productivity_status": evaluate_app_status(policy, r.app_name),
            "category": r.category
        }
        for r in rows.scalars().all()
    ]


@router.get("/{device_id}/recent-sites")
async def get_device_recent_sites(
    device_id: UUID,
    limit: int = 50,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    policy = await device_service.get_device_policy(device_id)

    rows = await db.execute(
        select(BrowserLog)
        .where(BrowserLog.device_id == device_id)
        .order_by(desc(BrowserLog.start_time))
        .limit(limit)
    )
    return [
        {
            "id": r.id,
            "user_identity": r.user_identity,
            "browser_name": r.browser_name,
            "url": r.url,
            "domain": r.domain,
            "page_title": r.page_title,
            "start_time": r.start_time.isoformat(),
            "end_time": r.end_time.isoformat(),
            "duration_seconds": r.duration_seconds,
            "productivity_status": evaluate_site_status(policy, r.domain, r.url),
            "category": r.category
        }
        for r in rows.scalars().all()
    ]


@router.get("/{device_id}/alerts", response_model=List[AlertResponse])
async def get_device_alerts(
    device_id: UUID,
    limit: int = 50,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    rows = await db.execute(
        select(Alert)
        .where(Alert.device_id == device_id)
        .order_by(desc(Alert.created_at))
        .limit(limit)
    )
    return rows.scalars().all()


@router.get("/{device_id}/input-activity")
async def get_device_input_activity(
    device_id: UUID,
    hours: int = 24,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    limit: int = 50,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)

    date_filter = and_(
        InputActivityLog.device_id == device_id,
        InputActivityLog.start_time >= since,
        InputActivityLog.start_time <= until,
    )

    summary_row = (await db.execute(
        select(
            func.coalesce(func.sum(InputActivityLog.keystroke_count), 0).label("total_keystrokes"),
            func.coalesce(func.sum(InputActivityLog.active_typing_seconds), 0).label("active_typing_seconds"),
            func.coalesce(func.sum(InputActivityLog.mouse_distance_px), 0).label("total_mouse_distance_px"),
            func.coalesce(func.sum(InputActivityLog.mouse_active_seconds), 0).label("mouse_active_seconds"),
            func.coalesce(func.sum(InputActivityLog.mouse_clicks), 0).label("total_mouse_clicks"),
            func.coalesce(func.sum(case((InputActivityLog.jiggler_suspected == True, 1), else_=0)), 0).label("jiggler_events"),
        ).where(date_filter)
    )).one()

    app_rows = await db.execute(
        select(
            InputActivityLog.app_name,
            func.coalesce(func.sum(InputActivityLog.duration_seconds), 0).label("duration_seconds"),
            func.coalesce(func.sum(InputActivityLog.keystroke_count), 0).label("keystroke_count"),
            func.coalesce(func.sum(InputActivityLog.active_typing_seconds), 0).label("active_typing_seconds"),
            func.coalesce(func.sum(InputActivityLog.mouse_distance_px), 0).label("mouse_distance_px"),
            func.coalesce(func.sum(InputActivityLog.mouse_active_seconds), 0).label("mouse_active_seconds"),
            func.coalesce(func.sum(InputActivityLog.mouse_clicks), 0).label("mouse_clicks"),
            func.coalesce(func.sum(case((InputActivityLog.jiggler_suspected == True, 1), else_=0)), 0).label("jiggler_events"),
        )
        .where(date_filter)
        .group_by(InputActivityLog.app_name)
        .order_by(desc("keystroke_count"), desc("mouse_distance_px"))
        .limit(20)
    )

    recent_rows = await db.execute(
        select(InputActivityLog)
        .where(date_filter)
        .order_by(desc(InputActivityLog.start_time))
        .limit(limit)
    )

    return {
        "summary": {
            "total_keystrokes": int(summary_row.total_keystrokes or 0),
            "active_typing_seconds": int(summary_row.active_typing_seconds or 0),
            "total_mouse_distance_px": int(summary_row.total_mouse_distance_px or 0),
            "mouse_active_seconds": int(summary_row.mouse_active_seconds or 0),
            "total_mouse_clicks": int(summary_row.total_mouse_clicks or 0),
            "jiggler_events": int(summary_row.jiggler_events or 0),
        },
        "by_app": [
            {
                "app_name": r.app_name,
                "duration_seconds": int(r.duration_seconds or 0),
                "keystroke_count": int(r.keystroke_count or 0),
                "active_typing_seconds": int(r.active_typing_seconds or 0),
                "mouse_distance_px": int(r.mouse_distance_px or 0),
                "mouse_active_seconds": int(r.mouse_active_seconds or 0),
                "mouse_clicks": int(r.mouse_clicks or 0),
                "jiggler_events": int(r.jiggler_events or 0),
            }
            for r in app_rows
        ],
        "recent": [
            {
                "id": r.id,
                "user_identity": r.user_identity,
                "app_name": r.app_name,
                "window_title": r.window_title,
                "start_time": r.start_time.isoformat(),
                "end_time": r.end_time.isoformat(),
                "duration_seconds": r.duration_seconds,
                "keystroke_count": r.keystroke_count,
                "active_typing_seconds": r.active_typing_seconds,
                "mouse_distance_px": r.mouse_distance_px,
                "mouse_active_seconds": r.mouse_active_seconds,
                "mouse_clicks": r.mouse_clicks,
                "jiggler_suspected": r.jiggler_suspected,
            }
            for r in recent_rows.scalars().all()
        ],
    }


@router.get("/{device_id}/heartbeats")
async def get_device_heartbeats(
    device_id: UUID,
    hours: int = 24,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    tz_offset_minutes: int = 0,
    limit: int = 200,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    device_service = DeviceService(db)
    device = await device_service.device_repo.get_by_id(device_id)
    if not device or device.organization_id != current_user.organization_id:
        raise HTTPException(status_code=404, detail="Device not found")

    tz_delta = timedelta(minutes=tz_offset_minutes)
    now_utc = datetime.now(timezone.utc)

    if start_date:
        local_start = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        local_end = datetime.fromisoformat(end_date or start_date).replace(tzinfo=timezone.utc) + timedelta(days=1, microseconds=-1)
        since = local_start - tz_delta
        until = local_end - tz_delta
    else:
        since = now_utc - timedelta(hours=hours)
        until = now_utc

    hb_timestamps_res = await db.execute(
        select(Heartbeat.timestamp)
        .where(
            Heartbeat.device_id == device_id,
            Heartbeat.timestamp >= since,
            Heartbeat.timestamp <= until,
        )
        .order_by(Heartbeat.timestamp.asc())
    )
    hb_timestamps = [r[0] for r in hb_timestamps_res.all()]
    power_data = build_power_sessions(hb_timestamps, tz_delta)

    # Always include today's summary (local day based on tz_offset_minutes)
    now_local = now_utc + tz_delta
    today_since = now_local.replace(hour=0, minute=0, second=0, microsecond=0) - tz_delta
    today_hb_res = await db.execute(
        select(Heartbeat.timestamp)
        .where(
            Heartbeat.device_id == device_id,
            Heartbeat.timestamp >= today_since,
            Heartbeat.timestamp <= now_utc,
        )
        .order_by(Heartbeat.timestamp.asc())
    )
    today_timestamps = [r[0] for r in today_hb_res.all()]
    today_power = build_power_sessions(today_timestamps, tz_delta)

    recent_res = await db.execute(
        select(Heartbeat)
        .where(
            Heartbeat.device_id == device_id,
            Heartbeat.timestamp >= since,
            Heartbeat.timestamp <= until,
        )
        .order_by(desc(Heartbeat.timestamp))
        .limit(limit)
    )
    recent_rows = list(recent_res.scalars().all())

    return {
        "summary": power_data,
        "today_summary": today_power,
        "recent": [
            {
                "id": hb.id,
                "timestamp": hb.timestamp.isoformat(),
                "cpu_usage": hb.cpu_usage,
                "ram_usage": hb.ram_usage,
                "disk_usage": hb.disk_usage,
                "active_user": hb.active_user,
                "network_ip": hb.network_ip,
            }
            for hb in recent_rows
        ],
    }

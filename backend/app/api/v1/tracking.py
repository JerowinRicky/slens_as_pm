from fastapi import APIRouter, Depends, HTTPException, status, Form, File, UploadFile, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime
from typing import List, Optional
from uuid import UUID

from app.db.session import get_db
from app.services.tracking_service import TrackingService
from app.schemas.log import (
    HeartbeatPayload, AppLogBatch, BrowserLogBatch, IdleLogBatch,
    InputActivityBatch, FileActivityBatch
)
from app.api.dependencies import get_current_device, get_current_active_user, AdminOrAboveChecker, RoleChecker
from app.models.user import User
from app.models.device import Device
from app.core.config import settings

router = APIRouter(prefix="/tracking", tags=["tracking"])
_admin_or_above = AdminOrAboveChecker()


@router.post("/heartbeat", status_code=status.HTTP_202_ACCEPTED)
async def post_heartbeat(
    payload: HeartbeatPayload,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    await tracking_service.register_heartbeat(current_device.id, payload.model_dump())
    return {"status": "success"}

@router.post("/app-logs", status_code=status.HTTP_202_ACCEPTED)
async def post_app_logs(
    payload: AppLogBatch,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    logs_dict = [log.model_dump() for log in payload.logs]
    await tracking_service.log_applications(current_device.id, logs_dict)
    return {"status": "success"}

@router.post("/browser-logs", status_code=status.HTTP_202_ACCEPTED)
async def post_browser_logs(
    payload: BrowserLogBatch,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    logs_dict = [log.model_dump() for log in payload.logs]
    await tracking_service.log_browsing(current_device.id, logs_dict)
    return {"status": "success"}

@router.post("/idle-logs", status_code=status.HTTP_202_ACCEPTED)
async def post_idle_logs(
    payload: IdleLogBatch,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    logs_dict = [log.model_dump() for log in payload.logs]
    await tracking_service.log_idleness(current_device.id, logs_dict)
    return {"status": "success"}


@router.post("/input-logs", status_code=status.HTTP_202_ACCEPTED)
async def post_input_logs(
    payload: InputActivityBatch,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    logs_dict = [log.model_dump() for log in payload.logs]
    await tracking_service.log_input_activity(current_device.id, logs_dict)
    return {"status": "success"}

@router.post("/screenshot", status_code=status.HTTP_202_ACCEPTED)
async def post_screenshot(
    user_identity: str = Form(...),
    trigger_type: str = Form(...),
    blur_level: int = Form(...),
    captured_at: str = Form(...), # ISO string format e.g. "2026-07-29T09:00:00"
    file: UploadFile = File(...),
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db)
):
    tracking_service = TrackingService(db)
    try:
        dt = datetime.fromisoformat(captured_at.replace("Z", "+00:00"))
    except ValueError:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, 
            detail="captured_at must be in valid ISO 8601 format"
        )
        
    await tracking_service.save_screenshot(
        device_id=current_device.id,
        user_identity=user_identity,
        trigger_type=trigger_type,
        blur_level=blur_level,
        captured_at=dt,
        file=file
    )
    return {"status": "success"}


@router.get("/screenshots")
async def list_screenshots(
    request: Request,
    device_id: Optional[UUID] = Query(None, description="Filter by device ID"),
    date: Optional[str] = Query(None, description="Filter by date YYYY-MM-DD"),
    page: int = Query(1, ge=1),
    page_size: int = Query(48, ge=1, le=200),
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Returns paginated screenshots for the caller's organisation, newest first.
    Each item includes a full image URL served from /storage/."""
    from app.repositories.log_repository import LogRepository
    from app.repositories.device_repository import DeviceRepository

    log_repo = LogRepository(db)
    dev_repo = DeviceRepository(db)

    org_id = current_user.organization_id
    skip = (page - 1) * page_size

    screenshots = await log_repo.list_screenshots_by_org(
        org_id=org_id,
        device_id=device_id,
        date_str=date,
        skip=skip,
        limit=page_size,
    )
    total = await log_repo.count_screenshots_by_org(
        org_id=org_id,
        device_id=device_id,
        date_str=date,
    )

    # Build base URL for static files
    base_url = str(request.base_url).rstrip("/")

    # Fetch device info in bulk so custom_user_name overrides historical user_identity
    device_ids = list({s.device_id for s in screenshots})
    devices = {}
    for did in device_ids:
        d = await dev_repo.get(did)
        if d:
            devices[str(did)] = d

    items = []
    for s in screenshots:
        dev = devices.get(str(s.device_id))
        display_user = (dev.custom_user_name if dev and dev.custom_user_name else None) or s.user_identity
        items.append({
            "id": str(s.id),
            "device_id": str(s.device_id),
            "device_hostname": dev.hostname if dev else "Unknown",
            "user_identity": display_user,
            "captured_at": s.captured_at.isoformat(),
            "trigger_type": s.trigger_type,
            "blur_level": s.blur_level,
            "file_size_bytes": s.file_size_bytes,
            "url": f"{base_url}/storage/{s.storage_path}",
        })

    return {
        "total": total,
        "page": page,
        "page_size": page_size,
        "items": items,
    }


@router.get("/screenshots/devices")
async def list_screenshot_devices(
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Returns all devices in the organization that have screenshots, with true total counts."""
    from app.repositories.log_repository import LogRepository

    log_repo = LogRepository(db)
    devices = await log_repo.get_screenshot_counts_by_device(current_user.organization_id)
    total = sum(d["count"] for d in devices)
    return {"total": total, "devices": devices}


@router.post("/file-logs", status_code=status.HTTP_202_ACCEPTED)
async def post_file_logs(
    payload: FileActivityBatch,
    current_device: Device = Depends(get_current_device),
    db: AsyncSession = Depends(get_db),
):
    tracking_service = TrackingService(db)
    logs_dict = [log.model_dump() for log in payload.logs]
    await tracking_service.log_file_activity(current_device.id, logs_dict)
    return {"status": "success"}


@router.get("/file-logs")
async def list_file_logs(
    team_id: Optional[str] = Query(None, description="Filter by team ID or 'unassigned'"),
    device_id: Optional[UUID] = Query(None, description="Filter by endpoint device ID"),
    action: Optional[str] = Query(None, description="Filter by action: COPY, CUT, CREATE, DELETE, RENAME"),
    search: Optional[str] = Query(None, description="Search file name or path"),
    start_date: Optional[str] = Query(None, description="YYYY-MM-DD"),
    end_date: Optional[str] = Query(None, description="YYYY-MM-DD"),
    tz_offset_minutes: int = Query(0),
    page: int = Query(1, ge=1),
    page_size: int = Query(50, ge=1, le=200),
    current_user: User = Depends(RoleChecker(["Admin", "Manager"])),
    db: AsyncSession = Depends(get_db),
):
    """Returns paginated file activity logs (COPY, CUT, CREATE, DELETE, RENAME) with team & endpoint filters."""
    from datetime import timedelta, timezone
    from sqlalchemy import select, func, desc, or_, case
    from app.models.log import FileActivityLog
    from app.models.device import Device, DeviceStatus
    from app.models.user import Team

    tz_delta = timedelta(minutes=int(tz_offset_minutes or 0))
    org_id = current_user.organization_id

    conds = [Device.organization_id == org_id, Device.status != "Deleted"]
    if team_id and team_id != "all":
        if team_id == "unassigned":
            conds.append(Device.team_id.is_(None))
        else:
            conds.append(Device.team_id == UUID(team_id))
    if device_id:
        conds.append(FileActivityLog.device_id == device_id)
    if action and action.upper() != "ALL":
        conds.append(FileActivityLog.action == action.upper())
    if search and search.strip():
        q_like = f"%{search.strip()}%"
        conds.append(
            or_(
                FileActivityLog.file_name.ilike(q_like),
                FileActivityLog.source_path.ilike(q_like),
                FileActivityLog.destination_path.ilike(q_like),
            )
        )
    if start_date:
        local_start = datetime.fromisoformat(start_date).replace(hour=0, minute=0, second=0, microsecond=0, tzinfo=timezone.utc)
        local_end = datetime.fromisoformat(end_date or start_date).replace(hour=23, minute=59, second=59, microsecond=999999, tzinfo=timezone.utc)
        conds.append(FileActivityLog.occurred_at >= local_start - tz_delta)
        conds.append(FileActivityLog.occurred_at <= local_end - tz_delta)

    # Summary counts (ignores `action` filter so all KPI badges stay accurate)
    sum_conds = [c for c in conds if not (hasattr(c, "left") and getattr(c.left, "key", None) == "action")]
    sum_row = (
        await db.execute(
            select(
                func.count(FileActivityLog.id).label("total"),
                func.coalesce(func.sum(case((FileActivityLog.action == "COPY", 1), else_=0)), 0).label("copied"),
                func.coalesce(func.sum(case((FileActivityLog.action == "CUT", 1), else_=0)), 0).label("cut"),
                func.coalesce(func.sum(case((FileActivityLog.action == "CREATE", 1), else_=0)), 0).label("created"),
                func.coalesce(func.sum(case((FileActivityLog.action == "DELETE", 1), else_=0)), 0).label("deleted"),
                func.coalesce(func.sum(case((FileActivityLog.action == "RENAME", 1), else_=0)), 0).label("renamed"),
                func.coalesce(func.sum(case((FileActivityLog.action == "MODIFY", 1), else_=0)), 0).label("modified"),
            )
            .join(Device, FileActivityLog.device_id == Device.id)
            .where(*sum_conds)
        )
    ).one()

    total_matching = (
        await db.execute(
            select(func.count(FileActivityLog.id))
            .join(Device, FileActivityLog.device_id == Device.id)
            .where(*conds)
        )
    ).scalar() or 0

    skip = (page - 1) * page_size
    rows = (
        await db.execute(
            select(
                FileActivityLog,
                Device.hostname,
                Device.custom_user_name,
                DeviceStatus.current_user,
                Device.team_id,
                Team.name.label("team_name"),
            )
            .join(Device, FileActivityLog.device_id == Device.id)
            .outerjoin(DeviceStatus, DeviceStatus.device_id == Device.id)
            .outerjoin(Team, Team.id == Device.team_id)
            .where(*conds)
            .order_by(desc(FileActivityLog.occurred_at), desc(FileActivityLog.id))
            .offset(skip)
            .limit(page_size)
        )
    ).all()

    items = [
        {
            "id": r.FileActivityLog.id,
            "device_id": str(r.FileActivityLog.device_id),
            "hostname": r.hostname,
            "user_identity": r.custom_user_name or r.current_user or r.FileActivityLog.user_identity,
            "team_id": str(r.team_id) if r.team_id else None,
            "team_name": r.team_name or "Unassigned",
            "action": r.FileActivityLog.action,
            "file_name": r.FileActivityLog.file_name,
            "file_extension": r.FileActivityLog.file_extension,
            "source_path": r.FileActivityLog.source_path,
            "destination_path": r.FileActivityLog.destination_path,
            "file_size_bytes": r.FileActivityLog.file_size_bytes,
            "is_directory": r.FileActivityLog.is_directory,
            "occurred_at": r.FileActivityLog.occurred_at.isoformat(),
        }
        for r in rows
    ]

    return {
        "total": int(total_matching),
        "page": page,
        "page_size": page_size,
        "summary": {
            "total": int(sum_row.total or 0),
            "copied": int(sum_row.copied or 0),
            "cut": int(sum_row.cut or 0),
            "created": int(sum_row.created or 0),
            "deleted": int(sum_row.deleted or 0),
            "renamed": int(sum_row.renamed or 0),
            "modified": int(sum_row.modified or 0),
        },
        "items": items,
    }

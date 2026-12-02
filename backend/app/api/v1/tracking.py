from fastapi import APIRouter, Depends, HTTPException, status, Form, File, UploadFile, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime
from typing import List, Optional
from uuid import UUID

from app.db.session import get_db
from app.services.tracking_service import TrackingService
from app.schemas.log import HeartbeatPayload, AppLogBatch, BrowserLogBatch, IdleLogBatch, InputActivityBatch
from app.api.dependencies import get_current_device, get_current_active_user, AdminOrAboveChecker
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
    total = await log_repo.count_screenshots_by_org(org_id)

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

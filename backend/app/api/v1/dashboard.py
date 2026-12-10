from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_, desc, or_
from sqlalchemy.orm import selectinload
from pydantic import BaseModel
from uuid import UUID
from datetime import datetime, timedelta, timezone
from typing import List, Optional

from app.db.session import get_db
from app.models.device import Device, DeviceStatus, Policy
from app.models.log import ApplicationLog, BrowserLog, IdleLog, Alert, Heartbeat, InputActivityLog
from app.api.dependencies import get_current_active_user, RoleChecker
from app.models.user import User, Team
from app.services.tracking_service import evaluate_app_status, evaluate_site_status
import app.audit as audit

router = APIRouter(prefix="/dashboard", tags=["dashboard"])


class DashboardSummary(BaseModel):
    online_devices: int
    offline_devices: int
    total_devices: int
    active_alerts: int
    devices_online_now: List[dict]


class ProductivitySnapshot(BaseModel):
    device_id: str
    user: str
    hostname: str
    current_app: Optional[str]
    cpu: Optional[float]
    ram: Optional[float]
    is_online: bool


@router.get("/summary", response_model=DashboardSummary)
async def get_dashboard_summary(
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db)
):
    org_id = current_user.organization_id

    # Device counts
    devices_result = await db.execute(
        select(Device).where(Device.organization_id == org_id, Device.status == "Approved")
    )
    devices = list(devices_result.scalars().all())
    total = len(devices)

    online_ids = {d.id for d in devices}
    cutoff = datetime.now(timezone.utc) - timedelta(minutes=3)

    if online_ids:
        # Auto-heal any stale statuses in the DB
        stale_statuses = (await db.execute(
            select(DeviceStatus).where(
                DeviceStatus.device_id.in_(online_ids),
                DeviceStatus.is_online == True,
                or_(DeviceStatus.last_seen_at < cutoff, DeviceStatus.last_seen_at.is_(None))
            )
        )).scalars().all()
        if stale_statuses:
            for s in stale_statuses:
                s.is_online = False
            await db.commit()

        online_statuses_res = await db.execute(
            select(DeviceStatus).where(
                DeviceStatus.device_id.in_(online_ids),
                DeviceStatus.is_online == True,
                DeviceStatus.last_seen_at >= cutoff
            )
        )
        online_statuses = list(online_statuses_res.scalars().all())
    else:
        online_statuses = []

    online_count = len(online_statuses)

    # Active alerts (scoped to user's organization)
    alerts_result = await db.execute(
        select(func.count())
        .select_from(Alert)
        .join(Device, Alert.device_id == Device.id)
        .where(Device.organization_id == org_id, Alert.is_resolved == False)
    )
    active_alerts = alerts_result.scalar() or 0

    # Build live device cards
    live_cards = []
    for s in online_statuses[:20]:  # Cap at 20 for summary
        device = next((d for d in devices if d.id == s.device_id), None)
        if device:
            live_cards.append({
                "device_id": str(device.id),
                "hostname": device.hostname,
                "user": device.custom_user_name or s.current_user or "Unknown",
                "cpu": s.cpu_usage_percent,
                "ram": s.ram_usage_percent,
                "ip": s.public_ip,
                "last_seen": s.last_seen_at.isoformat() if s.last_seen_at else None,
            })

    return DashboardSummary(
        online_devices=online_count,
        offline_devices=total - online_count,
        total_devices=total,
        active_alerts=active_alerts,
        devices_online_now=live_cards,
    )


@router.get("/productivity")
async def get_productivity_overview(
    hours: int = 8,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db)
):
    """Aggregate productive/neutral/unproductive seconds across org in the last N hours or a custom date range."""
    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)
    org_id = current_user.organization_id

    # Get devices + policies for this org
    dev_result = await db.execute(
        select(Device)
        .options(selectinload(Device.policy))
        .where(Device.organization_id == org_id, Device.status == "Approved")
    )
    devices = list(dev_result.scalars().all())
    device_ids = [d.id for d in devices]

    if not device_ids:
        return {"productive": 0, "neutral": 0, "unproductive": 0, "uncategorized": 0}

    org_policies_res = await db.execute(select(Policy).where(Policy.organization_id == org_id))
    org_policies = list(org_policies_res.scalars().all())
    default_policy = org_policies[0] if org_policies else None
    dev_policy_map = {d.id: (d.policy or default_policy) for d in devices}

    totals = {"Productive": 0, "Neutral": 0, "Unproductive": 0, "Uncategorized": 0}

    # App logs
    app_logs_res = await db.execute(
        select(
            ApplicationLog.device_id,
            ApplicationLog.app_name,
            ApplicationLog.productivity_status,
            ApplicationLog.duration_seconds,
        ).where(
            ApplicationLog.device_id.in_(device_ids),
            ApplicationLog.start_time >= since,
            ApplicationLog.start_time <= until,
        )
    )
    for r in app_logs_res:
        st = evaluate_app_status(dev_policy_map.get(r.device_id), r.app_name)
        totals[st] = totals.get(st, 0) + int(r.duration_seconds or 0)

    # Browser logs
    browser_logs_res = await db.execute(
        select(
            BrowserLog.device_id,
            BrowserLog.domain,
            BrowserLog.productivity_status,
            BrowserLog.duration_seconds,
        ).where(
            BrowserLog.device_id.in_(device_ids),
            BrowserLog.start_time >= since,
            BrowserLog.start_time <= until,
        )
    )
    for r in browser_logs_res:
        st = evaluate_site_status(dev_policy_map.get(r.device_id), r.domain)
        totals[st] = totals.get(st, 0) + int(r.duration_seconds or 0)

    return {
        "productive": totals.get("Productive", 0),
        "neutral": totals.get("Neutral", 0),
        "unproductive": totals.get("Unproductive", 0),
        "uncategorized": totals.get("Uncategorized", 0),
        "period_hours": hours,
    }


@router.get("/top-apps")
async def get_top_applications(
    hours: int = 8,
    limit: int = 10,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db)
):
    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)
    org_id = current_user.organization_id

    dev_result = await db.execute(
        select(Device)
        .options(selectinload(Device.policy))
        .where(Device.organization_id == org_id, Device.status == "Approved")
    )
    devices = list(dev_result.scalars().all())
    device_ids = [d.id for d in devices]

    if not device_ids:
        return []

    org_policies_res = await db.execute(select(Policy).where(Policy.organization_id == org_id))
    org_policies = list(org_policies_res.scalars().all())
    default_policy = org_policies[0] if org_policies else None
    dev_policy_map = {d.id: (d.policy or default_policy) for d in devices}

    rows = await db.execute(
        select(
            ApplicationLog.device_id,
            ApplicationLog.app_name,
            ApplicationLog.category,
            ApplicationLog.productivity_status,
            func.sum(ApplicationLog.duration_seconds).label("total_seconds"),
        )
        .where(
            ApplicationLog.device_id.in_(device_ids),
            ApplicationLog.start_time >= since,
            ApplicationLog.start_time <= until,
        )
        .group_by(
            ApplicationLog.device_id,
            ApplicationLog.app_name,
            ApplicationLog.category,
            ApplicationLog.productivity_status,
        )
    )

    merged: dict[str, dict] = {}
    for r in rows:
        raw_name = (r.app_name or "Unknown Application").strip() or "Unknown Application"
        key = raw_name.lower()
        dur = int(r.total_seconds or 0)
        prod_status = evaluate_app_status(dev_policy_map.get(r.device_id), raw_name)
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


@router.get("/top-sites")
async def get_top_sites(
    hours: int = 8,
    limit: int = 10,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db)
):
    if start_date and end_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.fromisoformat(end_date).replace(tzinfo=timezone.utc) + timedelta(days=1)
    elif start_date:
        since = datetime.fromisoformat(start_date).replace(tzinfo=timezone.utc)
        until = datetime.now(timezone.utc)
    else:
        since = datetime.now(timezone.utc) - timedelta(hours=hours)
        until = datetime.now(timezone.utc)
    org_id = current_user.organization_id

    dev_result = await db.execute(
        select(Device)
        .options(selectinload(Device.policy))
        .where(Device.organization_id == org_id, Device.status == "Approved")
    )
    devices = list(dev_result.scalars().all())
    device_ids = [d.id for d in devices]

    if not device_ids:
        return []

    org_policies_res = await db.execute(select(Policy).where(Policy.organization_id == org_id))
    org_policies = list(org_policies_res.scalars().all())
    default_policy = org_policies[0] if org_policies else None
    dev_policy_map = {d.id: (d.policy or default_policy) for d in devices}

    rows = await db.execute(
        select(
            BrowserLog.device_id,
            BrowserLog.domain,
            BrowserLog.productivity_status,
            func.sum(BrowserLog.duration_seconds).label("total_seconds"),
        )
        .where(
            BrowserLog.device_id.in_(device_ids),
            BrowserLog.start_time >= since,
            BrowserLog.start_time <= until,
        )
        .group_by(BrowserLog.device_id, BrowserLog.domain, BrowserLog.productivity_status)
    )

    merged: dict[str, dict] = {}
    for r in rows:
        raw_domain = (r.domain or "unknown").strip() or "unknown"
        key = raw_domain.lower()
        dur = int(r.total_seconds or 0)
        prod_status = evaluate_site_status(dev_policy_map.get(r.device_id), raw_domain)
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


@router.get("/alerts")
async def get_recent_alerts(
    resolved: bool = False,
    user: Optional[str] = None,
    limit: int = 25,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db)
):
    query = (
        select(Alert, Device, DeviceStatus)
        .join(Device, Alert.device_id == Device.id)
        .outerjoin(DeviceStatus, Device.id == DeviceStatus.device_id)
        .where(
            Device.organization_id == current_user.organization_id,
            Alert.is_resolved == resolved
        )
    )
    if user:
        user_cond = or_(
            Device.custom_user_name == user,
            and_(
                or_(Device.custom_user_name == None, Device.custom_user_name == ""),
                DeviceStatus.current_user == user
            )
        )
        query = query.where(user_cond)

    query = query.order_by(desc(Alert.created_at)).limit(limit)
    rows = await db.execute(query)
    results = rows.all()

    return [
        {
            "id": str(alert.id),
            "device_id": str(alert.device_id),
            "type": alert.alert_type,
            "severity": alert.severity,
            "title": alert.title,
            "description": alert.description,
            "created_at": alert.created_at.isoformat(),
            "resolved": alert.is_resolved,
            "device_hostname": device.hostname,
            "device_username": device.custom_user_name or (status.current_user if status else "Unknown"),
        }
        for alert, device, status in results
    ]


@router.put("/alerts/resolve-all")
async def resolve_all_alerts(
    request: Request,
    user: Optional[str] = None,
    current_user: User = Depends(RoleChecker(["Admin", "Manager"])),
    db: AsyncSession = Depends(get_db)
):
    query = (
        select(Alert)
        .join(Device, Alert.device_id == Device.id)
        .outerjoin(DeviceStatus, Device.id == DeviceStatus.device_id)
        .where(
            Device.organization_id == current_user.organization_id,
            Alert.is_resolved == False
        )
    )
    if user:
        user_cond = or_(
            Device.custom_user_name == user,
            and_(
                or_(Device.custom_user_name == None, Device.custom_user_name == ""),
                DeviceStatus.current_user == user
            )
        )
        query = query.where(user_cond)

    result = await db.execute(query)
    alerts_to_resolve = result.scalars().all()

    for alert in alerts_to_resolve:
        alert.is_resolved = True
        alert.resolved_at = datetime.now(timezone.utc)

    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="ALERTS_RESOLVED_ALL",
        entity_affected="Alert",
        details={"resolved_count": len(alerts_to_resolve), "user_filter": user},
        ip_address=ip_addr,
    )
    await db.commit()
    return {"status": "success", "resolved_count": len(alerts_to_resolve)}


@router.put("/alerts/{alert_id}/resolve")
async def resolve_alert(
    request: Request,
    alert_id: UUID,
    current_user: User = Depends(RoleChecker(["Admin", "Manager"])),
    db: AsyncSession = Depends(get_db)
):
    alert = await db.get(Alert, alert_id)
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    alert.is_resolved = True
    alert.resolved_at = datetime.now(timezone.utc)
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="ALERT_RESOLVED",
        entity_affected="Alert",
        details={"alert_id": str(alert_id), "title": alert.title},
        ip_address=ip_addr,
    )
    await db.commit()
    return {"status": "success"}


@router.get("/productivity-analytics")
async def get_detailed_productivity_analytics(
    timeframe: str = "today",
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    start_time: Optional[str] = None,
    end_time: Optional[str] = None,
    team_id: Optional[str] = None,
    device_id: Optional[str] = None,
    productivity_filter: Optional[str] = "all",
    tz_offset_minutes: Optional[int] = 0,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db),
):
    """
    Comprehensive productivity analytics for the Productivity Monitoring Page.
    Calculates detailed metrics, hourly timelines, category distributions,
    top applications, top websites, employee leaderboards, and team comparisons.
    """
    tz_delta = timedelta(minutes=int(tz_offset_minutes or 0))
    now_utc = datetime.now(timezone.utc)
    now_local = now_utc + tz_delta

    if start_date:
        try:
            s_hour, s_min, s_sec = 0, 0, 0
            if start_time:
                parts = start_time.strip().split(":")
                s_hour = max(0, min(23, int(parts[0])))
                s_min = max(0, min(59, int(parts[1]))) if len(parts) > 1 else 0
                s_sec = max(0, min(59, int(parts[2]))) if len(parts) > 2 else 0

            e_hour, e_min, e_sec = 23, 59, 59
            if end_time:
                parts = end_time.strip().split(":")
                e_hour = max(0, min(23, int(parts[0])))
                e_min = max(0, min(59, int(parts[1]))) if len(parts) > 1 else 59
                e_sec = max(0, min(59, int(parts[2]))) if len(parts) > 2 else 59

            local_start = datetime.fromisoformat(start_date).replace(
                hour=s_hour, minute=s_min, second=s_sec, microsecond=0, tzinfo=timezone.utc
            )
            local_end = datetime.fromisoformat(end_date or start_date).replace(
                hour=e_hour, minute=e_min, second=e_sec, microsecond=999999, tzinfo=timezone.utc
            )
            since = local_start - tz_delta
            until = local_end - tz_delta
        except Exception:
            local_today_start = now_local.replace(hour=0, minute=0, second=0, microsecond=0)
            since = local_today_start - tz_delta
            until = now_utc
    elif timeframe == "yesterday":
        local_yesterday_start = (now_local - timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)
        since = local_yesterday_start - tz_delta
        until = local_yesterday_start + timedelta(days=1, microseconds=-1) - tz_delta
    elif timeframe == "7d":
        since = now_utc - timedelta(days=7)
        until = now_utc
    elif timeframe == "30d":
        since = now_utc - timedelta(days=30)
        until = now_utc
    else:  # "today"
        local_today_start = now_local.replace(hour=0, minute=0, second=0, microsecond=0)
        since = local_today_start - tz_delta
        until = now_utc

    org_id = current_user.organization_id

    # 1. Fetch filtered devices
    dev_query = select(Device).options(
        selectinload(Device.policy),
        selectinload(Device.team),
        selectinload(Device.status_state)
    ).where(
        Device.organization_id == org_id,
        Device.status == "Approved"
    )

    if team_id and team_id != "all":
        if team_id == "unassigned":
            dev_query = dev_query.where(Device.team_id == None)
        else:
            try:
                dev_query = dev_query.where(Device.team_id == UUID(team_id))
            except Exception:
                pass

    if device_id and device_id != "all":
        try:
            dev_query = dev_query.where(Device.id == UUID(device_id))
        except Exception:
            pass

    devices_res = await db.execute(dev_query)
    devices = list(devices_res.scalars().all())
    device_ids = [d.id for d in devices]

    if not device_ids:
        return {
            "summary": {
                "total_time_seconds": 0,
                "active_time_seconds": 0,
                "productive_seconds": 0,
                "neutral_seconds": 0,
                "unproductive_seconds": 0,
                "uncategorized_seconds": 0,
                "idle_seconds": 0,
                "productivity_score": 0.0,
                "idle_ratio": 0.0,
                "devices_count": 0,
                "active_users_count": 0
            },
            "hourly_timeline": [],
            "categories": [],
            "top_apps": [],
            "top_sites": [],
            "device_productivity": [],
            "team_productivity": [],
            "device_power_sessions": [],
            "recent_apps": [],
            "input_activity": {
                "summary": {
                    "total_keystrokes": 0,
                    "active_typing_seconds": 0,
                    "total_mouse_distance_px": 0,
                    "mouse_active_seconds": 0,
                    "total_mouse_clicks": 0,
                    "jiggler_events": 0,
                },
                "by_app": [],
                "recent": [],
            },
        }

    # 2. Fetch Application Logs
    app_conds = [
        ApplicationLog.device_id.in_(device_ids),
        ApplicationLog.start_time >= since,
        ApplicationLog.start_time <= until,
    ]

    app_logs_res = await db.execute(
        select(
            ApplicationLog.id,
            ApplicationLog.device_id,
            ApplicationLog.app_name,
            ApplicationLog.window_title,
            ApplicationLog.category,
            ApplicationLog.productivity_status,
            ApplicationLog.start_time,
            ApplicationLog.end_time,
            ApplicationLog.duration_seconds,
            ApplicationLog.user_identity
        )
        .where(and_(*app_conds))
        .order_by(desc(ApplicationLog.start_time))
    )
    app_logs = app_logs_res.all()

    # 3. Fetch Browser Logs
    browser_conds = [
        BrowserLog.device_id.in_(device_ids),
        BrowserLog.start_time >= since,
        BrowserLog.start_time <= until,
    ]

    browser_logs_res = await db.execute(
        select(
            BrowserLog.device_id,
            BrowserLog.domain,
            BrowserLog.category,
            BrowserLog.productivity_status,
            BrowserLog.start_time,
            BrowserLog.duration_seconds,
            BrowserLog.user_identity
        ).where(and_(*browser_conds))
    )
    browser_logs = browser_logs_res.all()

    # 4. Fetch Idle Logs
    idle_logs_res = await db.execute(
        select(
            IdleLog.device_id,
            IdleLog.start_time,
            IdleLog.duration_seconds,
            IdleLog.user_identity
        ).where(
            IdleLog.device_id.in_(device_ids),
            IdleLog.start_time >= since,
            IdleLog.start_time <= until,
        )
    )
    idle_logs = idle_logs_res.all()

    # 4b. Fetch Input Activity Logs (keyboard counts, mouse distance, clicks, jiggler)
    input_logs_res = await db.execute(
        select(InputActivityLog)
        .where(
            InputActivityLog.device_id.in_(device_ids),
            InputActivityLog.start_time >= since,
            InputActivityLog.start_time <= until,
        )
        .order_by(desc(InputActivityLog.start_time))
    )
    input_logs = list(input_logs_res.scalars().all())

    # 5. Summarize metrics
    prod_sec = 0
    neut_sec = 0
    unprod_sec = 0
    uncat_sec = 0
    unique_users = set()

    # Device & Team buckets
    dev_metrics = {
        d.id: {
            "device_id": str(d.id),
            "hostname": d.hostname,
            "user_name": d.custom_user_name or (d.status_state.current_user if d.status_state else None) or "Unknown",
            "team_id": str(d.team_id) if d.team_id else None,
            "team_name": d.team_name or "Unassigned",
            "productive_seconds": 0,
            "neutral_seconds": 0,
            "unproductive_seconds": 0,
            "uncategorized_seconds": 0,
            "idle_seconds": 0,
            "is_online": (d.status_state.is_online if d.status_state else False),
        }
        for d in devices
    }

    # Hourly buckets: 00 to 23
    hourly_buckets = {
        h: {"productive_sec": 0, "neutral_sec": 0, "unproductive_sec": 0, "uncategorized_sec": 0, "idle_sec": 0}
        for h in range(24)
    }

    # Query default policy as fallback for unassigned devices
    org_policies_res = await db.execute(select(Policy).where(Policy.organization_id == org_id))
    org_policies = list(org_policies_res.scalars().all())
    default_policy = org_policies[0] if org_policies else None

    # Map device_id to its policy
    device_policy_map = {d.id: (d.policy or default_policy) for d in devices}
    target_filter = productivity_filter.capitalize() if (productivity_filter and productivity_filter.lower() != "all") else None

    # Category buckets
    category_buckets = {}

    # App buckets
    app_buckets = {}

    # Domain buckets
    site_buckets = {}

    device_lookup = {d.id: d for d in devices}

    def _resolve_device_user(dev_obj: Optional[Device], fallback_user: Optional[str]) -> str:
        return (
            (dev_obj.custom_user_name if dev_obj and dev_obj.custom_user_name else None)
            or (dev_obj.status_state.current_user if dev_obj and dev_obj.status_state else None)
            or fallback_user
            or "Unknown"
        )

    recent_apps = []

    # Per-(device_id, hour) interval collector to prevent double-counting overlapping logs on the same device
    BUCKET_PRIORITY = {
        "idle_sec": 0,
        "uncategorized_sec": 1,
        "neutral_sec": 2,
        "productive_sec": 3,
        "unproductive_sec": 4,
    }
    device_hour_intervals: dict = {}  # (device_id, hour) -> list[(start_sec, end_sec, priority, bucket_key)]

    def _add_to_hourly_buckets(device_id: UUID, start_time: Optional[datetime], duration_seconds: int, bucket_key: str) -> None:
        if not start_time or duration_seconds <= 0:
            return
        cur = start_time + tz_delta
        remaining = duration_seconds
        prio = BUCKET_PRIORITY.get(bucket_key, 1)
        while remaining > 0:
            next_hour = (cur + timedelta(hours=1)).replace(minute=0, second=0, microsecond=0)
            secs_in_hour = min(remaining, max(1, int((next_hour - cur).total_seconds())))
            s_sec = cur.minute * 60 + cur.second
            e_sec = min(3600, s_sec + secs_in_hour)
            if e_sec > s_sec:
                key = (device_id, cur.hour)
                if key not in device_hour_intervals:
                    device_hour_intervals[key] = []
                device_hour_intervals[key].append((s_sec, e_sec, prio, bucket_key))
            remaining -= secs_in_hour
            cur = next_hour

    for log in app_logs:
        dur = int(log.duration_seconds or 0)
        app_name = log.app_name or "Unknown Application"
        status_val = evaluate_app_status(device_policy_map.get(log.device_id), app_name)
        if target_filter and status_val != target_filter:
            continue
        cat = log.category or "General"
        user_id = log.user_identity or "User"
        unique_users.add(user_id)

        if status_val == "Productive":
            prod_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "productive_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["productive_seconds"] += dur
        elif status_val == "Unproductive":
            unprod_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "unproductive_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["unproductive_seconds"] += dur
        elif status_val == "Neutral":
            neut_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "neutral_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["neutral_seconds"] += dur
        else:
            uncat_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "uncategorized_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["uncategorized_seconds"] += dur

        # Category
        if cat not in category_buckets:
            category_buckets[cat] = {"name": cat, "productivity": status_val, "total_seconds": 0}
        category_buckets[cat]["total_seconds"] += dur

        # App
        if app_name not in app_buckets:
            app_buckets[app_name] = {
                "app_name": app_name,
                "category": cat,
                "productivity": status_val,
                "total_seconds": 0,
                "users": set()
            }
        app_buckets[app_name]["total_seconds"] += dur
        app_buckets[app_name]["users"].add(user_id)

        if len(recent_apps) < 100:
            dev_obj = device_lookup.get(log.device_id)
            recent_apps.append({
                "id": log.id,
                "device_id": str(log.device_id),
                "hostname": dev_obj.hostname if dev_obj else "Unknown",
                "user_identity": _resolve_device_user(dev_obj, log.user_identity),
                "app_name": app_name,
                "window_title": log.window_title,
                "category": cat,
                "productivity_status": status_val,
                "start_time": log.start_time.isoformat() if log.start_time else None,
                "end_time": log.end_time.isoformat() if log.end_time else None,
                "duration_seconds": dur,
            })

    for log in browser_logs:
        dur = int(log.duration_seconds or 0)
        domain = log.domain or "Web Browsing"
        status_val = evaluate_site_status(device_policy_map.get(log.device_id), domain)
        if target_filter and status_val != target_filter:
            continue
        cat = log.category or "Browsing"
        user_id = log.user_identity or "User"
        unique_users.add(user_id)

        if status_val == "Productive":
            prod_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "productive_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["productive_seconds"] += dur
        elif status_val == "Unproductive":
            unprod_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "unproductive_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["unproductive_seconds"] += dur
        elif status_val == "Neutral":
            neut_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "neutral_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["neutral_seconds"] += dur
        else:
            uncat_sec += dur
            _add_to_hourly_buckets(log.device_id, log.start_time, dur, "uncategorized_sec")
            if log.device_id in dev_metrics:
                dev_metrics[log.device_id]["uncategorized_seconds"] += dur

        # Category
        if cat not in category_buckets:
            category_buckets[cat] = {"name": cat, "productivity": status_val, "total_seconds": 0}
        category_buckets[cat]["total_seconds"] += dur

        # Site
        if domain not in site_buckets:
            site_buckets[domain] = {
                "domain": domain,
                "category": cat,
                "productivity": status_val,
                "total_seconds": 0,
                "users": set()
            }
        site_buckets[domain]["total_seconds"] += dur
        site_buckets[domain]["users"].add(user_id)

    # Process idle logs
    idle_sec = 0
    for log in idle_logs:
        dur = int(log.duration_seconds or 0)
        idle_sec += dur
        _add_to_hourly_buckets(log.device_id, log.start_time, dur, "idle_sec")
        if log.device_id in dev_metrics:
            dev_metrics[log.device_id]["idle_seconds"] += dur
        if log.user_identity:
            unique_users.add(log.user_identity)

    classified_sec = prod_sec + neut_sec + unprod_sec
    active_sec = classified_sec + uncat_sec
    total_sec = active_sec + idle_sec
    score = round((prod_sec / classified_sec) * 100, 1) if classified_sec > 0 else 0.0
    idle_ratio = round((idle_sec / total_sec) * 100, 1) if total_sec > 0 else 0.0

    # Flatten overlapping intervals per (device_id, hour) and aggregate across selected devices
    hourly_devices: dict = {h: set() for h in range(24)}
    for (d_id, h), intervals in device_hour_intervals.items():
        pts = sorted({p for s, e, _, _ in intervals for p in (s, e)})
        dev_added = False
        for i in range(len(pts) - 1):
            seg_s, seg_e = pts[i], pts[i + 1]
            width = seg_e - seg_s
            if width <= 0:
                continue
            best_prio = -1
            best_key = None
            for s, e, prio, b_key in intervals:
                if s <= seg_s and seg_e <= e and prio > best_prio:
                    best_prio = prio
                    best_key = b_key
            if best_key is not None:
                hourly_buckets[h][best_key] += width
                dev_added = True
        if dev_added:
            hourly_devices[h].add(d_id)

    # Format hourly timeline (average per employee in the selected filter; single employee divides by 1)
    filter_employee_count = max(1, len(devices))
    timeline = []
    for h in range(24):
        b = hourly_buckets[h]
        timeline.append({
            "hour": f"{h:02d}:00",
            "productive_minutes": round((b["productive_sec"] / filter_employee_count) / 60, 1),
            "neutral_minutes": round((b["neutral_sec"] / filter_employee_count) / 60, 1),
            "unproductive_minutes": round((b["unproductive_sec"] / filter_employee_count) / 60, 1),
            "uncategorized_minutes": round((b["uncategorized_sec"] / filter_employee_count) / 60, 1),
            "idle_minutes": round((b["idle_sec"] / filter_employee_count) / 60, 1),
            "employees_count": len(devices) if len(devices) > 0 else 0,
            "active_employees_count": len(hourly_devices[h]),
        })

    # Format categories
    cat_list = list(category_buckets.values())
    cat_total = sum(c["total_seconds"] for c in cat_list)
    for c in cat_list:
        c["percentage"] = round((c["total_seconds"] / cat_total) * 100, 1) if cat_total > 0 else 0.0
    cat_list.sort(key=lambda c: c["total_seconds"], reverse=True)

    # Format top apps
    apps_list = []
    for a in app_buckets.values():
        apps_list.append({
            "app_name": a["app_name"],
            "category": a["category"],
            "productivity": a["productivity"],
            "total_seconds": a["total_seconds"],
            "users_count": len(a["users"]),
        })
    apps_list.sort(key=lambda a: a["total_seconds"], reverse=True)

    # Format top sites
    sites_list = []
    for s in site_buckets.values():
        sites_list.append({
            "domain": s["domain"],
            "category": s["category"],
            "productivity": s["productivity"],
            "total_seconds": s["total_seconds"],
            "users_count": len(s["users"]),
        })
    sites_list.sort(key=lambda s: s["total_seconds"], reverse=True)

    # Format device rankings
    dev_list = []
    for d in dev_metrics.values():
        d_classified = d["productive_seconds"] + d["neutral_seconds"] + d["unproductive_seconds"]
        d_active = d_classified + d["uncategorized_seconds"]
        d["active_seconds"] = d_active
        d["productivity_score"] = round((d["productive_seconds"] / d_classified) * 100, 1) if d_classified > 0 else 0.0
        dev_list.append(d)
    dev_list.sort(key=lambda d: d["productive_seconds"], reverse=True)

    # Format team productivity
    team_map = {}
    for d in dev_list:
        tname = d["team_name"]
        if tname not in team_map:
            team_map[tname] = {
                "team_id": d["team_id"],
                "team_name": tname,
                "devices_count": 0,
                "active_seconds": 0,
                "productive_seconds": 0,
                "neutral_seconds": 0,
                "unproductive_seconds": 0,
                "uncategorized_seconds": 0,
                "idle_seconds": 0,
            }
        team_map[tname]["devices_count"] += 1
        team_map[tname]["active_seconds"] += d["active_seconds"]
        team_map[tname]["productive_seconds"] += d["productive_seconds"]
        team_map[tname]["neutral_seconds"] += d["neutral_seconds"]
        team_map[tname]["unproductive_seconds"] += d["unproductive_seconds"]
        team_map[tname]["uncategorized_seconds"] += d["uncategorized_seconds"]
        team_map[tname]["idle_seconds"] += d["idle_seconds"]

    team_list = []
    for t in team_map.values():
        t_classified = t["productive_seconds"] + t["neutral_seconds"] + t["unproductive_seconds"]
        t["productivity_score"] = round((t["productive_seconds"] / t_classified) * 100, 1) if t_classified > 0 else 0.0
        team_list.append(t)
    team_list.sort(key=lambda t: t["productive_seconds"], reverse=True)

    # 6. Fetch Heartbeats to calculate machine ON / OFF sessions
    hb_res = await db.execute(
        select(Heartbeat.device_id, Heartbeat.timestamp)
        .where(
            Heartbeat.device_id.in_(device_ids),
            Heartbeat.timestamp >= since,
            Heartbeat.timestamp <= until
        ).order_by(Heartbeat.timestamp.asc())
    )
    hb_rows = hb_res.all()
    device_hb_map = {}
    for r in hb_rows:
        d_id = r[0]
        if d_id not in device_hb_map:
            device_hb_map[d_id] = []
        device_hb_map[d_id].append(r[1])

    power_timelines = []
    from app.services.tracking_service import build_power_sessions
    for d in devices:
        hbs = device_hb_map.get(d.id, [])
        power_data = build_power_sessions(hbs, tz_delta)
        is_online = bool(d.status_state and d.status_state.is_online)

        power_timelines.append({
            "device_id": str(d.id),
            "hostname": d.hostname,
            "user_name": d.custom_user_name or (d.status_state.current_user if d.status_state else "Unknown") or "Unknown",
            "current_status": "Online" if is_online else "Offline",
            "is_currently_online": is_online,
            **power_data,
        })

    # 8. Aggregate Input Activity respecting team/device/date/category filters
    input_summary = {
        "total_keystrokes": 0,
        "active_typing_seconds": 0,
        "total_mouse_distance_px": 0,
        "mouse_active_seconds": 0,
        "total_mouse_clicks": 0,
        "jiggler_events": 0,
    }
    input_app_buckets = {}
    input_recent = []

    for r in input_logs:
        app_name = r.app_name or "Unknown Application"
        if target_filter:
            status_val = evaluate_app_status(device_policy_map.get(r.device_id), app_name)
            if status_val != target_filter:
                continue

        dur = int(r.duration_seconds or 0)
        keys = int(r.keystroke_count or 0)
        type_sec = int(r.active_typing_seconds or 0)
        m_dist = int(r.mouse_distance_px or 0)
        m_sec = int(r.mouse_active_seconds or 0)
        m_clicks = int(r.mouse_clicks or 0)
        jiggler = 1 if r.jiggler_suspected else 0

        input_summary["total_keystrokes"] += keys
        input_summary["active_typing_seconds"] += type_sec
        input_summary["total_mouse_distance_px"] += m_dist
        input_summary["mouse_active_seconds"] += m_sec
        input_summary["total_mouse_clicks"] += m_clicks
        input_summary["jiggler_events"] += jiggler

        bucket = input_app_buckets.get(app_name)
        if bucket is None:
            bucket = {
                "app_name": app_name,
                "duration_seconds": 0,
                "keystroke_count": 0,
                "active_typing_seconds": 0,
                "mouse_distance_px": 0,
                "mouse_active_seconds": 0,
                "mouse_clicks": 0,
                "jiggler_events": 0,
            }
            input_app_buckets[app_name] = bucket
        bucket["duration_seconds"] += dur
        bucket["keystroke_count"] += keys
        bucket["active_typing_seconds"] += type_sec
        bucket["mouse_distance_px"] += m_dist
        bucket["mouse_active_seconds"] += m_sec
        bucket["mouse_clicks"] += m_clicks
        bucket["jiggler_events"] += jiggler

        if len(input_recent) < 50:
            dev_obj = device_lookup.get(r.device_id)
            input_recent.append({
                "id": r.id,
                "device_id": str(r.device_id),
                "hostname": dev_obj.hostname if dev_obj else "Unknown",
                "user_identity": _resolve_device_user(dev_obj, r.user_identity),
                "app_name": app_name,
                "window_title": r.window_title,
                "start_time": r.start_time.isoformat(),
                "end_time": r.end_time.isoformat(),
                "duration_seconds": dur,
                "keystroke_count": keys,
                "active_typing_seconds": type_sec,
                "mouse_distance_px": m_dist,
                "mouse_active_seconds": m_sec,
                "mouse_clicks": m_clicks,
                "jiggler_suspected": bool(r.jiggler_suspected),
            })

    input_by_app = sorted(
        input_app_buckets.values(),
        key=lambda x: (x["keystroke_count"], x["mouse_distance_px"]),
        reverse=True,
    )[:30]

    return {
        "summary": {
            "total_time_seconds": total_sec,
            "active_time_seconds": active_sec,
            "productive_seconds": prod_sec,
            "neutral_seconds": neut_sec,
            "unproductive_seconds": unprod_sec,
            "uncategorized_seconds": uncat_sec,
            "idle_seconds": idle_sec,
            "productivity_score": score,
            "idle_ratio": idle_ratio,
            "devices_count": len(devices),
            "active_users_count": len(unique_users),
        },
        "hourly_timeline": timeline,
        "categories": cat_list[:10],
        "top_apps": apps_list[:20],
        "top_sites": sites_list[:20],
        "device_productivity": dev_list,
        "team_productivity": team_list,
        "device_power_sessions": power_timelines,
        "recent_apps": recent_apps,
        "input_activity": {
            "summary": input_summary,
            "by_app": input_by_app,
            "recent": input_recent,
        },
    }


@router.get("/team-idle-summary")
async def get_dashboard_team_idle_summary(
    hours: int = 8,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    tz_offset_minutes: int = 0,
    current_user: User = Depends(RoleChecker(["Admin", "Manager", "Employee"])),
    db: AsyncSession = Depends(get_db),
):
    """Lightweight SQL-aggregated endpoint for Dashboard Team Productivity & Idle vs Active widgets."""
    tz_delta = timedelta(minutes=int(tz_offset_minutes or 0))
    now_utc = datetime.now(timezone.utc)
    if start_date:
        local_start = datetime.fromisoformat(start_date).replace(hour=0, minute=0, second=0, microsecond=0, tzinfo=timezone.utc)
        local_end = datetime.fromisoformat(end_date or start_date).replace(hour=23, minute=59, second=59, microsecond=999999, tzinfo=timezone.utc)
        since = local_start - tz_delta
        until = local_end - tz_delta
    else:
        since = now_utc - timedelta(hours=hours)
        until = now_utc

    org_id = current_user.organization_id
    devs_res = await db.execute(
        select(Device)
        .options(selectinload(Device.policy), selectinload(Device.team), selectinload(Device.status_state))
        .where(Device.organization_id == org_id, Device.status == "Approved")
    )
    devices = list(devs_res.scalars().all())
    if not devices:
        return {"team_productivity": [], "idle_active_breakdown": []}

    org_policies_res = await db.execute(select(Policy).where(Policy.organization_id == org_id))
    org_policies = list(org_policies_res.scalars().all())
    default_policy = org_policies[0] if org_policies else None
    device_policy_map = {d.id: (d.policy or default_policy) for d in devices}

    device_ids = [d.id for d in devices]
    dev_map = {
        d.id: {
            "device_id": str(d.id),
            "hostname": d.hostname,
            "display_name": d.custom_user_name or (d.status_state.current_user if d.status_state and d.status_state.current_user else None) or d.hostname,
            "team_id": str(d.team_id) if d.team_id else None,
            "team_name": d.team_name or "Unassigned",
            "productive_seconds": 0,
            "neutral_seconds": 0,
            "unproductive_seconds": 0,
            "uncategorized_seconds": 0,
            "idle_seconds": 0,
        }
        for d in devices
    }

    app_rows = (
        await db.execute(
            select(
                ApplicationLog.device_id,
                ApplicationLog.app_name,
                func.coalesce(func.sum(ApplicationLog.duration_seconds), 0).label("sec"),
            )
            .where(
                ApplicationLog.device_id.in_(device_ids),
                ApplicationLog.start_time >= since,
                ApplicationLog.start_time <= until,
            )
            .group_by(ApplicationLog.device_id, ApplicationLog.app_name)
        )
    ).all()
    for dev_id, app_name, sec in app_rows:
        bucket = dev_map.get(dev_id)
        if not bucket:
            continue
        status_val = evaluate_app_status(device_policy_map.get(dev_id), app_name or "Unknown Application")
        s = int(sec or 0)
        if status_val == "Productive":
            bucket["productive_seconds"] += s
        elif status_val == "Neutral":
            bucket["neutral_seconds"] += s
        elif status_val == "Unproductive":
            bucket["unproductive_seconds"] += s
        else:
            bucket["uncategorized_seconds"] += s

    site_rows = (
        await db.execute(
            select(
                BrowserLog.device_id,
                BrowserLog.domain,
                func.coalesce(func.sum(BrowserLog.duration_seconds), 0).label("sec"),
            )
            .where(
                BrowserLog.device_id.in_(device_ids),
                BrowserLog.start_time >= since,
                BrowserLog.start_time <= until,
            )
            .group_by(BrowserLog.device_id, BrowserLog.domain)
        )
    ).all()
    for dev_id, domain, sec in site_rows:
        bucket = dev_map.get(dev_id)
        if not bucket:
            continue
        status_val = evaluate_site_status(device_policy_map.get(dev_id), domain or "Web Browsing")
        s = int(sec or 0)
        if status_val == "Productive":
            bucket["productive_seconds"] += s
        elif status_val == "Neutral":
            bucket["neutral_seconds"] += s
        elif status_val == "Unproductive":
            bucket["unproductive_seconds"] += s
        else:
            bucket["uncategorized_seconds"] += s

    idle_rows = (
        await db.execute(
            select(
                IdleLog.device_id,
                func.coalesce(func.sum(IdleLog.duration_seconds), 0).label("sec"),
            )
            .where(
                IdleLog.device_id.in_(device_ids),
                IdleLog.start_time >= since,
                IdleLog.start_time <= until,
            )
            .group_by(IdleLog.device_id)
        )
    ).all()
    for dev_id, sec in idle_rows:
        bucket = dev_map.get(dev_id)
        if bucket:
            bucket["idle_seconds"] += int(sec or 0)

    team_map = {}
    idle_active_list = []
    for d in dev_map.values():
        active_sec = (
            d["productive_seconds"]
            + d["neutral_seconds"]
            + d["unproductive_seconds"]
            + d["uncategorized_seconds"]
        )
        total_sec = active_sec + d["idle_seconds"]
        idle_active_list.append({
            "device_id": d["device_id"],
            "hostname": d["hostname"],
            "display_name": d["display_name"],
            "active_seconds": active_sec,
            "idle_seconds": d["idle_seconds"],
            "total_seconds": total_sec,
        })

        tname = d["team_name"]
        if tname not in team_map:
            team_map[tname] = {
                "team_id": d["team_id"],
                "team_name": tname,
                "devices_count": 0,
                "active_seconds": 0,
                "productive_seconds": 0,
                "neutral_seconds": 0,
                "unproductive_seconds": 0,
                "uncategorized_seconds": 0,
                "idle_seconds": 0,
            }
        t = team_map[tname]
        t["devices_count"] += 1
        t["active_seconds"] += active_sec
        t["productive_seconds"] += d["productive_seconds"]
        t["neutral_seconds"] += d["neutral_seconds"]
        t["unproductive_seconds"] += d["unproductive_seconds"]
        t["uncategorized_seconds"] += d["uncategorized_seconds"]
        t["idle_seconds"] += d["idle_seconds"]

    team_list = []
    for t in team_map.values():
        classified = t["productive_seconds"] + t["neutral_seconds"] + t["unproductive_seconds"]
        t["productivity_score"] = round((t["productive_seconds"] / classified) * 100, 1) if classified > 0 else 0.0
        team_list.append(t)
    team_list.sort(key=lambda x: x["productive_seconds"], reverse=True)
    idle_active_list.sort(key=lambda x: x["total_seconds"], reverse=True)

    return {
        "team_productivity": team_list[:10],
        "idle_active_breakdown": idle_active_list[:10],
    }


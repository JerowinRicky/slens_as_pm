from datetime import datetime, timedelta, timezone
import os
from typing import List, Optional
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from fastapi import UploadFile

from app.repositories.log_repository import LogRepository
from app.repositories.device_repository import DeviceRepository
from app.models.log import Heartbeat, Screenshot, Alert
from app.core.config import settings

MAX_SEGMENT_DURATION_SECONDS = 43200  # 12 hours max for a single continuous activity segment
MAX_CLOCK_SKEW = timedelta(minutes=15)


def evaluate_app_status(pol, app_name: Optional[str]) -> str:
    """Classify an application name against a Policy's 3-tier lists, defaulting to Uncategorized."""
    if not pol:
        return "Uncategorized"
    a_low = (app_name or "").strip().lower()
    if not a_low:
        return "Uncategorized"
    prod = [p.strip().lower() for p in (pol.productive_applications or []) if p and p.strip()]
    unprod = [
        u.strip().lower()
        for u in (pol.unproductive_applications or pol.blacklisted_applications or [])
        if u and u.strip()
    ]
    neut = [n.strip().lower() for n in (pol.neutral_applications or []) if n and n.strip()]
    if any(p in a_low or a_low in p for p in prod):
        return "Productive"
    if any(u in a_low or a_low in u for u in unprod):
        return "Unproductive"
    if any(n in a_low or a_low in n for n in neut):
        return "Neutral"
    return "Uncategorized"


def evaluate_site_status(pol, domain: Optional[str], url: Optional[str] = None) -> str:
    """Classify a domain/URL against a Policy's 3-tier lists, defaulting to Uncategorized."""
    if not pol:
        return "Uncategorized"
    d_low = (domain or "").strip().lower()
    u_low = (url or "").strip().lower()
    if not d_low and not u_low:
        return "Uncategorized"
    prod = [p.strip().lower() for p in (pol.productive_websites or []) if p and p.strip()]
    unprod = [
        u.strip().lower()
        for u in (pol.unproductive_websites or pol.blacklisted_websites or [])
        if u and u.strip()
    ]
    neut = [n.strip().lower() for n in (pol.neutral_websites or []) if n and n.strip()]
    if any((d_low and (p in d_low or d_low in p)) or (u_low and p in u_low) for p in prod):
        return "Productive"
    if any((d_low and (u in d_low or d_low in u)) or (u_low and u in u_low) for u in unprod):
        return "Unproductive"
    if any((d_low and (n in d_low or d_low in n)) or (u_low and n in u_low) for n in neut):
        return "Neutral"
    return "Uncategorized"


def build_power_sessions(timestamps: List[datetime], tz_delta: timedelta) -> dict:
    """Compute machine ON/OFF sessions and first/last heartbeat metadata from ordered timestamps."""
    sessions = []
    total_on_sec = 0
    total_off_sec = 0
    first_on_str = None
    last_seen_str = None
    first_on_iso = None
    last_seen_iso = None

    if timestamps:
        normalized = [
            t if t.tzinfo is not None else t.replace(tzinfo=timezone.utc)
            for t in timestamps
        ]
        first_on_str = (normalized[0] + tz_delta).strftime("%I:%M %p")
        last_seen_str = (normalized[-1] + tz_delta).strftime("%I:%M %p")
        first_on_iso = normalized[0].isoformat()
        last_seen_iso = normalized[-1].isoformat()

        cur_start = normalized[0]
        cur_end = normalized[0]

        for t in normalized[1:]:
            diff = (t - cur_end).total_seconds()
            if diff > 180:  # gap > 3 minutes => machine was OFF
                on_dur = int((cur_end - cur_start).total_seconds()) + 60
                off_dur = int(diff)
                total_on_sec += on_dur
                total_off_sec += off_dur

                sessions.append({
                    "status": "ON",
                    "start": (cur_start + tz_delta).strftime("%I:%M %p"),
                    "end": (cur_end + tz_delta).strftime("%I:%M %p"),
                    "start_time": cur_start.isoformat(),
                    "end_time": cur_end.isoformat(),
                    "duration_seconds": on_dur,
                })
                sessions.append({
                    "status": "OFF",
                    "start": (cur_end + tz_delta).strftime("%I:%M %p"),
                    "end": (t + tz_delta).strftime("%I:%M %p"),
                    "start_time": cur_end.isoformat(),
                    "end_time": t.isoformat(),
                    "duration_seconds": off_dur,
                })
                cur_start = t
            cur_end = t

        final_on_dur = int((cur_end - cur_start).total_seconds()) + 60
        total_on_sec += final_on_dur
        sessions.append({
            "status": "ON",
            "start": (cur_start + tz_delta).strftime("%I:%M %p"),
            "end": (cur_end + tz_delta).strftime("%I:%M %p"),
            "start_time": cur_start.isoformat(),
            "end_time": cur_end.isoformat(),
            "duration_seconds": final_on_dur,
        })

    return {
        "total_heartbeats": len(timestamps),
        "first_on": first_on_str,
        "last_seen": last_seen_str,
        "first_on_time": first_on_iso,
        "last_seen_time": last_seen_iso,
        "total_on_seconds": total_on_sec,
        "total_off_seconds": total_off_sec,
        "sessions": sessions,
    }


class TrackingService:
    def __init__(self, db: AsyncSession):
        self.log_repo = LogRepository(db)
        self.device_repo = DeviceRepository(db)

    def _sanitize_activity_segments(self, logs: List[dict]) -> List[dict]:
        """Re-anchor skewed client clock entries to server UTC time and cap impossible segment durations."""
        now_utc = datetime.now(timezone.utc)
        max_allowed_time = now_utc + MAX_CLOCK_SKEW
        min_allowed_time = now_utc - timedelta(days=1)
        sanitized: List[dict] = []
        for log in logs:
            dur = int(log.get("duration_seconds") or 0)
            if dur <= 0:
                continue
            if dur > MAX_SEGMENT_DURATION_SECONDS:
                dur = MAX_SEGMENT_DURATION_SECONDS
                log["duration_seconds"] = dur

            start_t = log.get("start_time")
            end_t = log.get("end_time")
            st_utc = (
                (start_t if start_t.tzinfo else start_t.replace(tzinfo=timezone.utc))
                if isinstance(start_t, datetime)
                else None
            )
            et_utc = (
                (end_t if end_t.tzinfo else end_t.replace(tzinfo=timezone.utc))
                if isinstance(end_t, datetime)
                else None
            )

            if (
                (st_utc is not None and (st_utc > max_allowed_time or st_utc < min_allowed_time))
                or (et_utc is not None and (et_utc > max_allowed_time or et_utc < min_allowed_time))
            ):
                log["end_time"] = now_utc
                log["start_time"] = now_utc - timedelta(seconds=dur)
            elif isinstance(start_t, datetime) and dur == MAX_SEGMENT_DURATION_SECONDS:
                log["end_time"] = start_t + timedelta(seconds=dur)

            # Truncate string fields to database column limits to avoid StringDataRightTruncationError
            str_limits = {
                "user_identity": 255,
                "app_name": 255,
                "window_title": 500,
                "executable_path": 1000,
                "page_title": 500,
                "domain": 255,
                "url": 2048,
                "browser_name": 50,
            }
            for field, max_len in str_limits.items():
                val = log.get(field)
                if isinstance(val, str) and len(val) > max_len:
                    log[field] = val[:max_len]

            sanitized.append(log)
        return sanitized

    async def register_heartbeat(self, device_id: UUID, payload: dict) -> Heartbeat:
        stop_reason_raw = (payload.get("stop_reason") or "").strip()
        is_stopping = bool(stop_reason_raw)
        stop_reason_label = (
            "Disk Full (Insufficient Storage)"
            if stop_reason_raw.upper() == "DISK_FULL"
            else (stop_reason_raw or None)
        )

        await self.device_repo.update_device_status(
            device_id=device_id,
            is_online=not is_stopping,
            current_user=payload.get("active_user"),
            cpu_usage=payload.get("cpu_usage"),
            ram_usage=payload.get("ram_usage"),
            disk_usage=payload.get("disk_usage"),
            public_ip=payload.get("network_ip"),
            stop_reason=stop_reason_label,
        )

        if is_stopping:
            from sqlalchemy import select
            alert_type = (
                "Agent Stopped - Disk Full"
                if stop_reason_raw.upper() == "DISK_FULL"
                else f"Agent Stopped - {stop_reason_raw}"
            )
            existing = await self.device_repo.db.execute(
                select(Alert.id).where(
                    Alert.device_id == device_id,
                    Alert.alert_type == alert_type,
                    Alert.is_resolved == False,
                ).limit(1)
            )
            if not existing.scalar_one_or_none():
                await self.log_repo.create_alert(device_id, {
                    "alert_type": alert_type,
                    "severity": "Critical",
                    "title": f"Agent Service Stopped: {stop_reason_label}",
                    "description": payload.get("stop_details") or "Agent stopped automatically because local storage is full.",
                })

        # Save historical heartbeat entry (exclude non-Heartbeat-column fields)
        hb_data = {k: v for k, v in payload.items() if k not in ("stop_reason", "stop_details")}
        return await self.log_repo.create_heartbeat(device_id, hb_data)

    async def log_applications(self, device_id: UUID, logs: List[dict]) -> None:
        logs = self._sanitize_activity_segments(logs)
        if not logs:
            return
        # Check policy for productivity classification and alert triggers
        from app.services.device_service import DeviceService
        device_service = DeviceService(self.device_repo.db)
        try:
            policy = await device_service.get_device_policy(device_id)
        except Exception:
            policy = None

        unprod_apps = [u.lower() for u in (policy.unproductive_applications or policy.blacklisted_applications or [])] if policy else []

        for log in logs:
            log["productivity_status"] = evaluate_app_status(policy, log.get("app_name"))

        # Save application logs
        await self.log_repo.create_application_logs(device_id, logs)
        
        # Check alerts for prohibited apps
        if policy and unprod_apps:
            for log in logs:
                app_name = log.get("app_name", "").lower()
                for blacklisted in unprod_apps:
                    if blacklisted in app_name:
                        # Trigger warning alert
                        await self.log_repo.create_alert(device_id, {
                            "alert_type": "Unauthorized Software",
                            "severity": "High",
                            "title": f"Unauthorized App Used: {log.get('app_name')}",
                            "description": f"User {log.get('user_identity')} ran unauthorized program: {log.get('executable_path')}"
                        })

    async def log_browsing(self, device_id: UUID, logs: List[dict]) -> None:
        logs = self._sanitize_activity_segments(logs)
        if not logs:
            return
        # Check policy for productivity classification and alert triggers
        from app.services.device_service import DeviceService
        device_service = DeviceService(self.device_repo.db)
        try:
            policy = await device_service.get_device_policy(device_id)
        except Exception:
            policy = None

        unprod_sites = [u.lower() for u in (policy.unproductive_websites or policy.blacklisted_websites or [])] if policy else []

        for log in logs:
            log["productivity_status"] = evaluate_site_status(policy, log.get("domain"), log.get("url"))

        # Save browser logs
        await self.log_repo.create_browser_logs(device_id, logs)
        
        # Check alerts for prohibited sites
        if policy and unprod_sites:
            for log in logs:
                domain = log.get("domain", "").lower()
                url = log.get("url", "").lower()
                for blacklisted in unprod_sites:
                    if blacklisted in domain or blacklisted in url:
                        # Trigger alert
                        await self.log_repo.create_alert(device_id, {
                            "alert_type": "Blacklisted Website",
                            "severity": "Medium",
                            "title": f"Blacklisted Domain Visited: {log.get('domain')}",
                            "description": f"User {log.get('user_identity')} visited unauthorized URL: {log.get('url')}"
                        })

    async def log_idleness(self, device_id: UUID, logs: List[dict]) -> None:
        logs = self._sanitize_activity_segments(logs)
        if not logs:
            return
        await self.log_repo.create_idle_logs(device_id, logs)
        
        # Raise alert if idle duration exceeds 30 minutes (1800s)
        for log in logs:
            if log.get("duration_seconds", 0) > 1800:
                await self.log_repo.create_alert(device_id, {
                    "alert_type": "Excessive Idle Time",
                    "severity": "Medium",
                    "title": f"Excessive Idle Detected",
                    "description": f"User {log.get('user_identity')} was idle for {log.get('duration_seconds') // 60} minutes."
                })

    async def log_input_activity(self, device_id: UUID, logs: List[dict]) -> None:
        logs = self._sanitize_activity_segments(logs)
        if not logs:
            return
        created = await self.log_repo.create_input_activity_logs(device_id, logs)
        for entry in created:
            if entry.jiggler_suspected:
                await self.log_repo.create_alert(device_id, {
                    "alert_type": "Mouse Jiggler Suspected",
                    "severity": "Medium",
                    "title": f"Synthetic Mouse Activity Detected: {entry.app_name}",
                    "description": (
                        f"User {entry.user_identity} triggered repetitive mouse movement "
                        f"({entry.mouse_distance_px}px) without keystrokes or clicks."
                    ),
                })

    async def log_file_activity(self, device_id: UUID, logs: List[dict]) -> None:
        if not logs:
            return
        now_utc = datetime.now(timezone.utc)
        max_allowed = now_utc + MAX_CLOCK_SKEW
        min_allowed = now_utc - timedelta(days=1)
        str_limits = {
            "user_identity": 255,
            "action": 20,
            "file_name": 500,
            "file_extension": 50,
            "source_path": 1000,
            "destination_path": 1000,
        }
        cleaned = []
        for log in logs:
            occ = log.get("occurred_at")
            if isinstance(occ, datetime):
                occ_utc = occ if occ.tzinfo else occ.replace(tzinfo=timezone.utc)
                if occ_utc > max_allowed or occ_utc < min_allowed:
                    log["occurred_at"] = now_utc
            else:
                log["occurred_at"] = now_utc
            log["action"] = str(log.get("action") or "CREATE").upper()[:20]
            for field, max_len in str_limits.items():
                val = log.get(field)
                if isinstance(val, str) and len(val) > max_len:
                    log[field] = val[:max_len]
            cleaned.append(log)
        await self.log_repo.create_file_activity_logs(device_id, cleaned)

    async def save_screenshot(
        self, 
        device_id: UUID, 
        user_identity: str, 
        trigger_type: str, 
        blur_level: int,
        captured_at: datetime,
        file: UploadFile
    ) -> Screenshot:
        now_utc = datetime.now(timezone.utc)
        cap_utc = captured_at if captured_at.tzinfo else captured_at.replace(tzinfo=timezone.utc)
        if abs((cap_utc - now_utc).total_seconds()) > MAX_CLOCK_SKEW.total_seconds():
            captured_at = now_utc

        # Determine path: storage/screenshots/{device_id}/{date}/
        date_str = captured_at.strftime("%Y-%m-%d")
        dir_path = os.path.join(settings.STORAGE_PATH, "screenshots", str(device_id), date_str)
        os.makedirs(dir_path, exist_ok=True)
        
        import uuid
        filename = f"{captured_at.strftime('%H-%M-%S')}_{uuid.uuid4().hex[:8]}.jpg"
        file_path = os.path.join(dir_path, filename)
        
        # Save screenshot file
        contents = await file.read()
        file_size = len(contents)
        with open(file_path, "wb") as f:
            f.write(contents)
            
        # Store relative file path in DB for abstraction
        relative_path = os.path.relpath(file_path, settings.STORAGE_PATH)
        
        # Save DB record
        return await self.log_repo.create_screenshot_record(device_id, {
            "user_identity": user_identity,
            "captured_at": captured_at,
            "storage_path": relative_path.replace("\\", "/"), # Normalize path separators
            "file_size_bytes": file_size,
            "trigger_type": trigger_type,
            "blur_level": blur_level
        })

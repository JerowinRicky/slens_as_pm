"""
Celery background tasks for:
  - Offline device alerting
  - Daily productivity rollup (classifying app/browser logs)
  - Report export (PDF, Excel, CSV)
  - Data retention cleanup
"""
from __future__ import annotations

import os
import uuid
from datetime import datetime, timedelta, timezone
from typing import Optional

from celery import shared_task
from sqlalchemy import select, update, func, and_, or_
from sqlalchemy.orm import Session

from app.workers.celery_app import celery_app
from app.db.session import SessionLocal
from app.models.device import Device, DeviceStatus, Policy
from app.models.log import ApplicationLog, BrowserLog, Alert, ReportExport, AuditLog
from app.core.config import settings

# ---------------------------------------------------------------------------
# Productivity classification rules (simple keyword/domain-based engine)
# In a future phase this can be swapped for an ML model.
# ---------------------------------------------------------------------------
PRODUCTIVE_DOMAINS = {
    "github.com", "gitlab.com", "bitbucket.org", "stackoverflow.com",
    "docs.google.com", "notion.so", "atlassian.net", "jira.com",
    "confluence.com", "figma.com", "aws.amazon.com", "azure.com",
}
UNPRODUCTIVE_DOMAINS = {
    "facebook.com", "instagram.com", "twitter.com", "x.com",
    "tiktok.com", "reddit.com", "9gag.com", "twitch.tv",
}
PRODUCTIVE_APPS = {
    "code.exe", "pycharm64.exe", "idea64.exe", "devenv.exe",
    "excel.exe", "word.exe", "powerpoint.exe", "outlook.exe",
    "teams.exe", "slack.exe", "zoom.exe",
}
UNPRODUCTIVE_APPS = {
    "steam.exe", "epicgameslauncher.exe", "discord.exe",
    "spotify.exe", "vlc.exe",
}

APP_CATEGORIES = {
    "code.exe": "Development", "pycharm64.exe": "Development",
    "idea64.exe": "Development", "devenv.exe": "Development",
    "excel.exe": "Office", "word.exe": "Office",
    "powerpoint.exe": "Office", "outlook.exe": "Email",
    "teams.exe": "Communication", "slack.exe": "Communication",
    "zoom.exe": "Communication", "chrome.exe": "Browser",
    "msedge.exe": "Browser", "firefox.exe": "Browser",
}


def classify_app(app_name: str) -> tuple[str, str]:
    """Returns (productivity_status, category)"""
    lower = app_name.lower().strip()
    category = APP_CATEGORIES.get(lower, "Uncategorized")
    if lower in PRODUCTIVE_APPS:
        return "Productive", category
    if lower in UNPRODUCTIVE_APPS:
        return "Unproductive", category
    return "Neutral", category


def classify_domain(domain: str) -> str:
    """Returns productivity_status for a URL domain"""
    lower = domain.lower().strip().lstrip("www.")
    if lower in PRODUCTIVE_DOMAINS:
        return "Productive"
    if lower in UNPRODUCTIVE_DOMAINS:
        return "Unproductive"
    return "Neutral"


# ---------------------------------------------------------------------------
# Task: Classify unscored application & browser logs
# ---------------------------------------------------------------------------
@celery_app.task(name="app.workers.tasks.daily_productivity_rollup", bind=True)
def daily_productivity_rollup(self):
    db: Session = SessionLocal()
    try:
        # Classify ApplicationLogs that are still 'Neutral' (unclassified)
        unclassified_apps = db.execute(
            select(ApplicationLog).where(ApplicationLog.productivity_status == "Neutral")
            .limit(5000)
        ).scalars().all()

        for log in unclassified_apps:
            status, category = classify_app(log.app_name)
            log.productivity_status = status
            log.category = category

        # Classify BrowserLogs
        unclassified_browser = db.execute(
            select(BrowserLog).where(BrowserLog.productivity_status == "Neutral")
            .limit(5000)
        ).scalars().all()

        for log in unclassified_browser:
            status = classify_domain(log.domain)
            log.productivity_status = status

        db.commit()
        return {
            "apps_classified": len(unclassified_apps),
            "browser_classified": len(unclassified_browser),
        }
    except Exception as exc:
        db.rollback()
        raise self.retry(exc=exc, countdown=60, max_retries=3)
    finally:
        db.close()


# ---------------------------------------------------------------------------
# Task: Alert on devices that haven't sent a heartbeat in > 5 minutes
# ---------------------------------------------------------------------------
@celery_app.task(name="app.workers.tasks.check_offline_devices", bind=True)
def check_offline_devices(self):
    db: Session = SessionLocal()
    try:
        cutoff = datetime.now(timezone.utc) - timedelta(minutes=5)
        stale_statuses = db.execute(
            select(DeviceStatus).where(
                and_(
                    DeviceStatus.is_online == True,
                    or_(
                        DeviceStatus.last_seen_at < cutoff,
                        DeviceStatus.last_seen_at.is_(None)
                    ),
                )
            )
        ).scalars().all()

        for status in stale_statuses:
            status.is_online = False
            # Create offline alert if one doesn't exist recently
            existing_alert = db.execute(
                select(Alert).where(
                    and_(
                        Alert.device_id == status.device_id,
                        Alert.alert_type == "Offline Device",
                        Alert.is_resolved == False,
                    )
                )
            ).scalar_one_or_none()

            if not existing_alert:
                alert = Alert(
                    device_id=status.device_id,
                    alert_type="Offline Device",
                    severity="High",
                    title="Device Went Offline",
                    description=f"No heartbeat received since {status.last_seen_at}.",
                )
                db.add(alert)

        db.commit()
        return {"devices_marked_offline": len(stale_statuses)}
    except Exception as exc:
        db.rollback()
        raise self.retry(exc=exc, countdown=30, max_retries=5)
    finally:
        db.close()


# ---------------------------------------------------------------------------
# Task: Generate Reports (PDF / Excel / CSV)
# ---------------------------------------------------------------------------
@celery_app.task(name="app.workers.tasks.generate_report", bind=True)
def generate_report(self, report_id: str, org_id: str, report_type: str, fmt: str,
                    start_date: str, end_date: str):
    import pandas as pd
    from io import BytesIO

    db: Session = SessionLocal()
    try:
        report = db.get(ReportExport, uuid.UUID(report_id))
        if not report:
            return {"error": "Report record not found"}

        report.status = "Processing"
        db.commit()

        org_uuid = uuid.UUID(org_id)
        start = datetime.fromisoformat(start_date)
        end = datetime.fromisoformat(end_date)

        # Build DataFrame based on report type
        if report_type == "ApplicationUsage":
            rows = db.execute(
                select(ApplicationLog)
                .join(Device, Device.id == ApplicationLog.device_id)
                .where(
                    Device.organization_id == org_uuid,
                    ApplicationLog.start_time >= start,
                    ApplicationLog.start_time <= end,
                )
            ).scalars().all()

            data = [{
                "Device": str(r.device_id),
                "User": r.user_identity,
                "Application": r.app_name,
                "Window Title": r.window_title or "",
                "Start Time": r.start_time.isoformat(),
                "End Time": r.end_time.isoformat(),
                "Duration (s)": r.duration_seconds,
                "Category": r.category,
                "Productivity": r.productivity_status,
            } for r in rows]

        elif report_type == "BrowserUsage":
            rows = db.execute(
                select(BrowserLog)
                .join(Device, Device.id == BrowserLog.device_id)
                .where(
                    Device.organization_id == org_uuid,
                    BrowserLog.start_time >= start,
                    BrowserLog.start_time <= end,
                )
            ).scalars().all()

            data = [{
                "Device": str(r.device_id),
                "User": r.user_identity,
                "Browser": r.browser_name,
                "Domain": r.domain,
                "URL": r.url,
                "Title": r.page_title or "",
                "Start Time": r.start_time.isoformat(),
                "Duration (s)": r.duration_seconds,
                "Productivity": r.productivity_status,
            } for r in rows]
        else:
            data = []

        df = pd.DataFrame(data)

        # Determine output file path
        export_dir = os.path.join(settings.STORAGE_PATH, "exports")
        os.makedirs(export_dir, exist_ok=True)
        filename_base = f"{report_type}_{report_id}"

        if fmt == "CSV":
            filepath = os.path.join(export_dir, f"{filename_base}.csv")
            df.to_csv(filepath, index=False)
        elif fmt == "Excel":
            filepath = os.path.join(export_dir, f"{filename_base}.xlsx")
            df.to_excel(filepath, index=False, engine="openpyxl")
        elif fmt == "PDF":
            filepath = os.path.join(export_dir, f"{filename_base}.pdf")
            _export_pdf(df, filepath, report_type)
        else:
            raise ValueError(f"Unsupported export format: {fmt}")

        # Update report record
        relative_path = os.path.relpath(filepath, settings.STORAGE_PATH).replace("\\", "/")
        report.storage_path = relative_path
        report.status = "Completed"
        report.completed_at = datetime.now(timezone.utc)
        db.commit()

        return {"status": "Completed", "path": relative_path}

    except Exception as exc:
        db.rollback()
        if report:
            report.status = "Failed"
            db.commit()
        raise self.retry(exc=exc, countdown=60, max_retries=2)
    finally:
        db.close()


def _export_pdf(df, filepath: str, title: str):
    from reportlab.lib.pagesizes import A4, landscape
    from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer
    from reportlab.lib.styles import getSampleStyleSheet
    from reportlab.lib import colors

    doc = SimpleDocTemplate(filepath, pagesize=landscape(A4))
    styles = getSampleStyleSheet()
    elements = []

    elements.append(Paragraph(f"EMP Report: {title}", styles["Title"]))
    elements.append(Spacer(1, 12))

    if df.empty:
        elements.append(Paragraph("No data found for the selected period.", styles["Normal"]))
    else:
        # Limit columns for PDF readability
        max_cols = 8
        pdf_df = df.iloc[:, :max_cols]
        table_data = [list(pdf_df.columns)] + pdf_df.astype(str).values.tolist()

        table = Table(table_data, repeatRows=1)
        table.setStyle(TableStyle([
            ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1565C0")),
            ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
            ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
            ("FONTSIZE", (0, 0), (-1, 0), 8),
            ("FONTSIZE", (0, 1), (-1, -1), 7),
            ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#EEF2FF")]),
            ("GRID", (0, 0), (-1, -1), 0.3, colors.grey),
            ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ]))
        elements.append(table)

    doc.build(elements)


# ---------------------------------------------------------------------------
# Task: Process Audit Log queue from Redis list to DB
# ---------------------------------------------------------------------------
@celery_app.task(name="app.workers.tasks.process_audit_stream", bind=True)
def process_audit_stream(self):
    import redis
    import json
    import uuid
    from datetime import datetime, timezone
    
    db: Session = SessionLocal()
    r = redis.from_url(settings.REDIS_URL, decode_responses=True)
    try:
        # Pop up to 100 entries from the list
        entries = []
        for _ in range(100):
            val = r.lpop("audit_log_list")
            if not val:
                break
            entries.append(val)
            
        if not entries:
            return {"processed": 0}
            
        processed_count = 0
        for entry_str in entries:
            try:
                fields = json.loads(entry_str)
            except Exception:
                continue
                
            user_id_str = fields.get("user_id")
            user_id = None
            if user_id_str and user_id_str != "None":
                try:
                    user_id = uuid.UUID(user_id_str)
                except ValueError:
                    pass
            
            action = fields.get("action", "")
            entity_affected = fields.get("entity_affected")
            ip_address = fields.get("ip_address")
            
            # Put remaining/extra info into details
            status_code = fields.get("status_code")
            details = {}
            if status_code is not None:
                try:
                    details["status_code"] = int(status_code)
                except ValueError:
                    details["status_code"] = status_code
                    
            ts_val = fields.get("timestamp")
            if ts_val:
                try:
                    dt = datetime.fromtimestamp(float(ts_val), tz=timezone.utc)
                except (ValueError, TypeError):
                    dt = datetime.now(timezone.utc)
            else:
                dt = datetime.now(timezone.utc)
                
            audit = AuditLog(
                user_id=user_id,
                action=action,
                entity_affected=entity_affected,
                ip_address=ip_address,
                details=details,
                timestamp=dt
            )
            db.add(audit)
            processed_count += 1
            
        db.commit()
        return {"processed": processed_count}
    except Exception as exc:
        db.rollback()
        raise self.retry(exc=exc, countdown=10, max_retries=3)
    finally:
        db.close()


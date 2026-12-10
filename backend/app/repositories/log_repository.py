from typing import List, Optional, Dict, Any
from sqlalchemy import select, func, desc
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID
from datetime import datetime

from app.models.log import (
    Heartbeat, ApplicationLog, BrowserLog, IdleLog, Screenshot,
    Alert, AuditLog, ReportExport, InputActivityLog, FileActivityLog
)

class LogRepository:
    def __init__(self, db: AsyncSession):
        self.db = db

    # Heartbeats
    async def create_heartbeat(self, device_id: UUID, data: dict) -> Heartbeat:
        heartbeat = Heartbeat(device_id=device_id, **data)
        self.db.add(heartbeat)
        await self.db.flush()
        return heartbeat

    # Application Logs
    async def create_application_logs(self, device_id: UUID, logs: List[dict]) -> List[ApplicationLog]:
        db_logs = []
        for log in logs:
            start_time = log.get("start_time")
            if start_time:
                query = select(ApplicationLog).where(
                    ApplicationLog.device_id == device_id,
                    ApplicationLog.start_time == start_time
                )
                existing = await self.db.execute(query)
                if existing.scalar_one_or_none():
                    continue
            db_log = ApplicationLog(device_id=device_id, **log)
            self.db.add(db_log)
            db_logs.append(db_log)
        await self.db.flush()
        return db_logs

    # Browser Logs
    async def create_browser_logs(self, device_id: UUID, logs: List[dict]) -> List[BrowserLog]:
        db_logs = []
        for log in logs:
            start_time = log.get("start_time")
            if start_time:
                query = select(BrowserLog).where(
                    BrowserLog.device_id == device_id,
                    BrowserLog.start_time == start_time
                )
                existing = await self.db.execute(query)
                if existing.scalar_one_or_none():
                    continue
            db_log = BrowserLog(device_id=device_id, **log)
            self.db.add(db_log)
            db_logs.append(db_log)
        await self.db.flush()
        return db_logs

    # Idle Logs
    async def create_idle_logs(self, device_id: UUID, logs: List[dict]) -> List[IdleLog]:
        db_logs = []
        for log in logs:
            start_time = log.get("start_time")
            if start_time:
                query = select(IdleLog).where(
                    IdleLog.device_id == device_id,
                    IdleLog.start_time == start_time
                )
                existing = await self.db.execute(query)
                if existing.scalar_one_or_none():
                    continue
            db_log = IdleLog(device_id=device_id, **log)
            self.db.add(db_log)
            db_logs.append(db_log)
        await self.db.flush()
        return db_logs

    # Input Activity Logs (keyboard counts & mouse movement/clicks — non-content)
    async def create_input_activity_logs(self, device_id: UUID, logs: List[dict]) -> List[InputActivityLog]:
        db_logs = []
        for log in logs:
            start_time = log.get("start_time")
            app_name = log.get("app_name")
            if start_time and app_name:
                query = select(InputActivityLog).where(
                    InputActivityLog.device_id == device_id,
                    InputActivityLog.start_time == start_time,
                    InputActivityLog.app_name == app_name,
                )
                existing = await self.db.execute(query)
                if existing.scalar_one_or_none():
                    continue
            db_log = InputActivityLog(device_id=device_id, **log)
            self.db.add(db_log)
            db_logs.append(db_log)
        await self.db.flush()
        return db_logs

    # File Activity Logs
    async def create_file_activity_logs(self, device_id: UUID, logs: List[dict]) -> List[FileActivityLog]:
        db_logs = []
        for log in logs:
            db_log = FileActivityLog(device_id=device_id, **log)
            self.db.add(db_log)
            db_logs.append(db_log)
        await self.db.flush()
        return db_logs

    # Screenshots
    async def create_screenshot_record(self, device_id: UUID, data: dict) -> Screenshot:
        screenshot = Screenshot(device_id=device_id, **data)
        self.db.add(screenshot)
        await self.db.flush()
        return screenshot

    async def get_screenshots_by_device(self, device_id: UUID, skip: int = 0, limit: int = 50) -> List[Screenshot]:
        query = select(Screenshot).where(Screenshot.device_id == device_id).order_by(Screenshot.captured_at.desc()).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def list_screenshots_by_org(
        self,
        org_id: UUID,
        device_id: Optional[UUID] = None,
        date_str: Optional[str] = None,
        skip: int = 0,
        limit: int = 48,
    ) -> List[Screenshot]:
        from app.models.device import Device as DeviceModel
        query = (
            select(Screenshot)
            .join(DeviceModel, Screenshot.device_id == DeviceModel.id)
            .where(DeviceModel.organization_id == org_id)
        )
        if device_id:
            query = query.where(Screenshot.device_id == device_id)
        if date_str:
            from sqlalchemy import func, cast
            import sqlalchemy as sa
            query = query.where(
                func.date(Screenshot.captured_at) == sa.literal(date_str)
            )
        query = query.order_by(Screenshot.captured_at.desc()).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def count_screenshots_by_org(
        self,
        org_id: UUID,
        device_id: Optional[UUID] = None,
        date_str: Optional[str] = None,
    ) -> int:
        from app.models.device import Device as DeviceModel
        from sqlalchemy import func
        import sqlalchemy as sa
        query = (
            select(func.count(Screenshot.id))
            .join(DeviceModel, Screenshot.device_id == DeviceModel.id)
            .where(DeviceModel.organization_id == org_id)
        )
        if device_id:
            query = query.where(Screenshot.device_id == device_id)
        if date_str:
            query = query.where(
                func.date(Screenshot.captured_at) == sa.literal(date_str)
            )
        result = await self.db.execute(query)
        return result.scalar() or 0

    async def get_screenshot_counts_by_device(self, org_id: UUID) -> List[dict]:
        from app.models.device import Device as DeviceModel, DeviceStatus
        from sqlalchemy import func
        query = (
            select(
                DeviceModel.id,
                DeviceModel.hostname,
                DeviceModel.custom_user_name,
                DeviceStatus.current_user,
                func.count(Screenshot.id).label("count"),
            )
            .join(Screenshot, Screenshot.device_id == DeviceModel.id)
            .outerjoin(DeviceStatus, DeviceStatus.device_id == DeviceModel.id)
            .where(DeviceModel.organization_id == org_id)
            .group_by(
                DeviceModel.id,
                DeviceModel.hostname,
                DeviceModel.custom_user_name,
                DeviceStatus.current_user,
            )
            .order_by(desc("count"))
        )
        rows = (await self.db.execute(query)).all()
        return [
            {
                "device_id": str(r.id),
                "device_hostname": r.hostname,
                "user_identity": r.custom_user_name or r.current_user or r.hostname,
                "count": int(r.count or 0),
            }
            for r in rows
        ]


    # Alerts
    async def create_alert(self, device_id: UUID, data: dict) -> Alert:
        alert = Alert(device_id=device_id, **data)
        self.db.add(alert)
        await self.db.flush()
        return alert

    async def get_active_alerts(self, skip: int = 0, limit: int = 100) -> List[Alert]:
        query = select(Alert).where(Alert.is_resolved == False).order_by(desc(Alert.created_at)).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    # Audit Logs
    async def create_audit_log(self, user_id: Optional[UUID], action: str, entity_affected: Optional[str], details: Optional[dict], ip_address: Optional[str]) -> AuditLog:
        audit = AuditLog(
            user_id=user_id,
            action=action,
            entity_affected=entity_affected,
            details=details,
            ip_address=ip_address
        )
        self.db.add(audit)
        await self.db.flush()
        return audit

    # Reports
    async def create_report_export(self, org_id: UUID, requested_by: UUID, report_type: str, format: str, storage_path: str) -> ReportExport:
        rep = ReportExport(
            organization_id=org_id,
            requested_by=requested_by,
            report_type=report_type,
            format=format,
            storage_path=storage_path,
            status="Pending"
        )
        self.db.add(rep)
        await self.db.flush()
        return rep

    async def update_report_status(self, report_id: UUID, status: str, completed_at: Optional[datetime] = None) -> Optional[ReportExport]:
        rep = await self.db.get(ReportExport, report_id)
        if rep:
            rep.status = status
            if completed_at:
                rep.completed_at = completed_at
            self.db.add(rep)
            await self.db.flush()
        return rep

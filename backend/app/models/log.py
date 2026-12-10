from typing import Optional
from sqlalchemy import ForeignKey, String, Float, DateTime, Integer, JSON, BigInteger, Boolean
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime
from uuid import UUID

from app.models.base import Base, uuid_pk, int_pk, created_at_dt

class Heartbeat(Base):
    __tablename__ = "heartbeats"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    timestamp: Mapped[created_at_dt]
    cpu_usage: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    ram_usage: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    disk_usage: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    active_user: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    network_ip: Mapped[Optional[str]] = mapped_column(String(45), nullable=True)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="heartbeats")


class ApplicationLog(Base):
    __tablename__ = "application_logs"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    app_name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    window_title: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    executable_path: Mapped[Optional[str]] = mapped_column(String(1000), nullable=True)
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    duration_seconds: Mapped[int] = mapped_column(Integer, nullable=False)
    productivity_status: Mapped[str] = mapped_column(String(50), default="Uncategorized", nullable=False) # 'Productive', 'Neutral', 'Unproductive', 'Uncategorized'
    category: Mapped[str] = mapped_column(String(100), default="Uncategorized", nullable=False)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="application_logs")


class BrowserLog(Base):
    __tablename__ = "browser_logs"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    browser_name: Mapped[str] = mapped_column(String(50), nullable=False) # 'Chrome', 'Edge', 'Firefox', etc.
    url: Mapped[str] = mapped_column(String(2048), nullable=False)
    domain: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    page_title: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    duration_seconds: Mapped[int] = mapped_column(Integer, nullable=False)
    productivity_status: Mapped[str] = mapped_column(String(50), default="Uncategorized", nullable=False) # 'Productive', 'Neutral', 'Unproductive', 'Uncategorized'
    category: Mapped[str] = mapped_column(String(100), default="Uncategorized", nullable=False)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="browser_logs")


class IdleLog(Base):
    __tablename__ = "idle_logs"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    duration_seconds: Mapped[int] = mapped_column(Integer, nullable=False)
    reason: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="idle_logs")


class InputActivityLog(Base):
    """Non-content keyboard count and mouse movement/click telemetry per active window segment."""
    __tablename__ = "input_activity_logs"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    app_name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    window_title: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    duration_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    keystroke_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    active_typing_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    mouse_distance_px: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    mouse_active_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    mouse_clicks: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    jiggler_suspected: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="input_activity_logs")


class Screenshot(Base):
    __tablename__ = "screenshots"

    id: Mapped[uuid_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    captured_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=None, nullable=False, index=True)
    storage_path: Mapped[str] = mapped_column(String(500), nullable=False)
    file_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    trigger_type: Mapped[str] = mapped_column(String(50), default="Interval", nullable=False) # 'Interval', 'AppSwitch', 'Alert', 'OnDemand'
    blur_level: Mapped[int] = mapped_column(default=0, nullable=False)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="screenshots")


class Alert(Base):
    __tablename__ = "alerts"

    id: Mapped[uuid_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    alert_type: Mapped[str] = mapped_column(String(100), nullable=False) # 'Offline', 'HighCPU', 'BlacklistedSite', 'USBInserted'
    severity: Mapped[str] = mapped_column(String(50), default="Medium", nullable=False) # 'Low', 'Medium', 'High', 'Critical'
    title: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(String(1000), nullable=True)
    is_resolved: Mapped[bool] = mapped_column(default=False, nullable=False)
    resolved_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[created_at_dt]

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="alerts")


class AuditLog(Base):
    __tablename__ = "audit_logs"

    id: Mapped[int_pk]
    user_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True)
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    entity_affected: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    details: Mapped[Optional[dict]] = mapped_column(JSON, nullable=True)
    ip_address: Mapped[Optional[str]] = mapped_column(String(45), nullable=True)
    timestamp: Mapped[created_at_dt]

    # Relationships
    user: Mapped[Optional["User"]] = relationship(back_populates="audit_logs")


class ReportExport(Base):
    __tablename__ = "report_exports"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False)
    requested_by: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    report_type: Mapped[str] = mapped_column(String(100), nullable=False)
    format: Mapped[str] = mapped_column(String(10), nullable=False)
    storage_path: Mapped[str] = mapped_column(String(500), nullable=False)
    status: Mapped[str] = mapped_column(String(50), default="Pending", nullable=False) # 'Pending', 'Processing', 'Completed', 'Failed'
    created_at: Mapped[created_at_dt]
    completed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)


class FileActivityLog(Base):
    __tablename__ = "file_activity_logs"

    id: Mapped[int_pk]
    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    user_identity: Mapped[str] = mapped_column(String(255), nullable=False)
    action: Mapped[str] = mapped_column(String(20), nullable=False, index=True) # 'COPY', 'CUT', 'CREATE', 'DELETE', 'RENAME'
    file_name: Mapped[str] = mapped_column(String(500), nullable=False, index=True)
    file_extension: Mapped[Optional[str]] = mapped_column(String(50), nullable=True)
    source_path: Mapped[str] = mapped_column(String(1000), nullable=False)
    destination_path: Mapped[Optional[str]] = mapped_column(String(1000), nullable=True)
    file_size_bytes: Mapped[Optional[int]] = mapped_column(BigInteger, nullable=True)
    is_directory: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)

    # Relationships
    device: Mapped["Device"] = relationship()

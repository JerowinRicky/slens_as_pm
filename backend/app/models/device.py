from typing import List, Optional
from sqlalchemy import ForeignKey, String, BigInteger, Boolean, ARRAY, Float, DateTime, Integer
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime
from uuid import UUID

from app.models.base import Base, uuid_pk, created_at_dt, updated_at_dt

class Policy(Base):
    __tablename__ = "policies"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    screenshot_interval_minutes: Mapped[int] = mapped_column(default=10, nullable=False)
    screenshot_quality: Mapped[int] = mapped_column(default=80, nullable=False)
    capture_screenshots: Mapped[bool] = mapped_column(default=True, nullable=False)
    idle_threshold_seconds: Mapped[int] = mapped_column(default=300, nullable=False)
    blacklisted_websites: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    blacklisted_applications: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    productive_applications: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    productive_websites: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    neutral_applications: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    neutral_websites: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    unproductive_applications: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    unproductive_websites: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    track_input_activity: Mapped[bool] = mapped_column(default=False, nullable=False)
    keyboard_tracked_apps: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    track_mouse_movement: Mapped[bool] = mapped_column(default=False, nullable=False)
    detect_mouse_jiggler: Mapped[bool] = mapped_column(default=False, nullable=False)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="policies")
    devices: Mapped[List["Device"]] = relationship(back_populates="policy")


class AgentConfig(Base):
    """Saved Agent Runtime Parameters per organization."""
    __tablename__ = "agent_configs"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(
        ForeignKey("organizations.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    backend_url: Mapped[str] = mapped_column(String(500), nullable=False)
    update_interval_seconds: Mapped[int] = mapped_column(default=60, nullable=False)
    idle_threshold_seconds: Mapped[int] = mapped_column(default=300, nullable=False)
    capture_screenshots: Mapped[bool] = mapped_column(default=True, nullable=False)
    screenshot_interval_seconds: Mapped[int] = mapped_column(default=300, nullable=False)
    ws_bridge_port: Mapped[int] = mapped_column(default=5005, nullable=False)
    track_input_activity: Mapped[bool] = mapped_column(default=False, nullable=False)
    keyboard_tracked_apps: Mapped[List[str]] = mapped_column(ARRAY(String), default=list, nullable=False)
    track_mouse_movement: Mapped[bool] = mapped_column(default=False, nullable=False)
    detect_mouse_jiggler: Mapped[bool] = mapped_column(default=False, nullable=False)
    max_devices: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="agent_config")


class AgentBuild(Base):
    """Tracks packaged agent executables and their per-build device quota."""
    __tablename__ = "agent_builds"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(
        ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False, index=True
    )
    max_devices: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    comments: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    created_by: Mapped[Optional[UUID]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    created_at: Mapped[created_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship()
    devices: Mapped[List["Device"]] = relationship(back_populates="agent_build")


class Device(Base):
    __tablename__ = "devices"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False)
    policy_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("policies.id", ondelete="SET NULL"), nullable=True)
    team_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("teams.id", ondelete="SET NULL"), nullable=True)
    build_id: Mapped[Optional[UUID]] = mapped_column(
        ForeignKey("agent_builds.id", ondelete="SET NULL"), nullable=True, index=True
    )
    hostname: Mapped[str] = mapped_column(String(255), nullable=False)
    os_family: Mapped[str] = mapped_column(String(50), nullable=False) # 'Windows', 'Linux', 'macOS'
    os_version: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    cpu_model: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    ram_bytes: Mapped[Optional[int]] = mapped_column(BigInteger, nullable=True)
    mac_address: Mapped[str] = mapped_column(String(17), nullable=False)
    agent_version: Mapped[str] = mapped_column(String(50), nullable=False)
    status: Mapped[str] = mapped_column(String(50), default="Pending", nullable=False) # 'Pending', 'Approved', 'Blocked'
    custom_user_name: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="devices")
    policy: Mapped[Optional["Policy"]] = relationship(back_populates="devices")
    team: Mapped[Optional["Team"]] = relationship(back_populates="devices", lazy="selectin")
    agent_build: Mapped[Optional["AgentBuild"]] = relationship(back_populates="devices")
    status_state: Mapped["DeviceStatus"] = relationship(back_populates="device", cascade="all, delete-orphan", uselist=False, lazy="selectin")
    heartbeats: Mapped[List["Heartbeat"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    application_logs: Mapped[List["ApplicationLog"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    browser_logs: Mapped[List["BrowserLog"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    idle_logs: Mapped[List["IdleLog"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    screenshots: Mapped[List["Screenshot"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    alerts: Mapped[List["Alert"]] = relationship(back_populates="device", cascade="all, delete-orphan")
    input_activity_logs: Mapped[List["InputActivityLog"]] = relationship(back_populates="device", cascade="all, delete-orphan")

    @property
    def team_name(self) -> Optional[str]:
        return self.team.name if self.team else None


class DeviceStatus(Base):
    __tablename__ = "device_status"

    device_id: Mapped[UUID] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), primary_key=True)
    is_online: Mapped[bool] = mapped_column(default=False, nullable=False)
    last_seen_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    current_user: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    cpu_usage_percent: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    ram_usage_percent: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    disk_usage_percent: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    public_ip: Mapped[Optional[str]] = mapped_column(String(45), nullable=True)
    last_stop_reason: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    last_stop_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    # Relationships
    device: Mapped["Device"] = relationship(back_populates="status_state")

from typing import List, Optional
from sqlalchemy import ForeignKey, String, Boolean, DateTime
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime
from uuid import UUID

from app.models.base import Base, uuid_pk, created_at_dt, updated_at_dt


class Organization(Base):
    __tablename__ = "organizations"

    id: Mapped[uuid_pk]
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    departments: Mapped[List["Department"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    teams: Mapped[List["Team"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    users: Mapped[List["User"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    devices: Mapped[List["Device"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    policies: Mapped[List["Policy"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    custom_roles: Mapped[List["CustomRole"]] = relationship(back_populates="organization", cascade="all, delete-orphan")
    agent_config: Mapped[Optional["AgentConfig"]] = relationship(
        back_populates="organization", cascade="all, delete-orphan", uselist=False
    )


class Department(Base):
    __tablename__ = "departments"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[created_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="departments")
    teams: Mapped[List["Team"]] = relationship(back_populates="department", cascade="all, delete-orphan")


class Team(Base):
    __tablename__ = "teams"

    id: Mapped[uuid_pk]
    organization_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=True)
    department_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("departments.id", ondelete="CASCADE"), nullable=True)
    policy_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("policies.id", ondelete="SET NULL"), nullable=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[created_at_dt]

    # Relationships
    organization: Mapped[Optional["Organization"]] = relationship(back_populates="teams")
    department: Mapped[Optional["Department"]] = relationship(back_populates="teams")
    policy: Mapped[Optional["Policy"]] = relationship(lazy="selectin")
    users: Mapped[List["User"]] = relationship(back_populates="team")
    devices: Mapped[List["Device"]] = relationship(back_populates="team", lazy="selectin")

    @property
    def policy_name(self) -> Optional[str]:
        return self.policy.name if self.policy else None

    @property
    def device_count(self) -> int:
        return len(self.devices) if self.devices else 0


class CustomRole(Base):
    """Dynamic per-organization role with granular permission flags stored as JSONB."""
    __tablename__ = "custom_roles"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False, index=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    # JSON dict of permission_key -> bool, e.g. {"view_devices": true, "approve_devices": false}
    permissions: Mapped[dict] = mapped_column(JSONB, nullable=False, default=dict)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="custom_roles")
    users: Mapped[List["User"]] = relationship(back_populates="custom_role")


class User(Base):
    __tablename__ = "users"

    id: Mapped[uuid_pk]
    organization_id: Mapped[UUID] = mapped_column(ForeignKey("organizations.id", ondelete="CASCADE"), nullable=False)
    team_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("teams.id", ondelete="SET NULL"), nullable=True)
    # custom_role_id links to a dynamic org-defined role (optional; tier role is stored in `role`)
    custom_role_id: Mapped[Optional[UUID]] = mapped_column(ForeignKey("custom_roles.id", ondelete="SET NULL"), nullable=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True, nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    first_name: Mapped[str] = mapped_column(String(100), nullable=False)
    last_name: Mapped[str] = mapped_column(String(100), nullable=False)
    # Tier role: 'SuperAdmin' | 'Admin' | 'Employee' (custom role set via custom_role_id)
    role: Mapped[str] = mapped_column(String(50), default="Employee", nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    deleted_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[created_at_dt]
    updated_at: Mapped[updated_at_dt]

    # Relationships
    organization: Mapped["Organization"] = relationship(back_populates="users")
    team: Mapped[Optional["Team"]] = relationship(back_populates="users")
    custom_role: Mapped[Optional["CustomRole"]] = relationship(back_populates="users")
    refresh_tokens: Mapped[List["RefreshToken"]] = relationship(back_populates="user", cascade="all, delete-orphan")
    sessions: Mapped[List["Session"]] = relationship(back_populates="user", cascade="all, delete-orphan")
    audit_logs: Mapped[List["AuditLog"]] = relationship(back_populates="user")


class RefreshToken(Base):
    __tablename__ = "refresh_tokens"

    id: Mapped[uuid_pk]
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    token: Mapped[str] = mapped_column(String(512), unique=True, index=True, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    created_at: Mapped[created_at_dt]
    is_revoked: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    # Relationships
    user: Mapped["User"] = relationship(back_populates="refresh_tokens")


class Session(Base):
    __tablename__ = "sessions"

    id: Mapped[uuid_pk]
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    ip_address: Mapped[Optional[str]] = mapped_column(String(45), nullable=True)
    user_agent: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    login_time: Mapped[created_at_dt]
    logout_time: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    # Relationships
    user: Mapped["User"] = relationship(back_populates="sessions")

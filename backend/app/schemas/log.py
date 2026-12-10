from pydantic import BaseModel, Field
from datetime import datetime
from uuid import UUID
from typing import List, Optional

class HeartbeatPayload(BaseModel):
    cpu_usage: Optional[float] = None
    ram_usage: Optional[float] = None
    disk_usage: Optional[float] = None
    active_user: Optional[str] = None
    network_ip: Optional[str] = None
    stop_reason: Optional[str] = None
    stop_details: Optional[str] = None

class AppLogPayload(BaseModel):
    user_identity: str
    app_name: str
    window_title: Optional[str] = None
    executable_path: Optional[str] = None
    start_time: datetime
    end_time: datetime
    duration_seconds: int

class BrowserLogPayload(BaseModel):
    user_identity: str
    browser_name: str
    url: str
    domain: str
    page_title: Optional[str] = None
    start_time: datetime
    end_time: datetime
    duration_seconds: int

class IdleLogPayload(BaseModel):
    user_identity: str
    start_time: datetime
    end_time: datetime
    duration_seconds: int
    reason: Optional[str] = None

class AppLogBatch(BaseModel):
    logs: List[AppLogPayload]

class BrowserLogBatch(BaseModel):
    logs: List[BrowserLogPayload]

class IdleLogBatch(BaseModel):
    logs: List[IdleLogPayload]


class InputActivityPayload(BaseModel):
    user_identity: str
    app_name: str
    window_title: Optional[str] = None
    start_time: datetime
    end_time: datetime
    duration_seconds: int = Field(default=0, ge=0)
    keystroke_count: int = Field(default=0, ge=0)
    active_typing_seconds: int = Field(default=0, ge=0)
    mouse_distance_px: int = Field(default=0, ge=0)
    mouse_active_seconds: int = Field(default=0, ge=0)
    mouse_clicks: int = Field(default=0, ge=0)
    jiggler_suspected: bool = False


class InputActivityBatch(BaseModel):
    logs: List[InputActivityPayload]

class AlertCreate(BaseModel):
    alert_type: str
    severity: str
    title: str
    description: Optional[str] = None

class AlertResponse(BaseModel):
    id: UUID
    device_id: UUID
    alert_type: str
    severity: str
    title: str
    description: Optional[str]
    is_resolved: bool
    resolved_at: Optional[datetime]
    created_at: datetime

    class Config:
        from_attributes = True


class AuditLogUserResponse(BaseModel):
    id: UUID
    email: str
    first_name: str
    last_name: str

    class Config:
        from_attributes = True


class AuditLogResponse(BaseModel):
    id: int
    user_id: Optional[UUID] = None
    user: Optional[AuditLogUserResponse] = None
    action: str
    entity_affected: Optional[str] = None
    details: Optional[dict] = None
    ip_address: Optional[str] = None
    timestamp: datetime

    class Config:
        from_attributes = True


class FileActivityPayload(BaseModel):
    user_identity: str
    action: str
    file_name: str
    file_extension: Optional[str] = None
    source_path: str
    destination_path: Optional[str] = None
    file_size_bytes: Optional[int] = Field(default=None, ge=0)
    is_directory: bool = False
    occurred_at: datetime


class FileActivityBatch(BaseModel):
    logs: List[FileActivityPayload]


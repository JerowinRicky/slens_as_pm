from pydantic import BaseModel, Field, model_validator
from uuid import UUID
from datetime import datetime, timezone, timedelta
from typing import Optional, List

class DeviceRegister(BaseModel):
    hostname: str
    os_family: str
    os_version: Optional[str] = None
    cpu_model: Optional[str] = None
    ram_bytes: Optional[int] = None
    mac_address: str = Field(..., max_length=17)
    agent_version: str
    enrollment_token: Optional[str] = ""

class DeviceApprove(BaseModel):
    policy_id: Optional[UUID] = None
    team_id: Optional[UUID] = None
    auto_assign_team: bool = True

class DeviceBulkApprove(BaseModel):
    device_ids: List[UUID] = Field(..., min_length=1)
    policy_id: Optional[UUID] = None
    team_id: Optional[UUID] = None
    auto_assign_team: bool = True

class DevicePolicyAssign(BaseModel):
    policy_id: Optional[UUID] = None
    team_id: Optional[UUID] = None
    auto_assign_team: bool = True

class DeviceAssignTeam(BaseModel):
    team_id: Optional[UUID] = None

class DeviceInventoryPayload(BaseModel):
    hostname: Optional[str] = None
    os_family: Optional[str] = None
    os_version: Optional[str] = None
    os_build: Optional[str] = None
    cpu_model: Optional[str] = None
    cpu_count: Optional[int] = None
    ram_bytes: Optional[int] = None
    mac_address: Optional[str] = None
    agent_version: Optional[str] = None
    active_user: Optional[str] = None
    domain: Optional[str] = None
    local_ip: Optional[str] = None
    timezone: Optional[str] = None
    architecture: Optional[str] = None
    screen_resolution: Optional[str] = None
    uptime_seconds: Optional[int] = None
    disks: Optional[list] = None
    network_interfaces: Optional[list] = None
    installed_apps: Optional[list] = None

class DeviceStatusResponse(BaseModel):
    is_online: bool
    last_seen_at: Optional[datetime] = None
    current_user: Optional[str] = None
    cpu_usage_percent: Optional[float] = None
    ram_usage_percent: Optional[float] = None
    disk_usage_percent: Optional[float] = None
    public_ip: Optional[str] = None
    last_stop_reason: Optional[str] = None
    last_stop_at: Optional[datetime] = None

    @model_validator(mode="after")
    def compute_effective_online_status(self) -> "DeviceStatusResponse":
        if self.is_online:
            if not self.last_seen_at:
                self.is_online = False
            else:
                now = datetime.now(timezone.utc)
                last_seen = self.last_seen_at
                if last_seen.tzinfo is None:
                    last_seen = last_seen.replace(tzinfo=timezone.utc)
                # If no heartbeat within 3 minutes (180s), device is considered offline
                if (now - last_seen).total_seconds() > 180:
                    self.is_online = False
        return self

    class Config:
        from_attributes = True

class DeviceUpdateUserName(BaseModel):
    custom_user_name: Optional[str] = None

class DeviceResponse(BaseModel):
    id: UUID
    organization_id: UUID
    policy_id: Optional[UUID] = None
    hostname: str
    os_family: str
    os_version: Optional[str] = None
    cpu_model: Optional[str] = None
    ram_bytes: Optional[int] = None
    mac_address: str
    agent_version: str
    status: str
    team_id: Optional[UUID] = None
    team_name: Optional[str] = None
    custom_user_name: Optional[str] = None
    created_at: datetime
    updated_at: Optional[datetime] = None
    status_state: Optional[DeviceStatusResponse] = None

    class Config:
        from_attributes = True

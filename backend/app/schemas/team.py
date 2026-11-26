from pydantic import BaseModel, Field
from uuid import UUID
from datetime import datetime
from typing import Optional, List

class TeamDeviceSummary(BaseModel):
    id: UUID
    hostname: str
    status: str
    custom_user_name: Optional[str] = None
    policy_id: Optional[UUID] = None
    os_family: Optional[str] = None

    class Config:
        from_attributes = True

class TeamCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    organization_id: Optional[UUID] = None
    policy_id: Optional[UUID] = None
    device_ids: Optional[List[UUID]] = None

class TeamUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=255)
    policy_id: Optional[UUID] = None
    device_ids: Optional[List[UUID]] = None
    apply_policy_to_devices: bool = True

class TeamResponse(BaseModel):
    id: UUID
    organization_id: Optional[UUID] = None
    department_id: Optional[UUID] = None
    policy_id: Optional[UUID] = None
    policy_name: Optional[str] = None
    name: str
    device_count: int = 0
    devices: List[TeamDeviceSummary] = []
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True

class TeamAddDevices(BaseModel):
    device_ids: List[UUID]

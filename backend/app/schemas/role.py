from pydantic import BaseModel, Field
from uuid import UUID
from datetime import datetime
from typing import Optional, Dict

# Canonical set of all permission keys in the system
PERMISSION_CATALOGUE: Dict[str, str] = {
    # Devices
    "view_devices":     "View device inventory",
    "approve_devices":  "Approve pending devices",
    "block_devices":    "Block / unblock devices",
    # Monitoring
    "view_logs":        "View application & browser logs",
    "view_screenshots": "View endpoint screenshots",
    "export_reports":   "Export monitoring reports",
    # Alerts
    "view_alerts":      "View security alerts",
    "resolve_alerts":   "Resolve / dismiss alerts",
    # Policies
    "view_policies":    "View monitoring policies",
    "manage_policies":  "Create and edit monitoring policies",
    # Organization
    "manage_users":     "Create, edit and deactivate users",
    "view_audit_logs":  "View audit trail logs",
}

DEFAULT_PERMISSIONS: Dict[str, bool] = {k: False for k in PERMISSION_CATALOGUE}


class CustomRoleCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    description: Optional[str] = Field(None, max_length=500)
    permissions: Dict[str, bool] = Field(default_factory=lambda: dict(DEFAULT_PERMISSIONS))


class CustomRoleUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    description: Optional[str] = Field(None, max_length=500)
    permissions: Optional[Dict[str, bool]] = None


class CustomRoleResponse(BaseModel):
    id: UUID
    organization_id: UUID
    name: str
    description: Optional[str]
    permissions: Dict[str, bool]
    user_count: int = 0
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True

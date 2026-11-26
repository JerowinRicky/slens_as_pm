from pydantic import BaseModel, EmailStr, Field
from uuid import UUID
from datetime import datetime
from typing import Optional, Dict

# ──────────────────────────────────────────────
# Auth / User Schemas
# ──────────────────────────────────────────────

class LoginRequest(BaseModel):
    email: str
    password: str

class RefreshRequest(BaseModel):
    refresh_token: str

class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"

class UserCreate(BaseModel):
    email: str
    password: str = Field(..., min_length=8)
    first_name: str
    last_name: str
    # Tier role: 'SuperAdmin' | 'Admin' | 'Employee'
    role: str = "Employee"
    organization_id: UUID
    team_id: Optional[UUID] = None
    custom_role_id: Optional[UUID] = None

class UserResponse(BaseModel):
    id: UUID
    email: str
    first_name: str
    last_name: str
    role: str
    is_active: bool
    organization_id: UUID
    organization_name: Optional[str] = None
    team_id: Optional[UUID]
    custom_role_id: Optional[UUID]
    # Resolved permissions from custom role (merged in by service layer)
    permissions: Optional[Dict[str, bool]] = None
    created_at: datetime

    class Config:
        from_attributes = True

class UserDeactivate(BaseModel):
    is_active: bool = False

# ──────────────────────────────────────────────
# Organization Schemas
# ──────────────────────────────────────────────

class OrgCreate(BaseModel):
    name: str

class OrgResponse(BaseModel):
    id: UUID
    name: str
    created_at: datetime

    class Config:
        from_attributes = True

# ──────────────────────────────────────────────
# Department / Team Schemas
# ──────────────────────────────────────────────

class DepartmentCreate(BaseModel):
    organization_id: UUID
    name: str

class DepartmentResponse(BaseModel):
    id: UUID
    organization_id: UUID
    name: str

    class Config:
        from_attributes = True

class TeamCreate(BaseModel):
    department_id: UUID
    name: str

class TeamResponse(BaseModel):
    id: UUID
    department_id: UUID
    name: str

    class Config:
        from_attributes = True

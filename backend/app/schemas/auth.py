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
    is_deleted: bool = False
    deleted_at: Optional[datetime] = None
    organization_id: UUID
    organization_name: Optional[str] = None
    team_id: Optional[UUID]
    team_name: Optional[str] = None
    custom_role_id: Optional[UUID]
    custom_role_name: Optional[str] = None
    # Resolved permissions from custom role (merged in by service layer)
    permissions: Optional[Dict[str, bool]] = None
    created_at: datetime

    class Config:
        from_attributes = True

class UserDeactivate(BaseModel):
    is_active: bool = False

class ProfileUpdateRequest(BaseModel):
    first_name: str = Field(..., min_length=1, max_length=100)
    last_name: str = Field(..., min_length=1, max_length=100)

class ChangePasswordRequest(BaseModel):
    current_password: str = Field(..., min_length=1)
    new_password: str = Field(..., min_length=8, max_length=128)

class ForgotPasswordRequest(BaseModel):
    email: str = Field(..., min_length=3, max_length=255)

class ResetPasswordRequest(BaseModel):
    email: str = Field(..., min_length=3, max_length=255)
    code: str = Field(..., min_length=6, max_length=6)
    new_password: str = Field(..., min_length=8, max_length=128)

class UserSessionResponse(BaseModel):
    id: UUID
    ip_address: Optional[str] = None
    user_agent: Optional[str] = None
    login_time: datetime
    logout_time: Optional[datetime] = None

    class Config:
        from_attributes = True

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

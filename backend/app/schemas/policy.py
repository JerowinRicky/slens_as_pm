from pydantic import BaseModel, Field
from uuid import UUID
from datetime import datetime
from typing import List, Optional

class PolicyCreate(BaseModel):
    name: str
    screenshot_interval_minutes: int = Field(default=10, ge=1, le=120)
    screenshot_quality: int = Field(default=80, ge=10, le=100)
    capture_screenshots: bool = True
    idle_threshold_seconds: int = Field(default=300, ge=30, le=3600)
    blacklisted_websites: List[str] = Field(default_factory=list)
    blacklisted_applications: List[str] = Field(default_factory=list)
    productive_applications: List[str] = Field(default_factory=list)
    productive_websites: List[str] = Field(default_factory=list)
    neutral_applications: List[str] = Field(default_factory=list)
    neutral_websites: List[str] = Field(default_factory=list)
    unproductive_applications: List[str] = Field(default_factory=list)
    unproductive_websites: List[str] = Field(default_factory=list)
    track_input_activity: bool = False
    keyboard_tracked_apps: List[str] = Field(default_factory=list)
    track_mouse_movement: bool = False
    detect_mouse_jiggler: bool = False

class PolicyUpdate(BaseModel):
    name: Optional[str] = None
    screenshot_interval_minutes: Optional[int] = Field(default=None, ge=1, le=120)
    screenshot_quality: Optional[int] = Field(default=None, ge=10, le=100)
    capture_screenshots: Optional[bool] = None
    idle_threshold_seconds: Optional[int] = Field(default=None, ge=30, le=3600)
    blacklisted_websites: Optional[List[str]] = None
    blacklisted_applications: Optional[List[str]] = None
    productive_applications: Optional[List[str]] = None
    productive_websites: Optional[List[str]] = None
    neutral_applications: Optional[List[str]] = None
    neutral_websites: Optional[List[str]] = None
    unproductive_applications: Optional[List[str]] = None
    unproductive_websites: Optional[List[str]] = None
    track_input_activity: Optional[bool] = None
    keyboard_tracked_apps: Optional[List[str]] = None
    track_mouse_movement: Optional[bool] = None
    detect_mouse_jiggler: Optional[bool] = None

class PolicyResponse(BaseModel):
    id: UUID
    organization_id: UUID
    name: str
    screenshot_interval_minutes: int
    screenshot_quality: int
    capture_screenshots: bool
    idle_threshold_seconds: int
    blacklisted_websites: List[str] = Field(default_factory=list)
    blacklisted_applications: List[str] = Field(default_factory=list)
    productive_applications: List[str] = Field(default_factory=list)
    productive_websites: List[str] = Field(default_factory=list)
    neutral_applications: List[str] = Field(default_factory=list)
    neutral_websites: List[str] = Field(default_factory=list)
    unproductive_applications: List[str] = Field(default_factory=list)
    unproductive_websites: List[str] = Field(default_factory=list)
    track_input_activity: bool = False
    keyboard_tracked_apps: List[str] = Field(default_factory=list)
    track_mouse_movement: bool = False
    detect_mouse_jiggler: bool = False
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True

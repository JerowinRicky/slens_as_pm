from datetime import datetime, timedelta, timezone
from typing import Union, Any, Optional
import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError, InvalidHashError, VerificationError
from uuid import UUID

from app.core.config import settings

password_hasher = PasswordHasher()

def hash_password(password: str) -> str:
    """Argon2 password hash creation"""
    return password_hasher.hash(password)

def verify_password(password: str, hashed_password: str) -> bool:
    """Argon2 password hash verification"""
    try:
        return password_hasher.verify(hashed_password, password)
    except (VerifyMismatchError, InvalidHashError, VerificationError, Exception):
        return False

def create_access_token(subject: Union[str, Any], expires_delta: Optional[timedelta] = None) -> str:
    """Generate JWT Access Token"""
    if expires_delta:
        expire = datetime.now(timezone.utc) + expires_delta
    else:
        expire = datetime.now(timezone.utc) + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    
    to_encode = {
        "exp": expire,
        "sub": str(subject),
        "type": "access"
    }
    encoded_jwt = jwt.encode(to_encode, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)
    return encoded_jwt

def create_refresh_token(subject: Union[str, Any], expires_delta: Optional[timedelta] = None) -> str:
    """Generate JWT Refresh Token"""
    if expires_delta:
        expire = datetime.now(timezone.utc) + expires_delta
    else:
        expire = datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)
        
    to_encode = {
        "exp": expire,
        "sub": str(subject),
        "type": "refresh"
    }
    encoded_jwt = jwt.encode(to_encode, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)
    return encoded_jwt

def verify_token(token: str) -> Optional[str]:
    """Decode and verify JWT token, return the subject (user_id) if valid"""
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        if payload.get("type") != "access":
            return None
        return payload.get("sub")
    except (jwt.PyJWTError, ValueError):
        return None

# Enrollment Token operations (used to bootstrap agents securely)
def create_enrollment_token(organization_id: UUID, build_id: Optional[UUID] = None) -> str:
    """Create a token to link an agent to an Organization (and optional specific build) during install."""
    to_encode = {
        "org_id": str(organization_id),
        "purpose": "agent_enrollment"
    }
    if build_id is not None:
        to_encode["build_id"] = str(build_id)
    return jwt.encode(to_encode, settings.ENROLLMENT_TOKEN_SECRET, algorithm=settings.JWT_ALGORITHM)

def decode_enrollment_token(token: str) -> Optional[dict]:
    """Decode and verify an agent enrollment token, returning org_id and optional build_id."""
    try:
        payload = jwt.decode(
            token,
            settings.ENROLLMENT_TOKEN_SECRET,
            algorithms=[settings.JWT_ALGORITHM],
            options={"verify_exp": False}
        )
        if payload.get("purpose") != "agent_enrollment":
            return None
        org_id = payload.get("org_id")
        if not org_id:
            return None
        return {
            "org_id": org_id,
            "build_id": payload.get("build_id"),
        }
    except (jwt.PyJWTError, ValueError):
        return None

def verify_enrollment_token(token: str) -> Optional[str]:
    """Verify an agent enrollment token and return the organization_id if valid"""
    decoded = decode_enrollment_token(token)
    return decoded["org_id"] if decoded else None

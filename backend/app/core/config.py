from typing import List, Optional
from pydantic_settings import BaseSettings, SettingsConfigDict
from pydantic import Field
import os

class Settings(BaseSettings):
    PROJECT_NAME: str = "Employee Monitoring Platform"
    API_V1_STR: str = "/api/v1"
    
    # Security
    JWT_SECRET_KEY: str = Field(default="super_secret_jwt_signing_key_change_me_in_production")
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7
    
    # Agent Communication Key (used for initial device enrollment)
    ENROLLMENT_TOKEN_SECRET: str = Field(default="enrollment_token_signing_secret_for_endpoints")

    # Databases
    DATABASE_URL: str = Field(default="postgresql+asyncpg://emp_user:emp_secure_pass@localhost:5432/emp_db")
    SYNC_DATABASE_URL: str = Field(default="postgresql://emp_user:emp_secure_pass@localhost:5432/emp_db")
    REDIS_URL: str = Field(default="redis://localhost:6379/0")

    # Local Storage Directory
    STORAGE_PATH: str = Field(default=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "storage"))
    
    # CORS Origins (comma separated list or JSON array)
    BACKEND_CORS_ORIGINS: List[str] = ["http://localhost:5173", "http://localhost:3000", "http://127.0.0.1:5173", "https://ems-six-lilac.vercel.app", "https://slens.seizetechnologies.com"]

    model_config = SettingsConfigDict(
        env_file=(
            os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), ".env"),
            ".env",
            "backend/.env",
        ),
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore"
    )

settings = Settings()

# Ensure directories exist
os.makedirs(os.path.join(settings.STORAGE_PATH, "screenshots"), exist_ok=True)
os.makedirs(os.path.join(settings.STORAGE_PATH, "uploads"), exist_ok=True)
os.makedirs(os.path.join(settings.STORAGE_PATH, "exports"), exist_ok=True)
os.makedirs(os.path.join(settings.STORAGE_PATH, "logs"), exist_ok=True)

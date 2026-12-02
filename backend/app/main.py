from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import JSONResponse
from sqlalchemy import text
import logging

from app.core.config import settings
from app.api.v1 import router as api_router
from app.websocket.routes import router as ws_router
from app.middleware.audit_middleware import AuditAndRateLimitMiddleware
from app.db.session import async_engine

# Setup structured logger
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("emp_backend")

app = FastAPI(
    title=settings.PROJECT_NAME,
    description="Employee Monitoring Platform Enterprise API",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc"
)

# CORS Configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Audit Logging + Rate Limiting Middleware
app.add_middleware(AuditAndRateLimitMiddleware)

# Global Exception Handler
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.exception(f"Unhandled exception occurred at path: {request.url.path}")
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={"detail": "An internal server error occurred."}
    )

# Include APIs
app.include_router(api_router, prefix=settings.API_V1_STR)

# WebSocket real-time dashboard feed
app.include_router(ws_router)

# Mount local storage folder as static files
# In a real S3 setting, screenshots would load from a signed URL, but local storage matches current spec
app.mount("/storage", StaticFiles(directory=settings.STORAGE_PATH), name="storage")

@app.on_event("startup")
async def ensure_schema_columns():
    """Ensure schema tables and columns exist in the active async database."""
    try:
        from app.models.device import AgentConfig, AgentBuild
        from app.models.log import InputActivityLog
        async with async_engine.begin() as conn:
            await conn.run_sync(AgentConfig.__table__.create, checkfirst=True)
            await conn.run_sync(AgentBuild.__table__.create, checkfirst=True)
            await conn.run_sync(InputActivityLog.__table__.create, checkfirst=True)
            await conn.execute(
                text("ALTER TABLE agent_configs ADD COLUMN IF NOT EXISTS max_devices INTEGER NULL")
            )
            await conn.execute(
                text("ALTER TABLE devices ADD COLUMN IF NOT EXISTS build_id UUID NULL REFERENCES agent_builds(id) ON DELETE SET NULL")
            )
            await conn.execute(
                text("CREATE INDEX IF NOT EXISTS ix_devices_build_id ON devices (build_id)")
            )
            await conn.execute(
                text("ALTER TABLE users ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT FALSE NOT NULL")
            )
            await conn.execute(
                text("ALTER TABLE users ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ NULL")
            )
            for col_name in (
                "productive_applications",
                "productive_websites",
                "neutral_applications",
                "neutral_websites",
                "unproductive_applications",
                "unproductive_websites",
            ):
                await conn.execute(
                    text(f"ALTER TABLE policies ADD COLUMN IF NOT EXISTS {col_name} VARCHAR[] DEFAULT '{{}}'::VARCHAR[] NOT NULL")
                )
            for tbl in ("policies", "agent_configs"):
                await conn.execute(
                    text(f"ALTER TABLE {tbl} ADD COLUMN IF NOT EXISTS track_input_activity BOOLEAN DEFAULT FALSE NOT NULL")
                )
                await conn.execute(
                    text(f"ALTER TABLE {tbl} ADD COLUMN IF NOT EXISTS keyboard_tracked_apps VARCHAR[] DEFAULT '{{}}'::VARCHAR[] NOT NULL")
                )
                await conn.execute(
                    text(f"ALTER TABLE {tbl} ADD COLUMN IF NOT EXISTS track_mouse_movement BOOLEAN DEFAULT FALSE NOT NULL")
                )
                await conn.execute(
                    text(f"ALTER TABLE {tbl} ADD COLUMN IF NOT EXISTS detect_mouse_jiggler BOOLEAN DEFAULT FALSE NOT NULL")
                )
    except Exception as exc:
        logger.warning(f"Startup schema check skipped or failed: {exc}")


@app.get("/")
async def root():
    return {"message": "Welcome to the Employee Monitoring Platform Gateway."}

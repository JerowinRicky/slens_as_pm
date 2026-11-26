from fastapi import APIRouter

from app.api.v1.auth import router as auth_router
from app.api.v1.devices import router as devices_router
from app.api.v1.policies import router as policies_router
from app.api.v1.tracking import router as tracking_router
from app.api.v1.dashboard import router as dashboard_router
from app.api.v1.reports import router as reports_router
from app.api.v1.roles import router as roles_router
from app.api.v1.audit import router as audit_router
from app.api.v1.settings import router as settings_router
from app.api.v1.agent_build import router as agent_build_router
from app.api.v1.teams import router as teams_router

router = APIRouter()

router.include_router(auth_router)
router.include_router(roles_router)
router.include_router(devices_router)
router.include_router(policies_router)
router.include_router(tracking_router)
router.include_router(dashboard_router)
router.include_router(reports_router)
router.include_router(audit_router)
router.include_router(settings_router)
router.include_router(agent_build_router)
router.include_router(teams_router)


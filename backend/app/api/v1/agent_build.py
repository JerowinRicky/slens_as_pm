import os
import json
import html
import zipfile
import uuid
from datetime import datetime, timezone
from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, status, Request
from fastapi.responses import FileResponse
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func

from app.db.session import get_db
from app.api.dependencies import get_current_active_user, get_current_device, RoleChecker, AdminOrAboveChecker, SuperAdminChecker
from app.models.user import User, Organization
from app.models.device import AgentConfig, AgentBuild, Device, Policy
from app.auth.jwt import create_enrollment_token
from app.core.config import settings
from app.services import email_service
import app.audit as audit

router = APIRouter(prefix="/agent-build", tags=["agent-build"])
_admin_or_above = AdminOrAboveChecker()
_super_admin_only = SuperAdminChecker()

AGENT_STORAGE_DIR = os.path.join(settings.STORAGE_PATH, "agents")
os.makedirs(AGENT_STORAGE_DIR, exist_ok=True)

# Path to the compiled Rust agent binaries
# Workspace root is the parent directory of backend (e.g. .../ems)
WORKSPACE_DIR = os.path.dirname(os.path.dirname(settings.STORAGE_PATH))
RUST_AGENT_DIR = os.path.join(WORKSPACE_DIR, "agent", "rust-agent")


def find_agent_binary(binary_name: str, build_mode: str = "debug") -> Optional[str]:
    mode = "release" if build_mode.lower() == "release" else "debug"
    alt_mode = "debug" if mode == "release" else "release"
    candidate_paths = [
        os.path.join(RUST_AGENT_DIR, "target", mode, binary_name),
        os.path.join(RUST_AGENT_DIR, "target", alt_mode, binary_name),
        os.path.join(WORKSPACE_DIR, "target", mode, binary_name),
        os.path.join(WORKSPACE_DIR, "target", alt_mode, binary_name),
        os.path.join(settings.STORAGE_PATH, "binaries", binary_name),
    ]
    for p in candidate_paths:
        if os.path.exists(p):
            return p
    return None


import asyncio


async def compile_rust_agent(release: bool = False, config_data: Optional[dict] = None) -> tuple[bool, str]:
    """Compiles the Rust agent binaries using cargo in the workspace."""
    if config_data:
        try:
            config_file_path = os.path.join(RUST_AGENT_DIR, "config.json")
            with open(config_file_path, "w", encoding="utf-8") as f:
                json.dump(config_data, f, indent=2)
        except Exception as e:
            print(f"Warning: could not write config.json to {RUST_AGENT_DIR}: {e}")

    cmd = ["cargo", "build", "-j", "2"]
    if release:
        cmd.append("--release")

    try:
        proc = await asyncio.create_subprocess_exec(
            *cmd,
            cwd=RUST_AGENT_DIR,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE
        )
        stdout, stderr = await proc.communicate()
        success = (proc.returncode == 0)
        output = (stdout.decode(errors="replace") + "\n" + stderr.decode(errors="replace")).strip()
        return success, output
    except Exception as e:
        return False, f"Failed to execute cargo build: {str(e)}"


class AgentBuildRequest(BaseModel):
    organization_id: Optional[UUID] = None
    backend_url: str = "http://localhost:8000"
    update_interval_seconds: int = 60
    idle_threshold_seconds: int = 300
    capture_screenshots: bool = True
    screenshot_interval_seconds: int = 300
    ws_bridge_port: int = 5005
    track_input_activity: bool = False
    keyboard_tracked_apps: List[str] = Field(default_factory=list)
    track_mouse_movement: bool = False
    detect_mouse_jiggler: bool = False
    max_devices: Optional[int] = Field(default=None, ge=1)
    compile_binary: bool = False
    build_mode: str = "debug"  # 'debug' or 'release'
    comments: Optional[str] = None


class AgentBuildResponse(BaseModel):
    build_id: str
    organization_id: str
    organization_name: str
    filename: str
    file_size_bytes: int
    download_url: str
    exe_download_url: Optional[str] = None
    created_at: str
    config_summary: dict
    max_devices: Optional[int] = None
    enrolled_devices: int = 0
    comments: Optional[str] = None
    was_compiled: bool = False
    build_log: Optional[str] = None


class AgentConfigResponse(BaseModel):
    organization_id: str
    backend_url: str
    update_interval_seconds: int
    idle_threshold_seconds: int
    capture_screenshots: bool
    screenshot_interval_seconds: int
    ws_bridge_port: int
    track_input_activity: bool = False
    keyboard_tracked_apps: List[str] = Field(default_factory=list)
    track_mouse_movement: bool = False
    detect_mouse_jiggler: bool = False
    max_devices: Optional[int] = None
    active_devices_count: int = 0
    updated_at: str


class DeviceLimitUpdateRequest(BaseModel):
    organization_id: Optional[UUID] = None
    max_devices: Optional[int] = Field(default=None, ge=1)


class DeviceLimitStatusResponse(BaseModel):
    organization_id: str
    max_devices: Optional[int] = None
    active_devices_count: int = 0


class MailRecipient(BaseModel):
    email: EmailStr
    name: Optional[str] = "Team Member"


class SendAgentMailRequest(BaseModel):
    build_id: str
    recipients: Optional[List[MailRecipient]] = None
    recipient_emails: Optional[List[EmailStr]] = None
    recipient_email: Optional[EmailStr] = None
    recipient_name: Optional[str] = "Team Member"
    custom_message: Optional[str] = None


@router.post("/package", response_model=AgentBuildResponse)
@router.post("/package/", response_model=AgentBuildResponse, include_in_schema=False)
async def package_agent(
    payload: AgentBuildRequest,
    request: Request,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    target_org_id = payload.organization_id or current_user.organization_id
    if current_user.role == "Admin" and target_org_id != current_user.organization_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only configure agents for your own organization."
        )

    org = await db.get(Organization, target_org_id)
    if not org:
        raise HTTPException(status_code=404, detail="Organization not found")

    existing_cfg_res = await db.execute(
        select(AgentConfig).where(AgentConfig.organization_id == target_org_id)
    )
    saved_cfg = existing_cfg_res.scalar_one_or_none()
    current_saved_limit = saved_cfg.max_devices if saved_cfg else None

    if current_user.role != "SuperAdmin":
        if "max_devices" in payload.model_fields_set and payload.max_devices != current_saved_limit:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only SuperAdmin can set or change the maximum device limit."
            )
        effective_max_devices = current_saved_limit
    else:
        effective_max_devices = (
            payload.max_devices
            if "max_devices" in payload.model_fields_set
            else current_saved_limit
        )

    was_compiled = False
    build_log = None

    build_uuid = uuid.uuid4()
    build_id = str(build_uuid)

    # Generate build-scoped enrollment token for this organization & installer build
    enrollment_token = create_enrollment_token(target_org_id, build_id=build_uuid)

    # Clean backend_url (strip trailing slash)
    clean_backend_url = payload.backend_url.rstrip("/")

    clean_tracked_apps = [a.strip() for a in payload.keyboard_tracked_apps if a and a.strip()]

    # Build agent config.json
    agent_config = {
        "backend_url": clean_backend_url,
        "enrollment_token": enrollment_token,
        "mac_address": "",
        "update_interval_seconds": payload.update_interval_seconds,
        "idle_threshold_seconds": payload.idle_threshold_seconds,
        "capture_screenshots": payload.capture_screenshots,
        "screenshot_interval_seconds": payload.screenshot_interval_seconds,
        "ws_bridge_port": payload.ws_bridge_port,
        "track_input_activity": payload.track_input_activity,
        "keyboard_tracked_apps": clean_tracked_apps,
        "track_mouse_movement": payload.track_mouse_movement,
        "detect_mouse_jiggler": payload.detect_mouse_jiggler,
    }

    # Check if binary exists or if live compilation is requested
    agent_exe = find_agent_binary("emp-agent.exe", payload.build_mode)
    uninstall_exe = find_agent_binary("emp-uninstall.exe", payload.build_mode)

    if payload.compile_binary or not agent_exe:
        is_release = (payload.build_mode.lower() == "release")
        success, log_output = await compile_rust_agent(release=is_release, config_data=agent_config)
        if not success:
            fallback_agent = find_agent_binary("emp-agent.exe", payload.build_mode)
            if fallback_agent:
                agent_exe = fallback_agent
                uninstall_exe = find_agent_binary("emp-uninstall.exe", payload.build_mode)
                was_compiled = False
                build_log = (
                    f"Notice: Rust cargo compilation failed or timed out on host; "
                    f"safely fallen back to pre-compiled binary ({os.path.basename(agent_exe)}).\n"
                    f"Compiler output:\n{log_output[-600:]}"
                )
            else:
                raise HTTPException(
                    status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                    detail=f"Rust cargo compilation failed and no pre-built binary is available:\n{log_output[-1200:]}"
                )
        else:
            was_compiled = True
            build_log = log_output
            agent_exe = find_agent_binary("emp-agent.exe", payload.build_mode)
            uninstall_exe = find_agent_binary("emp-uninstall.exe", payload.build_mode)

    if not agent_exe:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="emp-agent.exe was not found. Please ensure a pre-compiled binary exists in backend/storage/binaries."
        )

    # Generate install script (install.bat)
    install_bat = f"""@echo off
setlocal enabledelayedexpansion
title SAMPAT Monitoring Agent - Installer
echo ========================================================
echo   SAMPAT Monitoring Agent - One-Click Installer
echo   Organization: {org.name}
echo ========================================================
echo.

:: Check for Administrative privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [!] Requesting Administrative Privileges...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo [*] Checking source files...
if not exist "%~dp0emp-agent.exe" (
    echo [ERROR] emp-agent.exe not found in installer folder!
    echo App not installed.
    powershell -Command "[System.Windows.Forms.MessageBox]::Show('Installation failed: emp-agent.exe not found in installer directory.`n`nApp not installed.', 'SAMPAT Agent - Installation Error', 'OK', 'Error')" 2>nul
    pause
    exit /b 1
)

echo [*] Terminating any existing agent instances...
taskkill /f /im emp-agent.exe >nul 2>&1

echo [*] Creating target directories...
mkdir "C:\\Program Files\\EMPAgent" >nul 2>&1
if not exist "C:\\Program Files\\EMPAgent" (
    echo [ERROR] Failed to create C:\\Program Files\\EMPAgent!
    echo App not installed.
    powershell -Command "[System.Windows.Forms.MessageBox]::Show('Installation failed: Could not create C:\\Program Files\\EMPAgent.`n`nApp not installed.', 'SAMPAT Agent - Installation Error', 'OK', 'Error')" 2>nul
    pause
    exit /b 1
)

mkdir "C:\\ProgramData\\EMPAgent" >nul 2>&1
if not exist "C:\\ProgramData\\EMPAgent" (
    echo [ERROR] Failed to create C:\\ProgramData\\EMPAgent!
    echo App not installed.
    powershell -Command "[System.Windows.Forms.MessageBox]::Show('Installation failed: Could not create C:\\ProgramData\\EMPAgent.`n`nApp not installed.', 'SAMPAT Agent - Installation Error', 'OK', 'Error')" 2>nul
    pause
    exit /b 1
)

echo [*] Copying binary files...
copy /y "%~dp0emp-agent.exe" "C:\\Program Files\\EMPAgent\\emp-agent.exe" >nul
if not exist "C:\\Program Files\\EMPAgent\\emp-agent.exe" (
    echo [ERROR] Failed to copy emp-agent.exe to C:\\Program Files\\EMPAgent!
    echo App not installed.
    powershell -Command "[System.Windows.Forms.MessageBox]::Show('Installation failed: Could not copy emp-agent.exe to C:\\Program Files\\EMPAgent.`n`nApp not installed.', 'SAMPAT Agent - Installation Error', 'OK', 'Error')" 2>nul
    pause
    exit /b 1
)

if exist "%~dp0emp-uninstall.exe" (
    copy /y "%~dp0emp-uninstall.exe" "C:\\Program Files\\EMPAgent\\emp-uninstall.exe" >nul
)

echo [*] Setting up configuration...
if exist "%~dp0config.json" (
    copy /y "%~dp0config.json" "C:\\ProgramData\\EMPAgent\\config.json" >nul
)

echo [*] Configuring security permissions...
icacls "C:\\ProgramData\\EMPAgent" /grant *S-1-5-32-545:(OI)(CI)M /T >nul 2>&1

echo [*] Registering Windows startup entries...
reg add "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run" /v "EMPAgent" /t REG_SZ /d "\"C:\\Program Files\\EMPAgent\\emp-agent.exe\"" /f >nul 2>&1
reg add "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run" /v "EMPAgent" /t REG_SZ /d "\"C:\\Program Files\\EMPAgent\\emp-agent.exe\"" /f >nul 2>&1

echo [*] Launching SAMPAT Agent...
start "" "C:\\Program Files\\EMPAgent\\emp-agent.exe"

timeout /t 2 >nul

echo.
echo ========================================================
echo   [SUCCESS] SAMPAT Agent Installed Successfully!
echo ========================================================
echo   - Binary:  C:\\Program Files\\EMPAgent\\emp-agent.exe
echo   - Data:    C:\\ProgramData\\EMPAgent\\
echo   - Status:  Running in background
echo.
echo   The device will appear on the management console under Pending devices.
echo ========================================================
echo.

powershell -Command "[System.Windows.Forms.MessageBox]::Show('SAMPAT Monitoring Agent was successfully installed and started in the background.`n`nOrganization: {org.name}`nServer: {clean_backend_url}', 'SAMPAT Agent - Installation Successful', 'OK', 'Information')" 2>nul

timeout /t 5 >nul
"""

    # Generate uninstall script (uninstall.bat)
    uninstall_bat = """@echo off
title SAMPAT Monitoring Agent - Uninstaller
echo ========================================================
echo   SAMPAT Monitoring Agent - Uninstaller
echo ========================================================
echo.
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo [*] Terminating running agent process...
taskkill /f /im emp-agent.exe 2>nul

echo [*] Removing Windows startup entry...
reg delete "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run" /v "EMPAgent" /f 2>nul
reg delete "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run" /v "EMPAgent" /f 2>nul

echo [*] Removing files...
rd /s /q "C:\\Program Files\\EMPAgent" 2>nul
rd /s /q "C:\\ProgramData\\EMPAgent" 2>nul

echo.
echo [OK] Agent has been completely removed.
powershell -Command "[System.Windows.Forms.MessageBox]::Show('SAMPAT Monitoring Agent has been completely uninstalled.', 'SAMPAT Agent - Uninstalled', 'OK', 'Information')" 2>nul
timeout /t 3 >nul
"""

    # Generate README.txt
    readme_txt = f"""SAMPAT MONITORING AGENT
========================================================
Organization: {org.name}
Generated:    {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M:%S UTC')}
Server URL:   {clean_backend_url}

INSTALLATION INSTRUCTIONS:
- OPTION 1 (Easiest - Single EXE):
  Simply double-click 'emp-agent.exe'.
  All configuration is embedded directly inside the executable.
  The agent will automatically install to C:\\Program Files\\EMPAgent and run silently in the background.

- OPTION 2:
  Right-click 'install.bat' and select 'Run as administrator'.

UNINSTALLATION INSTRUCTIONS:
- Double-click 'emp-uninstall.exe' (or run 'uninstall.bat' as administrator).
  This will immediately stop any running agent instances, remove data and logs, and clean up startup entries.
"""

    build_dir = os.path.join(AGENT_STORAGE_DIR, build_id)
    os.makedirs(build_dir, exist_ok=True)

    # Isolated build sandbox directory for staging all artifacts
    sandbox_dir = os.path.join(settings.STORAGE_PATH, "sandbox", build_id)
    os.makedirs(sandbox_dir, exist_ok=True)

    safe_org_name = "".join(c for c in org.name if c.isalnum() or c in ("-", "_")).strip() or "org"
    zip_filename = f"emp-agent-{safe_org_name}.zip"
    zip_path = os.path.join(build_dir, zip_filename)

    import shutil
    try:
        # 1. Stage binaries into sandbox
        sandbox_agent_exe = os.path.join(sandbox_dir, "emp-agent.exe")
        shutil.copy2(agent_exe, sandbox_agent_exe)

        # Embed configuration directly inside the agent executable via overlay marker
        overlay_payload = (
            b"\n---EMBEDDED_CONFIG_START---\n" +
            json.dumps(agent_config, indent=2).encode("utf-8") +
            b"\n---EMBEDDED_CONFIG_END---\n"
        )
        with open(sandbox_agent_exe, "ab") as f:
            f.write(overlay_payload)

        if uninstall_exe and os.path.exists(uninstall_exe):
            shutil.copy2(uninstall_exe, os.path.join(sandbox_dir, "emp-uninstall.exe"))

        # 2. Stage customized configuration and setup scripts into sandbox
        with open(os.path.join(sandbox_dir, "config.json"), "w", encoding="utf-8") as f:
            json.dump(agent_config, f, indent=2)

        with open(os.path.join(sandbox_dir, "install.bat"), "w", encoding="utf-8") as f:
            f.write(install_bat)

        with open(os.path.join(sandbox_dir, "uninstall.bat"), "w", encoding="utf-8") as f:
            f.write(uninstall_bat)

        with open(os.path.join(sandbox_dir, "README.txt"), "w", encoding="utf-8") as f:
            f.write(readme_txt)

        # 3. Archive all staged sandbox artifacts into the final deployable zip
        with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
            for item in os.listdir(sandbox_dir):
                item_path = os.path.join(sandbox_dir, item)
                if os.path.isfile(item_path):
                    zf.write(item_path, arcname=item)

        # 4. Save the standalone executable with embedded overlay config directly into build_dir
        standalone_exe = os.path.join(build_dir, "emp-agent.exe")
        shutil.copy2(sandbox_agent_exe, standalone_exe)
    finally:
        # Clean up temporary sandbox staging directory
        try:
            shutil.rmtree(sandbox_dir, ignore_errors=True)
        except Exception:
            pass

    # Save metadata
    clean_comments = (payload.comments or "").strip() or None
    meta = {
        "build_id": build_id,
        "organization_id": str(target_org_id),
        "organization_name": org.name,
        "filename": zip_filename,
        "max_devices": effective_max_devices,
        "comments": clean_comments,
        "created_at": datetime.now(timezone.utc).isoformat(),
        "config": agent_config,
    }
    with open(os.path.join(build_dir, "metadata.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)

    # Persist this installer build record so registration can enforce per-build quotas
    db.add(
        AgentBuild(
            id=build_uuid,
            organization_id=target_org_id,
            max_devices=effective_max_devices,
            comments=clean_comments,
            created_by=current_user.id,
        )
    )

    # Persist runtime parameters (including backend_url & device limit) in agent_configs
    if saved_cfg:
        saved_cfg.backend_url = clean_backend_url
        saved_cfg.update_interval_seconds = payload.update_interval_seconds
        saved_cfg.idle_threshold_seconds = payload.idle_threshold_seconds
        saved_cfg.capture_screenshots = payload.capture_screenshots
        saved_cfg.screenshot_interval_seconds = payload.screenshot_interval_seconds
        saved_cfg.ws_bridge_port = payload.ws_bridge_port
        saved_cfg.track_input_activity = payload.track_input_activity
        saved_cfg.keyboard_tracked_apps = clean_tracked_apps
        saved_cfg.track_mouse_movement = payload.track_mouse_movement
        saved_cfg.detect_mouse_jiggler = payload.detect_mouse_jiggler
        if current_user.role == "SuperAdmin":
            saved_cfg.max_devices = effective_max_devices
    else:
        saved_cfg = AgentConfig(
            organization_id=target_org_id,
            backend_url=clean_backend_url,
            update_interval_seconds=payload.update_interval_seconds,
            idle_threshold_seconds=payload.idle_threshold_seconds,
            capture_screenshots=payload.capture_screenshots,
            screenshot_interval_seconds=payload.screenshot_interval_seconds,
            ws_bridge_port=payload.ws_bridge_port,
            track_input_activity=payload.track_input_activity,
            keyboard_tracked_apps=clean_tracked_apps,
            track_mouse_movement=payload.track_mouse_movement,
            detect_mouse_jiggler=payload.detect_mouse_jiggler,
            max_devices=effective_max_devices,
        )
        db.add(saved_cfg)

    # Keep Default Enrollment Policy aligned with Agent Config input toggles when building
    default_pol_res = await db.execute(
        select(Policy).where(
            Policy.organization_id == target_org_id,
            Policy.name == "Default Enrollment Policy",
        )
    )
    default_pol = default_pol_res.scalar_one_or_none()
    if default_pol:
        default_pol.track_input_activity = payload.track_input_activity
        default_pol.keyboard_tracked_apps = clean_tracked_apps
        default_pol.track_mouse_movement = payload.track_mouse_movement
        default_pol.detect_mouse_jiggler = payload.detect_mouse_jiggler

    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="AGENT_PACKAGED",
        entity_affected="AgentConfig",
        details={
            "build_id": build_id,
            "organization_id": str(target_org_id),
            "backend_url": clean_backend_url,
            "max_devices": effective_max_devices,
        },
        ip_address=ip_addr,
    )

    await db.commit()

    base_url = str(request.base_url).rstrip("/")
    download_url = f"{base_url}/api/v1/agent-build/download/{build_id}"
    exe_download_url = f"{base_url}/api/v1/agent-build/download-exe/{build_id}"
    file_size = os.path.getsize(zip_path)

    return AgentBuildResponse(
        build_id=build_id,
        organization_id=str(target_org_id),
        organization_name=org.name,
        filename=zip_filename,
        file_size_bytes=file_size,
        download_url=download_url,
        exe_download_url=exe_download_url,
        created_at=meta["created_at"],
        max_devices=effective_max_devices,
        enrolled_devices=0,
        comments=clean_comments,
        config_summary={
            "backend_url": clean_backend_url,
            "enrollment_token_preview": f"{enrollment_token[:16]}...{enrollment_token[-10:]}",
            "capture_screenshots": payload.capture_screenshots,
            "screenshot_interval_seconds": payload.screenshot_interval_seconds,
            "idle_threshold_seconds": payload.idle_threshold_seconds,
            "track_input_activity": payload.track_input_activity,
            "keyboard_tracked_apps": clean_tracked_apps,
            "track_mouse_movement": payload.track_mouse_movement,
            "detect_mouse_jiggler": payload.detect_mouse_jiggler,
            "max_devices": effective_max_devices,
        },
        was_compiled=was_compiled,
        build_log=build_log,
    )


@router.get("/config", response_model=Optional[AgentConfigResponse])
@router.get("/config/", response_model=Optional[AgentConfigResponse], include_in_schema=False)
async def get_saved_agent_config(
    org_id: Optional[UUID] = None,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    target_org_id = org_id or current_user.organization_id
    if current_user.role == "Admin" and target_org_id != current_user.organization_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only view agent configuration for your own organization."
        )

    res = await db.execute(
        select(AgentConfig).where(AgentConfig.organization_id == target_org_id)
    )
    cfg = res.scalar_one_or_none()
    if not cfg:
        return None

    active_count_res = await db.execute(
        select(func.count(Device.id)).where(
            Device.organization_id == target_org_id,
            Device.status != "Deleted",
        )
    )
    active_devices_count = int(active_count_res.scalar() or 0)

    return AgentConfigResponse(
        organization_id=str(cfg.organization_id),
        backend_url=cfg.backend_url,
        update_interval_seconds=cfg.update_interval_seconds,
        idle_threshold_seconds=cfg.idle_threshold_seconds,
        capture_screenshots=cfg.capture_screenshots,
        screenshot_interval_seconds=cfg.screenshot_interval_seconds,
        ws_bridge_port=cfg.ws_bridge_port,
        track_input_activity=cfg.track_input_activity,
        keyboard_tracked_apps=list(cfg.keyboard_tracked_apps or []),
        track_mouse_movement=cfg.track_mouse_movement,
        detect_mouse_jiggler=cfg.detect_mouse_jiggler,
        max_devices=cfg.max_devices,
        active_devices_count=active_devices_count,
        updated_at=cfg.updated_at.isoformat(),
    )


@router.get("/device-limit", response_model=DeviceLimitStatusResponse)
@router.get("/device-limit/", response_model=DeviceLimitStatusResponse, include_in_schema=False)
async def get_device_limit_status(
    org_id: Optional[UUID] = None,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    target_org_id = org_id or current_user.organization_id
    if current_user.role == "Admin" and target_org_id != current_user.organization_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only view the device limit for your own organization."
        )

    cfg_res = await db.execute(
        select(AgentConfig).where(AgentConfig.organization_id == target_org_id)
    )
    cfg = cfg_res.scalar_one_or_none()

    active_count_res = await db.execute(
        select(func.count(Device.id)).where(
            Device.organization_id == target_org_id,
            Device.status != "Deleted",
        )
    )
    active_devices_count = int(active_count_res.scalar() or 0)

    return DeviceLimitStatusResponse(
        organization_id=str(target_org_id),
        max_devices=cfg.max_devices if cfg else None,
        active_devices_count=active_devices_count,
    )


@router.put("/device-limit", response_model=DeviceLimitStatusResponse)
@router.put("/device-limit/", response_model=DeviceLimitStatusResponse, include_in_schema=False)
async def update_device_limit(
    payload: DeviceLimitUpdateRequest,
    request: Request,
    current_user: User = Depends(_super_admin_only),
    db: AsyncSession = Depends(get_db),
):
    target_org_id = payload.organization_id or current_user.organization_id
    org = await db.get(Organization, target_org_id)
    if not org:
        raise HTTPException(status_code=404, detail="Organization not found")

    cfg_res = await db.execute(
        select(AgentConfig).where(AgentConfig.organization_id == target_org_id)
    )
    cfg = cfg_res.scalar_one_or_none()
    if cfg:
        cfg.max_devices = payload.max_devices
    else:
        cfg = AgentConfig(
            organization_id=target_org_id,
            backend_url=str(request.base_url).rstrip("/"),
            max_devices=payload.max_devices,
        )
        db.add(cfg)

    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="AGENT_DEVICE_LIMIT_UPDATED",
        entity_affected="AgentConfig",
        details={
            "organization_id": str(target_org_id),
            "max_devices": payload.max_devices,
        },
        ip_address=ip_addr,
    )
    await db.commit()

    active_count_res = await db.execute(
        select(func.count(Device.id)).where(
            Device.organization_id == target_org_id,
            Device.status != "Deleted",
        )
    )
    active_devices_count = int(active_count_res.scalar() or 0)

    return DeviceLimitStatusResponse(
        organization_id=str(target_org_id),
        max_devices=cfg.max_devices,
        active_devices_count=active_devices_count,
    )


@router.get("/history", response_model=List[AgentBuildResponse])
@router.get("/history/", response_model=List[AgentBuildResponse], include_in_schema=False)
async def list_agent_build_history(
    request: Request,
    org_id: Optional[UUID] = None,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    target_org_id = org_id or current_user.organization_id
    if current_user.role == "Admin" and target_org_id != current_user.organization_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only view build history for your own organization."
        )
    target_org_str = str(target_org_id)
    base_url = str(request.base_url).rstrip("/")
    builds = []

    build_limit_map: dict[str, Optional[int]] = {}
    build_comment_map: dict[str, Optional[str]] = {}
    build_rows = (
        await db.execute(
            select(AgentBuild).where(AgentBuild.organization_id == target_org_id)
        )
    ).scalars().all()
    for row in build_rows:
        build_limit_map[str(row.id)] = row.max_devices
        build_comment_map[str(row.id)] = row.comments

    enrolled_count_map: dict[str, int] = {}
    counts_res = await db.execute(
        select(Device.build_id, func.count(Device.id))
        .where(
            Device.organization_id == target_org_id,
            Device.build_id.is_not(None),
            Device.status != "Deleted",
        )
        .group_by(Device.build_id)
    )
    for b_id, cnt in counts_res.all():
        if b_id is not None:
            enrolled_count_map[str(b_id)] = int(cnt or 0)

    if os.path.exists(AGENT_STORAGE_DIR):
        for build_id in os.listdir(AGENT_STORAGE_DIR):
            build_dir = os.path.join(AGENT_STORAGE_DIR, build_id)
            if not os.path.isdir(build_dir):
                continue
            meta_file = os.path.join(build_dir, "metadata.json")
            if not os.path.exists(meta_file):
                continue
            try:
                with open(meta_file, "r", encoding="utf-8") as f:
                    meta = json.load(f)
            except Exception:
                continue

            build_org_id = meta.get("organization_id")
            if current_user.role == "Admin" or org_id:
                if build_org_id != target_org_str:
                    continue

            filename = meta.get("filename", "emp-agent.zip")
            zip_path = os.path.join(build_dir, filename)
            if not os.path.exists(zip_path):
                for f in os.listdir(build_dir):
                    if f.endswith(".zip"):
                        zip_path = os.path.join(build_dir, f)
                        filename = f
                        break

            file_size = os.path.getsize(zip_path) if os.path.exists(zip_path) else 0

            cfg = meta.get("config", {})
            token = cfg.get("enrollment_token", "")
            token_preview = f"{token[:16]}...{token[-10:]}" if len(token) > 26 else token
            max_devs = build_limit_map.get(build_id, meta.get("max_devices"))
            enrolled_devs = enrolled_count_map.get(build_id, 0)

            builds.append(AgentBuildResponse(
                build_id=build_id,
                organization_id=meta.get("organization_id", target_org_str),
                organization_name=meta.get("organization_name", "Organization"),
                filename=filename,
                file_size_bytes=file_size,
                download_url=f"{base_url}/api/v1/agent-build/download/{build_id}",
                exe_download_url=f"{base_url}/api/v1/agent-build/download-exe/{build_id}",
                created_at=meta.get("created_at", datetime.now(timezone.utc).isoformat()),
                max_devices=max_devs,
                enrolled_devices=enrolled_devs,
                comments=build_comment_map.get(build_id) or meta.get("comments"),
                config_summary={
                    "backend_url": cfg.get("backend_url", ""),
                    "enrollment_token_preview": token_preview,
                    "capture_screenshots": cfg.get("capture_screenshots", True),
                    "screenshot_interval_seconds": cfg.get("screenshot_interval_seconds", 300),
                    "idle_threshold_seconds": cfg.get("idle_threshold_seconds", 300),
                    "max_devices": max_devs,
                },
                was_compiled=False,
                build_log=None,
            ))

    builds.sort(key=lambda b: b.created_at, reverse=True)
    return builds


@router.get("/latest", response_model=Optional[AgentBuildResponse])
@router.get("/latest/", response_model=Optional[AgentBuildResponse], include_in_schema=False)
async def get_latest_agent_build(
    request: Request,
    org_id: Optional[UUID] = None,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    history = await list_agent_build_history(request=request, org_id=org_id, current_user=current_user, db=db)
    if not history:
        return None
    return history[0]


@router.get("/download/{build_id}")
@router.get("/download/{build_id}/", include_in_schema=False)
async def download_agent_package(build_id: str):
    build_dir = os.path.join(AGENT_STORAGE_DIR, build_id)
    if not os.path.isdir(build_dir):
        raise HTTPException(status_code=404, detail="Build package not found or expired")

    meta_file = os.path.join(build_dir, "metadata.json")
    filename = "emp-agent.zip"
    if os.path.exists(meta_file):
        try:
            with open(meta_file, "r", encoding="utf-8") as f:
                meta = json.load(f)
                filename = meta.get("filename", filename)
        except Exception:
            pass

    zip_path = os.path.join(build_dir, filename)
    if not os.path.exists(zip_path):
        # Find any .zip file in directory
        for f in os.listdir(build_dir):
            if f.endswith(".zip"):
                zip_path = os.path.join(build_dir, f)
                filename = f
                break

    if not os.path.exists(zip_path):
        raise HTTPException(status_code=404, detail="Agent package archive not found")

    return FileResponse(
        path=zip_path,
        media_type="application/zip",
        filename=filename,
    )


@router.get("/download-exe/{build_id}")
@router.get("/download-exe/{build_id}/", include_in_schema=False)
@router.get("/download-exe/{build_id}/emp-agent.exe", include_in_schema=False)
async def download_agent_exe(build_id: str):
    build_dir = os.path.join(AGENT_STORAGE_DIR, build_id)
    if not os.path.isdir(build_dir):
        raise HTTPException(status_code=404, detail="Build package not found or expired")

    exe_path = os.path.join(build_dir, "emp-agent.exe")
    if not os.path.exists(exe_path):
        # Look inside the zip if standalone exe was not directly staged
        for f in os.listdir(build_dir):
            if f.endswith(".zip"):
                zip_path = os.path.join(build_dir, f)
                with zipfile.ZipFile(zip_path, "r") as zf:
                    if "emp-agent.exe" in zf.namelist():
                        zf.extract("emp-agent.exe", build_dir)
                        exe_path = os.path.join(build_dir, "emp-agent.exe")
                break

    if not os.path.exists(exe_path):
        release_exe = os.path.join(RUST_AGENT_DIR, "target", "release", "emp-agent.exe")
        if os.path.exists(release_exe):
            exe_path = release_exe
        else:
            fallback_exe = find_agent_binary("emp-agent.exe", "release")
            if fallback_exe and os.path.exists(fallback_exe):
                exe_path = fallback_exe

    if not os.path.exists(exe_path):
        raise HTTPException(status_code=404, detail="Standalone emp-agent.exe not found")

    return FileResponse(
        path=exe_path,
        media_type="application/octet-stream",
        filename="emp-agent.exe",
        headers={"Content-Disposition": 'attachment; filename="emp-agent.exe"'},
    )


@router.get("/emp-agent.exe", include_in_schema=False)
async def download_release_agent_exe():
    release_exe = os.path.join(RUST_AGENT_DIR, "target", "release", "emp-agent.exe")
    if not os.path.exists(release_exe):
        release_exe = find_agent_binary("emp-agent.exe", "release") or ""
    if not release_exe or not os.path.exists(release_exe):
        raise HTTPException(status_code=404, detail="Standalone emp-agent.exe not found")

    return FileResponse(
        path=release_exe,
        media_type="application/octet-stream",
        filename="emp-agent.exe",
        headers={"Content-Disposition": 'attachment; filename="emp-agent.exe"'},
    )


@router.post("/send-mail")
@router.post("/send-mail/", include_in_schema=False)
async def send_agent_mail(
    payload: SendAgentMailRequest,
    request: Request,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    build_dir = os.path.join(AGENT_STORAGE_DIR, payload.build_id)
    if not os.path.isdir(build_dir):
        raise HTTPException(status_code=404, detail="Build package not found. Please package the agent first.")

    # Ensure standalone emp-agent.exe is ready to download
    exe_path = os.path.join(build_dir, "emp-agent.exe")
    if not os.path.exists(exe_path):
        for f in os.listdir(build_dir):
            if f.endswith(".zip"):
                zip_path = os.path.join(build_dir, f)
                with zipfile.ZipFile(zip_path, "r") as zf:
                    if "emp-agent.exe" in zf.namelist():
                        zf.extract("emp-agent.exe", build_dir)
                        exe_path = os.path.join(build_dir, "emp-agent.exe")
                break
    if not os.path.exists(exe_path):
        release_exe = os.path.join(RUST_AGENT_DIR, "target", "release", "emp-agent.exe")
        if os.path.exists(release_exe):
            exe_path = release_exe
        else:
            fallback_exe = find_agent_binary("emp-agent.exe", "release")
            if fallback_exe and os.path.exists(fallback_exe):
                exe_path = fallback_exe
    if not os.path.exists(exe_path):
        raise HTTPException(status_code=404, detail="Standalone emp-agent.exe not found for this build.")

    # Normalize & deduplicate recipients (supports multiple + backwards-compatible single recipient)
    normalized_recipients: list[tuple[str, str]] = []
    seen_emails: set[str] = set()

    def _add_recipient(email_val: Optional[str], name_val: Optional[str] = None):
        if not email_val:
            return
        cleaned_email = str(email_val).strip()
        key = cleaned_email.lower()
        if not cleaned_email or key in seen_emails:
            return
        seen_emails.add(key)
        cleaned_name = (name_val or "").strip() or "Team Member"
        normalized_recipients.append((cleaned_email, cleaned_name))

    for rec in (payload.recipients or []):
        _add_recipient(rec.email, rec.name)
    for email_item in (payload.recipient_emails or []):
        _add_recipient(email_item, "Team Member")
    if payload.recipient_email:
        _add_recipient(payload.recipient_email, payload.recipient_name)

    if not normalized_recipients:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please provide at least one valid recipient email address."
        )

    meta_file = os.path.join(build_dir, "metadata.json")
    org_name = "Your Organization"
    configured_backend = ""
    if os.path.exists(meta_file):
        try:
            with open(meta_file, "r", encoding="utf-8") as f:
                meta = json.load(f)
                org_name = meta.get("organization_name", org_name)
                configured_backend = (meta.get("config", {}).get("backend_url") or "").rstrip("/")
        except Exception:
            pass

    base_url = str(request.base_url).rstrip("/")
    if (
        configured_backend
        and ("localhost" in base_url or "127.0.0.1" in base_url)
        and ("localhost" not in configured_backend and "127.0.0.1" not in configured_backend)
    ):
        base_url = configured_backend

    download_link = f"{base_url}/api/v1/agent-build/download-exe/{payload.build_id}/emp-agent.exe"
    custom_note_text = (
        f"Message from Administrator:\n{payload.custom_message.strip()}"
        if payload.custom_message and payload.custom_message.strip()
        else ""
    )

    sent_to: list[str] = []
    failed: list[dict[str, str]] = []

    for rec_email, rec_name in normalized_recipients:
        subject, html_content, text_content = email_service.render_email_template(
            "agent_invitation",
            variables={
                "recipient_name": rec_name,
                "org_name": org_name,
                "download_link": download_link,
                "custom_message": custom_note_text,
            },
            title="SAMPAT",
            subtitle="Endpoint Agent Setup Invitation",
            cta_label="Download emp-agent.exe",
            cta_url=download_link,
        )

        try:
            await asyncio.to_thread(
                email_service.send_email,
                to_email=rec_email,
                subject=subject,
                html_content=html_content,
                text_content=text_content,
            )
            sent_to.append(rec_email)
        except Exception as e:
            failed.append({"email": rec_email, "error": str(e)})

    if not sent_to:
        first_err = failed[0]["error"] if failed else "Unknown mail error"
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Failed to send email: {first_err}. Please check your SMTP settings in Settings > Mail Config."
        )

    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="AGENT_SETUP_EMAIL_SENT",
        entity_affected="AgentBuild",
        details={"build_id": payload.build_id, "sent_to": sent_to, "failed_count": len(failed)},
        ip_address=ip_addr,
    )

    if failed:
        failed_str = ", ".join(f["email"] for f in failed)
        return {
            "status": "partial",
            "message": f"Sent emp-agent.exe link to {len(sent_to)} recipient(s), failed for {len(failed)} ({failed_str}).",
            "sent_to": sent_to,
            "failed": failed,
        }

    return {
        "status": "success",
        "message": (
            f"Setup email with emp-agent.exe link sent to {sent_to[0]}"
            if len(sent_to) == 1
            else f"Setup email with emp-agent.exe link sent to {len(sent_to)} recipients ({', '.join(sent_to)})"
        ),
        "sent_to": sent_to,
        "failed": [],
    }


@router.get("/download-binary")
async def download_agent_binary_for_update(
    current_device: Device = Depends(get_current_device),
):
    """Authenticated endpoint for enrolled agents to download the latest emp-agent.exe."""
    bin_path = find_agent_binary("emp-agent.exe", "release")
    if not bin_path:
        raise HTTPException(status_code=404, detail="Agent binary not found on server")
    return FileResponse(
        path=bin_path,
        filename="emp-agent.exe",
        media_type="application/octet-stream",
    )


@router.post("/push-update")
async def push_agent_update(
    request: Request,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Push UPDATE_AGENT command over live WebSocket to all connected online devices in the org."""
    import hashlib
    from app.websocket.live_manager import live_manager

    bin_path = find_agent_binary("emp-agent.exe", "release")
    if not bin_path:
        raise HTTPException(status_code=404, detail="No built emp-agent.exe found. Build the agent first.")

    h = hashlib.sha256()
    with open(bin_path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    sha256_hex = h.hexdigest()

    cfg_res = await db.execute(
        select(AgentConfig).where(AgentConfig.organization_id == current_user.organization_id)
    )
    cfg = cfg_res.scalar_one_or_none()
    base_url = (cfg.backend_url if cfg and cfg.backend_url else str(request.base_url)).rstrip("/")
    download_url = f"{base_url}/api/v1/agent-build/download-binary"

    dev_res = await db.execute(
        select(Device.id).where(
            Device.organization_id == current_user.organization_id,
            Device.status == "Approved",
        )
    )
    device_ids = [str(r[0]) for r in dev_res.all()]

    notified = await live_manager.broadcast_agent_command(
        device_ids,
        {
            "command": "UPDATE_AGENT",
            "download_url": download_url,
            "sha256": sha256_hex,
        },
    )

    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="AGENT_UPDATE_PUSHED",
        entity_affected="AgentBuild",
        details={"notified_count": notified, "sha256": sha256_hex},
        ip_address=ip_addr,
    )

    return {
        "status": "success",
        "notified_count": notified,
        "sha256": sha256_hex,
        "message": f"Update command sent to {notified} online device(s).",
    }


@router.get("/update-status")
async def get_agent_update_status(
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    """Returns live update status for devices in the caller's organization."""
    from app.websocket.live_manager import live_manager

    dev_res = await db.execute(
        select(Device.id, Device.hostname, Device.custom_user_name).where(
            Device.organization_id == current_user.organization_id,
            Device.status == "Approved",
        )
    )
    rows = dev_res.all()
    dev_map = {
        str(r[0]): (r[2] or r[1])
        for r in rows
    }
    statuses = await live_manager.get_update_statuses(list(dev_map.keys()))
    items = [
        {
            "device_id": did,
            "device_name": dev_map.get(did, did),
            "status": info.get("status", "unknown"),
            "message": info.get("message", ""),
            "updated_at": info.get("updated_at"),
        }
        for did, info in statuses.items()
    ]
    return {"items": items}

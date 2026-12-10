"""Real-time WebSocket endpoints for dashboard live feed and live screen streaming."""
from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Query
import json
import jwt
import logging

from app.core.config import settings
from app.websocket.manager import manager
from app.websocket.live_manager import live_manager

router = APIRouter()
logger = logging.getLogger("emp_backend.ws")


@router.websocket("/ws/dashboard")
async def dashboard_ws(
    websocket: WebSocket,
    token: str = Query(...),
):
    """
    Connect via: ws://host/ws/dashboard?token=<JWT access token>
    Server pushes events:
      { "event": "heartbeat_update", "data": { ... } }
      { "event": "alert_created",    "data": { ... } }
      { "event": "device_offline",   "data": { ... } }
    """
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        org_id = payload.get("org_id", "unknown")
    except jwt.PyJWTError:
        await websocket.close(code=4001, reason="Invalid token")
        return

    await manager.connect(websocket, org_id)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        await manager.disconnect(websocket, org_id)


@router.websocket("/ws/live/agent/{device_id}")
async def agent_live_stream_ws(
    websocket: WebSocket,
    device_id: str,
    token: str = Query(...),
):
    """
    Persistent outbound WebSocket connection established from the client machine (Rust agent).
    Authenticates using the device's JWT token.
    Receives JSON commands: {"command": "START_STREAM", "fps": 3, "quality": 60} or {"command": "STOP_STREAM"}
    Sends binary JPEG frames back to server when streaming.
    """
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        token_sub = payload.get("sub")
        token_type = payload.get("type")
        if token_type != "device" or str(token_sub) != device_id:
            await websocket.close(code=4003, reason="Unauthorized device token")
            return
    except jwt.PyJWTError:
        await websocket.close(code=4001, reason="Invalid token")
        return

    await live_manager.register_agent(device_id, websocket)
    try:
        while True:
            # Agent can send binary frames (screen captures) or text (e.g. pong/heartbeat)
            message = await websocket.receive()
            if "bytes" in message and message["bytes"]:
                await live_manager.relay_frame_from_agent(device_id, message["bytes"])
            elif "text" in message and message["text"]:
                try:
                    data = json.loads(message["text"])
                    if data.get("event") == "update_status":
                        await live_manager.set_update_status(
                            device_id,
                            str(data.get("status", "unknown")),
                            str(data.get("message", "")),
                        )
                    elif data.get("event") == "audio_activity":
                        await live_manager.relay_text_to_viewers(device_id, message["text"])
                except Exception:
                    pass
    except (WebSocketDisconnect, Exception) as e:
        logger.info(f"Agent websocket closed for device {device_id}: {e}")
    finally:
        await live_manager.unregister_agent(device_id, websocket)


@router.websocket("/ws/live/viewer/{device_id}")
async def viewer_live_stream_ws(
    websocket: WebSocket,
    device_id: str,
    token: str = Query(...),
):
    """
    WebSocket connection for dashboard admin viewing a specific device's screen.
    Authenticates using user JWT.
    Server relays binary JPEG/WebP frames directly to this connection.
    """
    try:
        payload = jwt.decode(token, settings.JWT_SECRET_KEY, algorithms=[settings.JWT_ALGORITHM])
        user_id = payload.get("sub")
        if not user_id:
            await websocket.close(code=4001, reason="Invalid user token")
            return
    except jwt.PyJWTError:
        await websocket.close(code=4001, reason="Invalid token")
        return

    await live_manager.register_viewer(device_id, websocket)
    try:
        while True:
            # Wait for client messages (e.g., ping or quality/fps changes)
            data = await websocket.receive_text()
            if data == "ping":
                await websocket.send_text("pong")
            else:
                try:
                    payload = json.loads(data)
                    cmd = payload.get("command")
                    if cmd in ("START_AUDIO", "STOP_AUDIO"):
                        await live_manager.set_viewer_audio(device_id, websocket, cmd == "START_AUDIO")
                    else:
                        await live_manager.forward_command_to_agent(device_id, payload)
                except Exception:
                    pass
    except (WebSocketDisconnect, Exception):
        pass
    finally:
        await live_manager.unregister_viewer(device_id, websocket)


@router.get("/api/v1/live/available")
async def get_live_available_agents():
    """Returns list of device IDs currently connected to the live stream socket."""
    return {"connected_device_ids": list(live_manager.get_connected_agent_ids())}

"""
Connection manager for live screen streaming relay between client agents and viewer dashboards.
"""
from __future__ import annotations

import json
from typing import Dict, Set, Optional
from fastapi import WebSocket
import asyncio
import logging

logger = logging.getLogger("emp_backend.live_stream")

class LiveStreamManager:
    def __init__(self):
        # device_id (str) -> agent WebSocket
        self._agents: Dict[str, WebSocket] = {}
        # device_id (str) -> set of viewer WebSockets
        self._viewers: Dict[str, Set[WebSocket]] = {}
        # device_id (str) -> set of unmuted viewer WebSockets receiving audio
        self._audio_viewers: Dict[str, Set[WebSocket]] = {}
        # device_id (str) -> {"status": str, "message": str, "updated_at": str}
        self._update_statuses: Dict[str, dict] = {}
        # lock for thread-safe state modification
        self._lock = asyncio.Lock()

    async def register_agent(self, device_id: str, websocket: WebSocket):
        from datetime import datetime, timezone
        await websocket.accept()
        async with self._lock:
            self._agents[device_id] = websocket
            # If this agent just restarted from an update, mark update as completed
            if self._update_statuses.get(device_id, {}).get("status") in ("sent", "downloading", "installing"):
                self._update_statuses[device_id] = {
                    "status": "completed",
                    "message": "Agent updated and reconnected.",
                    "updated_at": datetime.now(timezone.utc).isoformat(),
                }
            # If viewers are already waiting for this device, immediately request stream
            has_viewers = len(self._viewers.get(device_id, set())) > 0
        
        logger.info(f"Agent connected to live stream hub: {device_id} (viewers waiting: {has_viewers})")
        if has_viewers:
            await self._notify_agent(device_id, {"command": "START_STREAM", "fps": 30, "quality": 55})

    async def set_update_status(self, device_id: str, status: str, message: str = "") -> None:
        from datetime import datetime, timezone
        async with self._lock:
            self._update_statuses[device_id] = {
                "status": status,
                "message": message,
                "updated_at": datetime.now(timezone.utc).isoformat(),
            }

    async def get_update_statuses(self, device_ids: list[str]) -> Dict[str, dict]:
        async with self._lock:
            return {
                did: self._update_statuses[did]
                for did in device_ids
                if did in self._update_statuses
            }

    async def broadcast_agent_command(self, device_ids: list[str], payload: dict) -> int:
        """Send a JSON command to all specified devices currently connected on the live WebSocket."""
        from datetime import datetime, timezone
        msg = json.dumps(payload)
        async with self._lock:
            targets = [
                (did, self._agents[did])
                for did in device_ids
                if did in self._agents
            ]
        sent = 0
        is_update = payload.get("command") == "UPDATE_AGENT"
        for did, ws in targets:
            try:
                await ws.send_text(msg)
                sent += 1
                if is_update:
                    async with self._lock:
                        self._update_statuses[did] = {
                            "status": "sent",
                            "message": "Update command delivered to agent.",
                            "updated_at": datetime.now(timezone.utc).isoformat(),
                        }
            except Exception as e:
                logger.warning(f"Failed to send command to agent {did}: {e}")
                if is_update:
                    async with self._lock:
                        self._update_statuses[did] = {
                            "status": "failed",
                            "message": f"Failed to send command: {e}",
                            "updated_at": datetime.now(timezone.utc).isoformat(),
                        }
        return sent

    async def unregister_agent(self, device_id: str, websocket: WebSocket):
        async with self._lock:
            if self._agents.get(device_id) == websocket:
                del self._agents[device_id]
                viewers = list(self._viewers.get(device_id, set()))
            else:
                viewers = []
        
        logger.info(f"Agent disconnected from live stream hub: {device_id}")
        # Notify all waiting viewers that agent disconnected
        disconnect_msg = json.dumps({"event": "agent_disconnected", "device_id": device_id})
        for viewer in viewers:
            try:
                await viewer.send_text(disconnect_msg)
            except Exception:
                pass

    async def register_viewer(self, device_id: str, websocket: WebSocket):
        await websocket.accept()
        should_start = False
        async with self._lock:
            if device_id not in self._viewers:
                self._viewers[device_id] = set()
            self._viewers[device_id].add(websocket)
            # If this is the first viewer and agent is online, command agent to start
            if len(self._viewers[device_id]) == 1 and device_id in self._agents:
                should_start = True
            is_agent_online = device_id in self._agents

        logger.info(f"Viewer joined live stream for device {device_id} (agent online: {is_agent_online})")
        
        # Inform viewer about agent presence
        await websocket.send_text(json.dumps({
            "event": "status",
            "agent_online": is_agent_online,
            "device_id": device_id
        }))

        if should_start:
            await self._notify_agent(device_id, {"command": "START_STREAM", "fps": 30, "quality": 55})

    async def forward_command_to_agent(self, device_id: str, payload: dict):
        """Forward a control command (such as SET_FPS or CONFIG) from a viewer to the target agent."""
        await self._notify_agent(device_id, payload)

    async def set_viewer_audio(self, device_id: str, websocket: WebSocket, enabled: bool):
        """Track per-viewer audio unmute state and toggle agent audio streaming on demand."""
        cmd_to_send = None
        async with self._lock:
            if enabled:
                if device_id not in self._audio_viewers:
                    self._audio_viewers[device_id] = set()
                was_empty = len(self._audio_viewers[device_id]) == 0
                self._audio_viewers[device_id].add(websocket)
                if was_empty and device_id in self._agents:
                    cmd_to_send = {"command": "START_AUDIO"}
            else:
                if device_id in self._audio_viewers:
                    self._audio_viewers[device_id].discard(websocket)
                    if len(self._audio_viewers[device_id]) == 0:
                        del self._audio_viewers[device_id]
                        if device_id in self._agents:
                            cmd_to_send = {"command": "STOP_AUDIO"}
        if cmd_to_send:
            await self._notify_agent(device_id, cmd_to_send)

    async def relay_text_to_viewers(self, device_id: str, text: str):
        """Relay a JSON text event (e.g. audio_activity) to all connected viewers of device_id."""
        async with self._lock:
            viewers = list(self._viewers.get(device_id, set()))
        for viewer in viewers:
            try:
                await viewer.send_text(text)
            except Exception:
                pass

    async def unregister_viewer(self, device_id: str, websocket: WebSocket):
        should_stop = False
        should_stop_audio = False
        async with self._lock:
            if device_id in self._viewers:
                self._viewers[device_id].discard(websocket)
                if len(self._viewers[device_id]) == 0:
                    del self._viewers[device_id]
                    should_stop = device_id in self._agents
            if device_id in self._audio_viewers:
                self._audio_viewers[device_id].discard(websocket)
                if len(self._audio_viewers[device_id]) == 0:
                    del self._audio_viewers[device_id]
                    should_stop_audio = (not should_stop) and (device_id in self._agents)

        logger.info(f"Viewer left live stream for device {device_id} (remaining viewers: {len(self._viewers.get(device_id, set()))})")
        if should_stop:
            await self._notify_agent(device_id, {"command": "STOP_STREAM"})
        elif should_stop_audio:
            await self._notify_agent(device_id, {"command": "STOP_AUDIO"})

    async def relay_frame_from_agent(self, device_id: str, data: bytes):
        """Relay binary video (JPEG) to all viewers, or AUD0 audio frames only to unmuted viewers."""
        is_audio = len(data) >= 4 and data[:4] == b"AUD0"
        async with self._lock:
            if is_audio:
                viewers = list(self._audio_viewers.get(device_id, set()))
            else:
                viewers = list(self._viewers.get(device_id, set()))

        dead_viewers = []
        for viewer in viewers:
            try:
                await viewer.send_bytes(data)
            except Exception:
                dead_viewers.append(viewer)

        if dead_viewers:
            async with self._lock:
                for dv in dead_viewers:
                    if device_id in self._viewers:
                        self._viewers[device_id].discard(dv)
                    if device_id in self._audio_viewers:
                        self._audio_viewers[device_id].discard(dv)

    async def is_agent_streaming_available(self, device_id: str) -> bool:
        async with self._lock:
            return device_id in self._agents

    def get_connected_agent_ids(self) -> Set[str]:
        return set(self._agents.keys())

    async def _notify_agent(self, device_id: str, payload: dict):
        agent_ws: Optional[WebSocket] = None
        async with self._lock:
            agent_ws = self._agents.get(device_id)

        if agent_ws:
            try:
                await agent_ws.send_text(json.dumps(payload))
            except Exception as e:
                logger.error(f"Failed to send command to agent {device_id}: {e}")

live_manager = LiveStreamManager()

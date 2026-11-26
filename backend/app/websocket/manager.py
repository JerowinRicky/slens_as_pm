"""
WebSocket connection manager for real-time dashboard updates.
Clients connect via JWT, then receive server-push events for:
  - Device online/offline state changes
  - New alerts
  - Live heartbeat metrics
"""
from __future__ import annotations

import json
from collections import defaultdict
from typing import Dict, List
from fastapi import WebSocket
import asyncio


class ConnectionManager:
    def __init__(self):
        # Map organization_id -> list of connected WebSocket clients
        self._org_connections: Dict[str, List[WebSocket]] = defaultdict(list)
        self._lock = asyncio.Lock()

    async def connect(self, websocket: WebSocket, org_id: str):
        await websocket.accept()
        async with self._lock:
            self._org_connections[org_id].append(websocket)

    async def disconnect(self, websocket: WebSocket, org_id: str):
        async with self._lock:
            try:
                self._org_connections[org_id].remove(websocket)
            except ValueError:
                pass

    async def broadcast_to_org(self, org_id: str, event_type: str, payload: dict):
        """Send a JSON event to all dashboard clients of an organization."""
        message = json.dumps({"event": event_type, "data": payload})
        dead_sockets: List[WebSocket] = []

        async with self._lock:
            connections = list(self._org_connections.get(org_id, []))

        for ws in connections:
            try:
                await ws.send_text(message)
            except Exception:
                dead_sockets.append(ws)

        # Cleanup dead connections
        if dead_sockets:
            async with self._lock:
                for dead in dead_sockets:
                    try:
                        self._org_connections[org_id].remove(dead)
                    except ValueError:
                        pass

    def connection_count(self, org_id: str) -> int:
        return len(self._org_connections.get(org_id, []))


# Singleton instance
manager = ConnectionManager()

# EMP Agent — Installation & Workflow Guide

> **Employee Monitoring Platform (EMP) — Rust Agent v1.0.0**  
> Runs invisibly in the background on Windows endpoints. No console window. Logs saved to disk.

---

## Table of Contents

1. [System Requirements](#1-system-requirements)
2. [Pre-Installation Checklist](#2-pre-installation-checklist)
3. [Installation Steps](#3-installation-steps)
4. [Configuration Reference](#4-configuration-reference)
5. [How the Agent Works (Full Workflow)](#5-how-the-agent-works-full-workflow)
6. [Startup Behavior](#6-startup-behavior)
7. [Log File Location](#7-log-file-location)
8. [Uninstallation](#8-uninstallation)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. System Requirements

| Item | Requirement |
|---|---|
| **OS** | Windows 10 / Windows 11 (64-bit) |
| **RAM** | 50 MB free (agent footprint) |
| **Disk** | 100 MB free (for logs + SQLite cache) |
| **Network** | HTTP/HTTPS access to the backend server |
| **Privileges** | Standard user (no admin required) |

---

## 2. Pre-Installation Checklist

Before deploying the agent on a client machine, ensure:

- [ ] The backend server is running and reachable on the network
- [ ] You know the backend URL (e.g. `http://192.168.1.6:8000`)
- [ ] The `EMP` folder is ready with both `emp-agent.exe` and `config.json`

---

## 3. Installation Steps

### Step 1 — Copy the EMP Folder to the Client Machine

Copy the entire `EMP\` folder to a permanent location on the client machine.

**Recommended path:**
```
C:\Program Files\EMPAgent\
```

The folder must contain exactly:
```
EMPAgent\
├── emp-agent.exe       ← The monitoring agent binary
└── config.json         ← Agent configuration file
```

---

### Step 2 — Edit `config.json`

Open `config.json` in Notepad and set the `backend_url` to point to your server:

```json
{
  "backend_url": "http://192.168.1.6:8000",
  "enrollment_token": "",
  "mac_address": "",
  "update_interval_seconds": 60,
  "idle_threshold_seconds": 300,
  "capture_screenshots": true,
  "screenshot_interval_seconds": 300,
  "ws_bridge_port": 5005
}
```

**Key fields:**

| Field | Description |
|---|---|
| `backend_url` | Full URL of the EMP backend server |
| `enrollment_token` | Leave **empty** — device will self-enroll automatically |
| `mac_address` | Leave **empty** — auto-detected on first run |
| `update_interval_seconds` | How often (seconds) logs are synced to server |
| `idle_threshold_seconds` | Seconds of inactivity before marking user idle |
| `capture_screenshots` | Enable/disable screenshot capture |
| `screenshot_interval_seconds` | Seconds between each screenshot |
| `ws_bridge_port` | Local port for Chrome Extension bridge (default: 5005) |

> **Note:** `device_id` is **not** in the initial config. It is automatically written by the agent after first successful enrollment.

---

### Step 3 — Run the Agent Once (First-Time Setup)

Double-click `emp-agent.exe` once. You will not see any window — it runs silently.

On first run, the agent:
1. Detects the MAC address and writes it to `config.json`
2. Sends a registration request to the backend
3. Saves the assigned `device_id` to `config.json`
4. Registers itself in the Windows startup registry automatically

The device will appear as **Pending** in the admin dashboard.

---

### Step 4 — Approve the Device in the Dashboard

Log into the admin dashboard and navigate to **Devices**.

1. Find the newly registered device (status: `Pending`)
2. Click the **ⓘ Info** icon to open the device details
3. Select a **Monitoring Policy** from the dropdown
4. Click **Approve Device**

Once approved, the agent will begin full monitoring on next heartbeat (within 60 seconds).

---

### Step 5 — Verify Automatic Startup

The agent registers itself in the Windows Registry Run key on first launch:

```
HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run
  EMPAgent = "C:\Program Files\EMPAgent\emp-agent.exe"
```

From this point forward, the agent starts **automatically and invisibly** whenever the user logs into Windows. No action required by the user.

---

## 4. Configuration Reference

### `config.json` — Full Field Reference

```json
{
  "backend_url": "http://<SERVER_IP>:<PORT>",
  "enrollment_token": "",
  "device_id": "<auto-filled after enrollment>",
  "mac_address": "<auto-filled on first run>",
  "update_interval_seconds": 60,
  "idle_threshold_seconds": 300,
  "capture_screenshots": true,
  "screenshot_interval_seconds": 300,
  "ws_bridge_port": 5005
}
```

> If `config.json` is missing entirely, the agent creates one with default values automatically.

---

## 5. How the Agent Works (Full Workflow)

```
┌──────────────────────────────────────────────────────────────────┐
│                    emp-agent.exe launches                         │
│            (invisible — no console window)                        │
└───────────────────────────┬──────────────────────────────────────┘
                            │
                            ▼
              ┌─────────────────────────┐
              │  Set working directory  │
              │  to exe folder          │
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │  Register in Windows    │
              │  startup registry       │
              │  (HKCU Run key)         │
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │  Initialise file logger │
              │  C:\ProgramData\        │
              │  EMPAgent\logs\         │
              │  emp-agent.log          │
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │  Load config.json       │
              │  (creates default if    │
              │  missing)               │
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │  Open SQLite cache      │
              │  agent_cache.db         │
              │  (offline log buffer)   │
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │  Collect system info:   │
              │  hostname, OS, CPU,     │
              │  RAM, MAC, username     │
              └────────────┬────────────┘
                           │
                    ┌──────┴──────┐
                    │ device_id   │
                    │ in config?  │
                    └──────┬──────┘
              NO ◄──────────┘──────────► YES
               │                          │
               ▼                          │
  ┌─────────────────────────┐             │
  │  POST /devices/register │             │
  │  (auto-enroll if no     │             │
  │  token; status=Pending) │             │
  │  Retry every 10s        │             │
  └────────────┬────────────┘             │
               │                          │
               ▼                          │
  ┌─────────────────────────┐             │
  │  Save device_id to      │             │
  │  config.json            │             │
  └────────────┬────────────┘             │
               │                          │
               └──────────┬───────────────┘
                          │
                          ▼
             ┌─────────────────────────┐
             │  POST /devices/token    │
             │  Authenticate agent     │
             │  (JWT issued by server) │
             │  Retry every 15s        │
             │  if status ≠ Approved   │
             └────────────┬────────────┘
                          │
                          ▼
             ┌─────────────────────────┐
             │  GET /policies/         │
             │  device-config          │
             │  Fetch monitoring rules │
             └────────────┬────────────┘
                          │
           ┌──────────────┼──────────────┐
           │              │              │
           ▼              ▼              ▼
  ┌──────────────┐ ┌───────────┐ ┌──────────────────┐
  │ Task A       │ │ Task B    │ │ Task C            │
  │ Browser WS   │ │ SQLite    │ │ Heartbeat         │
  │ Bridge       │ │ Sync      │ │ Transmitter       │
  │ Port 5005    │ │ Worker    │ │ Every 60s         │
  └──────────────┘ └───────────┘ └──────────────────┘
           │              │              │
           └──────────────┼──────────────┘
                          │
                          ▼
             ┌─────────────────────────┐
             │  Task D: Main Event     │
             │  Loop (1s tick)         │
             │  - Idle detection       │
             │  - Window tracking      │
             │  - Screenshot capture   │
             └─────────────────────────┘
```

### Task A — Browser WebSocket Bridge
- Listens on `ws://127.0.0.1:5005`
- The Chrome Extension connects here and sends visited URL + tab metadata
- Data is cached to SQLite as `browser` type logs
- Synced to server by Task B

### Task B — SQLite Sync Worker
- Runs every `update_interval_seconds` (default: 60s)
- Reads unsynchronised logs from `agent_cache.db`
- POSTs batches to:
  - `POST /tracking/app-logs`
  - `POST /tracking/browser-logs`
  - `POST /tracking/idle-logs`
- Marks logs as synced after successful upload

### Task C — Heartbeat Transmitter
- Runs every **60 seconds**
- Uses `sysinfo` to read live CPU and RAM usage
- POSTs to `POST /tracking/heartbeat`:
  ```json
  { "cpu_usage": 23.5, "ram_usage": 61.2, "disk_usage": 0.0, "active_user": "JOHN", "network_ip": "127.0.0.1" }
  ```
- Backend updates the device's `is_online = true` and `last_seen_at`

### Task D — Main Event Loop (1-second tick)

#### Idle Detection
- Calls `GetLastInputInfo` (Windows API) to measure keyboard/mouse inactivity
- If idle time ≥ `idle_threshold_seconds`: flushes the current window log, enters idle state
- When user returns: logs the idle period with start/end times

#### Active Window Tracking
- Calls `GetForegroundWindow` → `GetWindowText` → `GetWindowThreadProcessId` → reads exe path
- Compares current window to previous tick
- When window changes: saves an app log entry with duration to SQLite

#### Screenshot Capture
- Fires every `screenshot_interval_seconds` (default: 300s)
- Only when user is active (not idle)
- Captures desktop via GDI `BitBlt`, encodes as JPEG (quality 75)
- Uploads via `POST /tracking/screenshot` (multipart form)

---

## 6. Startup Behavior

The agent writes the following registry key on every launch:

```
Key:   HKCU\Software\Microsoft\Windows\CurrentVersion\Run
Name:  EMPAgent
Value: "C:\Program Files\EMPAgent\emp-agent.exe"
```

- Runs automatically at **user login** (not system boot)
- Executes in the **user's desktop session** (required for window tracking and screenshots)
- **No console window** — compiled with `windows_subsystem = "windows"`
- Closing File Explorer, Task Manager closing the process is the only way to stop it

---

## 7. Log File Location

All agent activity is written to:

```
C:\ProgramData\EMPAgent\logs\emp-agent.log
```

The folder is **created automatically** on first run. Logs are appended across restarts.

**Sample log output:**
```
2026-08-06 05:43:00 INFO  emp_agent > === EMPAgent started. Log file: C:\ProgramData\EMPAgent\logs\emp-agent.log ===
2026-08-06 05:43:00 INFO  emp_agent > Host inventory compiled — Hostname: DESKTOP-ABC, OS: Windows
2026-08-06 05:43:01 INFO  emp_agent > Enrollment successful! Device ID: c61bb966-64bf-482d-b915-fa1ce9b4499c
2026-08-06 05:43:02 INFO  emp_agent > Agent authenticated successfully.
2026-08-06 05:43:02 INFO  emp_agent > Main event loop tracking started.
2026-08-06 05:44:02 ERROR emp_agent > Heartbeat failed: connection refused
```

---

## 8. Uninstallation

### Remove startup entry:
```powershell
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v EMPAgent /f
```

### Delete agent files:
```powershell
Remove-Item -Recurse -Force "C:\Program Files\EMPAgent"
```

### Remove log folder:
```powershell
Remove-Item -Recurse -Force "C:\ProgramData\EMPAgent"
```

---

## 9. Troubleshooting

| Problem | Cause | Solution |
|---|---|---|
| Agent not appearing in dashboard | Backend unreachable | Check `backend_url` in `config.json` |
| Device stuck as `Pending` | Not approved by admin | Log into dashboard → Devices → Approve |
| No data after approval | Auth retry in progress | Wait 60–90 seconds, check log file |
| Screenshots not uploading | Policy has screenshots disabled | Check assigned policy in dashboard |
| Log file not created | `C:\ProgramData` write permission | Run once as administrator first time |
| Agent disappears from startup | Registry key removed | Re-run `emp-agent.exe` once to re-register |

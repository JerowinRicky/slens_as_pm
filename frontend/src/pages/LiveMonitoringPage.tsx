import { useEffect, useState, useRef, useCallback } from 'react';
import {
  Box, Typography, Card, Chip, IconButton, Tooltip,
  Button, Skeleton, Select, MenuItem, FormControl, InputLabel,
  Dialog, DialogTitle, DialogContent, DialogActions,
  TextField, InputAdornment, Alert, Avatar, Pagination
} from '@mui/material';
import {
  Videocam, PlayArrow, Stop, Refresh, Fullscreen, FullscreenExit,
  Computer, Speed, Memory, Search, FiberManualRecord, Close, OpenInFull,
  VolumeUp, VolumeOff
} from '@mui/icons-material';
import {
  getDevices, getTeams, isDeviceOnline,
  type Device, type Team
} from '../services/empApi';

const BASE_URL = import.meta.env.VITE_API_URL || 'http://localhost:8000';
const PAGE_SIZE = 4;

const getWsUrl = (path: string): string => {
  const token = localStorage.getItem('access_token') || '';
  let wsProto = 'ws:';
  let host = 'localhost:8000';

  try {
    const url = new URL(BASE_URL);
    wsProto = url.protocol === 'https:' ? 'wss:' : 'ws:';
    host = url.host;
  } catch {
    // fallback default
  }
  return `${wsProto}//${host}${path}?token=${encodeURIComponent(token)}`;
};

const isAudioPacket = (buf: ArrayBuffer): boolean => {
  if (buf.byteLength <= 4) return false;
  const view = new Uint8Array(buf, 0, 4);
  return view[0] === 0x41 && view[1] === 0x55 && view[2] === 0x44 && view[3] === 0x30; // "AUD0"
};

const playPcmAudioChunk = (
  ctx: AudioContext,
  nextTimeRef: { current: number },
  buf: ArrayBuffer
) => {
  if (ctx.state === 'suspended') {
    void ctx.resume();
  }
  const pcmBytes = buf.slice(4);
  const int16 = new Int16Array(pcmBytes);
  if (int16.length === 0) return;

  const audioBuf = ctx.createBuffer(1, int16.length, 16000);
  const channel = audioBuf.getChannelData(0);
  for (let i = 0; i < int16.length; i += 1) {
    channel[i] = int16[i] / 32768;
  }

  const src = ctx.createBufferSource();
  src.buffer = audioBuf;
  src.connect(ctx.destination);

  const now = ctx.currentTime;
  if (nextTimeRef.current < now || nextTimeRef.current > now + 0.5) {
    nextTimeRef.current = now + 0.04;
  }
  src.start(nextTimeRef.current);
  nextTimeRef.current += audioBuf.duration;
};

export default function LiveMonitoringPage() {
  const [devices, setDevices] = useState<Device[]>([]);
  const [teams, setTeams] = useState<Team[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedTeamFilter, setSelectedTeamFilter] = useState<string>('all');
  const [statusFilter, setStatusFilter] = useState<'all' | 'online' | 'offline'>('all');
  const [page, setPage] = useState<number>(1);
  const [gridFps, setGridFps] = useState<number>(10);

  // Expanded theater modal state (when clicking expand on any live tile)
  const [activeDevice, setActiveDevice] = useState<Device | null>(null);
  const [isStreaming, setIsStreaming] = useState(false);
  const [streamError, setStreamError] = useState<string | null>(null);
  const [fpsCounter, setFpsCounter] = useState<number>(0);
  const [latencyMs, setLatencyMs] = useState<number>(0);
  const [streamFps, setStreamFps] = useState<number>(30);
  const [isFullscreen, setIsFullscreen] = useState(false);

  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const wsRef = useRef<WebSocket | null>(null);
  const frameCountRef = useRef<number>(0);
  const fpsTimerRef = useRef<ReturnType<typeof setInterval> | null>(null);
  const modalContainerRef = useRef<HTMLDivElement | null>(null);

  const handleFpsChange = (newFps: number) => {
    setStreamFps(newFps);
    if (wsRef.current && wsRef.current.readyState === WebSocket.OPEN) {
      wsRef.current.send(JSON.stringify({ command: 'SET_FPS', fps: newFps }));
    }
  };

  const loadData = useCallback(async () => {
    try {
      setLoading(true);
      const [devRes, teamRes] = await Promise.all([
        getDevices(),
        getTeams().catch(() => ({ data: [] as Team[] })),
      ]);
      setDevices(Array.isArray(devRes.data) ? devRes.data : []);
      setTeams(Array.isArray(teamRes.data) ? teamRes.data : []);
    } catch (err) {
      console.error('Failed to load devices/teams:', err);
      setDevices([]);
      setTeams([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadData();
    const interval = setInterval(() => {
      getDevices()
        .then((res) => {
          if (Array.isArray(res.data)) {
            setDevices(res.data);
          }
        })
        .catch(() => {});
    }, 15000);
    return () => clearInterval(interval);
  }, [loadData]);

  // Reset pagination to page 1 whenever filters change
  useEffect(() => {
    setPage(1);
  }, [selectedTeamFilter, statusFilter, searchQuery]);

  // Clean up modal WebSocket
  const [modalAudioPlaying, setModalAudioPlaying] = useState(false);
  const [modalAudioUnmuted, setModalAudioUnmuted] = useState(false);
  const modalAudioUnmutedRef = useRef(false);
  modalAudioUnmutedRef.current = modalAudioUnmuted;
  const modalAudioCtxRef = useRef<AudioContext | null>(null);
  const modalNextAudioTimeRef = useRef<number>(0);

  const stopModalAudio = useCallback(() => {
    setModalAudioUnmuted(false);
    setModalAudioPlaying(false);
    if (modalAudioCtxRef.current) {
      void modalAudioCtxRef.current.close();
      modalAudioCtxRef.current = null;
    }
    modalNextAudioTimeRef.current = 0;
  }, []);

  const toggleModalAudio = useCallback(() => {
    const next = !modalAudioUnmutedRef.current;
    if (next) {
      if (!modalAudioCtxRef.current) {
        modalAudioCtxRef.current = new AudioContext();
      }
      if (modalAudioCtxRef.current.state === 'suspended') {
        void modalAudioCtxRef.current.resume();
      }
    }
    setModalAudioUnmuted(next);
    if (wsRef.current && wsRef.current.readyState === WebSocket.OPEN) {
      wsRef.current.send(JSON.stringify({ command: next ? 'START_AUDIO' : 'STOP_AUDIO' }));
    }
  }, []);

  const stopStream = useCallback(() => {
    if (wsRef.current) {
      wsRef.current.close();
      wsRef.current = null;
    }
    if (fpsTimerRef.current) {
      clearInterval(fpsTimerRef.current);
      fpsTimerRef.current = null;
    }
    stopModalAudio();
    setIsStreaming(false);
    setFpsCounter(0);
    setStreamError(null);
  }, [stopModalAudio]);

  const startStream = useCallback((device: Device) => {
    stopStream();
    setActiveDevice(device);
    setStreamError(null);
    setIsStreaming(true);

    const wsUrl = getWsUrl(`/ws/live/viewer/${device.id}`);
    const ws = new WebSocket(wsUrl);
    wsRef.current = ws;
    ws.binaryType = 'arraybuffer';

    let lastFrameTime = performance.now();
    let isDecoding = false;
    frameCountRef.current = 0;

    fpsTimerRef.current = setInterval(() => {
      setFpsCounter(frameCountRef.current);
      frameCountRef.current = 0;
    }, 1000);

    ws.onopen = () => {
      setStreamError(null);
      ws.send(JSON.stringify({ command: 'SET_FPS', fps: streamFps }));
    };

    ws.onmessage = (event) => {
      if (typeof event.data === 'string') {
        try {
          const msg = JSON.parse(event.data);
          if (msg.event === 'agent_disconnected') {
            setStreamError('Agent disconnected or went offline.');
            setIsStreaming(false);
            setModalAudioPlaying(false);
          } else if (msg.event === 'status' && !msg.agent_online) {
            setStreamError('Agent is not currently connected to the live stream socket. Waiting for client to connect...');
          } else if (msg.event === 'audio_activity') {
            setModalAudioPlaying(Boolean(msg.active));
          }
        } catch {
          // Ignore
        }
        return;
      }

      if (event.data instanceof ArrayBuffer) {
        if (isAudioPacket(event.data)) {
          if (modalAudioUnmutedRef.current && modalAudioCtxRef.current) {
            playPcmAudioChunk(modalAudioCtxRef.current, modalNextAudioTimeRef, event.data);
          }
          return;
        }
        const now = performance.now();
        if (lastFrameTime > 0) {
          setLatencyMs(Math.round(now - lastFrameTime));
        }
        lastFrameTime = now;
        frameCountRef.current += 1;

        if (isDecoding) return;
        isDecoding = true;
        const blob = new Blob([event.data], { type: 'image/jpeg' });
        createImageBitmap(blob)
          .then((bitmap) => {
            const canvas = canvasRef.current;
            if (canvas) {
              if (canvas.width !== bitmap.width || canvas.height !== bitmap.height) {
                canvas.width = bitmap.width;
                canvas.height = bitmap.height;
              }
              const ctx = canvas.getContext('2d', { alpha: false });
              if (ctx) {
                ctx.drawImage(bitmap, 0, 0);
              }
            }
            bitmap.close();
          })
          .catch((err) => {
            console.warn('Frame render error:', err);
          })
          .finally(() => {
            isDecoding = false;
          });
      }
    };

    ws.onerror = (e) => {
      console.error('Live stream WS error:', e);
      setStreamError('Failed to establish WebSocket stream connection.');
    };

    ws.onclose = () => {
      setIsStreaming(false);
    };
  }, [stopStream, streamFps]);

  useEffect(() => {
    return () => {
      stopStream();
    };
  }, [stopStream]);

  const handleCloseModal = () => {
    stopStream();
    setActiveDevice(null);
    if (isFullscreen) {
      if (document.exitFullscreen) document.exitFullscreen().catch(() => {});
      setIsFullscreen(false);
    }
  };

  const toggleFullscreen = () => {
    if (!modalContainerRef.current) return;
    if (!document.fullscreenElement) {
      modalContainerRef.current.requestFullscreen().then(() => setIsFullscreen(true)).catch(() => {});
    } else {
      document.exitFullscreen().then(() => setIsFullscreen(false)).catch(() => {});
    }
  };

  const safeDevices = Array.isArray(devices) ? devices : [];

  // Team device counts for dropdown (unfiltered by team so dropdown shows accurate counts)
  const teamCounts = new Map<string, number>();
  let unassignedTotal = 0;
  safeDevices.forEach((dev) => {
    if (dev.team_id) {
      teamCounts.set(dev.team_id, (teamCounts.get(dev.team_id) || 0) + 1);
    } else {
      unassignedTotal += 1;
    }
  });

  // Apply team, status, and search filters; sort online endpoints first so live feeds show on page 1
  const filteredDevices = safeDevices
    .filter((dev) => {
      if (selectedTeamFilter === 'unassigned') {
        if (dev.team_id) return false;
      } else if (selectedTeamFilter !== 'all') {
        if (dev.team_id !== selectedTeamFilter) return false;
      }

      const isOnline = isDeviceOnline(dev.status_state);
      if (statusFilter === 'online' && !isOnline) return false;
      if (statusFilter === 'offline' && isOnline) return false;

      const q = searchQuery.trim().toLowerCase();
      if (!q) return true;

      return (
        dev.hostname.toLowerCase().includes(q) ||
        (dev.custom_user_name && dev.custom_user_name.toLowerCase().includes(q)) ||
        (dev.status_state?.current_user && dev.status_state.current_user.toLowerCase().includes(q)) ||
        (dev.team_name && dev.team_name.toLowerCase().includes(q)) ||
        (dev.status_state?.public_ip && dev.status_state.public_ip.includes(q))
      );
    })
    .sort((a, b) => {
      const aOnline = isDeviceOnline(a.status_state) ? 1 : 0;
      const bOnline = isDeviceOnline(b.status_state) ? 1 : 0;
      if (aOnline !== bOnline) return bOnline - aOnline;
      const aName = (a.custom_user_name || a.hostname).toLowerCase();
      const bName = (b.custom_user_name || b.hostname).toLowerCase();
      return aName.localeCompare(bName);
    });

  const totalCount = safeDevices.length;
  const onlineCount = safeDevices.filter((d) => isDeviceOnline(d.status_state)).length;
  const offlineCount = totalCount - onlineCount;

  const totalPages = Math.max(1, Math.ceil(filteredDevices.length / PAGE_SIZE));
  const currentPage = Math.min(page, totalPages);
  const startIndex = (currentPage - 1) * PAGE_SIZE;
  const pagedDevices = filteredDevices.slice(startIndex, startIndex + PAGE_SIZE);
  const showingFrom = filteredDevices.length === 0 ? 0 : startIndex + 1;
  const showingTo = startIndex + pagedDevices.length;

  return (
    <Box
      sx={{
        position: 'relative',
        height: { xs: 'auto', md: 'calc(100vh - 34px)' },
        display: 'flex',
        flexDirection: 'column',
        gap: 1,
        overflow: { xs: 'visible', md: 'hidden' },
      }}
    >
      {/* Compact Header Bar */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1, flexShrink: 0 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <Typography
            variant="h6"
            sx={{
              fontWeight: 700,
              letterSpacing: '-0.01em',
              color: '#0F172A',
              display: 'flex',
              alignItems: 'center',
              gap: 0.75,
              fontSize: '1.05rem',
            }}
          >
            <Videocam fontSize="small" sx={{ color: '#2563EB' }} />
            Live Screen Monitoring
          </Typography>
        </Box>

        <Button
          variant="outlined"
          size="small"
          startIcon={<Refresh fontSize="small" />}
          onClick={loadData}
          sx={{
            height: 30,
            fontSize: '0.72rem',
            fontWeight: 600,
            textTransform: 'none',
            color: '#334155',
            bgcolor: '#ffffff',
            borderColor: '#E2E8F0',
            '&:hover': {
              borderColor: '#CBD5E1',
              bgcolor: '#F8FAFC'
            }
          }}
        >
          Refresh Feeds
        </Button>
      </Box>

      {/* Filter, Team, and Grid FPS Toolbar */}
      <Card sx={{ px: 1.25, py: 0.85, bgcolor: '#ffffff', border: '1px solid #E2E8F0', borderRadius: 2, flexShrink: 0 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1 }}>
          {/* Left: Search & Status Filter Pills */}
          <Box sx={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 1, flex: 1, minWidth: 240 }}>
            <TextField
              size="small"
              placeholder="Search hostname, user, team, or IP..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              slotProps={{
                input: {
                  startAdornment: (
                    <InputAdornment position="start">
                      <Search sx={{ color: '#94A3B8', fontSize: 17 }} />
                    </InputAdornment>
                  ),
                  sx: { height: 30, fontSize: '0.74rem' }
                },
              }}
              sx={{ width: { xs: '100%', sm: 230 } }}
            />

            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <Chip
                label="All"
                size="small"
                onClick={() => setStatusFilter('all')}
                sx={{
                  height: 24,
                  fontSize: '0.67rem',
                  fontWeight: 600,
                  cursor: 'pointer',
                  bgcolor: statusFilter === 'all' ? '#2563EB' : '#F1F5F9',
                  color: statusFilter === 'all' ? '#ffffff' : '#475569',
                  '&:hover': { bgcolor: statusFilter === 'all' ? '#1D4ED8' : '#E2E8F0' }
                }}
              />
              <Chip
                icon={<FiberManualRecord sx={{ fontSize: 9, color: statusFilter === 'online' ? '#ffffff !important' : '#10B981 !important' }} />}
                label={`Online (${onlineCount})`}
                size="small"
                onClick={() => setStatusFilter('online')}
                sx={{
                  height: 24,
                  fontSize: '0.67rem',
                  fontWeight: 600,
                  cursor: 'pointer',
                  bgcolor: statusFilter === 'online' ? '#10B981' : 'rgba(16,185,129,0.08)',
                  color: statusFilter === 'online' ? '#ffffff' : '#10B981',
                  '&:hover': { bgcolor: statusFilter === 'online' ? '#059669' : 'rgba(16,185,129,0.15)' }
                }}
              />
              <Chip
                label={`Offline (${offlineCount})`}
                size="small"
                onClick={() => setStatusFilter('offline')}
                sx={{
                  height: 24,
                  fontSize: '0.67rem',
                  fontWeight: 600,
                  cursor: 'pointer',
                  bgcolor: statusFilter === 'offline' ? '#64748B' : 'rgba(100,116,139,0.08)',
                  color: statusFilter === 'offline' ? '#ffffff' : '#64748B',
                  '&:hover': { bgcolor: statusFilter === 'offline' ? '#475569' : 'rgba(100,116,139,0.15)' }
                }}
              />
            </Box>
          </Box>

          {/* Right: Grid FPS + Team Select Dropdown */}
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, flexWrap: 'wrap' }}>
            <FormControl size="small" sx={{ minWidth: 105 }}>
              <InputLabel id="grid-fps-label" sx={{ fontSize: '0.74rem' }}>Grid FPS</InputLabel>
              <Select
                labelId="grid-fps-label"
                value={gridFps}
                label="Grid FPS"
                onChange={(e) => setGridFps(Number(e.target.value))}
                sx={{ height: 30, fontSize: '0.74rem' }}
              >
                {[5, 10, 15, 30].map((val) => (
                  <MenuItem key={val} value={val} sx={{ fontSize: '0.74rem' }}>
                    {val} FPS
                  </MenuItem>
                ))}
              </Select>
            </FormControl>

            <FormControl size="small" sx={{ minWidth: 185 }}>
              <InputLabel id="team-filter-label" sx={{ fontSize: '0.74rem' }}>Filter by Team</InputLabel>
              <Select
                labelId="team-filter-label"
                value={selectedTeamFilter}
                label="Filter by Team"
                onChange={(e) => setSelectedTeamFilter(e.target.value)}
                sx={{ height: 30, fontSize: '0.74rem' }}
              >
                <MenuItem value="all" sx={{ fontSize: '0.74rem' }}>
                  All Teams ({safeDevices.length})
                </MenuItem>
                {teams.map((t) => (
                  <MenuItem key={t.id} value={t.id} sx={{ fontSize: '0.74rem' }}>
                    {t.name} ({teamCounts.get(t.id) || 0})
                  </MenuItem>
                ))}
                <MenuItem value="unassigned" sx={{ fontSize: '0.74rem' }}>
                  Unassigned ({unassignedTotal})
                </MenuItem>
              </Select>
            </FormControl>
          </Box>
        </Box>
      </Card>

      {/* Main CCTV 2x2 Viewport Area (fills remaining height without page scroll) */}
      {loading ? (
        <Box
          sx={{
            flex: 1,
            minHeight: 0,
            display: 'grid',
            gridTemplateColumns: { xs: '1fr', md: 'repeat(2, minmax(0, 1fr))' },
            gridTemplateRows: { xs: 'auto', md: 'repeat(2, minmax(0, 1fr))' },
            gap: 0,
          }}
        >
          {[1, 2, 3, 4].map((i) => (
            <Card key={i} sx={{ p: 1, bgcolor: '#0B1120', border: '1px solid #FFFFFF', borderRadius: 0, boxShadow: 'none', display: 'flex', flexDirection: 'column', minHeight: { xs: 240, md: 0 } }}>
              <Skeleton variant="text" width="45%" height={20} sx={{ bgcolor: '#1E293B', mb: 0.75 }} />
              <Skeleton variant="rectangular" sx={{ flex: 1, width: '100%', bgcolor: '#0F172A' }} />
            </Card>
          ))}
        </Box>
      ) : filteredDevices.length === 0 ? (
        <Card sx={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', p: 4, textAlign: 'center', border: '1px solid #E2E8F0', borderRadius: 0, boxShadow: 'none' }}>
          <Videocam sx={{ fontSize: 42, color: '#CBD5E1', mb: 1 }} />
          <Typography variant="subtitle1" sx={{ color: '#0F172A', fontWeight: 700 }}>
            {safeDevices.length === 0 ? 'No Enrolled Endpoints Found' : 'No Matching Devices Found'}
          </Typography>
          <Typography variant="caption" sx={{ color: '#94A3B8', display: 'block', mt: 0.5 }}>
            {safeDevices.length === 0
              ? 'Deploy the agent executable from Agent Config to enable live screen monitoring.'
              : 'Try switching the team filter, status filter, or search query.'}
          </Typography>
        </Card>
      ) : (
        <>
          {/* 2x2 CCTV Wall Grid (4 cameras per page, non-scrolling, no gap) */}
          <Box
            sx={{
              flex: 1,
              minHeight: 0,
              display: 'grid',
              gridTemplateColumns: { xs: '1fr', md: 'repeat(2, minmax(0, 1fr))' },
              gridTemplateRows: { xs: 'auto', md: 'repeat(2, minmax(0, 1fr))' },
              gap: 0,
            }}
          >
            {pagedDevices.map((device, idx) => (
              <LiveScreenTile
                key={device.id}
                channelNumber={startIndex + idx + 1}
                device={device}
                targetFps={gridFps}
                pausedByModal={activeDevice?.id === device.id}
                onExpand={() => startStream(device)}
              />
            ))}

            {/* Empty CCTV slots when current page has fewer than 4 feeds */}
            {Array.from({ length: Math.max(0, PAGE_SIZE - pagedDevices.length) }).map((_, emptyIdx) => (
              <Box
                key={`empty-slot-${emptyIdx}`}
                sx={{
                  display: { xs: 'none', md: 'flex' },
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  borderRadius: 0,
                  bgcolor: '#070B14',
                  border: '1px solid #FFFFFF',
                  color: '#475569',
                  minHeight: 0,
                }}
              >
                <Typography sx={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: 1, textTransform: 'uppercase', color: '#475569' }}>
                  CH {String(startIndex + pagedDevices.length + emptyIdx + 1).padStart(2, '0')} • NO SIGNAL
                </Typography>
                <Typography sx={{ fontSize: '0.64rem', color: '#334155', mt: 0.25 }}>
                  Empty channel slot
                </Typography>
              </Box>
            ))}
          </Box>

          {/* Compact Pagination Footer */}
          <Card sx={{ px: 1.5, py: 0.65, border: '1px solid #E2E8F0', borderRadius: 2, bgcolor: '#ffffff', flexShrink: 0 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1 }}>
              <Typography variant="caption" sx={{ color: '#64748B', fontWeight: 600, fontSize: '0.72rem' }}>
                Showing <strong>{showingFrom}–{showingTo}</strong> of <strong>{filteredDevices.length}</strong> device{filteredDevices.length === 1 ? '' : 's'}
                {selectedTeamFilter !== 'all' && (
                  <> in <strong>{selectedTeamFilter === 'unassigned' ? 'Unassigned' : (teams.find(t => t.id === selectedTeamFilter)?.name || 'Selected Team')}</strong></>
                )}
              </Typography>

              <Pagination
                count={totalPages}
                page={currentPage}
                onChange={(_, value) => setPage(value)}
                color="primary"
                size="small"
                shape="rounded"
                showFirstButton
                showLastButton
              />
            </Box>
          </Card>
        </>
      )}

      {/* Expanded Live Stream Theater Modal */}
      <Dialog
        open={Boolean(activeDevice)}
        onClose={handleCloseModal}
        maxWidth="lg"
        fullWidth
        slotProps={{
          paper: {
            sx: {
              borderRadius: 2,
              bgcolor: '#0B132B',
              color: '#F8FAFC',
              overflow: 'hidden',
              boxShadow: '0 25px 50px -12px rgba(0, 0, 0, 0.6)',
              border: '1px solid rgba(255,255,255,0.08)'
            }
          }
        }}
      >
        <div ref={modalContainerRef} style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
          <DialogTitle
            sx={{
              p: 1.5,
              px: 2,
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              borderBottom: '1px solid rgba(255,255,255,0.08)',
              bgcolor: '#0B132B'
            }}
          >
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.25 }}>
              <FiberManualRecord
                sx={{
                  color: isStreaming ? '#EF4444' : '#64748B',
                  fontSize: 12,
                  animation: isStreaming ? 'pulse 1.5s infinite' : 'none',
                  '@keyframes pulse': {
                    '0%': { opacity: 1 },
                    '50%': { opacity: 0.4 },
                    '100%': { opacity: 1 }
                  }
                }}
              />
              <Box>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#F8FAFC', lineHeight: 1.2 }}>
                  {activeDevice?.custom_user_name || activeDevice?.status_state?.current_user || activeDevice?.hostname}
                </Typography>
                <Typography variant="caption" sx={{ color: '#94A3B8', fontSize: '0.64rem' }}>
                  {activeDevice?.hostname} • {activeDevice?.status_state?.public_ip || 'No IP'} • {activeDevice?.team_name || 'No Team'}
                </Typography>
              </Box>
            </Box>

            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              {isStreaming && (
                <>
                  <Chip
                    label={`${fpsCounter} FPS • ${latencyMs}ms`}
                    size="small"
                    sx={{
                      height: 22,
                      bgcolor: 'rgba(16, 185, 129, 0.15)',
                      color: '#34D399',
                      fontWeight: 700,
                      fontSize: '0.68rem',
                      border: '1px solid rgba(16, 185, 129, 0.3)'
                    }}
                  />
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, bgcolor: 'rgba(255,255,255,0.06)', borderRadius: 1, p: '2px 4px' }}>
                    {[30, 15, 5].map((fpsVal) => (
                      <Chip
                        key={fpsVal}
                        label={`${fpsVal} FPS`}
                        size="small"
                        onClick={() => handleFpsChange(fpsVal)}
                        sx={{
                          height: 20,
                          fontSize: '0.64rem',
                          fontWeight: 700,
                          cursor: 'pointer',
                          bgcolor: streamFps === fpsVal ? '#2563EB' : 'transparent',
                          color: streamFps === fpsVal ? '#FFFFFF' : '#94A3B8',
                          border: streamFps === fpsVal ? '1px solid #3B82F6' : 'none',
                          '&:hover': { bgcolor: streamFps === fpsVal ? '#1D4ED8' : 'rgba(255,255,255,0.1)' }
                        }}
                      />
                    ))}
                  </Box>
                  <Tooltip
                    title={
                      modalAudioUnmuted
                        ? 'Mute device audio'
                        : modalAudioPlaying
                          ? 'Audio playing — click to unmute'
                          : 'Unmute device audio'
                    }
                  >
                    <IconButton
                      onClick={toggleModalAudio}
                      size="small"
                      sx={{
                        color: modalAudioUnmuted ? '#60A5FA' : modalAudioPlaying ? '#10B981' : '#94A3B8',
                        bgcolor: modalAudioUnmuted
                          ? 'rgba(59, 130, 246, 0.18)'
                          : modalAudioPlaying
                            ? 'rgba(16, 185, 129, 0.18)'
                            : 'rgba(255,255,255,0.06)',
                        '&:hover': { color: '#FFF' },
                        p: 0.5,
                      }}
                    >
                      {modalAudioUnmuted ? <VolumeUp fontSize="small" /> : <VolumeOff fontSize="small" />}
                    </IconButton>
                  </Tooltip>
                </>
              )}

              <Tooltip title={isFullscreen ? 'Exit Fullscreen' : 'Fullscreen'}>
                <IconButton onClick={toggleFullscreen} size="small" sx={{ color: '#94A3B8', '&:hover': { color: '#FFF' }, p: 0.5 }}>
                  {isFullscreen ? <FullscreenExit fontSize="small" /> : <Fullscreen fontSize="small" />}
                </IconButton>
              </Tooltip>

              <Tooltip title="Close Viewer">
                <IconButton onClick={handleCloseModal} size="small" sx={{ color: '#94A3B8', '&:hover': { color: '#FFF' }, p: 0.5 }}>
                  <Close fontSize="small" />
                </IconButton>
              </Tooltip>
            </Box>
          </DialogTitle>

          <DialogContent
            sx={{
              p: 0,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              minHeight: 520,
              bgcolor: '#030712',
              position: 'relative'
            }}
          >
            {streamError && (
              <Alert
                severity="warning"
                sx={{
                  position: 'absolute',
                  top: 16,
                  left: 16,
                  right: 16,
                  zIndex: 10,
                  bgcolor: 'rgba(245, 158, 11, 0.15)',
                  color: '#FBBF24',
                  border: '1px solid rgba(245, 158, 11, 0.3)',
                  backdropFilter: 'blur(8px)',
                  fontSize: '0.75rem'
                }}
              >
                {streamError}
              </Alert>
            )}

            <canvas
              ref={canvasRef}
              style={{
                maxWidth: '100%',
                maxHeight: isFullscreen ? '100vh' : '72vh',
                objectFit: 'contain',
                display: 'block',
                margin: 'auto'
              }}
            />

            {!isStreaming && !streamError && (
              <Box sx={{ textAlign: 'center', p: 4 }}>
                <Videocam sx={{ fontSize: 48, color: '#1E293B', mb: 1 }} />
                <Typography variant="body2" sx={{ color: '#94A3B8', fontSize: '0.78rem' }}>
                  Establishing secure WebSocket stream...
                </Typography>
              </Box>
            )}
          </DialogContent>

          <DialogActions
            sx={{
              p: 1.25,
              px: 2,
              borderTop: '1px solid rgba(255,255,255,0.08)',
              bgcolor: '#0B132B',
              justifyContent: 'space-between'
            }}
          >
            <Box sx={{ display: 'flex', gap: 2, alignItems: 'center' }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                <Speed sx={{ fontSize: 14, color: '#64748B' }} />
                <Typography variant="caption" sx={{ color: '#94A3B8', fontSize: '0.68rem' }}>
                  CPU: <strong style={{ color: '#F8FAFC' }}>{activeDevice?.status_state?.cpu_usage_percent?.toFixed(0) || 0}%</strong>
                </Typography>
              </Box>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                <Memory sx={{ fontSize: 14, color: '#64748B' }} />
                <Typography variant="caption" sx={{ color: '#94A3B8', fontSize: '0.68rem' }}>
                  RAM: <strong style={{ color: '#F8FAFC' }}>{activeDevice?.status_state?.ram_usage_percent?.toFixed(0) || 0}%</strong>
                </Typography>
              </Box>
            </Box>

            <Box sx={{ display: 'flex', gap: 1 }}>
              {isStreaming ? (
                <Button
                  variant="outlined"
                  color="error"
                  size="small"
                  startIcon={<Stop fontSize="small" />}
                  onClick={stopStream}
                  sx={{ height: 28, fontSize: '0.7rem', textTransform: 'none', fontWeight: 600 }}
                >
                  Pause Stream
                </Button>
              ) : (
                <Button
                  variant="contained"
                  size="small"
                  startIcon={<PlayArrow fontSize="small" />}
                  onClick={() => activeDevice && startStream(activeDevice)}
                  sx={{ height: 28, fontSize: '0.7rem', textTransform: 'none', fontWeight: 600, bgcolor: '#2563EB', '&:hover': { bgcolor: '#1D4ED8' } }}
                >
                  Resume Stream
                </Button>
              )}
            </Box>
          </DialogActions>
        </div>
      </Dialog>
    </Box>
  );
}

// ─────────────────────────────────────────────────────────────
// Sub-component: Auto-Streaming Live Screen Tile (4-up grid)
// ─────────────────────────────────────────────────────────────

interface LiveScreenTileProps {
  channelNumber: number;
  device: Device;
  targetFps: number;
  pausedByModal: boolean;
  onExpand: () => void;
}

function LiveScreenTile({ channelNumber, device, targetFps, pausedByModal, onExpand }: LiveScreenTileProps) {
  const online = isDeviceOnline(device.status_state);
  const displayName = device.custom_user_name || device.status_state?.current_user || device.hostname;

  const [manualPaused, setManualPaused] = useState(false);
  const [hasFrame, setHasFrame] = useState(false);
  const [agentOnline, setAgentOnline] = useState<boolean>(online);
  const [liveFps, setLiveFps] = useState<number>(0);
  const [tileError, setTileError] = useState<string | null>(null);
  const [audioPlaying, setAudioPlaying] = useState(false);
  const [audioUnmuted, setAudioUnmuted] = useState(false);

  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const wsRef = useRef<WebSocket | null>(null);
  const frameCountRef = useRef<number>(0);
  const targetFpsRef = useRef<number>(targetFps);
  targetFpsRef.current = targetFps;
  const audioUnmutedRef = useRef(false);
  audioUnmutedRef.current = audioUnmuted;
  const audioCtxRef = useRef<AudioContext | null>(null);
  const nextAudioTimeRef = useRef<number>(0);

  const toggleTileAudio = useCallback(() => {
    const next = !audioUnmutedRef.current;
    if (next) {
      if (!audioCtxRef.current) {
        audioCtxRef.current = new AudioContext();
      }
      if (audioCtxRef.current.state === 'suspended') {
        void audioCtxRef.current.resume();
      }
    } else if (audioCtxRef.current) {
      void audioCtxRef.current.close();
      audioCtxRef.current = null;
      nextAudioTimeRef.current = 0;
    }
    setAudioUnmuted(next);
    if (wsRef.current && wsRef.current.readyState === WebSocket.OPEN) {
      wsRef.current.send(JSON.stringify({ command: next ? 'START_AUDIO' : 'STOP_AUDIO' }));
    }
  }, []);

  const canStream = online && !manualPaused && !pausedByModal;

  useEffect(() => {
    if (wsRef.current && wsRef.current.readyState === WebSocket.OPEN) {
      wsRef.current.send(JSON.stringify({ command: 'SET_FPS', fps: targetFps }));
    }
  }, [targetFps]);

  useEffect(() => {
    if (!canStream) {
      if (wsRef.current) {
        wsRef.current.close();
        wsRef.current = null;
      }
      if (audioCtxRef.current) {
        void audioCtxRef.current.close();
        audioCtxRef.current = null;
        nextAudioTimeRef.current = 0;
      }
      setAudioUnmuted(false);
      setAudioPlaying(false);
      setLiveFps(0);
      return;
    }

    let cancelled = false;
    let isDecoding = false;
    setTileError(null);
    setHasFrame(false);
    frameCountRef.current = 0;

    const ws = new WebSocket(getWsUrl(`/ws/live/viewer/${device.id}`));
    wsRef.current = ws;
    ws.binaryType = 'arraybuffer';

    const fpsTimer = setInterval(() => {
      if (!cancelled) {
        setLiveFps(frameCountRef.current);
        frameCountRef.current = 0;
      }
    }, 1000);

    ws.onopen = () => {
      if (cancelled) {
        ws.close();
        return;
      }
      setTileError(null);
      ws.send(JSON.stringify({ command: 'SET_FPS', fps: targetFpsRef.current }));
    };

    ws.onmessage = (event) => {
      if (cancelled) return;

      if (typeof event.data === 'string') {
        try {
          const msg = JSON.parse(event.data);
          if (msg.event === 'agent_disconnected') {
            setAgentOnline(false);
            setHasFrame(false);
            setAudioPlaying(false);
            setTileError('Agent live socket disconnected.');
          } else if (msg.event === 'status') {
            setAgentOnline(Boolean(msg.agent_online));
            if (!msg.agent_online) {
              setTileError('Waiting for agent stream socket...');
              setAudioPlaying(false);
            } else {
              setTileError(null);
            }
          } else if (msg.event === 'audio_activity') {
            setAudioPlaying(Boolean(msg.active));
          }
        } catch {
          // Ignore
        }
        return;
      }

      if (event.data instanceof ArrayBuffer) {
        if (isAudioPacket(event.data)) {
          if (audioUnmutedRef.current && audioCtxRef.current) {
            playPcmAudioChunk(audioCtxRef.current, nextAudioTimeRef, event.data);
          }
          return;
        }
        frameCountRef.current += 1;
        setAgentOnline(true);
        setTileError(null);

        if (isDecoding) return;
        isDecoding = true;
        const blob = new Blob([event.data], { type: 'image/jpeg' });
        createImageBitmap(blob)
          .then((bitmap) => {
            if (cancelled) {
              bitmap.close();
              return;
            }
            const canvas = canvasRef.current;
            if (canvas) {
              if (canvas.width !== bitmap.width || canvas.height !== bitmap.height) {
                canvas.width = bitmap.width;
                canvas.height = bitmap.height;
              }
              const ctx = canvas.getContext('2d', { alpha: false });
              if (ctx) {
                ctx.drawImage(bitmap, 0, 0);
              }
            }
            bitmap.close();
            setHasFrame(true);
          })
          .catch(() => {})
          .finally(() => {
            isDecoding = false;
          });
      }
    };

    ws.onerror = () => {
      if (!cancelled) {
        setTileError('Stream connection error.');
      }
    };

    ws.onclose = () => {
      if (!cancelled) {
        setLiveFps(0);
      }
    };

    return () => {
      cancelled = true;
      clearInterval(fpsTimer);
      if (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING) {
        ws.close();
      }
      if (wsRef.current === ws) {
        wsRef.current = null;
      }
    };
  }, [device.id, canStream]);

  return (
    <Card
      sx={{
        height: { xs: 280, md: '100%' },
        minHeight: 0,
        borderRadius: 0,
        border: '1px solid #FFFFFF',
        bgcolor: '#0B1120',
        overflow: 'hidden',
        display: 'flex',
        flexDirection: 'column',
        boxShadow: 'none',
      }}
    >
      {/* CCTV Channel Header Bar */}
      <Box sx={{ px: 1.25, py: 0.55, display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderBottom: '1px solid #1E293B', bgcolor: '#0F172A', flexShrink: 0, gap: 1 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.85, minWidth: 0 }}>
          <Chip
            label={`CH ${String(channelNumber).padStart(2, '0')}`}
            size="small"
            sx={{
              height: 18,
              fontSize: '0.58rem',
              fontWeight: 800,
              letterSpacing: 0.4,
              bgcolor: online ? 'rgba(37, 99, 235, 0.22)' : 'rgba(100, 116, 139, 0.18)',
              color: online ? '#93C5FD' : '#94A3B8',
              borderRadius: 1,
              flexShrink: 0,
              '& .MuiChip-label': { px: 0.7 }
            }}
          />
          <Avatar
            sx={{
              width: 22,
              height: 22,
              bgcolor: online ? 'rgba(16, 185, 129, 0.15)' : 'rgba(100, 116, 139, 0.15)',
              color: online ? '#34D399' : '#64748B',
              flexShrink: 0
            }}
          >
            <Computer sx={{ fontSize: 13 }} />
          </Avatar>
          <Box sx={{ minWidth: 0, display: 'flex', alignItems: 'baseline', gap: 0.75 }}>
            <Typography variant="subtitle2" noWrap sx={{ fontWeight: 700, color: '#F8FAFC', fontSize: '0.76rem', lineHeight: 1.2 }}>
              {displayName}
            </Typography>
            <Typography variant="caption" noWrap sx={{ color: '#94A3B8', fontSize: '0.62rem' }}>
              {device.hostname} • {device.team_name || 'Unassigned'}
            </Typography>
          </Box>
        </Box>

        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.35, flexShrink: 0 }}>
          <Chip
            icon={
              <FiberManualRecord
                sx={{
                  fontSize: '8px !important',
                  color: hasFrame && canStream ? '#EF4444 !important' : online ? '#10B981 !important' : '#64748B !important',
                }}
              />
            }
            label={
              !online
                ? 'Offline'
                : manualPaused
                  ? 'Paused'
                  : hasFrame
                    ? `LIVE • ${liveFps} FPS`
                    : 'Connecting'
            }
            size="small"
            sx={{
              height: 19,
              fontSize: '0.6rem',
              fontWeight: 700,
              bgcolor: !online
                ? 'rgba(100, 116, 139, 0.18)'
                : hasFrame && canStream
                  ? 'rgba(239, 68, 68, 0.18)'
                  : 'rgba(16, 185, 129, 0.16)',
              color: !online ? '#94A3B8' : hasFrame && canStream ? '#FCA5A5' : '#34D399',
            }}
          />

          <Tooltip
            title={
              !online
                ? 'Device offline'
                : audioUnmuted
                  ? 'Mute audio'
                  : audioPlaying
                    ? 'Audio playing — click to unmute'
                    : 'Unmute audio'
            }
          >
            <span>
              <IconButton
                size="small"
                disabled={!online || !canStream}
                onClick={toggleTileAudio}
                sx={{
                  p: 0.3,
                  color: !online
                    ? '#475569'
                    : audioUnmuted
                      ? '#60A5FA'
                      : audioPlaying
                        ? '#10B981'
                        : '#94A3B8',
                  bgcolor: audioPlaying && !audioUnmuted && online ? 'rgba(16, 185, 129, 0.16)' : 'transparent',
                  '&:hover': { color: '#FFFFFF' },
                }}
              >
                {audioUnmuted ? <VolumeUp sx={{ fontSize: 15 }} /> : <VolumeOff sx={{ fontSize: 15 }} />}
              </IconButton>
            </span>
          </Tooltip>

          {online && (
            <Tooltip title={manualPaused ? 'Resume live preview' : 'Pause live preview'}>
              <IconButton
                size="small"
                onClick={() => setManualPaused((prev) => !prev)}
                sx={{ p: 0.3, color: manualPaused ? '#60A5FA' : '#94A3B8', '&:hover': { color: '#FFFFFF' } }}
              >
                {manualPaused ? <PlayArrow sx={{ fontSize: 15 }} /> : <Stop sx={{ fontSize: 15 }} />}
              </IconButton>
            </Tooltip>
          )}

          <Tooltip title="Expand Full Screen View">
            <IconButton
              size="small"
              onClick={onExpand}
              disabled={!online && device.status !== 'Approved'}
              sx={{ p: 0.3, color: '#60A5FA', '&:hover': { color: '#93C5FD' } }}
            >
              <OpenInFull sx={{ fontSize: 14 }} />
            </IconButton>
          </Tooltip>
        </Box>
      </Box>

      {/* Live Screen Canvas Viewport (flex-1 scales inside CCTV quadrant) */}
      <Box
        onClick={() => (online || device.status === 'Approved') && onExpand()}
        sx={{
          position: 'relative',
          flex: 1,
          minHeight: 0,
          width: '100%',
          bgcolor: '#030712',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          overflow: 'hidden',
          cursor: online ? 'pointer' : 'default',
        }}
      >
        <canvas
          ref={canvasRef}
          style={{
            width: '100%',
            height: '100%',
            objectFit: 'contain',
            display: hasFrame && canStream ? 'block' : 'none',
          }}
        />

        {(!hasFrame || !canStream) && (
          <Box sx={{ textAlign: 'center', px: 2 }}>
            <Videocam sx={{ fontSize: 28, color: online ? '#334155' : '#1E293B', mb: 0.5 }} />
            <Typography variant="caption" sx={{ color: '#94A3B8', display: 'block', fontSize: '0.68rem', fontWeight: 600 }}>
              {!online
                ? 'Device is currently offline'
                : pausedByModal
                  ? 'Viewing in expanded window...'
                  : manualPaused
                    ? 'Live preview paused'
                    : tileError || (agentOnline ? 'Starting live stream...' : 'Waiting for agent stream...')}
            </Typography>
          </Box>
        )}
      </Box>

      {/* Slim CCTV Telemetry Strip */}
      <Box sx={{ px: 1.25, py: 0.35, display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 1, bgcolor: '#0F172A', borderTop: '1px solid #1E293B', flexShrink: 0 }}>
        <Typography variant="caption" noWrap sx={{ color: '#94A3B8', fontSize: '0.62rem' }}>
          IP: <strong style={{ color: '#E2E8F0' }}>{device.status_state?.public_ip || 'N/A'}</strong> • {device.os_family}
        </Typography>
        <Typography variant="caption" sx={{ color: '#94A3B8', fontSize: '0.62rem', flexShrink: 0 }}>
          CPU: <strong style={{ color: '#E2E8F0' }}>{device.status_state?.cpu_usage_percent !== undefined ? `${device.status_state.cpu_usage_percent.toFixed(0)}%` : '—'}</strong> • RAM:{' '}
          <strong style={{ color: '#E2E8F0' }}>{device.status_state?.ram_usage_percent !== undefined ? `${device.status_state.ram_usage_percent.toFixed(0)}%` : '—'}</strong>
        </Typography>
      </Box>
    </Card>
  );
}

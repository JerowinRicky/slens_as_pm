import { useEffect, useState, useRef, useCallback } from 'react';
import {
  Box, Typography, Card, CardContent, Grid, Chip, IconButton, Tooltip,
  Button, Skeleton, Select, MenuItem, FormControl, InputLabel,
  Dialog, DialogTitle, DialogContent, DialogActions,
  TextField, InputAdornment, Alert, Divider, Avatar
} from '@mui/material';
import {
  Videocam, PlayArrow, Stop, Refresh, Fullscreen, FullscreenExit,
  Computer, Group, Person, Speed, Memory, Search,
  FiberManualRecord, Close, CheckCircle, Sensors, Layers, Dns
} from '@mui/icons-material';
import {
  getDevices, getTeams, isDeviceOnline,
  type Device, type Team
} from '../services/empApi';
import LoadingOverlay from '../components/LoadingOverlay';

const BASE_URL = import.meta.env.VITE_API_URL || 'http://localhost:8000';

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

export default function LiveMonitoringPage() {
  const [devices, setDevices] = useState<Device[]>([]);
  const [teams, setTeams] = useState<Team[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedTeamFilter, setSelectedTeamFilter] = useState<string>('all');
  const [statusFilter, setStatusFilter] = useState<'all' | 'online' | 'offline'>('all');

  // Currently viewing device modal / stream state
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
  const fpsTimerRef = useRef<any>(null);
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
      // Background poll for device online states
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

  // Clean up WebSocket when modal closes or activeDevice changes
  const stopStream = useCallback(() => {
    if (wsRef.current) {
      wsRef.current.close();
      wsRef.current = null;
    }
    if (fpsTimerRef.current) {
      clearInterval(fpsTimerRef.current);
      fpsTimerRef.current = null;
    }
    setIsStreaming(false);
    setFpsCounter(0);
    setStreamError(null);
  }, []);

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
    frameCountRef.current = 0;

    fpsTimerRef.current = setInterval(() => {
      setFpsCounter(frameCountRef.current);
      frameCountRef.current = 0;
    }, 1000);

    ws.onopen = () => {
      setStreamError(null);
    };

    ws.onmessage = (event) => {
      if (typeof event.data === 'string') {
        try {
          const msg = JSON.parse(event.data);
          if (msg.event === 'agent_disconnected') {
            setStreamError('Agent disconnected or went offline.');
            setIsStreaming(false);
          } else if (msg.event === 'status' && !msg.agent_online) {
            setStreamError('Agent is not currently connected to the live stream socket. Waiting for client to connect...');
          }
        } catch {
          // Ignore
        }
        return;
      }

      // Binary JPEG image frame received
      if (event.data instanceof ArrayBuffer) {
        const now = performance.now();
        if (lastFrameTime > 0) {
          setLatencyMs(Math.round(now - lastFrameTime));
        }
        lastFrameTime = now;
        frameCountRef.current += 1;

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

  // Group devices by team
  const teamMap = new Map<string, Device[]>();
  const unassignedDevices: Device[] = [];
  const safeDevices = Array.isArray(devices) ? devices : [];

  safeDevices.forEach((dev) => {
    const isOnline = isDeviceOnline(dev.status_state);

    // Apply status filter
    if (statusFilter === 'online' && !isOnline) return;
    if (statusFilter === 'offline' && isOnline) return;

    // Apply search query
    const matchesSearch =
      dev.hostname.toLowerCase().includes(searchQuery.toLowerCase()) ||
      (dev.custom_user_name && dev.custom_user_name.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (dev.status_state?.current_user && dev.status_state.current_user.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (dev.status_state?.public_ip && dev.status_state.public_ip.includes(searchQuery));

    if (!matchesSearch) return;

    if (dev.team_id) {
      if (!teamMap.has(dev.team_id)) {
        teamMap.set(dev.team_id, []);
      }
      teamMap.get(dev.team_id)!.push(dev);
    } else {
      unassignedDevices.push(dev);
    }
  });

  // Filter groups according to selectedTeamFilter
  const visibleTeams = teams.filter((t) => {
    if (selectedTeamFilter === 'all') return true;
    if (selectedTeamFilter === 'unassigned') return false;
    return t.id === selectedTeamFilter;
  });

  const showUnassigned = selectedTeamFilter === 'all' || selectedTeamFilter === 'unassigned';

  const totalCount = safeDevices.length;
  const onlineCount = safeDevices.filter((d) => isDeviceOnline(d.status_state)).length;
  const offlineCount = totalCount - onlineCount;

  return (
    <Box sx={{ p: 0.5, position: 'relative', minHeight: loading ? '80vh' : undefined }}>
      {loading && <LoadingOverlay message="Connecting to live monitoring feeds..." />}

      {/* Header Bar */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5, flexWrap: 'wrap', gap: 1 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <Typography
            variant="h6"
            sx={{
              fontWeight: 700,
              letterSpacing: '-0.01em',
              color: '#13368A',
              display: 'flex',
              alignItems: 'center',
              gap: 1
            }}
          >
            <Videocam fontSize="small" sx={{ color: '#13368A' }} />
            Live Screen Monitoring
          </Typography>
          <Chip
            label={`${onlineCount} Online`}
            size="small"
            icon={<FiberManualRecord sx={{ fontSize: 10, color: '#10B981 !important' }} />}
            sx={{
              height: 20,
              fontSize: '0.62rem',
              fontWeight: 700,
              bgcolor: 'rgba(16, 185, 129, 0.08)',
              color: '#10B981',
              border: '1px solid rgba(16, 185, 129, 0.2)'
            }}
          />
        </Box>

        <Button
          variant="outlined"
          size="small"
          startIcon={<Refresh fontSize="small" />}
          onClick={loadData}
          sx={{
            height: 32,
            fontSize: '0.72rem',
            fontWeight: 600,
            textTransform: 'none',
            color: '#13368A',
            borderColor: 'rgba(19, 54, 138, 0.25)',
            '&:hover': {
              borderColor: '#13368A',
              bgcolor: 'rgba(19, 54, 138, 0.04)'
            }
          }}
        >
          Refresh Feeds
        </Button>
      </Box>

      {/* 4 Overview Stat Cards */}
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        {/* Stat 1: Online */}
        <Grid size={{ xs: 12, sm: 6, md: 3 }}>
          <Card sx={{ bgcolor: '#ffffff', border: '1px solid rgba(19, 54, 138, 0.08)', borderRadius: 1.5 }}>
            <CardContent sx={{ p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                <Typography variant="caption" sx={{ color: '#64748B', fontWeight: 600, fontSize: '0.68rem', textTransform: 'uppercase', letterSpacing: 0.5 }}>
                  Live Online
                </Typography>
                <Box sx={{ width: 24, height: 24, borderRadius: 1, bgcolor: 'rgba(16,185,129,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <FiberManualRecord sx={{ color: '#10B981', fontSize: 12 }} />
                </Box>
              </Box>
              <Typography variant="h5" sx={{ fontWeight: 700, color: '#10B981', mb: 0.25 }}>
                {onlineCount}
              </Typography>
              <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>
                Endpoints ready for instant stream
              </Typography>
            </CardContent>
          </Card>
        </Grid>

        {/* Stat 2: Offline */}
        <Grid size={{ xs: 12, sm: 6, md: 3 }}>
          <Card sx={{ bgcolor: '#ffffff', border: '1px solid rgba(19, 54, 138, 0.08)', borderRadius: 1.5 }}>
            <CardContent sx={{ p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                <Typography variant="caption" sx={{ color: '#64748B', fontWeight: 600, fontSize: '0.68rem', textTransform: 'uppercase', letterSpacing: 0.5 }}>
                  Offline Clients
                </Typography>
                <Box sx={{ width: 24, height: 24, borderRadius: 1, bgcolor: 'rgba(100,116,139,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Computer sx={{ color: '#64748B', fontSize: 14 }} />
                </Box>
              </Box>
              <Typography variant="h5" sx={{ fontWeight: 700, color: '#64748B', mb: 0.25 }}>
                {offlineCount}
              </Typography>
              <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>
                Inactive or machine powered off
              </Typography>
            </CardContent>
          </Card>
        </Grid>

        {/* Stat 3: Assigned Teams */}
        <Grid size={{ xs: 12, sm: 6, md: 3 }}>
          <Card sx={{ bgcolor: '#ffffff', border: '1px solid rgba(19, 54, 138, 0.08)', borderRadius: 1.5 }}>
            <CardContent sx={{ p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                <Typography variant="caption" sx={{ color: '#64748B', fontWeight: 600, fontSize: '0.68rem', textTransform: 'uppercase', letterSpacing: 0.5 }}>
                  Active Teams
                </Typography>
                <Box sx={{ width: 24, height: 24, borderRadius: 1, bgcolor: 'rgba(19,54,138,0.08)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Group sx={{ color: '#13368A', fontSize: 14 }} />
                </Box>
              </Box>
              <Typography variant="h5" sx={{ fontWeight: 700, color: '#13368A', mb: 0.25 }}>
                {teams.length}
              </Typography>
              <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>
                Organized departmental groups
              </Typography>
            </CardContent>
          </Card>
        </Grid>

        {/* Stat 4: Stream Engine */}
        <Grid size={{ xs: 12, sm: 6, md: 3 }}>
          <Card sx={{ bgcolor: '#ffffff', border: '1px solid rgba(19, 54, 138, 0.08)', borderRadius: 1.5 }}>
            <CardContent sx={{ p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                <Typography variant="caption" sx={{ color: '#64748B', fontWeight: 600, fontSize: '0.68rem', textTransform: 'uppercase', letterSpacing: 0.5 }}>
                  Stream Protocol
                </Typography>
                <Box sx={{ width: 24, height: 24, borderRadius: 1, bgcolor: 'rgba(139,92,246,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Speed sx={{ color: '#8B5CF6', fontSize: 14 }} />
                </Box>
              </Box>
              <Typography variant="h5" sx={{ fontWeight: 700, color: '#8B5CF6', mb: 0.25 }}>
                30 FPS
              </Typography>
              <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>
                Ultra low-latency WebSocket feed
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Filter and Search Toolbar */}
      <Card sx={{ p: 1.25, mb: 1.5, bgcolor: '#ffffff', border: '1px solid rgba(19, 54, 138, 0.08)', borderRadius: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1.5 }}>
          {/* Left: Search & Filter Pills */}
          <Box sx={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 1, flex: 1, minWidth: 280 }}>
            <TextField
              size="small"
              placeholder="Search hostname, user, or IP..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              slotProps={{
                input: {
                  startAdornment: (
                    <InputAdornment position="start">
                      <Search sx={{ color: '#94A3B8', fontSize: 18 }} />
                    </InputAdornment>
                  ),
                  sx: { height: 32, fontSize: '0.75rem' }
                },
              }}
              sx={{ width: { xs: '100%', sm: 260 } }}
            />

            {/* Quick Status Chips */}
            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <Chip
                label="All"
                size="small"
                onClick={() => setStatusFilter('all')}
                sx={{
                  height: 26,
                  fontSize: '0.68rem',
                  fontWeight: 600,
                  cursor: 'pointer',
                  bgcolor: statusFilter === 'all' ? '#13368A' : 'rgba(19,54,138,0.05)',
                  color: statusFilter === 'all' ? '#ffffff' : '#475569',
                  '&:hover': { bgcolor: statusFilter === 'all' ? '#0D2766' : 'rgba(19,54,138,0.1)' }
                }}
              />
              <Chip
                icon={<FiberManualRecord sx={{ fontSize: 9, color: statusFilter === 'online' ? '#ffffff !important' : '#10B981 !important' }} />}
                label={`Online (${onlineCount})`}
                size="small"
                onClick={() => setStatusFilter('online')}
                sx={{
                  height: 26,
                  fontSize: '0.68rem',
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
                  height: 26,
                  fontSize: '0.68rem',
                  fontWeight: 600,
                  cursor: 'pointer',
                  bgcolor: statusFilter === 'offline' ? '#64748B' : 'rgba(100,116,139,0.08)',
                  color: statusFilter === 'offline' ? '#ffffff' : '#64748B',
                  '&:hover': { bgcolor: statusFilter === 'offline' ? '#475569' : 'rgba(100,116,139,0.15)' }
                }}
              />
            </Box>
          </Box>

          {/* Right: Team Select Dropdown */}
          <FormControl size="small" sx={{ minWidth: 180 }}>
            <InputLabel id="team-filter-label" sx={{ fontSize: '0.75rem' }}>Filter by Team</InputLabel>
            <Select
              labelId="team-filter-label"
              value={selectedTeamFilter}
              label="Filter by Team"
              onChange={(e) => setSelectedTeamFilter(e.target.value)}
              sx={{ height: 32, fontSize: '0.75rem' }}
            >
              <MenuItem value="all" sx={{ fontSize: '0.75rem' }}>
                All Teams & Groups
              </MenuItem>
              {teams.map((t) => (
                <MenuItem key={t.id} value={t.id} sx={{ fontSize: '0.75rem' }}>
                  {t.name} ({teamMap.get(t.id)?.length || 0})
                </MenuItem>
              ))}
              <MenuItem value="unassigned" sx={{ fontSize: '0.75rem' }}>
                Unassigned ({unassignedDevices.length})
              </MenuItem>
            </Select>
          </FormControl>
        </Box>
      </Card>

      {/* Loading Skeletons */}
      {loading ? (
        <Grid container spacing={1.5}>
          {[1, 2, 3, 4, 5, 6, 7, 8].map((i) => (
            <Grid size={{ xs: 12, sm: 6, md: 4, lg: 3 }} key={i}>
              <Card sx={{ p: 1.5, border: '1px solid rgba(19,54,138,0.08)' }}>
                <Box sx={{ display: 'flex', gap: 1, mb: 1.5 }}>
                  <Skeleton variant="circular" width={32} height={32} />
                  <Box sx={{ flex: 1 }}>
                    <Skeleton width="60%" height={16} />
                    <Skeleton width="40%" height={12} />
                  </Box>
                </Box>
                <Skeleton variant="rounded" height={60} sx={{ mb: 1.5, borderRadius: 1 }} />
                <Skeleton variant="rounded" height={30} sx={{ borderRadius: 1 }} />
              </Card>
            </Grid>
          ))}
        </Grid>
      ) : (
        <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
          {/* Teams Sections */}
          {visibleTeams.map((team) => {
            const teamDevices = teamMap.get(team.id) || [];
            if (teamDevices.length === 0 && (searchQuery || statusFilter !== 'all')) return null;

            return (
              <Box key={team.id}>
                {/* Team Section Header */}
                <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Group sx={{ color: '#13368A', fontSize: 18 }} />
                    <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#13368A' }}>
                      {team.name}
                    </Typography>
                    <Chip
                      label={`${teamDevices.length} ${teamDevices.length === 1 ? 'device' : 'devices'}`}
                      size="small"
                      sx={{ height: 18, fontSize: '0.62rem', bgcolor: 'rgba(19, 54, 138, 0.08)', color: '#13368A', fontWeight: 600 }}
                    />
                    {team.policy_name && (
                      <Chip
                        label={`Policy: ${team.policy_name}`}
                        size="small"
                        sx={{ height: 18, fontSize: '0.6rem', bgcolor: 'rgba(100, 116, 139, 0.08)', color: '#64748B' }}
                      />
                    )}
                  </Box>
                </Box>

                {teamDevices.length === 0 ? (
                  <Card sx={{ p: 2, border: '1px dashed rgba(19, 54, 138, 0.15)', textAlign: 'center', bgcolor: 'rgba(19, 54, 138, 0.02)' }}>
                    <Typography variant="caption" sx={{ color: '#94A3B8' }}>
                      No devices currently match the filters in team "{team.name}".
                    </Typography>
                  </Card>
                ) : (
                  <Grid container spacing={1.5}>
                    {teamDevices.map((device) => (
                      <Grid size={{ xs: 12, sm: 6, md: 4, lg: 3 }} key={device.id}>
                        <DeviceLiveCard
                          device={device}
                          onWatchLive={() => startStream(device)}
                        />
                      </Grid>
                    ))}
                  </Grid>
                )}
              </Box>
            );
          })}

          {/* Unassigned Section */}
          {showUnassigned && unassignedDevices.length > 0 && (
            <Box>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                <Computer sx={{ color: '#64748B', fontSize: 18 }} />
                <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#475569' }}>
                  Unassigned Endpoints
                </Typography>
                <Chip
                  label={`${unassignedDevices.length} ${unassignedDevices.length === 1 ? 'device' : 'devices'}`}
                  size="small"
                  sx={{ height: 18, fontSize: '0.62rem', bgcolor: 'rgba(100, 116, 139, 0.08)', color: '#64748B', fontWeight: 600 }}
                />
              </Box>

              <Grid container spacing={1.5}>
                {unassignedDevices.map((device) => (
                  <Grid size={{ xs: 12, sm: 6, md: 4, lg: 3 }} key={device.id}>
                    <DeviceLiveCard
                      device={device}
                      onWatchLive={() => startStream(device)}
                    />
                  </Grid>
                ))}
              </Grid>
            </Box>
          )}

          {safeDevices.length === 0 && (
            <Card sx={{ p: 5, textAlign: 'center', border: '1px solid rgba(19, 54, 138, 0.08)' }}>
              <Videocam sx={{ fontSize: 42, color: 'rgba(19, 54, 138, 0.2)', mb: 1 }} />
              <Typography variant="subtitle1" sx={{ color: '#13368A', fontWeight: 700 }}>
                No Enrolled Endpoints Found
              </Typography>
              <Typography variant="caption" sx={{ color: '#94A3B8', display: 'block', mt: 0.5 }}>
                Deploy the agent executable from Agent Config to enable live screen monitoring.
              </Typography>
            </Card>
          )}
        </Box>
      )}

      {/* Live Stream Viewer Theater Modal */}
      <Dialog
        open={Boolean(activeDevice)}
        onClose={handleCloseModal}
        maxWidth="lg"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: 2,
            bgcolor: '#0B132B',
            color: '#F8FAFC',
            overflow: 'hidden',
            boxShadow: '0 25px 50px -12px rgba(0, 0, 0, 0.6)',
            border: '1px solid rgba(255,255,255,0.08)'
          }
        }}
      >
        <div ref={modalContainerRef} style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
          {/* Stream Modal Header */}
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
                          bgcolor: streamFps === fpsVal ? '#13368A' : 'transparent',
                          color: streamFps === fpsVal ? '#FFFFFF' : '#94A3B8',
                          border: streamFps === fpsVal ? '1px solid #3B82F6' : 'none',
                          '&:hover': { bgcolor: streamFps === fpsVal ? '#13368A' : 'rgba(255,255,255,0.1)' }
                        }}
                      />
                    ))}
                  </Box>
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

          {/* Canvas Display View */}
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

          {/* Bottom Telemetry & Controls Bar */}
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
                  sx={{ height: 28, fontSize: '0.7rem', textTransform: 'none', fontWeight: 600, bgcolor: '#13368A', '&:hover': { bgcolor: '#0D2766' } }}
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
// Sub-component: Device Card in Grid
// ─────────────────────────────────────────────────────────────

interface DeviceLiveCardProps {
  device: Device;
  onWatchLive: () => void;
}

function DeviceLiveCard({ device, onWatchLive }: DeviceLiveCardProps) {
  const online = isDeviceOnline(device.status_state);
  const displayName = device.custom_user_name || device.status_state?.current_user || device.hostname;

  return (
    <Card
      sx={{
        borderRadius: 1.5,
        border: '1px solid',
        borderColor: online ? 'rgba(19, 54, 138, 0.18)' : 'rgba(19, 54, 138, 0.08)',
        bgcolor: '#FFFFFF',
        p: 1.5,
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
        height: '100%',
        boxShadow: online ? '0 2px 8px rgba(19, 54, 138, 0.05)' : 'none',
        transition: 'all 0.2s ease',
        '&:hover': {
          borderColor: '#13368A',
          boxShadow: '0 4px 14px rgba(19, 54, 138, 0.1)'
        }
      }}
    >
      <Box>
        {/* Card Header */}
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', mb: 1.25 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, minWidth: 0 }}>
            <Avatar
              sx={{
                width: 28,
                height: 28,
                bgcolor: online ? 'rgba(16, 185, 129, 0.1)' : 'rgba(100, 116, 139, 0.1)',
                color: online ? '#10B981' : '#64748B'
              }}
            >
              <Computer sx={{ fontSize: 16 }} />
            </Avatar>
            <Box sx={{ minWidth: 0 }}>
              <Typography
                variant="subtitle2"
                noWrap
                sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.75rem', lineHeight: 1.2 }}
              >
                {displayName}
              </Typography>
              <Typography variant="caption" noWrap sx={{ color: '#64748B', fontSize: '0.62rem', display: 'block' }}>
                {device.hostname}
              </Typography>
            </Box>
          </Box>

          <Chip
            label={online ? 'Online' : 'Offline'}
            size="small"
            sx={{
              height: 18,
              fontSize: '0.6rem',
              fontWeight: 700,
              bgcolor: online ? 'rgba(16, 185, 129, 0.08)' : 'rgba(100, 116, 139, 0.08)',
              color: online ? '#10B981' : '#64748B',
              border: online ? '1px solid rgba(16, 185, 129, 0.2)' : '1px solid rgba(100, 116, 139, 0.15)'
            }}
          />
        </Box>

        {/* Micro-telemetry Box */}
        <Box
          sx={{
            display: 'flex',
            flexDirection: 'column',
            gap: 0.6,
            mb: 1.5,
            p: 1,
            bgcolor: 'rgba(19, 54, 138, 0.02)',
            border: '1px solid rgba(19, 54, 138, 0.06)',
            borderRadius: 1
          }}
        >
          <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>User</Typography>
            <Typography variant="caption" noWrap sx={{ fontWeight: 600, color: '#0F172A', fontSize: '0.64rem', maxWidth: 120 }}>
              {device.status_state?.current_user || 'None'}
            </Typography>
          </Box>
          <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>IP Address</Typography>
            <Typography variant="caption" sx={{ fontWeight: 600, color: '#0F172A', fontSize: '0.64rem' }}>
              {device.status_state?.public_ip || 'N/A'}
            </Typography>
          </Box>
          <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>Platform</Typography>
            <Typography variant="caption" sx={{ fontWeight: 600, color: '#0F172A', fontSize: '0.64rem' }}>
              {device.os_family} {device.os_version?.split(' ')[0] || ''}
            </Typography>
          </Box>
          {device.status_state?.cpu_usage_percent !== undefined && (
            <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <Typography variant="caption" sx={{ color: '#64748B', fontSize: '0.64rem' }}>Usage</Typography>
              <Typography variant="caption" sx={{ fontWeight: 600, color: '#0F172A', fontSize: '0.64rem' }}>
                CPU: {device.status_state.cpu_usage_percent.toFixed(0)}% • RAM: {device.status_state.ram_usage_percent?.toFixed(0) || 0}%
              </Typography>
            </Box>
          )}
        </Box>
      </Box>

      {/* Action Button */}
      <Button
        variant="contained"
        fullWidth
        size="small"
        startIcon={<Videocam sx={{ fontSize: 15 }} />}
        onClick={onWatchLive}
        disabled={!online && device.status !== 'Approved'}
        sx={{
          bgcolor: '#13368A',
          color: '#FFFFFF',
          textTransform: 'none',
          fontWeight: 700,
          borderRadius: 1,
          height: 30,
          fontSize: '0.72rem',
          boxShadow: 'none',
          '&:hover': {
            bgcolor: '#0D2766',
            boxShadow: '0 2px 6px rgba(19, 54, 138, 0.2)'
          },
          '&.Mui-disabled': {
            bgcolor: 'rgba(100, 116, 139, 0.1)',
            color: '#94A3B8'
          }
        }}
      >
        Watch Live
      </Button>
    </Card>
  );
}

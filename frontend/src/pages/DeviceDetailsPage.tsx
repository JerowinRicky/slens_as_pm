import { useEffect, useState, useMemo, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  Box, Typography, Card, CardContent, Grid, Divider, Button, Chip,
  LinearProgress, Tabs, Tab, Table, TableBody, TableCell, TableContainer,
  TableHead, TableRow, IconButton, Tooltip,
  FormControl, InputLabel, Select, MenuItem, Dialog, DialogTitle,
  DialogContent, DialogActions, TextField, Skeleton
} from '@mui/material';
import {
  Refresh, ArrowBack, CheckCircle, Block,
  TrendingUp, Person, Computer, AccessTime, Close, ZoomIn,
  Download, CameraAlt, Language, Assessment, Timeline
} from '@mui/icons-material';
import {
  ResponsiveContainer, BarChart, Bar, XAxis, YAxis, Tooltip as ChartTooltip
} from 'recharts';
import {
  getDevice, getDeviceTopApps, getDeviceTopSites, getDeviceRecentApps,
  getDeviceRecentSites, getDeviceAlerts, getDeviceInputActivity, getDeviceHeartbeats,
  approveDevice, blockDevice,
  resolveAlert, getPolicies, getErrorMessage, isDeviceOnline, type Device, type Policy,
  type TopApp, type TopSite, type DeviceAppLog, type DeviceBrowserLog,
  type AlertItem, type DateRange, type DeviceInputActivityResponse, type DeviceHeartbeatsResponse
} from '../services/empApi';
import { StatCardSkeleton, ChartCardSkeleton, TableRowsSkeleton } from '../components/Skeletons';

const API_BASE = import.meta.env.VITE_API_URL ?? 'http://localhost:8000';

function getToken() {
  return localStorage.getItem('access_token') ?? '';
}

interface ScreenshotItem {
  id: string;
  device_id: string;
  device_hostname: string;
  user_identity: string;
  captured_at: string;
  trigger_type: string;
  blur_level: number;
  file_size_bytes: number;
  url: string;
}

const STATUS_STYLE: Record<string, { color: string; bg: string }> = {
  Approved: { color: '#10B981', bg: 'rgba(16,185,129,0.12)' },
  Blocked:  { color: '#EF4444', bg: 'rgba(239,68,68,0.12)' },
  Pending:  { color: '#F59E0B', bg: 'rgba(245,158,11,0.12)' },
};

const SEVERITY_STYLE: Record<string, { color: string; bg: string }> = {
  Critical: { color: '#EF4444', bg: 'rgba(239,68,68,0.08)' },
  High:     { color: '#F97316', bg: 'rgba(249,115,22,0.08)' },
  Medium:   { color: '#F59E0B', bg: 'rgba(245,158,11,0.08)' },
  Low:      { color: '#3B82F6', bg: 'rgba(59,130,246,0.08)' },
};

const PRODUCTIVITY_COLORS: Record<string, string> = {
  Productive: '#10B981',
  Neutral: '#F59E0B',
  Unproductive: '#EF4444',
  Uncategorized: '#64748B'
};

const fmtBytes = (b?: number) =>
  b ? `${(b / 1024 ** 3).toFixed(1)} GB` : 'N/A';

export default function DeviceDetailsPage() {
  const { deviceId } = useParams<{ deviceId: string }>();

  const [device, setDevice] = useState<Device | null>(null);
  const [policies, setPolicies] = useState<Policy[]>([]);
  const [topApps, setTopApps] = useState<TopApp[]>([]);
  const [topSites, setTopSites] = useState<TopSite[]>([]);
  const [recentApps, setRecentApps] = useState<DeviceAppLog[]>([]);
  const [recentSites, setRecentSites] = useState<DeviceBrowserLog[]>([]);
  const [alerts, setAlerts] = useState<AlertItem[]>([]);
  const [screenshots, setScreenshots] = useState<ScreenshotItem[]>([]);
  const [inputActivity, setInputActivity] = useState<DeviceInputActivityResponse | null>(null);
  const [heartbeats, setHeartbeats] = useState<DeviceHeartbeatsResponse | null>(null);

  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [activeTab, setActiveTab] = useState(0); // 0: Apps, 1: Sites, 2: Screenshots, 3: Alerts
  const [timeframe, setTimeframe] = useState<string>('24');
  const [hours, setHours] = useState<number>(24);
  const [customHours, setCustomHours] = useState<string>('24');

  // Date range filter (overrides timeframe when both set)
  const [startDate, setStartDate] = useState<string>('');
  const [endDate, setEndDate] = useState<string>('');

  // Dialog actions
  const [approvalDialogOpen, setApprovalDialogOpen] = useState(false);
  const [approvalPolicyId, setApprovalPolicyId] = useState<string>('');
  const [lightbox, setLightbox] = useState<ScreenshotItem | null>(null);

  const fetchDeviceData = useCallback(async (isRefresh = false, dateRange?: DateRange) => {
    if (!deviceId) return;
    if (isRefresh) setRefreshing(true);
    else setLoading(true);

    try {
      const [
        devRes,
        policiesRes,
        topAppsRes,
        topSitesRes,
        recentAppsRes,
        recentSitesRes,
        alertsRes,
        inputRes,
        heartbeatsRes
      ] = await Promise.allSettled([
        getDevice(deviceId),
        getPolicies(),
        getDeviceTopApps(deviceId, hours, dateRange),
        getDeviceTopSites(deviceId, hours, dateRange),
        getDeviceRecentApps(deviceId, 50),
        getDeviceRecentSites(deviceId, 50),
        getDeviceAlerts(deviceId, 50),
        getDeviceInputActivity(deviceId, hours, dateRange),
        getDeviceHeartbeats(deviceId, hours, dateRange)
      ]);

      if (devRes.status === 'fulfilled') setDevice(devRes.value.data);
      if (policiesRes.status === 'fulfilled') setPolicies(policiesRes.value.data);
      if (topAppsRes.status === 'fulfilled') setTopApps(topAppsRes.value.data);
      if (topSitesRes.status === 'fulfilled') setTopSites(topSitesRes.value.data);
      if (recentAppsRes.status === 'fulfilled') setRecentApps(recentAppsRes.value.data);
      if (recentSitesRes.status === 'fulfilled') setRecentSites(recentSitesRes.value.data);
      if (alertsRes.status === 'fulfilled') setAlerts(alertsRes.value.data);
      if (inputRes.status === 'fulfilled') setInputActivity(inputRes.value.data);
      if (heartbeatsRes.status === 'fulfilled') setHeartbeats(heartbeatsRes.value.data);

      // Fetch screenshots
      const token = getToken();
      const shotsRes = await fetch(`${API_BASE}/api/v1/tracking/screenshots?device_id=${deviceId}&page=1&page_size=48`, {
        headers: { Authorization: `Bearer ${token}` }
      });
      if (shotsRes.ok) {
        const shotsData = await shotsRes.json();
        setScreenshots(shotsData.items || []);
      }
    } catch (err) {
      console.error('Failed to load device details:', err);
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, [deviceId, hours]);

  useEffect(() => {
    fetchDeviceData();
  }, [fetchDeviceData]);

  const handleTimeframeChange = (val: string) => {
    setTimeframe(val);
    if (val !== 'custom') {
      const hoursNum = parseInt(val, 10);
      setHours(hoursNum);
    }
  };

  const handleApprove = async () => {
    if (!device) return;
    try {
      await approveDevice(device.id, approvalPolicyId || undefined);
      setApprovalDialogOpen(false);
      fetchDeviceData(true);
    } catch (err) {
      alert(getErrorMessage(err));
    }
  };

  const handleBlockDevice = async () => {
    if (!device) return;
    if (confirm('Are you sure you want to block this device?')) {
      try {
        await blockDevice(device.id);
        fetchDeviceData(true);
      } catch (err) {
        alert(getErrorMessage(err));
      }
    }
  };

  const handleResolveAlert = async (id: string) => {
    try {
      await resolveAlert(id);
      setAlerts(prev => prev.map(a => a.id === id ? { ...a, resolved: true } : a));
    } catch (err) {
      alert(getErrorMessage(err));
    }
  };

  const formatDuration = (secs: number) => {
    if (secs < 60) return `${secs}s`;
    const mins = Math.floor(secs / 60);
    if (mins < 60) return `${mins}m`;
    const hrs = Math.floor(mins / 60);
    const remMins = mins % 60;
    return remMins > 0 ? `${hrs}h ${remMins}m` : `${hrs}h`;
  };

  // Top apps chart data preparation
  const chartAppsData = useMemo(() => {
    return topApps.map(app => ({
      name: app.app_name.length > 15 ? `${app.app_name.slice(0, 15)}...` : app.app_name,
      duration: Math.round(app.total_seconds / 60), // in minutes
      productivity: app.productivity || 'Uncategorized'
    }));
  }, [topApps]);

  // Top sites chart data preparation
  const chartSitesData = useMemo(() => {
    return topSites.map(site => ({
      name: site.domain.length > 18 ? `${site.domain.slice(0, 18)}...` : site.domain,
      duration: Math.round(site.total_seconds / 60), // in minutes
      productivity: site.productivity || 'Uncategorized'
    }));
  }, [topSites]);

  if (loading) {
    return (
      <Box sx={{ p: 0.5 }}>
        {/* Header skeleton */}
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3.5, gap: 2, flexWrap: 'wrap' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
            <Skeleton variant="circular" width={34} height={34} />
            <Box>
              <Skeleton variant="text" width={200} height={32} />
              <Skeleton variant="text" width={260} height={16} />
            </Box>
          </Box>
          <Box sx={{ display: 'flex', gap: 1 }}>
            <Skeleton variant="rounded" width={110} height={34} />
            <Skeleton variant="rounded" width={110} height={34} />
          </Box>
        </Box>

        {/* Stat cards skeleton */}
        <Grid container spacing={1.5} sx={{ mb: 2 }}>
          {Array.from({ length: 4 }).map((_, i) => (
            <Grid key={i} size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCardSkeleton />
            </Grid>
          ))}
        </Grid>

        {/* Power timeline skeleton */}
        <Card sx={{ mb: 2 }}>
          <CardContent sx={{ p: 2 }}>
            <Skeleton variant="text" width={180} height={22} sx={{ mb: 1.5 }} />
            <Skeleton variant="rounded" width="100%" height={72} />
          </CardContent>
        </Card>

        {/* Charts row skeleton */}
        <Grid container spacing={2} sx={{ mb: 2 }}>
          <Grid size={{ xs: 12, md: 6 }}>
            <ChartCardSkeleton height={260} />
          </Grid>
          <Grid size={{ xs: 12, md: 6 }}>
            <ChartCardSkeleton height={260} />
          </Grid>
        </Grid>

        {/* Activity table skeleton */}
        <Card>
          <TableContainer>
            <Table size="small">
              <TableBody>
                <TableRowsSkeleton columns={5} rows={6} />
              </TableBody>
            </Table>
          </TableContainer>
        </Card>
      </Box>
    );
  }

  if (!device) {
    return (
      <Box sx={{ p: 2, textAlign: 'center' }}>
        <Typography color="error" variant="h6">Device not found or access denied.</Typography>
        <Button startIcon={<ArrowBack />} component={Link} to="/devices" sx={{ mt: 2 }} variant="outlined">
          Back to Inventory
        </Button>
      </Box>
    );
  }

  const statusStyle = STATUS_STYLE[device.status] ?? { color: '#929cb0', bg: 'rgba(146,156,176,0.1)' };
  const online = isDeviceOnline(device.status_state);

  return (
    <Box sx={{ p: 0.5 }}>
      {/* Header toolbar */}
      <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'stretch', sm: 'center' }, justifyContent: 'space-between', gap: 2, mb: 3.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
          <IconButton component={Link} to="/devices" size="small" sx={{ border: '1px solid #E2E8F0', bgcolor: '#ffffff' }}>
            <ArrowBack fontSize="small" />
          </IconButton>
          <Box>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              <Typography variant="h5" sx={{ fontWeight: 800, color: '#0F172A' }}>
                {device.hostname}
              </Typography>
              <Chip
                label={device.status}
                size="small"
                sx={{
                  bgcolor: statusStyle.bg,
                  color: statusStyle.color,
                  fontWeight: 700,
                  fontSize: '0.68rem',
                  border: `1px solid ${statusStyle.color}40`,
                  height: 18
                }}
              />
              <Box sx={{
                width: 9, height: 9, borderRadius: '50%',
                bgcolor: online ? '#10B981' : '#929cb0',
                ml: 0.5,
                ...(online && {
                  boxShadow: '0 0 0 0 rgba(16,185,129,0.6)',
                  animation: 'ping 1.5s cubic-bezier(0, 0, 0.2, 1) infinite',
                  '@keyframes ping': {
                    '75%, 100%': { transform: 'scale(2)', opacity: 0 },
                  },
                }),
              }} />
            </Box>
            <Typography variant="caption" color="text.secondary">
              ID: {device.id}
            </Typography>
          </Box>
        </Box>

        <Box sx={{ display: 'flex', gap: 1, alignItems: 'center', flexWrap: 'wrap' }}>
          <Button
            startIcon={<Refresh />}
            onClick={() => fetchDeviceData(true)}
            variant="outlined"
            disabled={refreshing}
          >
            {refreshing ? 'Refreshing...' : 'Refresh'}
          </Button>

          {device.status !== 'Approved' && (
            <Button
              startIcon={<CheckCircle />}
              variant="contained"
              color="success"
              onClick={() => {
                setApprovalPolicyId(device.policy_id || '');
                setApprovalDialogOpen(true);
              }}
            >
              Approve
            </Button>
          )}

          {device.status !== 'Blocked' && (
            <Button
              startIcon={<Block />}
              variant="outlined"
              color="error"
              onClick={handleBlockDevice}
            >
              Block
            </Button>
          )}
        </Box>
      </Box>

      {/* Grid metadata & Telemetry */}
      <Grid container spacing={2.5} sx={{ mb: 4 }}>
        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 2 }}>
              <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'primary.main', textTransform: 'uppercase', letterSpacing: '0.05em' }}>
                System Information
              </Typography>
              <Grid container spacing={2}>
                {[
                  { label: 'OS Family / Version', value: `${device.os_family} (${device.os_version || 'N/A'})` },
                  { label: 'Processor (CPU)', value: device.cpu_model || 'N/A' },
                  { label: 'Total RAM', value: fmtBytes(device.ram_bytes) },
                  { label: 'MAC Address', value: device.mac_address, mono: true },
                  { label: 'Agent Version', value: device.agent_version },
                  { label: 'Assignment Policy', value: device.policy_id ? (policies.find(p => p.id === device.policy_id)?.name || device.policy_id) : 'Default Enrollment Policy', bold: true },
                ].map(({ label, value, mono, bold }) => (
                  <Grid size={{ xs: 6 }} key={label}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>{label}</Typography>
                    <Typography variant="body2" sx={{ fontFamily: mono ? 'monospace' : undefined, fontWeight: bold ? 700 : undefined, wordBreak: 'break-all' }}>
                      {value}
                    </Typography>
                  </Grid>
                ))}
              </Grid>
            </CardContent>
          </Card>
        </Grid>

        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 2 }}>
              <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'primary.main', textTransform: 'uppercase', letterSpacing: '0.05em' }}>
                Real-time Status & Telemetry
              </Typography>
              <Grid container spacing={2}>
                <Grid size={{ xs: 6 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Online Status</Typography>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, flexWrap: 'wrap' }}>
                    <Typography variant="body2" sx={{ fontWeight: 700, color: online ? 'success.main' : 'text.secondary' }}>
                      {online ? 'Online' : 'Offline'}
                    </Typography>
                    {!online && device.status_state?.last_stop_reason && (
                      <Tooltip
                        title={
                          device.status_state.last_stop_at
                            ? `Stopped at ${new Date(device.status_state.last_stop_at).toLocaleString()}`
                            : 'Agent reported stop reason'
                        }
                      >
                        <Chip
                          label={`Stopped: ${device.status_state.last_stop_reason}`}
                          size="small"
                          color="error"
                          variant="outlined"
                          sx={{ height: 18, fontSize: '0.65rem', fontWeight: 700 }}
                        />
                      </Tooltip>
                    )}
                  </Box>
                </Grid>
                {[
                  { label: 'Public IP', value: device.status_state?.public_ip || '—' },
                  { label: 'Active User Context', value: device.custom_user_name || device.status_state?.current_user || '—' },
                  { label: 'Last Telemetry Check-in', value: device.status_state?.last_seen_at ? new Date(device.status_state.last_seen_at).toLocaleString() : '—' },
                ].map(({ label, value }) => (
                  <Grid size={{ xs: 6 }} key={label}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>{label}</Typography>
                    <Typography variant="body2">{value}</Typography>
                  </Grid>
                ))}

                <Grid size={{ xs: 12 }}>
                  <Divider sx={{ my: 0.5 }} />
                </Grid>

                {[
                  { label: 'Live CPU Utilization', value: device.status_state?.cpu_usage_percent },
                  { label: 'Live RAM Utilization', value: device.status_state?.ram_usage_percent }
                ].map(({ label, value }) => (
                  <Grid size={{ xs: 6 }} key={label}>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
                      <Typography variant="caption" color="text.secondary">{label}</Typography>
                      <Typography variant="caption" sx={{ fontWeight: 700 }}>
                        {value != null ? `${value.toFixed(1)}%` : '—'}
                      </Typography>
                    </Box>
                    <LinearProgress
                      variant="determinate"
                      value={value || 0}
                      color={(value || 0) > 85 ? 'error' : 'primary'}
                      sx={{ height: 5, borderRadius: 2.5, bgcolor: '#F1F5F9' }}
                    />
                  </Grid>
                ))}
              </Grid>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Tabs & Filter Bar */}
      <Box
        sx={{
          display: 'flex',
          flexDirection: { xs: 'column', lg: 'row' },
          alignItems: { xs: 'stretch', lg: 'center' },
          justifyContent: 'space-between',
          borderBottom: '1px solid #E2E8F0',
          mb: 2.5,
          gap: 1.5,
        }}
      >
        <Tabs
          value={activeTab}
          onChange={(_, tab) => setActiveTab(tab)}
          variant="scrollable"
          scrollButtons="auto"
          sx={{
            minHeight: 38,
            minWidth: 0,
            flex: 1,
            '& .MuiTab-root': {
              color: 'text.secondary',
              fontWeight: 600,
              fontSize: '0.74rem',
              py: 0.5,
              px: 1.25,
              minHeight: 38,
              minWidth: 'auto',
              whiteSpace: 'nowrap',
            },
            '& .Mui-selected': { color: '#2563EB !important' },
            '& .MuiTabs-indicator': { bgcolor: '#2563EB' },
          }}
        >
          <Tab icon={<Assessment sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label="Applications Used" />
          <Tab icon={<Language sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label="Websites Visited" />
          <Tab icon={<CameraAlt sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label={`Screenshots (${screenshots.length})`} />
          <Tab icon={<TrendingUp sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label={`Alerts (${alerts.length})`} />
          <Tab icon={<AccessTime sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label="Input Activity" />
          <Tab icon={<Timeline sx={{ fontSize: 16, mr: 0.5 }} />} iconPosition="start" label={`Heartbeats (${heartbeats?.today_summary?.total_heartbeats ?? 0})`} />
        </Tabs>

        {/* Timeframe filter for charts (visible on Apps/Sites/Input Activity/Heartbeats tabs) */}
        {(activeTab === 0 || activeTab === 1 || activeTab === 4 || activeTab === 5) && (
          <Box
            sx={{
              display: 'flex',
              gap: 1,
              alignItems: 'center',
              pt: 1,
              pb: 0.75,
              mt: { xs: 0.5, lg: 0 },
              flexWrap: 'nowrap',
              flexShrink: 0,
              overflowX: 'auto',
            }}
          >
            <FormControl size="small" sx={{ minWidth: 112, flexShrink: 0 }}>
              <InputLabel>Timeframe</InputLabel>
              <Select
                value={timeframe}
                label="Timeframe"
                onChange={(e) => handleTimeframeChange(e.target.value)}
                disabled={!!(startDate && endDate)}
              >
                <MenuItem value="1">Last Hour</MenuItem>
                <MenuItem value="4">Last 4 Hours</MenuItem>
                <MenuItem value="8">Last 8 Hours</MenuItem>
                <MenuItem value="24">Last 24 Hours</MenuItem>
                <MenuItem value="48">Last 48 Hours</MenuItem>
                <MenuItem value="168">Last 7 Days</MenuItem>
                <MenuItem value="custom">Custom...</MenuItem>
              </Select>
            </FormControl>
            {timeframe === 'custom' && !startDate && (
              <TextField
                size="small"
                label="Hours"
                type="number"
                value={customHours}
                onChange={(e) => {
                  setCustomHours(e.target.value);
                  const val = parseInt(e.target.value, 10);
                  if (val > 0) setHours(val);
                }}
                sx={{ width: 72, flexShrink: 0 }}
                slotProps={{ htmlInput: { min: 1 } }}
              />
            )}

            {/* Divider */}
            <Box sx={{ height: 28, width: '1px', bgcolor: 'divider', mx: 0.25, flexShrink: 0 }} />

            {/* Date range pickers */}
            <TextField
              size="small"
              label="From"
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              sx={{ width: 132, flexShrink: 0 }}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              size="small"
              label="To"
              type="date"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
              sx={{ width: 132, flexShrink: 0 }}
              slotProps={{ inputLabel: { shrink: true } }}
            />

            {startDate ? (
              <>
                <Button
                  size="small"
                  variant="contained"
                  onClick={() => fetchDeviceData(true, endDate ? { startDate, endDate } : { startDate, endDate: '' })}
                  sx={{ height: 35, px: 2, bgcolor: '#2563EB' }}
                >
                  Apply
                </Button>
                <Button
                  size="small"
                  variant="outlined"
                  onClick={() => { setStartDate(''); setEndDate(''); fetchDeviceData(true); }}
                  sx={{ height: 35 }}
                >
                  Clear
                </Button>
              </>
            ) : (
              <Button size="small" variant="outlined" onClick={() => fetchDeviceData(true)} sx={{ height: 35 }}>
                Apply
              </Button>
            )}
          </Box>
        )}
      </Box>

      {/* Tab Panels */}
      {activeTab === 0 && (
        <Grid container spacing={2.5}>
          {/* Top apps charts */}
          <Grid size={{ xs: 12, md: 5 }}>
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'text.secondary' }}>
                  Top Apps (Minutes Used)
                </Typography>
                {chartAppsData.length === 0 ? (
                  <Box sx={{ py: 6, textTransform: 'none', textAlign: 'center' }}>
                    <Typography color="text.secondary">No software analytics detected in this timeframe.</Typography>
                  </Box>
                ) : (
                  <Box sx={{ width: '100%', height: 260 }}>
                    <ResponsiveContainer>
                      <BarChart data={chartAppsData} layout="vertical" margin={{ left: 10, right: 10, top: 5, bottom: 5 }}>
                        <XAxis type="number" stroke="#94A3B8" fontSize={10} tickFormatter={(v) => formatDuration(Number(v) * 60)} />
                        <YAxis dataKey="name" type="category" stroke="#94A3B8" fontSize={9} width={90} />
                        <ChartTooltip formatter={(value) => [formatDuration(Number(value) * 60), 'Duration']} contentStyle={{ fontSize: '11px', borderRadius: '6px' }} />
                        <Bar dataKey="duration" radius={[0, 4, 4, 0]}>
                          {chartAppsData.map((entry, index) => (
                            <rect
                              key={`cell-${index}`}
                              fill={PRODUCTIVITY_COLORS[entry.productivity] || PRODUCTIVITY_COLORS.Uncategorized}
                            />
                          ))}
                        </Bar>
                      </BarChart>
                    </ResponsiveContainer>
                  </Box>
                )}
              </CardContent>
            </Card>
          </Grid>

          {/* Recent App Logs */}
          <Grid size={{ xs: 12, md: 7 }}>
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
                  Recent Application Logs
                </Typography>
                <TableContainer sx={{ maxHeight: 300, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell>Application</TableCell>
                        <TableCell>Window Title</TableCell>
                        <TableCell>Category</TableCell>
                        <TableCell>Start Time</TableCell>
                        <TableCell>Duration</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {recentApps.length === 0 ? (
                        <TableRow>
                          <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                            No application logs recorded.
                          </TableCell>
                        </TableRow>
                      ) : (
                        recentApps.map((log) => (
                          <TableRow key={log.id} hover>
                            <TableCell sx={{ fontWeight: 600 }}>{log.app_name}</TableCell>
                            <TableCell sx={{ color: 'text.secondary', maxWidth: 150, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                              {log.window_title || '—'}
                            </TableCell>
                            <TableCell>
                              <Chip
                                label={log.productivity_status}
                                size="small"
                                sx={{
                                  height: 16, fontSize: '0.62rem',
                                  bgcolor: `${PRODUCTIVITY_COLORS[log.productivity_status]}12`,
                                  color: PRODUCTIVITY_COLORS[log.productivity_status],
                                  fontWeight: 700
                                }}
                              />
                            </TableCell>
                            <TableCell sx={{ color: 'text.secondary' }}>
                              {new Date(log.start_time).toLocaleString()}
                            </TableCell>
                            <TableCell>{formatDuration(log.duration_seconds)}</TableCell>
                          </TableRow>
                        ))
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      )}

      {activeTab === 1 && (
        <Grid container spacing={2.5}>
          {/* Top Sites Charts */}
          <Grid size={{ xs: 12, md: 5 }}>
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'text.secondary' }}>
                  Top Domains Visited (Minutes Used)
                </Typography>
                {chartSitesData.length === 0 ? (
                  <Box sx={{ py: 6, textTransform: 'none', textAlign: 'center' }}>
                    <Typography color="text.secondary">No browsing records detected in this timeframe.</Typography>
                  </Box>
                ) : (
                  <Box sx={{ width: '100%', height: 260 }}>
                    <ResponsiveContainer>
                      <BarChart data={chartSitesData} layout="vertical" margin={{ left: 10, right: 10, top: 5, bottom: 5 }}>
                        <XAxis type="number" stroke="#94A3B8" fontSize={10} tickFormatter={(v) => formatDuration(Number(v) * 60)} />
                        <YAxis dataKey="name" type="category" stroke="#94A3B8" fontSize={9} width={100} />
                        <ChartTooltip formatter={(value) => [formatDuration(Number(value) * 60), 'Time Spent']} contentStyle={{ fontSize: '11px', borderRadius: '6px' }} />
                        <Bar dataKey="duration" radius={[0, 4, 4, 0]}>
                          {chartSitesData.map((entry, index) => (
                            <rect
                              key={`cell-${index}`}
                              fill={PRODUCTIVITY_COLORS[entry.productivity] || PRODUCTIVITY_COLORS.Uncategorized}
                            />
                          ))}
                        </Bar>
                      </BarChart>
                    </ResponsiveContainer>
                  </Box>
                )}
              </CardContent>
            </Card>
          </Grid>

          {/* Recent Browser Logs */}
          <Grid size={{ xs: 12, md: 7 }}>
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
                  Recent Browsing Logs
                </Typography>
                <TableContainer sx={{ maxHeight: 300, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell>Domain</TableCell>
                        <TableCell>Browser</TableCell>
                        <TableCell>Productivity</TableCell>
                        <TableCell>Start Time</TableCell>
                        <TableCell>Duration</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {recentSites.length === 0 ? (
                        <TableRow>
                          <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                            No browser logs recorded.
                          </TableCell>
                        </TableRow>
                      ) : (
                        recentSites.map((log) => (
                          <TableRow key={log.id} hover>
                            <TableCell>
                              <Tooltip title={log.url}>
                                <Typography variant="body2" sx={{ fontWeight: 600, color: 'primary.main', textDecoration: 'none', cursor: 'pointer', '&:hover': { textDecoration: 'underline' } }} onClick={() => window.open(log.url, '_blank')}>
                                  {log.domain}
                                </Typography>
                              </Tooltip>
                            </TableCell>
                            <TableCell sx={{ color: 'text.secondary' }}>{log.browser_name}</TableCell>
                            <TableCell>
                              <Chip
                                label={log.productivity_status}
                                size="small"
                                sx={{
                                  height: 16, fontSize: '0.62rem',
                                  bgcolor: `${PRODUCTIVITY_COLORS[log.productivity_status]}12`,
                                  color: PRODUCTIVITY_COLORS[log.productivity_status],
                                  fontWeight: 700
                                }}
                              />
                            </TableCell>
                            <TableCell sx={{ color: 'text.secondary' }}>
                              {new Date(log.start_time).toLocaleString()}
                            </TableCell>
                            <TableCell>{formatDuration(log.duration_seconds)}</TableCell>
                          </TableRow>
                        ))
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      )}

      {activeTab === 2 && (
        <Card>
          <CardContent sx={{ p: 2 }}>
            <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'text.secondary' }}>
              Recent Desktop Screenshots
            </Typography>
            {screenshots.length === 0 ? (
              <Box sx={{ py: 8, textAlign: 'center' }}>
                <Typography color="text.secondary">No screenshots captured yet for this device.</Typography>
              </Box>
            ) : (
              <Grid container spacing={2}>
                {screenshots.map((shot) => (
                  <Grid key={shot.id} size={{ xs: 12, sm: 6, md: 3, lg: 2 }}>
                    <Card sx={{
                      position: 'relative', border: '1px solid #E2E8F0', overflow: 'hidden', cursor: 'pointer',
                      '&:hover .zoom-overlay': { opacity: 1 }
                    }} onClick={() => setLightbox(shot)}>
                      <Box sx={{ position: 'relative', pt: '56.25%', bgcolor: '#F8FAFC' }}>
                        <Box component="img" src={shot.url} sx={{
                          position: 'absolute', top: 0, left: 0, width: '100%', height: '100%', objectFit: 'cover',
                          filter: shot.blur_level > 0 ? `blur(${shot.blur_level}px)` : undefined
                        }} />
                        <Box className="zoom-overlay" sx={{
                          position: 'absolute', top: 0, left: 0, width: '100%', height: '100%',
                          bgcolor: 'rgba(37, 99, 235, 0.28)', display: 'flex', alignItems: 'center', justifyContent: 'center',
                          opacity: 0, transition: 'opacity 0.2s ease'
                        }}>
                          <ZoomIn sx={{ color: '#fff', fontSize: 32 }} />
                        </Box>
                      </Box>
                      <Box sx={{ p: 1, display: 'flex', flexDirection: 'column', gap: 0.5 }}>
                        <Typography variant="caption" sx={{ fontWeight: 600, fontSize: '0.62rem', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                          {shot.user_identity}
                        </Typography>
                        <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.58rem' }}>
                          {new Date(shot.captured_at).toLocaleTimeString()}
                        </Typography>
                      </Box>
                    </Card>
                  </Grid>
                ))}
              </Grid>
            )}
          </CardContent>
        </Card>
      )}

      {activeTab === 3 && (
        <Card>
          <CardContent sx={{ p: 2 }}>
            <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
              Security & Activity Alerts History
            </Typography>
            <TableContainer sx={{ maxHeight: 400, overflowY: 'auto' }}>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    <TableCell>Severity</TableCell>
                    <TableCell>Alert Description</TableCell>
                    <TableCell>Trigger Category</TableCell>
                    <TableCell>Created At</TableCell>
                    <TableCell>Status</TableCell>
                    <TableCell align="right">Action</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {alerts.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center" sx={{ py: 6 }}>
                        No alerts detected for this device endpoint.
                      </TableCell>
                    </TableRow>
                  ) : (
                    alerts.map((a) => (
                      <TableRow key={a.id} hover>
                        <TableCell>
                          <Chip
                            label={a.severity}
                            size="small"
                            sx={{
                              bgcolor: `${SEVERITY_STYLE[a.severity]?.bg || 'rgba(100,116,139,0.08)'}`,
                              color: SEVERITY_STYLE[a.severity]?.color || '#64748B',
                              fontWeight: 700, fontSize: '0.6rem', height: 16
                            }}
                          />
                        </TableCell>
                        <TableCell>
                          <Typography variant="body2" sx={{ fontWeight: 600 }}>{a.title}</Typography>
                          <Typography variant="caption" color="text.secondary">{a.description}</Typography>
                        </TableCell>
                        <TableCell sx={{ color: 'text.secondary', fontSize: '0.68rem' }}>{a.type}</TableCell>
                        <TableCell sx={{ color: 'text.secondary' }}>
                          {new Date(a.created_at).toLocaleString()}
                        </TableCell>
                        <TableCell>
                          <Chip
                            label={a.resolved ? 'Resolved' : 'Active'}
                            size="small"
                            color={a.resolved ? 'success' : 'error'}
                            variant="outlined"
                            sx={{ fontSize: '0.58rem', height: 16 }}
                          />
                        </TableCell>
                        <TableCell align="right">
                          {!a.resolved && (
                            <Button
                              variant="contained"
                              color="success"
                              size="small"
                              onClick={() => handleResolveAlert(a.id)}
                              sx={{ py: 0.15, px: 0.5, fontSize: '0.55rem', height: 20 }}
                            >
                              Resolve
                            </Button>
                          )}
                        </TableCell>
                      </TableRow>
                    ))
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          </CardContent>
        </Card>
      )}

      {activeTab === 4 && (
        <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
          {/* Summary KPI Row */}
          <Grid container spacing={1.5}>
            {[
              { label: 'Total Keystrokes', value: (inputActivity?.summary.total_keystrokes ?? 0).toLocaleString(), color: '#2563EB' },
              { label: 'Active Typing Time', value: formatDuration(inputActivity?.summary.active_typing_seconds ?? 0), color: '#0F172A' },
              { label: 'Mouse Distance', value: `${(inputActivity?.summary.total_mouse_distance_px ?? 0).toLocaleString()} px`, color: '#10B981' },
              { label: 'Mouse Clicks', value: (inputActivity?.summary.total_mouse_clicks ?? 0).toLocaleString(), color: '#8B5CF6' },
              { label: 'Jiggler Detections', value: String(inputActivity?.summary.jiggler_events ?? 0), color: (inputActivity?.summary.jiggler_events ?? 0) > 0 ? '#EF4444' : '#64748B' },
            ].map((item) => (
              <Grid key={item.label} size={{ xs: 6, sm: 4, md: 2.4 }}>
                <Card>
                  <CardContent sx={{ p: 1.5, '&:last-child': { pb: 1.5 } }}>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block', fontSize: '0.68rem', fontWeight: 600 }}>
                      {item.label}
                    </Typography>
                    <Typography variant="h6" sx={{ fontWeight: 800, color: item.color, mt: 0.25 }}>
                      {item.value}
                    </Typography>
                  </CardContent>
                </Card>
              </Grid>
            ))}
          </Grid>

          <Grid container spacing={2.5}>
            {/* Per-Application Input Breakdown */}
            <Grid size={{ xs: 12, md: 6 }}>
              <Card>
                <CardContent sx={{ p: 2 }}>
                  <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
                    Keyboard & Mouse Activity by Application
                  </Typography>
                  <TableContainer sx={{ maxHeight: 320, overflowY: 'auto' }}>
                    <Table size="small" stickyHeader>
                      <TableHead>
                        <TableRow>
                          <TableCell>Application</TableCell>
                          <TableCell align="right">Keystrokes</TableCell>
                          <TableCell align="right">Typing Time</TableCell>
                          <TableCell align="right">Mouse Dist</TableCell>
                          <TableCell align="right">Clicks</TableCell>
                        </TableRow>
                      </TableHead>
                      <TableBody>
                        {!inputActivity?.by_app?.length ? (
                          <TableRow>
                            <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                              No input activity metrics recorded in this timeframe.
                            </TableCell>
                          </TableRow>
                        ) : (
                          inputActivity.by_app.map((row) => (
                            <TableRow key={row.app_name} hover>
                              <TableCell sx={{ fontWeight: 600 }}>
                                {row.app_name}
                                {row.jiggler_events > 0 && (
                                  <Chip label={`Jiggler (${row.jiggler_events})`} size="small" color="error" sx={{ ml: 1, height: 16, fontSize: '0.58rem' }} />
                                )}
                              </TableCell>
                              <TableCell align="right">{row.keystroke_count.toLocaleString()}</TableCell>
                              <TableCell align="right">{formatDuration(row.active_typing_seconds)}</TableCell>
                              <TableCell align="right">{row.mouse_distance_px.toLocaleString()} px</TableCell>
                              <TableCell align="right">{row.mouse_clicks.toLocaleString()}</TableCell>
                            </TableRow>
                          ))
                        )}
                      </TableBody>
                    </Table>
                  </TableContainer>
                </CardContent>
              </Card>
            </Grid>

            {/* Recent Input Activity Segments */}
            <Grid size={{ xs: 12, md: 6 }}>
              <Card>
                <CardContent sx={{ p: 2 }}>
                  <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
                    Recent Input Segments
                  </Typography>
                  <TableContainer sx={{ maxHeight: 320, overflowY: 'auto' }}>
                    <Table size="small" stickyHeader>
                      <TableHead>
                        <TableRow>
                          <TableCell>App</TableCell>
                          <TableCell>Start Time</TableCell>
                          <TableCell align="right">Keys</TableCell>
                          <TableCell align="right">Mouse</TableCell>
                          <TableCell align="right">Clicks</TableCell>
                        </TableRow>
                      </TableHead>
                      <TableBody>
                        {!inputActivity?.recent?.length ? (
                          <TableRow>
                            <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                              No input segments recorded.
                            </TableCell>
                          </TableRow>
                        ) : (
                          inputActivity.recent.map((seg) => (
                            <TableRow key={seg.id} hover>
                              <TableCell sx={{ fontWeight: 600 }}>
                                {seg.app_name}
                                {seg.jiggler_suspected && (
                                  <Chip label="Jiggler" size="small" color="error" sx={{ ml: 0.75, height: 16, fontSize: '0.58rem' }} />
                                )}
                              </TableCell>
                              <TableCell sx={{ color: 'text.secondary', fontSize: '0.72rem' }}>
                                {new Date(seg.start_time).toLocaleString()}
                              </TableCell>
                              <TableCell align="right">{seg.keystroke_count}</TableCell>
                              <TableCell align="right">{seg.mouse_distance_px} px</TableCell>
                              <TableCell align="right">{seg.mouse_clicks}</TableCell>
                            </TableRow>
                          ))
                        )}
                      </TableBody>
                    </Table>
                  </TableContainer>
                </CardContent>
              </Card>
            </Grid>
          </Grid>
        </Box>
      )}

      {activeTab === 5 && (() => {
        const todaySum = heartbeats?.today_summary;
        const rangeSum = heartbeats?.summary;
        const recentHbs = heartbeats?.recent ?? [];
        const fmtHbTime = (iso?: string | null, fallback?: string | null) => {
          if (iso) {
            const d = new Date(iso);
            if (!Number.isNaN(d.getTime())) {
              return d.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
            }
          }
          return fallback || 'N/A';
        };

        return (
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
            {/* Today & Selected Range Summary Cards */}
            <Grid container spacing={1.5}>
              {[
                { label: "Today's Heartbeats", value: (todaySum?.total_heartbeats ?? 0).toLocaleString(), color: '#2563EB' },
                { label: 'First Heartbeat Today', value: fmtHbTime(todaySum?.first_on_time, todaySum?.first_on), color: '#10B981' },
                { label: 'Last Heartbeat Today', value: fmtHbTime(todaySum?.last_seen_time, todaySum?.last_seen), color: '#0F172A' },
                { label: 'Total Machine ON (Range)', value: formatDuration(rangeSum?.total_on_seconds ?? 0), color: '#10B981' },
                { label: 'Standby / OFF (Range)', value: formatDuration(rangeSum?.total_off_seconds ?? 0), color: '#64748B' },
              ].map((kpi) => (
                <Grid size={{ xs: 6, sm: 4, md: 2.4 }} key={kpi.label}>
                  <Card>
                    <CardContent sx={{ p: 1.5, '&:last-child': { pb: 1.5 } }}>
                      <Typography variant="caption" color="text.secondary" sx={{ fontWeight: 600, display: 'block' }}>
                        {kpi.label}
                      </Typography>
                      <Typography variant="h6" sx={{ fontWeight: 800, color: kpi.color, mt: 0.25 }}>
                        {kpi.value}
                      </Typography>
                    </CardContent>
                  </Card>
                </Grid>
              ))}
            </Grid>

            {/* ON/OFF Timeline Strip for Selected Range */}
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.25, color: 'text.secondary' }}>
                  Power & Heartbeat Sessions ({rangeSum?.total_heartbeats ?? 0} heartbeats in selected range)
                </Typography>
                {!rangeSum?.sessions?.length ? (
                  <Typography variant="body2" color="text.secondary" sx={{ py: 2, textAlign: 'center' }}>
                    No heartbeats recorded in this timeframe.
                  </Typography>
                ) : (
                  <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.25 }}>
                    <Box
                      sx={{
                        display: 'flex',
                        height: 22,
                        width: '100%',
                        borderRadius: 1,
                        overflow: 'hidden',
                        bgcolor: '#E2E8F0',
                        border: '1px solid rgba(0,0,0,0.06)',
                      }}
                    >
                      {rangeSum.sessions.map((s, idx) => {
                        const isOnline = s.status === 'ON';
                        const startTime = fmtHbTime(s.start_time, s.start);
                        const endTime = fmtHbTime(s.end_time, s.end);
                        return (
                          <Tooltip
                            key={idx}
                            title={`${isOnline ? 'Machine ON' : 'Machine OFF'}: ${startTime} - ${endTime} (${formatDuration(s.duration_seconds)})`}
                            arrow
                          >
                            <Box
                              sx={{
                                flex: Math.max(1, s.duration_seconds),
                                bgcolor: isOnline ? '#10B981' : '#94A3B8',
                                borderRight: idx < rangeSum.sessions.length - 1 ? '1px solid rgba(255,255,255,0.4)' : 'none',
                              }}
                            />
                          </Tooltip>
                        );
                      })}
                    </Box>
                    <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.75, alignItems: 'center' }}>
                      {rangeSum.sessions.map((s, idx) => {
                        const isOnline = s.status === 'ON';
                        const startTime = fmtHbTime(s.start_time, s.start);
                        const endTime = fmtHbTime(s.end_time, s.end);
                        return (
                          <Chip
                            key={idx}
                            size="small"
                            variant="outlined"
                            label={`${isOnline ? 'ON' : 'OFF'}: ${startTime} – ${endTime} (${formatDuration(s.duration_seconds)})`}
                            sx={{
                              height: 22,
                              fontSize: '0.65rem',
                              borderColor: isOnline ? 'rgba(16, 185, 129, 0.35)' : 'rgba(148, 163, 184, 0.35)',
                              bgcolor: isOnline ? 'rgba(16, 185, 129, 0.05)' : 'rgba(148, 163, 184, 0.05)',
                            }}
                          />
                        );
                      })}
                    </Box>
                  </Box>
                )}
              </CardContent>
            </Card>

            {/* Recent Heartbeats Table */}
            <Card>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1.5, color: 'text.secondary' }}>
                  Recent Heartbeats
                </Typography>
                <TableContainer sx={{ maxHeight: 360, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell>Timestamp</TableCell>
                        <TableCell>Active User</TableCell>
                        <TableCell align="right">CPU %</TableCell>
                        <TableCell align="right">RAM %</TableCell>
                        <TableCell align="right">Disk %</TableCell>
                        <TableCell>Network IP</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {recentHbs.length === 0 ? (
                        <TableRow>
                          <TableCell colSpan={6} align="center" sx={{ py: 5 }}>
                            No heartbeat records found for this range.
                          </TableCell>
                        </TableRow>
                      ) : (
                        recentHbs.map((hb) => (
                          <TableRow key={hb.id} hover>
                            <TableCell sx={{ fontSize: '0.75rem' }}>
                              {new Date(hb.timestamp).toLocaleString()}
                            </TableCell>
                            <TableCell sx={{ fontWeight: 600 }}>
                              {hb.active_user || 'N/A'}
                            </TableCell>
                            <TableCell align="right">
                              {hb.cpu_usage != null ? `${hb.cpu_usage.toFixed(1)}%` : 'N/A'}
                            </TableCell>
                            <TableCell align="right">
                              {hb.ram_usage != null ? `${hb.ram_usage.toFixed(1)}%` : 'N/A'}
                            </TableCell>
                            <TableCell align="right">
                              {hb.disk_usage != null ? `${hb.disk_usage.toFixed(1)}%` : 'N/A'}
                            </TableCell>
                            <TableCell sx={{ fontFamily: 'monospace', fontSize: '0.75rem' }}>
                              {hb.network_ip || 'N/A'}
                            </TableCell>
                          </TableRow>
                        ))
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </CardContent>
            </Card>
          </Box>
        );
      })()}

      {/* Approval Dialog */}
      <Dialog open={approvalDialogOpen} onClose={() => setApprovalDialogOpen(false)} maxWidth="sm" fullWidth>
        <DialogTitle sx={{ fontWeight: 700 }}>Approve Device Enrollment</DialogTitle>
        <DialogContent dividers sx={{ p: 2 }}>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            Assign a monitoring policy to apply to endpoint <strong>{device.hostname}</strong> before approving:
          </Typography>
          <FormControl fullWidth size="small">
            <InputLabel>Monitoring Policy</InputLabel>
            <Select
              value={approvalPolicyId}
              label="Monitoring Policy"
              onChange={(e) => setApprovalPolicyId(e.target.value)}
            >
              <MenuItem value=""><em>Default Policy</em></MenuItem>
              {policies.map(p => (
                <MenuItem key={p.id} value={p.id}>{p.name}</MenuItem>
              ))}
            </Select>
          </FormControl>
        </DialogContent>
        <DialogActions sx={{ p: 2 }}>
          <Button variant="outlined" onClick={() => setApprovalDialogOpen(false)}>
            Cancel
          </Button>
          <Button variant="contained" color="success" onClick={handleApprove}>
            Approve Device
          </Button>
        </DialogActions>
      </Dialog>

      {/* Lightbox Dialog */}
      {lightbox && (
        <Dialog open={!!lightbox} onClose={() => setLightbox(null)} maxWidth="lg" fullWidth>
          <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
              Device Screenshot Analysis
            </Typography>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              <Tooltip title="Download Original">
                <IconButton size="small" onClick={() => window.open(lightbox.url, '_blank')} sx={{ color: 'text.secondary' }}>
                  <Download fontSize="small" />
                </IconButton>
              </Tooltip>
              <IconButton onClick={() => setLightbox(null)} size="small" sx={{ color: 'text.secondary' }}>
                <Close fontSize="small" />
              </IconButton>
            </Box>
          </DialogTitle>
          <DialogContent sx={{ p: 0, bgcolor: '#0d1117', lineHeight: 0 }}>
            <Box component="img" src={lightbox.url} sx={{
              width: '100%', maxHeight: '70vh', objectFit: 'contain', display: 'block',
              filter: lightbox.blur_level > 0 ? `blur(${lightbox.blur_level}px)` : undefined
            }} />
          </DialogContent>
          <Box sx={{ px: 2.5, py: 1.5, display: 'flex', gap: 3, flexWrap: 'wrap', borderTop: '1px solid rgba(0,0,0,0.08)' }}>
            {[
              { icon: <Person sx={{ fontSize: 13, color: '#8B5CF6' }} />, label: lightbox.user_identity },
              { icon: <Computer sx={{ fontSize: 13, color: '#2563EB' }} />, label: lightbox.device_hostname },
              { icon: <AccessTime sx={{ fontSize: 13, color: '#10B981' }} />, label: new Date(lightbox.captured_at).toLocaleString() }
            ].map(({ icon, label }) => (
              <Box key={label} sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                {icon}
                <Typography variant="caption" color="text.secondary">{label}</Typography>
              </Box>
            ))}
          </Box>
        </Dialog>
      )}
    </Box>
  );
}

import { useEffect, useState, useMemo } from 'react';
import {
  Box, Typography, Card, CardContent, Grid, Button, Chip,
  FormControl, InputLabel, Select, MenuItem, TextField,
  Table, TableBody, TableCell, TableContainer,
  TableHead, TableRow, Tabs, Tab, LinearProgress, Avatar,
  InputAdornment, Tooltip
} from '@mui/material';
import {
  TrendingUp, Refresh, Download, AccessTime, CheckCircle,
  Block, Devices, Group, Apps, Language, HourglassEmpty,
  Search, CalendarToday, Timeline, PieChart as PieChartIcon,
  PowerSettingsNew, Laptop, Circle, Keyboard
} from '@mui/icons-material';
import {
  ResponsiveContainer, BarChart, Bar, XAxis, YAxis, Tooltip as RechartsTooltip,
  Legend, PieChart, Pie, Cell, CartesianGrid
} from 'recharts';
import {
  getProductivityAnalytics, getTeams, getDevices,
  type ProductivityAnalyticsData, type Team, type Device
} from '../services/empApi';
import { StatCardSkeleton, ChartCardSkeleton, TableRowsSkeleton } from '../components/Skeletons';

const PRODUCTIVITY_COLORS = {
  Productive: '#10B981',
  Neutral: '#F59E0B',
  Unproductive: '#EF4444',
  Uncategorized: '#64748B',
  Idle: '#94A3B8',
};

const fmtDuration = (seconds?: number) => {
  if (!seconds || seconds <= 0) return '0m';
  const hrs = Math.floor(seconds / 3600);
  const mins = Math.floor((seconds % 3600) / 60);
  if (hrs > 0) {
    return mins > 0 ? `${hrs}h ${mins}m` : `${hrs}h`;
  }
  return `${mins}m`;
};

const fmtTypingDuration = (seconds?: number) => {
  if (!seconds || seconds <= 0) return '0s';
  const hrs = Math.floor(seconds / 3600);
  const mins = Math.floor((seconds % 3600) / 60);
  const secs = seconds % 60;
  if (hrs > 0) return mins > 0 ? `${hrs}h ${mins}m` : `${hrs}h`;
  if (mins > 0) return secs > 0 ? `${mins}m ${secs}s` : `${mins}m`;
  return `${secs}s`;
};

const TIMEFRAME_PRESETS = [
  { id: 'today', label: 'Today' },
  { id: 'yesterday', label: 'Yesterday' },
  { id: '7d', label: '7 Days' },
  { id: '30d', label: '30 Days' },
  { id: 'custom', label: 'Custom' },
];

export default function ProductivityPage() {
  const [data, setData] = useState<ProductivityAnalyticsData | null>(null);
  const [loading, setLoading] = useState(true);
  const [initialLoading, setInitialLoading] = useState(true);
  const [teams, setTeams] = useState<Team[]>([]);
  const [devices, setDevices] = useState<Device[]>([]);

  // Filter States
  const [timeframe, setTimeframe] = useState<string>('today');
  const [startDate, setStartDate] = useState<string>('');
  const [endDate, setEndDate] = useState<string>('');
  const [startTime, setStartTime] = useState<string>('00:00');
  const [endTime, setEndTime] = useState<string>('23:59');
  const [selectedTeam, setSelectedTeam] = useState<string>('all');
  const [selectedDevice, setSelectedDevice] = useState<string>('all');
  const [productivityFilter, setProductivityFilter] = useState<string>('all');

  // Table Tabs & Search
  const [activeTab, setActiveTab] = useState<number>(0);
  const [appSearch, setAppSearch] = useState<string>('');
  const [siteSearch, setSiteSearch] = useState<string>('');
  const [employeeSearch, setEmployeeSearch] = useState<string>('');
  const [inputSearch, setInputSearch] = useState<string>('');
  const [recentAppSearch, setRecentAppSearch] = useState<string>('');

  useEffect(() => {
    Promise.all([getTeams(), getDevices()])
      .then(([teamRes, devRes]) => {
        setTeams(Array.isArray(teamRes.data) ? teamRes.data : []);
        setDevices(Array.isArray(devRes.data) ? devRes.data : []);
      })
      .catch((err) => console.error('Failed to load filter metadata:', err));
  }, []);

  const fetchAnalytics = () => {
    setLoading(true);
    getProductivityAnalytics({
      timeframe,
      start_date: timeframe === 'custom' ? startDate : undefined,
      end_date: timeframe === 'custom' ? endDate : undefined,
      start_time: timeframe === 'custom' && startTime ? startTime : undefined,
      end_time: timeframe === 'custom' && endTime ? endTime : undefined,
      team_id: selectedTeam !== 'all' ? selectedTeam : undefined,
      device_id: selectedDevice !== 'all' ? selectedDevice : undefined,
      productivity_filter: productivityFilter !== 'all' ? productivityFilter : undefined,
    })
      .then((res) => {
        setData(res.data);
      })
      .catch((err) => {
        console.error('Failed to fetch productivity analytics:', err);
      })
      .finally(() => {
        setLoading(false);
        setInitialLoading(false);
      });
  };

  useEffect(() => {
    fetchAnalytics();
  }, [timeframe, startDate, endDate, startTime, endTime, selectedTeam, selectedDevice, productivityFilter]);

  // Donut chart data
  const pieData = useMemo(() => {
    if (!data?.summary) return [];
    return [
      { name: 'Productive', value: data.summary.productive_seconds, color: PRODUCTIVITY_COLORS.Productive },
      { name: 'Neutral', value: data.summary.neutral_seconds, color: PRODUCTIVITY_COLORS.Neutral },
      { name: 'Unproductive', value: data.summary.unproductive_seconds, color: PRODUCTIVITY_COLORS.Unproductive },
      { name: 'Uncategorized', value: data.summary.uncategorized_seconds ?? 0, color: PRODUCTIVITY_COLORS.Uncategorized },
    ].filter(item => item.value > 0);
  }, [data?.summary]);

  // Format 24-hr string like "09:00" or "14:00" into friendly 12-hr format "9 AM", "2 PM"
  const fmtHour = (hourStr: string) => {
    const h = parseInt(hourStr.split(':')[0], 10);
    if (isNaN(h)) return hourStr;
    const period = h >= 12 ? 'PM' : 'AM';
    const displayH = h % 12 === 0 ? 12 : h % 12;
    return `${displayH} ${period}`;
  };

  // Hourly timeline filtered dynamically based on records or normal business hours
  const timelineData = useMemo(() => {
    if (!data?.hourly_timeline) return [];
    
    // Find active hours that have any activity
    const activeHours = data.hourly_timeline
      .filter(item => (item.productive_minutes + item.neutral_minutes + item.unproductive_minutes + (item.uncategorized_minutes ?? 0) + item.idle_minutes) > 0)
      .map(item => parseInt(item.hour.split(':')[0], 10));

    // Determine range: at least 09:00 to 19:00, or expanded to min/max active hours
    const minH = activeHours.length > 0 ? Math.min(8, Math.min(...activeHours)) : 8;
    const maxH = activeHours.length > 0 ? Math.max(19, Math.max(...activeHours)) : 20;

    return data.hourly_timeline
      .filter((item) => {
        const h = parseInt(item.hour.split(':')[0], 10);
        return h >= minH && h <= maxH;
      })
      .map(item => ({
        ...item,
        displayHour: fmtHour(item.hour),
      }));
  }, [data?.hourly_timeline]);

  // Filtered tables
  const filteredApps = useMemo(() => {
    if (!data?.top_apps) return [];
    return data.top_apps.filter(a =>
      a.app_name.toLowerCase().includes(appSearch.toLowerCase()) ||
      (a.category && a.category.toLowerCase().includes(appSearch.toLowerCase()))
    );
  }, [data?.top_apps, appSearch]);

  const filteredSites = useMemo(() => {
    if (!data?.top_sites) return [];
    return data.top_sites.filter(s =>
      s.domain.toLowerCase().includes(siteSearch.toLowerCase()) ||
      (s.category && s.category.toLowerCase().includes(siteSearch.toLowerCase()))
    );
  }, [data?.top_sites, siteSearch]);

  const filteredEmployees = useMemo(() => {
    if (!data?.device_productivity) return [];
    return data.device_productivity.filter(e =>
      e.hostname.toLowerCase().includes(employeeSearch.toLowerCase()) ||
      e.user_name.toLowerCase().includes(employeeSearch.toLowerCase()) ||
      e.team_name.toLowerCase().includes(employeeSearch.toLowerCase())
    );
  }, [data?.device_productivity, employeeSearch]);

  const filteredInputApps = useMemo(() => {
    if (!data?.input_activity?.by_app) return [];
    const q = inputSearch.toLowerCase();
    return data.input_activity.by_app.filter(a => a.app_name.toLowerCase().includes(q));
  }, [data?.input_activity?.by_app, inputSearch]);

  const filteredInputRecent = useMemo(() => {
    if (!data?.input_activity?.recent) return [];
    const q = inputSearch.toLowerCase();
    return data.input_activity.recent.filter(seg =>
      seg.app_name.toLowerCase().includes(q) ||
      seg.user_identity.toLowerCase().includes(q) ||
      (seg.hostname && seg.hostname.toLowerCase().includes(q)) ||
      (seg.window_title && seg.window_title.toLowerCase().includes(q))
    );
  }, [data?.input_activity?.recent, inputSearch]);

  const filteredRecentApps = useMemo(() => {
    if (!data?.recent_apps) return [];
    const q = recentAppSearch.toLowerCase();
    return data.recent_apps.filter(log =>
      log.app_name.toLowerCase().includes(q) ||
      (log.window_title && log.window_title.toLowerCase().includes(q)) ||
      log.user_identity.toLowerCase().includes(q) ||
      (log.hostname && log.hostname.toLowerCase().includes(q)) ||
      (log.category && log.category.toLowerCase().includes(q)) ||
      log.productivity_status.toLowerCase().includes(q)
    );
  }, [data?.recent_apps, recentAppSearch]);

  // CSV Exporter
  const handleExportCSV = () => {
    if (!data) return;
    let csvContent = 'data:text/csv;charset=utf-8,';

    if (activeTab === 0) {
      csvContent += 'Application Name,Category,Classification,Duration (Seconds),Active Users\n';
      filteredApps.forEach(a => {
        csvContent += `"${a.app_name}","${a.category || ''}","${a.productivity || 'Uncategorized'}",${a.total_seconds},${(a as any).users_count || 1}\n`;
      });
    } else if (activeTab === 1) {
      csvContent += 'Domain,Category,Classification,Duration (Seconds),Active Users\n';
      filteredSites.forEach(s => {
        csvContent += `"${s.domain}","${s.category || ''}","${s.productivity || 'Uncategorized'}",${s.total_seconds},${(s as any).users_count || 1}\n`;
      });
    } else if (activeTab === 2) {
      csvContent += 'Employee/User,Hostname,Team,Active Time (Seconds),Productive Time (Seconds),Idle Time (Seconds),Score (%)\n';
      filteredEmployees.forEach(e => {
        csvContent += `"${e.user_name}","${e.hostname}","${e.team_name}",${e.active_seconds},${e.productive_seconds},${e.idle_seconds},${e.productivity_score}%\n`;
      });
    } else if (activeTab === 3) {
      csvContent += 'Application,Keystrokes,Typing Seconds,Mouse Distance (px),Mouse Clicks,Jiggler Events\n';
      filteredInputApps.forEach(a => {
        csvContent += `"${a.app_name}",${a.keystroke_count},${a.active_typing_seconds},${a.mouse_distance_px},${a.mouse_clicks},${a.jiggler_events}\n`;
      });
    } else {
      csvContent += 'User,Endpoint,Application,Window Title,Classification,Start Time,Duration (Seconds)\n';
      filteredRecentApps.forEach(l => {
        const title = (l.window_title || '').replace(/"/g, '""');
        csvContent += `"${l.user_identity}","${l.hostname || ''}","${l.app_name}","${title}","${l.productivity_status}","${l.start_time}",${l.duration_seconds}\n`;
      });
    }

    const encodedUri = encodeURI(csvContent);
    const link = document.createElement('a');
    link.setAttribute('href', encodedUri);
    link.setAttribute('download', `sampat_productivity_${timeframe}_${Date.now()}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  const prodScore = data?.summary?.productivity_score ?? 0;

  const renderSkeletonSections = () => (
    <>
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        {Array.from({ length: 5 }).map((_, i) => (
          <Grid key={i} size={{ xs: 12, sm: 6, md: 2.4 }}>
            <StatCardSkeleton />
          </Grid>
        ))}
      </Grid>
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        <Grid size={{ xs: 12, md: 8 }}>
          <ChartCardSkeleton height={280} />
        </Grid>
        <Grid size={{ xs: 12, md: 4 }}>
          <ChartCardSkeleton height={280} />
        </Grid>
      </Grid>
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        <Grid size={{ xs: 12, md: 6 }}>
          <ChartCardSkeleton height={240} />
        </Grid>
        <Grid size={{ xs: 12, md: 6 }}>
          <ChartCardSkeleton height={240} />
        </Grid>
      </Grid>
      <Card>
        <TableContainer>
          <Table size="small">
            <TableBody>
              <TableRowsSkeleton columns={5} rows={6} />
            </TableBody>
          </Table>
        </TableContainer>
      </Card>
    </>
  );

  if (initialLoading) {
    return (
      <Box sx={{ p: 0.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
          <Typography variant="h6" sx={{ fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
            <TrendingUp fontSize="small" sx={{ color: '#2563EB' }} />
            Productivity Analytics
          </Typography>
        </Box>
        {renderSkeletonSections()}
      </Box>
    );
  }

  return (
    <Box sx={{ p: 0.5 }}>

      {/* ── Page Header Toolbar ── */}
      <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'stretch', sm: 'center' }, justifyContent: 'space-between', gap: 1.5, mb: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <Typography variant="h6" sx={{ fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
            <TrendingUp fontSize="small" sx={{ color: '#2563EB' }} />
            Productivity Analytics
          </Typography>
          <Chip
            label={`${prodScore}% Score`}
            size="small"
            sx={{
              height: 18,
              fontSize: '0.62rem',
              fontWeight: 700,
              bgcolor: prodScore >= 70 ? 'rgba(16, 185, 129, 0.12)' : prodScore >= 50 ? 'rgba(245, 158, 11, 0.12)' : 'rgba(239, 68, 68, 0.12)',
              color: prodScore >= 70 ? '#10B981' : prodScore >= 50 ? '#F59E0B' : '#EF4444',
            }}
          />
        </Box>

        <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1, alignItems: 'center' }}>
          <Button
            variant="outlined"
            size="small"
            startIcon={<Download fontSize="small" />}
            onClick={handleExportCSV}
            sx={{ height: 32, fontSize: '0.72rem', px: 1.5 }}
          >
            Export CSV
          </Button>

          <Button
            variant="contained"
            size="small"
            startIcon={<Refresh fontSize="small" />}
            onClick={fetchAnalytics}
            sx={{ height: 32, fontSize: '0.72rem', px: 1.5 }}
          >
            Refresh
          </Button>
        </Box>
      </Box>

      {/* ── Compact Filter Toolbar ── */}
      <Card sx={{ mb: 1.5 }}>
        <CardContent sx={{ p: 1.25, '&:last-child': { pb: 1.25 } }}>
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1 }}>
            {/* Left: Timeframe chips */}
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, flexWrap: 'wrap' }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, mr: 0.25 }}>
                <CalendarToday sx={{ fontSize: 14, color: '#64748B' }} />
                <Typography variant="body2" sx={{ fontWeight: 700, fontSize: '0.68rem', color: '#64748B', textTransform: 'uppercase', letterSpacing: 0.5 }}>
                  Range:
                </Typography>
              </Box>

              {TIMEFRAME_PRESETS.map((p) => {
                const active = timeframe === p.id;
                return (
                  <Chip
                    key={p.id}
                    label={p.label}
                    size="small"
                    onClick={() => {
                      if (p.id === 'custom' && (!startDate || !endDate)) {
                        const now = new Date();
                        const todayStr = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
                        if (!startDate) setStartDate(todayStr);
                        if (!endDate) setEndDate(todayStr);
                      }
                      setTimeframe(p.id);
                    }}
                    sx={{
                      height: 22,
                      fontSize: '0.68rem',
                      fontWeight: 600,
                      cursor: 'pointer',
                      bgcolor: active ? '#2563EB' : '#F1F5F9',
                      color: active ? '#FFFFFF' : '#334155',
                      border: active ? '1px solid #2563EB' : '1px solid #E2E8F0',
                      '&:hover': {
                        bgcolor: active ? '#1D4ED8' : '#E2E8F0',
                      },
                    }}
                  />
                );
              })}

              {timeframe === 'custom' && (
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, ml: 0.5, flexWrap: 'wrap' }}>
                  <TextField
                    label="From"
                    type="date"
                    size="small"
                    slotProps={{ inputLabel: { shrink: true, sx: { fontSize: '0.72rem' } } }}
                    value={startDate}
                    onChange={(e) => setStartDate(e.target.value)}
                    sx={{ width: 125, '& .MuiOutlinedInput-root': { height: 28, fontSize: '0.7rem' } }}
                  />
                  <TextField
                    label="Start Time"
                    type="time"
                    size="small"
                    slotProps={{ inputLabel: { shrink: true, sx: { fontSize: '0.72rem' } } }}
                    value={startTime}
                    onChange={(e) => setStartTime(e.target.value)}
                    sx={{ width: 108, '& .MuiOutlinedInput-root': { height: 28, fontSize: '0.7rem' } }}
                  />
                  <Typography variant="caption" sx={{ color: '#94A3B8', fontSize: '0.65rem' }}>-</Typography>
                  <TextField
                    label="To"
                    type="date"
                    size="small"
                    slotProps={{ inputLabel: { shrink: true, sx: { fontSize: '0.72rem' } } }}
                    value={endDate}
                    onChange={(e) => setEndDate(e.target.value)}
                    sx={{ width: 125, '& .MuiOutlinedInput-root': { height: 28, fontSize: '0.7rem' } }}
                  />
                  <TextField
                    label="End Time"
                    type="time"
                    size="small"
                    slotProps={{ inputLabel: { shrink: true, sx: { fontSize: '0.72rem' } } }}
                    value={endTime}
                    onChange={(e) => setEndTime(e.target.value)}
                    sx={{ width: 108, '& .MuiOutlinedInput-root': { height: 28, fontSize: '0.7rem' } }}
                  />
                </Box>
              )}
            </Box>

            {/* Right: Dropdowns */}
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, flexWrap: 'wrap' }}>
              <FormControl size="small" sx={{ minWidth: 140 }}>
                <InputLabel id="team-filter-label" sx={{ fontSize: '0.72rem' }}>Team</InputLabel>
                <Select
                  labelId="team-filter-label"
                  value={selectedTeam}
                  label="Team"
                  onChange={(e) => setSelectedTeam(e.target.value)}
                  sx={{ height: 28, fontSize: '0.72rem' }}
                >
                  <MenuItem value="all" sx={{ fontSize: '0.72rem' }}>All Teams</MenuItem>
                  <MenuItem value="unassigned" sx={{ fontSize: '0.72rem' }}>Unassigned</MenuItem>
                  {teams.map((t) => (
                    <MenuItem key={t.id} value={t.id} sx={{ fontSize: '0.72rem' }}>{t.name}</MenuItem>
                  ))}
                </Select>
              </FormControl>

              <FormControl size="small" sx={{ minWidth: 160 }}>
                <InputLabel id="device-filter-label" sx={{ fontSize: '0.72rem' }}>Endpoint / User</InputLabel>
                <Select
                  labelId="device-filter-label"
                  value={selectedDevice}
                  label="Endpoint / User"
                  onChange={(e) => setSelectedDevice(e.target.value)}
                  sx={{ height: 28, fontSize: '0.72rem' }}
                >
                  <MenuItem value="all" sx={{ fontSize: '0.72rem' }}>All Endpoints</MenuItem>
                  {devices.map((d) => (
                    <MenuItem key={d.id} value={d.id} sx={{ fontSize: '0.72rem' }}>
                      {d.hostname} ({d.custom_user_name || d.status_state?.current_user || 'No user'})
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>

              <FormControl size="small" sx={{ minWidth: 120 }}>
                <InputLabel id="prod-filter-label" sx={{ fontSize: '0.72rem' }}>Category</InputLabel>
                <Select
                  labelId="prod-filter-label"
                  value={productivityFilter}
                  label="Category"
                  onChange={(e) => setProductivityFilter(e.target.value)}
                  sx={{ height: 28, fontSize: '0.72rem' }}
                >
                  <MenuItem value="all" sx={{ fontSize: '0.72rem' }}>All Types</MenuItem>
                  <MenuItem value="productive" sx={{ fontSize: '0.72rem' }}>Productive</MenuItem>
                  <MenuItem value="neutral" sx={{ fontSize: '0.72rem' }}>Neutral</MenuItem>
                  <MenuItem value="unproductive" sx={{ fontSize: '0.72rem' }}>Unproductive</MenuItem>
                  <MenuItem value="uncategorized" sx={{ fontSize: '0.72rem' }}>Uncategorized</MenuItem>
                </Select>
              </FormControl>
            </Box>
          </Box>
        </CardContent>
      </Card>

      {loading ? renderSkeletonSections() : (
        <>
      {/* ── Top 5 KPI Stat Cards (Matching Dashboard StatCard layout) ── */}
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        {/* Productivity Score */}
        <Grid size={{ xs: 12, sm: 6, md: 2.4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 1.25 }}>
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
                <Box sx={{ flex: 1 }}>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 0.8, fontWeight: 700 }}>
                    Productivity Score
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 800, color: '#0F172A', fontSize: '1.2rem', lineHeight: 1.2 }}>
                    {prodScore}%
                  </Typography>
                  <LinearProgress
                    variant="determinate"
                    value={Math.min(100, prodScore)}
                    sx={{
                      height: 4,
                      borderRadius: 2,
                      bgcolor: '#F1F5F9',
                      '& .MuiLinearProgress-bar': { bgcolor: '#10B981', borderRadius: 2 },
                      mt: 0.75,
                      mb: 0.5,
                      width: '90%',
                    }}
                  />
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', fontSize: '0.66rem' }}>
                    Focus proportion
                  </Typography>
                </Box>
                <Avatar sx={{ bgcolor: 'rgba(16, 185, 129, 0.1)', color: '#10B981', width: 34, height: 34, border: '1px solid rgba(16, 185, 129, 0.2)' }}>
                  <TrendingUp sx={{ fontSize: 18 }} />
                </Avatar>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Total Active Time */}
        <Grid size={{ xs: 12, sm: 6, md: 2.4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 1.25 }}>
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
                <Box>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 0.8, fontWeight: 700 }}>
                    Active Time
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 800, color: '#0F172A', fontSize: '1.2rem', lineHeight: 1.2 }}>
                    {fmtDuration(data?.summary?.active_time_seconds)}
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1, fontSize: '0.66rem' }}>
                    {data?.summary?.devices_count ?? 0} endpoints • {data?.summary?.active_users_count ?? 0} users
                  </Typography>
                </Box>
                <Avatar sx={{ bgcolor: '#EFF6FF', color: '#2563EB', width: 34, height: 34, border: '1px solid #DBEAFE' }}>
                  <AccessTime sx={{ fontSize: 18 }} />
                </Avatar>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Productive Time */}
        <Grid size={{ xs: 12, sm: 6, md: 2.4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 1.25 }}>
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
                <Box>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 0.8, fontWeight: 700 }}>
                    Productive Time
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 800, color: '#10B981', fontSize: '1.2rem', lineHeight: 1.2 }}>
                    {fmtDuration(data?.summary?.productive_seconds)}
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1, fontSize: '0.66rem' }}>
                    Target work focus
                  </Typography>
                </Box>
                <Avatar sx={{ bgcolor: 'rgba(16, 185, 129, 0.1)', color: '#10B981', width: 34, height: 34, border: '1px solid rgba(16, 185, 129, 0.2)' }}>
                  <CheckCircle sx={{ fontSize: 18 }} />
                </Avatar>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Idle Time */}
        <Grid size={{ xs: 12, sm: 6, md: 2.4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 1.25 }}>
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
                <Box>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 0.8, fontWeight: 700 }}>
                    Idle Time
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 800, color: '#475569', fontSize: '1.2rem', lineHeight: 1.2 }}>
                    {fmtDuration(data?.summary?.idle_seconds)}
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1, fontSize: '0.66rem' }}>
                    Idle ratio: {data?.summary?.idle_ratio ?? 0}%
                  </Typography>
                </Box>
                <Avatar sx={{ bgcolor: 'rgba(100, 116, 139, 0.1)', color: '#64748B', width: 34, height: 34, border: '1px solid rgba(100, 116, 139, 0.2)' }}>
                  <HourglassEmpty sx={{ fontSize: 18 }} />
                </Avatar>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Unproductive Time */}
        <Grid size={{ xs: 12, sm: 6, md: 2.4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 1.25 }}>
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
                <Box>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 0.8, fontWeight: 700 }}>
                    Unproductive
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 800, color: '#EF4444', fontSize: '1.2rem', lineHeight: 1.2 }}>
                    {fmtDuration(data?.summary?.unproductive_seconds)}
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1, fontSize: '0.66rem' }}>
                    Distractions & social
                  </Typography>
                </Box>
                <Avatar sx={{ bgcolor: 'rgba(239, 68, 68, 0.1)', color: '#EF4444', width: 34, height: 34, border: '1px solid rgba(239, 68, 68, 0.2)' }}>
                  <Block sx={{ fontSize: 18 }} />
                </Avatar>
              </Box>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* ── Charts Row (Height 280, matching Dashboard widgets) ── */}
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        {/* Hourly Timeline */}
        <Grid size={{ xs: 12, md: 8 }}>
          <Card sx={{ height: 280, display: 'flex', flexDirection: 'column' }}>
            <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Timeline fontSize="small" sx={{ color: '#2563EB' }} /> Hourly Workday Timeline
                </Typography>
                <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>
                  Local Working Hours Interval
                </Typography>
              </Box>

              {timelineData.length === 0 ? (
                <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No activity records for this timeframe</Typography>
                </Box>
              ) : (
                <Box sx={{ flex: 1, minHeight: 0 }}>
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={timelineData} margin={{ top: 5, right: 10, left: -20, bottom: 0 }}>
                      <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                      <XAxis dataKey="displayHour" tick={{ fontSize: 9, fill: '#64748B' }} stroke="#CBD5E1" />
                      <YAxis tick={{ fontSize: 9, fill: '#64748B' }} stroke="#CBD5E1" tickFormatter={(v) => fmtDuration(Math.round(Number(v) * 60))} />
                      <RechartsTooltip
                        content={({ active, payload }) => {
                          if (!active || !payload || payload.length === 0) return null;
                          const row = payload[0]?.payload;
                          const totalMins =
                            (row?.productive_minutes || 0) +
                            (row?.neutral_minutes || 0) +
                            (row?.unproductive_minutes || 0) +
                            (row?.uncategorized_minutes || 0) +
                            (row?.idle_minutes || 0);
                          const empCount = row?.employees_count ?? 0;
                          return (
                            <Box
                              sx={{
                                bgcolor: '#FFFFFF',
                                borderRadius: 1.5,
                                border: '1px solid #E2E8F0',
                                boxShadow: '0 2px 8px rgba(0,0,0,0.08)',
                                p: 1,
                                fontSize: '0.72rem',
                              }}
                            >
                              <Typography sx={{ fontWeight: 700, fontSize: '0.75rem', color: '#0F172A', mb: 0.25 }}>
                                {row?.displayHour} • {empCount} {empCount === 1 ? 'employee' : 'employees'}
                              </Typography>
                              <Typography sx={{ fontSize: '0.7rem', color: '#475569', mb: 0.5, fontWeight: 600 }}>
                                {empCount > 1 ? 'Average Employee Time: ' : 'Total Time: '}
                                {fmtDuration(Math.round(totalMins * 60))}
                              </Typography>
                              {payload.map((entry: any) => (
                                Number(entry.value) > 0 && (
                                  <Box key={entry.dataKey} sx={{ display: 'flex', justifyContent: 'space-between', gap: 1.5, color: entry.color }}>
                                    <span>{entry.name}</span>
                                    <span style={{ fontWeight: 700 }}>{fmtDuration(Math.round(Number(entry.value) * 60))}</span>
                                  </Box>
                                )
                              ))}
                            </Box>
                          );
                        }}
                      />
                      <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem', paddingTop: '4px' }} />
                      <Bar dataKey="productive_minutes" name="Productive" stackId="a" fill={PRODUCTIVITY_COLORS.Productive} radius={[0, 0, 0, 0]} />
                      <Bar dataKey="neutral_minutes" name="Neutral" stackId="a" fill={PRODUCTIVITY_COLORS.Neutral} />
                      <Bar dataKey="unproductive_minutes" name="Unproductive" stackId="a" fill={PRODUCTIVITY_COLORS.Unproductive} />
                      <Bar dataKey="uncategorized_minutes" name="Uncategorized" stackId="a" fill={PRODUCTIVITY_COLORS.Uncategorized} />
                      <Bar dataKey="idle_minutes" name="Idle" stackId="a" fill={PRODUCTIVITY_COLORS.Idle} radius={[3, 3, 0, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>

        {/* Productivity Donut */}
        <Grid size={{ xs: 12, md: 4 }}>
          <Card sx={{ height: 280, display: 'flex', flexDirection: 'column' }}>
            <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
              <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                <PieChartIcon fontSize="small" sx={{ color: '#2563EB' }} /> Productivity Distribution
              </Typography>

              {pieData.length === 0 ? (
                <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No classification data</Typography>
                </Box>
              ) : (
                <Box sx={{ flex: 1, minHeight: 0, display: 'flex', flexDirection: 'column' }}>
                  <Box sx={{ flex: 1, minHeight: 0 }}>
                    <ResponsiveContainer width="100%" height="100%">
                      <PieChart>
                        <Pie
                          data={pieData}
                          dataKey="value"
                          nameKey="name"
                          cx="50%"
                          cy="50%"
                          innerRadius={45}
                          outerRadius={70}
                          paddingAngle={3}
                        >
                          {pieData.map((entry, index) => (
                            <Cell key={`cell-${index}`} fill={entry.color} />
                          ))}
                        </Pie>
                        <RechartsTooltip
                          formatter={(val: any) => fmtDuration(Number(val))}
                          contentStyle={{
                            borderRadius: 8,
                            border: '1px solid #E2E8F0',
                            fontSize: '0.72rem',
                            padding: '6px 10px',
                          }}
                        />
                      </PieChart>
                    </ResponsiveContainer>
                  </Box>

                  {/* Donut Legend footer */}
                  <Box sx={{ display: 'flex', justifyContent: 'space-around', pt: 1, borderTop: '1px solid #F1F5F9' }}>
                    {[
                      { label: 'Productive', color: PRODUCTIVITY_COLORS.Productive, sec: data?.summary?.productive_seconds ?? 0 },
                      { label: 'Neutral', color: PRODUCTIVITY_COLORS.Neutral, sec: data?.summary?.neutral_seconds ?? 0 },
                      { label: 'Unproductive', color: PRODUCTIVITY_COLORS.Unproductive, sec: data?.summary?.unproductive_seconds ?? 0 },
                      { label: 'Uncategorized', color: PRODUCTIVITY_COLORS.Uncategorized, sec: data?.summary?.uncategorized_seconds ?? 0 },
                    ].map(({ label, color, sec }) => (
                      <Box key={label} sx={{ textAlign: 'center' }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 0.5 }}>
                          <Box sx={{ width: 6, height: 6, borderRadius: '50%', bgcolor: color }} />
                          <Typography sx={{ fontSize: '0.65rem', fontWeight: 700, color: '#334155' }}>{label}</Typography>
                        </Box>
                        <Typography sx={{ fontSize: '0.62rem', color: '#64748B' }}>
                          {fmtDuration(sec)}
                        </Typography>
                      </Box>
                    ))}
                  </Box>
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* ── Team Comparison & Category Activity (Height 240) ── */}
      <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
        {/* Team Productivity */}
        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: 240, display: 'flex', flexDirection: 'column' }}>
            <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Group fontSize="small" sx={{ color: '#2563EB' }} /> Team Productivity Comparison
                </Typography>
                <Chip
                  label={`${data?.team_productivity?.length ?? 0} Teams`}
                  size="small"
                  sx={{ height: 16, fontSize: '0.58rem' }}
                />
              </Box>

              {(!data?.team_productivity || data.team_productivity.length === 0) ? (
                <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No team metrics recorded</Typography>
                </Box>
              ) : (
                <Box sx={{ flex: 1, overflowY: 'auto', pr: 0.5, display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                  {data.team_productivity.map((team) => (
                    <Box key={team.team_name}>
                      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 0.25 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                          <Typography sx={{ fontSize: '0.72rem', fontWeight: 600, color: '#0F172A' }}>
                            {team.team_name}
                          </Typography>
                          <Chip
                            label={`${team.devices_count} devices`}
                            size="small"
                            sx={{ height: 14, fontSize: '0.55rem', px: 0.25 }}
                          />
                        </Box>
                        <Typography sx={{ fontSize: '0.7rem', fontWeight: 700, color: '#10B981' }}>
                          {team.productivity_score}% ({fmtDuration(team.productive_seconds)})
                        </Typography>
                      </Box>
                      <LinearProgress
                        variant="determinate"
                        value={Math.min(100, team.productivity_score)}
                        sx={{
                          height: 5,
                          borderRadius: 2.5,
                          bgcolor: '#F1F5F9',
                          '& .MuiLinearProgress-bar': { bgcolor: '#2563EB', borderRadius: 2.5 },
                        }}
                      />
                    </Box>
                  ))}
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>

        {/* Categories Breakdown */}
        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: 240, display: 'flex', flexDirection: 'column' }}>
            <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Apps fontSize="small" sx={{ color: '#2563EB' }} /> Activity Categories
                </Typography>
                <Chip
                  label={`${data?.categories?.length ?? 0} Categories`}
                  size="small"
                  sx={{ height: 16, fontSize: '0.58rem' }}
                />
              </Box>

              {(!data?.categories || data.categories.length === 0) ? (
                <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No category data recorded</Typography>
                </Box>
              ) : (
                <Box sx={{ flex: 1, overflowY: 'auto', pr: 0.5, display: 'flex', flexDirection: 'column', gap: 1.25 }}>
                  {data.categories.map((cat) => {
                    const color = cat.productivity === 'Productive'
                      ? '#10B981'
                      : cat.productivity === 'Unproductive'
                        ? '#EF4444'
                        : '#F59E0B';
                    return (
                      <Box key={cat.name}>
                        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 0.25 }}>
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                            <Box sx={{ width: 6, height: 6, borderRadius: '50%', bgcolor: color }} />
                            <Typography sx={{ fontSize: '0.72rem', fontWeight: 600, color: '#334155' }}>
                              {cat.name}
                            </Typography>
                            <Chip
                              label={cat.productivity}
                              size="small"
                              sx={{
                                height: 14,
                                fontSize: '0.55rem',
                                bgcolor: `${color}12`,
                                color: color,
                                px: 0.25,
                              }}
                            />
                          </Box>
                          <Typography sx={{ fontSize: '0.7rem', fontWeight: 700, color: '#0F172A' }}>
                            {fmtDuration(cat.total_seconds)} ({cat.percentage}%)
                          </Typography>
                        </Box>
                        <LinearProgress
                          variant="determinate"
                          value={Math.min(100, cat.percentage)}
                          sx={{
                            height: 4,
                            borderRadius: 2,
                            bgcolor: '#F1F5F9',
                            '& .MuiLinearProgress-bar': { bgcolor: color, borderRadius: 2 },
                          }}
                        />
                      </Box>
                    );
                  })}
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* ── Device Power & Activity Timeline (Today) ── */}
      {data?.device_power_sessions && data.device_power_sessions.length > 0 && (
        <Card sx={{ mb: 1.5, border: '1px solid #E2E8F0' }}>
          <CardContent sx={{ p: 1.5, '&:last-child': { pb: 1.5 } }}>
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5, flexWrap: 'wrap', gap: 1 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <Avatar sx={{ bgcolor: '#EFF6FF', color: '#2563EB', width: 28, height: 28 }}>
                  <PowerSettingsNew sx={{ fontSize: 16 }} />
                </Avatar>
                <Box>
                  <Typography variant="subtitle2" sx={{ color: '#0F172A', fontWeight: 700, fontSize: '0.85rem', lineHeight: 1.2 }}>
                    Endpoint Power & Activity Timeline (Today)
                  </Typography>
                  <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.66rem' }}>
                    Real-time machine ON/OFF telemetry from heartbeat sensor
                  </Typography>
                </Box>
              </Box>

              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                  <Box sx={{ width: 8, height: 8, borderRadius: '50%', bgcolor: '#10B981' }} />
                  <Typography variant="caption" sx={{ fontSize: '0.68rem', fontWeight: 600, color: '#334155' }}>
                    Machine ON / Active
                  </Typography>
                </Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                  <Box sx={{ width: 8, height: 8, borderRadius: '50%', bgcolor: '#94A3B8' }} />
                  <Typography variant="caption" sx={{ fontSize: '0.68rem', fontWeight: 600, color: '#64748B' }}>
                    Machine OFF / Sleep
                  </Typography>
                </Box>
              </Box>
            </Box>

            <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
              {data.device_power_sessions.map((dev) => {
                const isDeviceCurrentlyOnline = dev.is_currently_online ?? dev.current_status === 'Online';
                const formatTime = (iso?: string | null, fallback?: string | null) => {
                  if (iso) {
                    const parsed = new Date(iso);
                    if (!Number.isNaN(parsed.getTime())) {
                      return parsed.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
                    }
                  }
                  return fallback || 'N/A';
                };
                const firstOnDisplay = formatTime(dev.first_on_time, dev.first_on);
                const lastSeenDisplay = formatTime(dev.last_seen_time, dev.last_seen);

                return (
                <Box
                  key={dev.device_id}
                  sx={{
                    p: 1.5,
                    borderRadius: 2,
                    bgcolor: '#F8FAFC',
                    border: '1px solid #E2E8F0'
                  }}
                >
                  {/* Device Header & Quick Stats */}
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1, mb: 1.25 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                      <Laptop sx={{ fontSize: 18, color: '#2563EB' }} />
                      <Typography sx={{ fontSize: '0.8rem', fontWeight: 700, color: '#0F172A' }}>
                        {dev.hostname || 'Endpoint Device'}
                      </Typography>
                      {dev.user_name && (
                        <Typography sx={{ fontSize: '0.72rem', color: '#64748B' }}>
                          ({dev.user_name})
                        </Typography>
                      )}
                      <Chip
                        icon={<Circle sx={{ fontSize: '8px !important', color: isDeviceCurrentlyOnline ? '#10B981' : '#94A3B8' }} />}
                        label={isDeviceCurrentlyOnline ? 'ONLINE' : 'OFFLINE'}
                        size="small"
                        sx={{
                          height: 18,
                          fontSize: '0.6rem',
                          fontWeight: 700,
                          bgcolor: isDeviceCurrentlyOnline ? 'rgba(16, 185, 129, 0.12)' : 'rgba(148, 163, 184, 0.15)',
                          color: isDeviceCurrentlyOnline ? '#059669' : '#64748B',
                          border: `1px solid ${isDeviceCurrentlyOnline ? 'rgba(16, 185, 129, 0.3)' : 'rgba(148, 163, 184, 0.3)'}`
                        }}
                      />
                    </Box>

                    {/* Stats Badges */}
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, flexWrap: 'wrap' }}>
                      <Box sx={{ textAlign: 'right' }}>
                        <Typography variant="caption" sx={{ fontSize: '0.62rem', color: '#64748B', display: 'block', textTransform: 'uppercase' }}>
                          First Boot / ON Today
                        </Typography>
                        <Typography sx={{ fontSize: '0.75rem', fontWeight: 700, color: '#2563EB' }}>
                          {firstOnDisplay}
                        </Typography>
                      </Box>
                      <Box sx={{ width: '1px', height: 20, bgcolor: '#E2E8F0' }} />
                      <Box sx={{ textAlign: 'right' }}>
                        <Typography variant="caption" sx={{ fontSize: '0.62rem', color: '#64748B', display: 'block', textTransform: 'uppercase' }}>
                          Last Heartbeat
                        </Typography>
                        <Typography sx={{ fontSize: '0.75rem', fontWeight: 700, color: '#0F172A' }}>
                          {lastSeenDisplay}
                        </Typography>
                      </Box>
                      <Box sx={{ width: '1px', height: 20, bgcolor: '#E2E8F0' }} />
                      <Box sx={{ textAlign: 'right' }}>
                        <Typography variant="caption" sx={{ fontSize: '0.62rem', color: '#64748B', display: 'block', textTransform: 'uppercase' }}>
                          Total Machine ON
                        </Typography>
                        <Typography sx={{ fontSize: '0.75rem', fontWeight: 700, color: '#10B981' }}>
                          {fmtDuration(dev.total_on_seconds)}
                        </Typography>
                      </Box>
                      <Box sx={{ width: '1px', height: 20, bgcolor: '#E2E8F0' }} />
                      <Box sx={{ textAlign: 'right' }}>
                        <Typography variant="caption" sx={{ fontSize: '0.62rem', color: '#64748B', display: 'block', textTransform: 'uppercase' }}>
                          Total Standby / OFF
                        </Typography>
                        <Typography sx={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748B' }}>
                          {fmtDuration(dev.total_off_seconds)}
                        </Typography>
                      </Box>
                    </Box>
                  </Box>

                  {/* Visual Day-Strip Bar */}
                  {dev.sessions && dev.sessions.length > 0 && (
                    <Box sx={{ mb: 1.25 }}>
                      <Typography variant="caption" sx={{ fontSize: '0.63rem', color: '#64748B', mb: 0.5, display: 'block' }}>
                        Timeline Sequence (Turned ON vs Shutdown/Sleep Intervals):
                      </Typography>
                      <Box
                        sx={{
                          display: 'flex',
                          height: 22,
                          width: '100%',
                          borderRadius: 1,
                          overflow: 'hidden',
                          bgcolor: '#E2E8F0',
                          border: '1px solid rgba(0,0,0,0.06)'
                        }}
                      >
                        {dev.sessions.map((s, idx) => {
                          const isOnline = s.status === 'ON';
                          const flexVal = Math.max(1, s.duration_seconds);
                          const startTime = formatTime(s.start_time, s.start);
                          const endTime = formatTime(s.end_time, s.end);
                          const tooltipTitle = `${isOnline ? '🟢 Machine ON' : '⚪ Machine OFF'}: ${startTime} - ${endTime} (${fmtDuration(s.duration_seconds)})`;

                          return (
                            <Tooltip key={idx} title={tooltipTitle} arrow>
                              <Box
                                sx={{
                                  flex: flexVal,
                                  bgcolor: isOnline ? '#10B981' : '#94A3B8',
                                  transition: 'opacity 0.15s ease',
                                  cursor: 'pointer',
                                  borderRight: idx < dev.sessions.length - 1 ? '1px solid rgba(255,255,255,0.4)' : 'none',
                                  '&:hover': {
                                    opacity: 0.85,
                                    filter: 'brightness(1.1)'
                                  }
                                }}
                              />
                            </Tooltip>
                          );
                        })}
                      </Box>
                    </Box>
                  )}

                  {/* Detailed Intervals Tag List */}
                  {dev.sessions && dev.sessions.length > 0 && (
                    <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.75, alignItems: 'center' }}>
                      <Typography variant="caption" sx={{ fontSize: '0.62rem', fontWeight: 600, color: '#475569' }}>
                        Session Log:
                      </Typography>
                      {dev.sessions.map((s, idx) => {
                        const isOnline = s.status === 'ON';
                        const startTime = formatTime(s.start_time, s.start);
                        const endTime = formatTime(s.end_time, s.end);
                        return (
                          <Chip
                            key={idx}
                            size="small"
                            variant="outlined"
                            label={
                              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                                <Box sx={{ width: 6, height: 6, borderRadius: '50%', bgcolor: isOnline ? '#10B981' : '#94A3B8' }} />
                                <span>{isOnline ? 'ON' : 'OFF'}: {startTime} – {endTime}</span>
                                <span style={{ fontWeight: 700, color: isOnline ? '#059669' : '#475569' }}>({fmtDuration(s.duration_seconds)})</span>
                              </Box>
                            }
                            sx={{
                              height: 22,
                              fontSize: '0.62rem',
                              borderColor: isOnline ? 'rgba(16, 185, 129, 0.35)' : 'rgba(148, 163, 184, 0.35)',
                              bgcolor: isOnline ? 'rgba(16, 185, 129, 0.05)' : 'rgba(148, 163, 184, 0.05)',
                              px: 0.25
                            }}
                          />
                        );
                      })}
                    </Box>
                  )}
                </Box>
                );
              })}
            </Box>
          </CardContent>
        </Card>
      )}

      {/* ── Detailed Telemetry Tables ── */}
      <Card sx={{ mb: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', px: 1.5, py: 0.5, borderBottom: '1px solid #E2E8F0', flexWrap: 'wrap', gap: 1 }}>
          <Tabs
            value={activeTab}
            onChange={(_, val) => setActiveTab(val)}
            sx={{
              minHeight: 36,
              '& .MuiTab-root': {
                minHeight: 36,
                py: 0.5,
                px: 1.5,
                fontSize: '0.72rem',
                fontWeight: 600,
                color: '#64748B',
                '&.Mui-selected': { color: '#2563EB' },
              },
              '& .MuiTabs-indicator': { bgcolor: '#2563EB' },
            }}
          >
            <Tab icon={<Apps sx={{ fontSize: 16 }} />} iconPosition="start" label={`Applications (${filteredApps.length})`} />
            <Tab icon={<Language sx={{ fontSize: 16 }} />} iconPosition="start" label={`Websites (${filteredSites.length})`} />
            <Tab icon={<Devices sx={{ fontSize: 16 }} />} iconPosition="start" label={`Endpoints (${filteredEmployees.length})`} />
            <Tab icon={<Keyboard sx={{ fontSize: 16 }} />} iconPosition="start" label={`Input Activity (${filteredInputApps.length})`} />
            <Tab icon={<AccessTime sx={{ fontSize: 16 }} />} iconPosition="start" label={`Recent App Logs (${filteredRecentApps.length})`} />
          </Tabs>

          <TextField
            size="small"
            placeholder={
              activeTab === 0
                ? 'Filter apps...'
                : activeTab === 1
                  ? 'Filter domains...'
                  : activeTab === 2
                    ? 'Filter endpoints...'
                    : activeTab === 3
                      ? 'Filter input activity...'
                      : 'Filter app or window title...'
            }
            value={
              activeTab === 0
                ? appSearch
                : activeTab === 1
                  ? siteSearch
                  : activeTab === 2
                    ? employeeSearch
                    : activeTab === 3
                      ? inputSearch
                      : recentAppSearch
            }
            onChange={(e) => {
              if (activeTab === 0) setAppSearch(e.target.value);
              else if (activeTab === 1) setSiteSearch(e.target.value);
              else if (activeTab === 2) setEmployeeSearch(e.target.value);
              else if (activeTab === 3) setInputSearch(e.target.value);
              else setRecentAppSearch(e.target.value);
            }}
            slotProps={{
              input: {
                startAdornment: (
                  <InputAdornment position="start">
                    <Search sx={{ fontSize: 15, color: '#94A3B8' }} />
                  </InputAdornment>
                ),
              },
            }}
            sx={{
              width: 200,
              '& .MuiOutlinedInput-root': {
                height: 28,
                fontSize: '0.72rem',
              },
            }}
          />
        </Box>

        {/* Tab 0: Applications */}
        {activeTab === 0 && (
          <TableContainer sx={{ maxHeight: 360 }}>
            <Table size="small" stickyHeader>
              <TableHead>
                <TableRow>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Application</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Category</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Classification</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Duration</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Active Users</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filteredApps.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={5} sx={{ py: 4, textAlign: 'center', color: '#94A3B8', fontSize: '0.72rem' }}>
                      No application activity logged
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredApps.map((app, idx) => {
                    const color = PRODUCTIVITY_COLORS[app.productivity as keyof typeof PRODUCTIVITY_COLORS] || PRODUCTIVITY_COLORS.Uncategorized;
                    return (
                      <TableRow key={idx} hover>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>
                          {app.app_name}
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }}>
                          {app.category || 'General'}
                        </TableCell>
                        <TableCell sx={{ py: 0.5 }}>
                          <Chip
                            label={app.productivity || 'Uncategorized'}
                            size="small"
                            sx={{
                              height: 16,
                              fontSize: '0.58rem',
                              bgcolor: `${color}12`,
                              color: color,
                            }}
                          />
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700 }} align="right">
                          {fmtDuration(app.total_seconds)}
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }} align="right">
                          {(app as any).users_count || 1}
                        </TableCell>
                      </TableRow>
                    );
                  })
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}

        {/* Tab 1: Websites */}
        {activeTab === 1 && (
          <TableContainer sx={{ maxHeight: 360 }}>
            <Table size="small" stickyHeader>
              <TableHead>
                <TableRow>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Domain / URL</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Category</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Classification</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Duration</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Active Users</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filteredSites.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={5} sx={{ py: 4, textAlign: 'center', color: '#94A3B8', fontSize: '0.72rem' }}>
                      No website activity logged
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredSites.map((site, idx) => {
                    const color = PRODUCTIVITY_COLORS[site.productivity as keyof typeof PRODUCTIVITY_COLORS] || PRODUCTIVITY_COLORS.Uncategorized;
                    return (
                      <TableRow key={idx} hover>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600, color: '#2563EB' }}>
                          {site.domain}
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }}>
                          {site.category || 'Browsing'}
                        </TableCell>
                        <TableCell sx={{ py: 0.5 }}>
                          <Chip
                            label={site.productivity || 'Uncategorized'}
                            size="small"
                            sx={{
                              height: 16,
                              fontSize: '0.58rem',
                              bgcolor: `${color}12`,
                              color: color,
                            }}
                          />
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700 }} align="right">
                          {fmtDuration(site.total_seconds)}
                        </TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }} align="right">
                          {(site as any).users_count || 1}
                        </TableCell>
                      </TableRow>
                    );
                  })
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}

        {/* Tab 2: Employee Leaderboard */}
        {activeTab === 2 && (
          <TableContainer sx={{ maxHeight: 360 }}>
            <Table size="small" stickyHeader>
              <TableHead>
                <TableRow>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>User / Employee</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Hostname</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Team</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Active</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Productive</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Idle</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem', minWidth: 120 }}>Score</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filteredEmployees.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={7} sx={{ py: 4, textAlign: 'center', color: '#94A3B8', fontSize: '0.72rem' }}>
                      No endpoints registered
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredEmployees.map((emp, idx) => (
                    <TableRow key={idx} hover>
                      <TableCell sx={{ py: 0.5 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                          <Box sx={{ width: 6, height: 6, borderRadius: '50%', bgcolor: emp.is_online ? '#10B981' : '#94A3B8', flexShrink: 0 }} />
                          <Typography sx={{ fontSize: '0.7rem', fontWeight: 700, color: '#0F172A' }}>
                            {emp.user_name}
                          </Typography>
                        </Box>
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }}>
                        {emp.hostname}
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Chip
                          label={emp.team_name}
                          size="small"
                          sx={{
                            height: 16,
                            fontSize: '0.58rem',
                            bgcolor: emp.team_name !== 'Unassigned' ? '#EFF6FF' : '#F1F5F9',
                            color: emp.team_name !== 'Unassigned' ? '#2563EB' : '#64748B',
                          }}
                        />
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>
                        {fmtDuration(emp.active_seconds)}
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700, color: '#10B981' }}>
                        {fmtDuration(emp.productive_seconds)}
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }}>
                        {fmtDuration(emp.idle_seconds)}
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                          <Typography sx={{ fontSize: '0.7rem', fontWeight: 700, color: '#0F172A', minWidth: 28 }}>
                            {emp.productivity_score}%
                          </Typography>
                          <LinearProgress
                            variant="determinate"
                            value={Math.min(100, emp.productivity_score)}
                            sx={{
                              flex: 1,
                              height: 4,
                              borderRadius: 2,
                              bgcolor: '#F1F5F9',
                              '& .MuiLinearProgress-bar': { bgcolor: '#10B981', borderRadius: 2 },
                            }}
                          />
                        </Box>
                      </TableCell>
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}

        {/* Tab 3: Input Activity */}
        {activeTab === 3 && (
          <Box sx={{ p: 2, display: 'flex', flexDirection: 'column', gap: 2 }}>
            <Grid container spacing={1.5}>
              {[
                { label: 'Total Keystrokes', value: (data?.input_activity?.summary.total_keystrokes ?? 0).toLocaleString(), color: '#2563EB' },
                { label: 'Active Typing Time', value: fmtTypingDuration(data?.input_activity?.summary.active_typing_seconds ?? 0), color: '#0F172A' },
                { label: 'Mouse Distance', value: `${(data?.input_activity?.summary.total_mouse_distance_px ?? 0).toLocaleString()} px`, color: '#10B981' },
                { label: 'Mouse Clicks', value: (data?.input_activity?.summary.total_mouse_clicks ?? 0).toLocaleString(), color: '#8B5CF6' },
                {
                  label: 'Jiggler Detections',
                  value: String(data?.input_activity?.summary.jiggler_events ?? 0),
                  color: (data?.input_activity?.summary.jiggler_events ?? 0) > 0 ? '#EF4444' : '#64748B',
                },
              ].map((item) => (
                <Grid key={item.label} size={{ xs: 6, sm: 4, md: 2.4 }}>
                  <Card variant="outlined" sx={{ bgcolor: '#F8FAFC', borderColor: '#E2E8F0' }}>
                    <CardContent sx={{ p: 1.25, '&:last-child': { pb: 1.25 } }}>
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block', fontSize: '0.65rem', fontWeight: 700, textTransform: 'uppercase' }}>
                        {item.label}
                      </Typography>
                      <Typography variant="h6" sx={{ fontWeight: 800, color: item.color, fontSize: '1.1rem', mt: 0.25 }}>
                        {item.value}
                      </Typography>
                    </CardContent>
                  </Card>
                </Grid>
              ))}
            </Grid>

            <Grid container spacing={2}>
              {/* Keyboard & Mouse Activity by Application */}
              <Grid size={{ xs: 12, md: 6 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1, fontSize: '0.75rem', color: '#475569' }}>
                  Keyboard & Mouse Activity by Application
                </Typography>
                <TableContainer sx={{ maxHeight: 320, border: '1px solid #E2E8F0', borderRadius: 1.5 }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Application</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Keystrokes</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Typing Time</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Mouse Dist</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Clicks</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {filteredInputApps.length === 0 ? (
                        <TableRow>
                          <TableCell colSpan={5} align="center" sx={{ py: 4, color: '#94A3B8', fontSize: '0.72rem' }}>
                            No input activity metrics recorded in this timeframe.
                          </TableCell>
                        </TableRow>
                      ) : (
                        filteredInputApps.map((row) => (
                          <TableRow key={row.app_name} hover>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>
                              {row.app_name}
                              {row.jiggler_events > 0 && (
                                <Chip label={`Jiggler (${row.jiggler_events})`} size="small" color="error" sx={{ ml: 1, height: 16, fontSize: '0.58rem' }} />
                              )}
                            </TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{row.keystroke_count.toLocaleString()}</TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{fmtTypingDuration(row.active_typing_seconds)}</TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{row.mouse_distance_px.toLocaleString()} px</TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{row.mouse_clicks.toLocaleString()}</TableCell>
                          </TableRow>
                        ))
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </Grid>

              {/* Recent Input Segments */}
              <Grid size={{ xs: 12, md: 6 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 1, fontSize: '0.75rem', color: '#475569' }}>
                  Recent Input Segments
                </Typography>
                <TableContainer sx={{ maxHeight: 320, border: '1px solid #E2E8F0', borderRadius: 1.5 }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>User / Endpoint</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>App</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Start Time</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Keys</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Mouse</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Clicks</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {filteredInputRecent.length === 0 ? (
                        <TableRow>
                          <TableCell colSpan={6} align="center" sx={{ py: 4, color: '#94A3B8', fontSize: '0.72rem' }}>
                            No input segments recorded.
                          </TableCell>
                        </TableRow>
                      ) : (
                        filteredInputRecent.map((seg) => (
                          <TableRow key={seg.id} hover>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }}>
                              <Typography sx={{ fontSize: '0.7rem', fontWeight: 600, color: '#0F172A', lineHeight: 1.2 }}>
                                {seg.user_identity}
                              </Typography>
                              {seg.hostname && (
                                <Typography sx={{ fontSize: '0.6rem', color: '#64748B' }}>
                                  {seg.hostname}
                                </Typography>
                              )}
                            </TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>
                              {seg.app_name}
                              {seg.jiggler_suspected && (
                                <Chip label="Jiggler" size="small" color="error" sx={{ ml: 0.75, height: 16, fontSize: '0.58rem' }} />
                              )}
                            </TableCell>
                            <TableCell sx={{ py: 0.5, color: 'text.secondary', fontSize: '0.65rem' }}>
                              {new Date(seg.start_time).toLocaleString()}
                            </TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{seg.keystroke_count}</TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{seg.mouse_distance_px} px</TableCell>
                            <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{seg.mouse_clicks}</TableCell>
                          </TableRow>
                        ))
                      )}
                    </TableBody>
                  </Table>
                </TableContainer>
              </Grid>
            </Grid>
          </Box>
        )}

        {/* Tab 4: Recent Application Logs */}
        {activeTab === 4 && (
          <TableContainer sx={{ maxHeight: 400 }}>
            <Table size="small" stickyHeader>
              <TableHead>
                <TableRow>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>User / Endpoint</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Application</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem', minWidth: 240 }}>Window Title</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Category</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Start Time</TableCell>
                  <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Duration</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filteredRecentApps.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={6} sx={{ py: 4, textAlign: 'center', color: '#94A3B8', fontSize: '0.72rem' }}>
                      No application logs recorded matching filters
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredRecentApps.map((log) => {
                    const color = PRODUCTIVITY_COLORS[log.productivity_status as keyof typeof PRODUCTIVITY_COLORS] || PRODUCTIVITY_COLORS.Uncategorized;
                    return (
                      <TableRow key={log.id} hover>
                        <TableCell sx={{ py: 0.6 }}>
                          <Typography sx={{ fontSize: '0.7rem', fontWeight: 600, color: '#0F172A', lineHeight: 1.2 }}>
                            {log.user_identity}
                          </Typography>
                          {log.hostname && (
                            <Typography sx={{ fontSize: '0.6rem', color: '#64748B' }}>
                              {log.hostname}
                            </Typography>
                          )}
                        </TableCell>
                        <TableCell sx={{ py: 0.6, fontSize: '0.7rem', fontWeight: 600, whiteSpace: 'nowrap' }}>
                          {log.app_name}
                        </TableCell>
                        <TableCell sx={{ py: 0.6, fontSize: '0.7rem', color: '#334155', maxWidth: 420 }}>
                          <Tooltip title={log.window_title || '—'} placement="top-start">
                            <Typography sx={{ fontSize: '0.7rem', color: '#334155', whiteSpace: 'normal', wordBreak: 'break-word', lineHeight: 1.3 }}>
                              {log.window_title || '—'}
                            </Typography>
                          </Tooltip>
                        </TableCell>
                        <TableCell sx={{ py: 0.6, whiteSpace: 'nowrap' }}>
                          <Chip
                            label={log.productivity_status}
                            size="small"
                            sx={{
                              height: 16,
                              fontSize: '0.58rem',
                              fontWeight: 700,
                              bgcolor: `${color}15`,
                              color: color,
                            }}
                          />
                        </TableCell>
                        <TableCell sx={{ py: 0.6, fontSize: '0.65rem', color: '#64748B', whiteSpace: 'nowrap' }}>
                          {new Date(log.start_time).toLocaleString()}
                        </TableCell>
                        <TableCell sx={{ py: 0.6, fontSize: '0.7rem', fontWeight: 600, whiteSpace: 'nowrap' }} align="right">
                          {fmtTypingDuration(log.duration_seconds)}
                        </TableCell>
                      </TableRow>
                    );
                  })
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}
      </Card>
        </>
      )}
    </Box>
  );
}

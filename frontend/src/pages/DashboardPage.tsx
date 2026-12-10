import { useEffect, useState, useMemo } from 'react';
import { Link } from 'react-router-dom';
import {
  Grid, Card, CardContent, Typography, Box, Chip,
  Avatar, LinearProgress, Snackbar, Button, Dialog, DialogTitle,
  DialogContent, DialogActions, FormControl, InputLabel, Select,
  MenuItem, FormControlLabel, Switch, IconButton, TextField,
  Table, TableBody, TableCell, TableContainer, TableHead, TableRow,
} from '@mui/material';
import {
  Devices, CheckCircle, Warning, TrendingUp,
  ArrowUpward, ArrowDownward, Refresh, Search, Sort, Clear,
  DashboardCustomize, List, PieChart as PieChartIcon, BarChart as BarChartIcon,
  TableChart, ViewModule, Check
} from '@mui/icons-material';
import {
  PieChart, Pie, Cell, Tooltip, BarChart, Bar, XAxis, YAxis,
  CartesianGrid, ResponsiveContainer, Legend, RadialBarChart, RadialBar
} from 'recharts';
import {
  getDashboardSummary, getProductivity, getTopApps, getDashboardTeamIdleSummary, getAlerts, getDevices, resolveAlert,
  getErrorMessage, isDeviceOnline, type DashboardSummaryData, type ProductivityOverview, type TopApp,
  type TeamProductivityItem, type IdleActiveBreakdownItem, type AlertItem, type Device, type DateRange
} from '../services/empApi';
import { StatCardSkeleton, ChartCardSkeleton, ListRowsSkeleton } from '../components/Skeletons';
import { Skeleton } from '@mui/material';

interface StatCardProps {
  title: string;
  value: number | string;
  subtitle?: string;
  icon: React.ReactNode;
  color: string;
}

const COLORS = { Productive: '#10B981', Neutral: '#F59E0B', Unproductive: '#EF4444', Uncategorized: '#64748B' };
const SEVERITY_COLOR: Record<string, string> = {
  Critical: '#EF4444', High: '#F97316', Medium: '#F59E0B', Low: '#3B82F6',
};

const fmtDuration = (seconds?: number): string => {
  const s = Math.max(0, Math.round(seconds || 0));
  if (s < 60) return `${s}s`;
  const totalMins = Math.floor(s / 60);
  const hrs = Math.floor(totalMins / 60);
  const mins = totalMins % 60;
  if (hrs > 0) return mins > 0 ? `${hrs}h${mins}m` : `${hrs}h`;
  return `${mins}m`;
};

function StatCard({
  title, value, subtitle, icon, color,
}: StatCardProps) {
  return (
    <Card sx={{ height: '100%' }}>
      <CardContent sx={{ p: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
          <Box>
            <Typography variant="body2" color="text.secondary" sx={{ mb: 0.5, textTransform: 'uppercase', fontSize: '0.65rem', letterSpacing: 1, fontWeight: 700 }}>
              {title}
            </Typography>
            <Typography variant="h5" sx={{ fontWeight: 800, color: '#0F172A' }}>{value}</Typography>
            {subtitle && (
              <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 0.25 }}>{subtitle}</Typography>
            )}
          </Box>
          <Avatar sx={{ bgcolor: `${color}10`, color: color, width: 36, height: 36, border: `1px solid ${color}20` }}>
            {icon}
          </Avatar>
        </Box>
      </CardContent>
    </Card>
  );
}

interface WidgetConfig {
  id: string;
  title: string;
  visible: boolean;
  width: number; // 3 | 4 | 6 | 8 | 12
  chartType: string;
  order: number;
}

const DEFAULT_WIDGETS: WidgetConfig[] = [
  { id: 'summary_cards', title: 'Summary Statistics Cards', visible: true, width: 12, chartType: 'standard', order: 0 },
  { id: 'productivity', title: 'Productivity Split', visible: true, width: 4, chartType: 'donut', order: 1 },
  { id: 'top_apps', title: 'Top Applications', visible: true, width: 8, chartType: 'horizontal_bar', order: 2 },
  { id: 'team_productivity', title: 'Team Productivity Comparison', visible: true, width: 6, chartType: 'horizontal_bar', order: 3 },
  { id: 'endpoints', title: 'Endpoint Status Tracker', visible: true, width: 6, chartType: 'table', order: 4 },
  { id: 'alerts', title: 'Alerts Notification Center', visible: true, width: 6, chartType: 'feed', order: 5 },
  { id: 'idle_active', title: 'Idle vs. Active Time Breakdown', visible: true, width: 6, chartType: 'horizontal_bar', order: 6 },
];

export default function DashboardPage() {
  const [summary, setSummary] = useState<DashboardSummaryData | null>(null);
  const [productivity, setProductivity] = useState<ProductivityOverview | null>(null);
  const [topApps, setTopApps] = useState<TopApp[]>([]);
  const [teamProductivity, setTeamProductivity] = useState<TeamProductivityItem[]>([]);
  const [idleActiveBreakdown, setIdleActiveBreakdown] = useState<IdleActiveBreakdownItem[]>([]);
  const [alerts, setAlerts] = useState<AlertItem[]>([]);
  const [devices, setDevices] = useState<Device[]>([]);

  const [loading, setLoading] = useState(true);
  const [initialLoading, setInitialLoading] = useState(true);
  const [snack, setSnack] = useState('');

  // Customizer state
  const [customizerOpen, setCustomizerOpen] = useState(false);
  const [widgets, setWidgets] = useState<WidgetConfig[]>(() => {
    const saved = localStorage.getItem('emp_dashboard_widgets_config');
    if (saved) {
      try {
        const parsed = JSON.parse(saved) as WidgetConfig[];
        const validIds = new Set(DEFAULT_WIDGETS.map((d) => d.id));
        if (parsed.length === DEFAULT_WIDGETS.length && parsed.every((p) => validIds.has(p.id))) {
          return parsed.sort((a, b) => a.order - b.order);
        }
      } catch (e) {
        console.error('Failed to parse dashboard widget configuration', e);
      }
    }
    return DEFAULT_WIDGETS;
  });
  const [widgetsState, setWidgetsState] = useState<WidgetConfig[]>([]);

  // Timeframe filters
  const [timeframe, setTimeframe] = useState<string>('8');
  const [hours, setHours] = useState<number>(8);
  const [customHours, setCustomHours] = useState<string>('8');

  // Date range filter (overrides timeframe when both set)
  const [startDate, setStartDate] = useState<string>('');
  const [endDate, setEndDate] = useState<string>('');

  // Endpoints filters
  const [endpointSearch, setEndpointSearch] = useState('');
  const [endpointStatusFilter, setEndpointStatusFilter] = useState<'All' | 'Online' | 'Offline'>('All');
  const [endpointSortBy, setEndpointSortBy] = useState<'hostname' | 'user' | 'cpu' | 'ram'>('hostname');
  const [endpointSortOrder, setEndpointSortOrder] = useState<'asc' | 'desc'>('asc');

  // Alerts filters
  const [alertSeverityFilter, setAlertSeverityFilter] = useState<string>('All');
  const [alertStatusFilter, setAlertStatusFilter] = useState<'All' | 'Unresolved' | 'Resolved'>('Unresolved');

  // Load and apply widgets config to visual modal state
  useEffect(() => {
    if (customizerOpen) {
      setWidgetsState(JSON.parse(JSON.stringify(widgets)));
    }
  }, [customizerOpen, widgets]);

  // Fetch API data
  const fetchDashboardData = (hoursVal: number, dateRange?: DateRange) => {
    setLoading(true);
    Promise.allSettled([
      getDashboardSummary(),
      getProductivity(hoursVal, dateRange),
      getTopApps(hoursVal, dateRange),
      getDashboardTeamIdleSummary(hoursVal, dateRange),
      getAlerts(false), // unresolved
      getAlerts(true),  // resolved
      getDevices()
    ])
      .then(([sRes, pRes, aRes, tiRes, alRes, alResResolved, devRes]) => {
        if (sRes.status === 'fulfilled') setSummary(sRes.value.data);
        if (pRes.status === 'fulfilled') setProductivity(pRes.value.data);
        if (aRes.status === 'fulfilled') {
          const mergedApps = new Map<string, TopApp & { _maxDur: number }>();
          for (const item of aRes.value.data || []) {
            const name = (item.app_name || 'Unknown Application').trim();
            const key = name.toLowerCase();
            const dur = Number(item.total_seconds || 0);
            const existing = mergedApps.get(key);
            if (!existing) {
              mergedApps.set(key, { ...item, app_name: name, total_seconds: dur, _maxDur: dur });
            } else {
              existing.total_seconds += dur;
              if (dur > existing._maxDur) {
                existing._maxDur = dur;
                existing.app_name = name;
                existing.productivity = item.productivity;
                if (item.category && item.category !== 'General') existing.category = item.category;
              }
            }
          }
          setTopApps(
            Array.from(mergedApps.values())
              .map(({ _maxDur, ...rest }) => rest)
              .sort((a, b) => b.total_seconds - a.total_seconds)
          );
        }
        if (tiRes.status === 'fulfilled') {
          setTeamProductivity(tiRes.value.data?.team_productivity || []);
          setIdleActiveBreakdown(tiRes.value.data?.idle_active_breakdown || []);
        }
        if (alRes.status === 'fulfilled') {
          const activeAlerts = alRes.value.data;
          const resolvedAlerts = alResResolved.status === 'fulfilled' ? alResResolved.value.data : [];
          setAlerts([...activeAlerts, ...resolvedAlerts]);
        }
        if (devRes.status === 'fulfilled') setDevices(devRes.value.data);
      })
      .catch((err) => {
        console.error(err);
        setSnack(getErrorMessage(err));
      })
      .finally(() => {
        setLoading(false);
        setInitialLoading(false);
      });
  };

  // Initial load
  useEffect(() => {
    fetchDashboardData(hours);
  }, [hours]);

  // Alert resolve action
  const handleResolveAlert = async (id: string) => {
    try {
      await resolveAlert(id);
      setSnack('Alert resolved successfully');
      setAlerts(prev => prev.map(a => a.id === id ? { ...a, resolved: true } : a));
      if (summary) {
        setSummary({
          ...summary,
          active_alerts: Math.max(0, summary.active_alerts - 1)
        });
      }
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    }
  };

  // Timeframe handling
  const handleTimeframeChange = (val: string) => {
    setTimeframe(val);
    if (val !== 'custom') {
      const hoursNum = parseInt(val, 10);
      setHours(hoursNum);
    }
  };

  // Date range handling
  const handleDateRangeApply = () => {
    if (startDate) {
      fetchDashboardData(hours, endDate ? { startDate, endDate } : { startDate, endDate: '' });
    }
  };

  const handleDateRangeClear = () => {
    setStartDate('');
    setEndDate('');
    fetchDashboardData(hours);
  };

  // Customizer functions
  const moveWidget = (index: number, direction: 'up' | 'down') => {
    const newWidgets = [...widgetsState];
    const targetIndex = direction === 'up' ? index - 1 : index + 1;
    if (targetIndex >= 0 && targetIndex < newWidgets.length) {
      const temp = newWidgets[index];
      newWidgets[index] = newWidgets[targetIndex];
      newWidgets[targetIndex] = temp;
      newWidgets.forEach((w, idx) => {
        w.order = idx;
      });
      setWidgetsState(newWidgets);
    }
  };

  const updateWidgetField = (id: string, field: keyof WidgetConfig, value: any) => {
    setWidgetsState(prev => prev.map(w => w.id === id ? { ...w, [field]: value } : w));
  };

  const switchWidgetView = (id: string, chartType: string) => {
    setWidgets(prev => {
      const next = prev.map(w => (w.id === id ? { ...w, chartType } : w));
      localStorage.setItem('emp_dashboard_widgets_config', JSON.stringify(next));
      return next;
    });
  };

  const saveWidgetsLayout = () => {
    setWidgets(widgetsState);
    localStorage.setItem('emp_dashboard_widgets_config', JSON.stringify(widgetsState));
    setCustomizerOpen(false);
    setSnack('Dashboard layout saved successfully');
  };

  const resetWidgetsToDefault = () => {
    setWidgetsState(JSON.parse(JSON.stringify(DEFAULT_WIDGETS)));
  };

  // Filtered lists
  const filteredAndSortedEndpoints = useMemo(() => {
    const mergedList = devices.map(d => {
      const isOnline = isDeviceOnline(d.status_state);
      const currentUser = d.custom_user_name || d.status_state?.current_user || 'Unknown';
      const cpu = d.status_state?.cpu_usage_percent ?? 0;
      const ram = d.status_state?.ram_usage_percent ?? 0;
      const ip = d.status_state?.public_ip ?? 'N/A';
      const lastSeen = d.status_state?.last_seen_at ?? '';

      return {
        id: d.id,
        hostname: d.hostname,
        os: `${d.os_family} ${d.os_version}`,
        status: d.status,
        isOnline,
        user: currentUser,
        cpu,
        ram,
        ip,
        lastSeen,
      };
    });

    let result = mergedList.filter(item => {
      const matchesSearch = item.hostname.toLowerCase().includes(endpointSearch.toLowerCase()) ||
        item.user.toLowerCase().includes(endpointSearch.toLowerCase()) ||
        item.os.toLowerCase().includes(endpointSearch.toLowerCase());

      const matchesStatus = endpointStatusFilter === 'All' ? true :
        endpointStatusFilter === 'Online' ? item.isOnline : !item.isOnline;

      return matchesSearch && matchesStatus;
    });

    result.sort((a, b) => {
      let valA: any = a[endpointSortBy];
      let valB: any = b[endpointSortBy];

      if (endpointSortBy === 'cpu' || endpointSortBy === 'ram') {
        valA = Number(valA);
        valB = Number(valB);
      } else {
        valA = String(valA).toLowerCase();
        valB = String(valB).toLowerCase();
      }

      if (valA < valB) return endpointSortOrder === 'asc' ? -1 : 1;
      if (valA > valB) return endpointSortOrder === 'asc' ? 1 : -1;
      return 0;
    });

    return result;
  }, [devices, endpointSearch, endpointStatusFilter, endpointSortBy, endpointSortOrder]);

  const filteredAlerts = useMemo(() => {
    return alerts.filter(a => {
      const matchesSeverity = alertSeverityFilter === 'All' ? true : a.severity === alertSeverityFilter;
      const matchesStatus = alertStatusFilter === 'All' ? true :
        alertStatusFilter === 'Unresolved' ? !a.resolved : a.resolved;
      return matchesSeverity && matchesStatus;
    });
  }, [alerts, alertSeverityFilter, alertStatusFilter]);

  // Widget rendering helpers
  const renderProductivityWidget = (w: WidgetConfig) => {
    const uncatSec = productivity?.uncategorized ?? 0;
    const pieData = productivity ? [
      { name: 'Productive', value: productivity.productive, fill: COLORS.Productive },
      { name: 'Neutral', value: productivity.neutral, fill: COLORS.Neutral },
      { name: 'Unproductive', value: productivity.unproductive, fill: COLORS.Unproductive },
      ...(uncatSec > 0 ? [{ name: 'Uncategorized', value: uncatSec, fill: COLORS.Uncategorized }] : []),
    ] : [];

    const radialData = productivity ? [
      ...(uncatSec > 0 ? [{ name: 'Uncategorized', value: Math.round(uncatSec / 60), fill: COLORS.Uncategorized }] : []),
      { name: 'Unproductive', value: Math.round(productivity.unproductive / 60), fill: COLORS.Unproductive },
      { name: 'Neutral', value: Math.round(productivity.neutral / 60), fill: COLORS.Neutral },
      { name: 'Productive', value: Math.round(productivity.productive / 60), fill: COLORS.Productive },
    ] : [];

    const hasData = productivity && (productivity.productive > 0 || productivity.neutral > 0 || productivity.unproductive > 0 || uncatSec > 0);

    return (
      <Card sx={{ height: 320, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
              <TrendingUp fontSize="small" sx={{ color: '#2563EB' }} /> Productivity Split
            </Typography>
            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'donut')} color={w.chartType === 'donut' ? 'primary' : 'default'}>
                <PieChartIcon fontSize="inherit" />
              </IconButton>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'bar')} color={w.chartType === 'bar' ? 'primary' : 'default'}>
                <BarChartIcon fontSize="inherit" />
              </IconButton>
            </Box>
          </Box>

          {!hasData ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No productivity logs for this timeframe</Typography>
            </Box>
          ) : (
            <Box sx={{ flex: 1, minHeight: 220 }}>
              {w.chartType === 'pie' && (
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie data={pieData} cx="50%" cy="50%" innerRadius={0} outerRadius={65} paddingAngle={2} dataKey="value">
                      {pieData.map((entry) => (
                        <Cell key={entry.name} fill={entry.fill} />
                      ))}
                    </Pie>
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v)), '']} />
                    <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem' }} />
                  </PieChart>
                </ResponsiveContainer>
              )}
              {w.chartType === 'donut' && (
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie data={pieData} cx="50%" cy="50%" innerRadius={42} outerRadius={65} paddingAngle={3} dataKey="value">
                      {pieData.map((entry) => (
                        <Cell key={entry.name} fill={entry.fill} />
                      ))}
                    </Pie>
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v)), '']} />
                    <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem' }} />
                  </PieChart>
                </ResponsiveContainer>
              )}
              {w.chartType === 'bar' && (
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={pieData} margin={{ top: 10, right: 10, left: -20, bottom: 5 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                    <XAxis dataKey="name" tick={{ fontSize: 9 }} />
                    <YAxis tickFormatter={(v) => fmtDuration(Number(v))} tick={{ fontSize: 9 }} />
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v)), '']} />
                    <Bar dataKey="value" radius={[4, 4, 0, 0]}>
                      {pieData.map((entry) => (
                        <Cell key={entry.name} fill={entry.fill} />
                      ))}
                    </Bar>
                  </BarChart>
                </ResponsiveContainer>
              )}
              {w.chartType === 'radial' && (
                <ResponsiveContainer width="100%" height="100%">
                  <RadialBarChart cx="50%" cy="50%" innerRadius="20%" outerRadius="90%" barSize={8} data={radialData}>
                    <RadialBar background dataKey="value" cornerRadius={4} />
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v) * 60), '']} />
                    <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem' }} />
                  </RadialBarChart>
                </ResponsiveContainer>
              )}
            </Box>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderTopAppsWidget = (w: WidgetConfig) => {
    const getProductivityColor = (prodStatus?: string) => {
      if (prodStatus === 'Productive') return '#10B981';
      if (prodStatus === 'Unproductive') return '#EF4444';
      if (prodStatus === 'Neutral') return '#F59E0B';
      return '#64748B';
    };

    return (
      <Card sx={{ height: 320, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
              <Devices fontSize="small" sx={{ color: '#2563EB' }} /> Top Applications ({hours}h)
            </Typography>
            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'horizontal_bar')} color={w.chartType === 'horizontal_bar' ? 'primary' : 'default'}>
                <BarChartIcon sx={{ transform: 'rotate(90deg)' }} fontSize="inherit" />
              </IconButton>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'vertical_bar')} color={w.chartType === 'vertical_bar' ? 'primary' : 'default'}>
                <BarChartIcon fontSize="inherit" />
              </IconButton>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'table')} color={w.chartType === 'table' ? 'primary' : 'default'}>
                <TableChart fontSize="inherit" />
              </IconButton>
            </Box>
          </Box>

          {topApps.length === 0 ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No application logs found</Typography>
            </Box>
          ) : (
            <Box sx={{ flex: 1, minHeight: 220 }}>
              {w.chartType === 'horizontal_bar' && (
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={topApps.slice(0, 8)} layout="vertical" margin={{ left: -10, right: 10, top: 5, bottom: 5 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                    <XAxis type="number" tickFormatter={(v) => fmtDuration(Number(v))} tick={{ fontSize: 9 }} />
                    <YAxis type="category" dataKey="app_name" width={90} tick={{ fontSize: 9 }} />
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v))]} />
                    <Bar dataKey="total_seconds" radius={[0, 4, 4, 0]}>
                      {topApps.slice(0, 8).map((entry, index) => (
                        <Cell key={index} fill={getProductivityColor(entry.productivity)} />
                      ))}
                    </Bar>
                  </BarChart>
                </ResponsiveContainer>
              )}
              {w.chartType === 'vertical_bar' && (
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={topApps.slice(0, 8)} margin={{ bottom: 25, left: -20, top: 10 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                    <XAxis dataKey="app_name" angle={-25} textAnchor="end" interval={0} tick={{ fontSize: 8 }} />
                    <YAxis tickFormatter={(v) => fmtDuration(Number(v))} tick={{ fontSize: 9 }} />
                    <Tooltip formatter={(v: any) => [fmtDuration(Number(v))]} />
                    <Bar dataKey="total_seconds" radius={[4, 4, 0, 0]}>
                      {topApps.slice(0, 8).map((entry, index) => (
                        <Cell key={index} fill={getProductivityColor(entry.productivity)} />
                      ))}
                    </Bar>
                  </BarChart>
                </ResponsiveContainer>
              )}
              {w.chartType === 'table' && (
                <TableContainer component={Box} sx={{ maxHeight: 220, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Rank</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Application</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Category</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Productivity</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Active Time</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {topApps.slice(0, 15).map((app, idx) => (
                        <TableRow key={app.app_name} hover>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700 }}>#{idx + 1}</TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>{app.app_name}</TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }}>{app.category || 'N/A'}</TableCell>
                          <TableCell sx={{ py: 0.5 }}>
                            <Chip
                              label={app.productivity || 'Uncategorized'}
                              size="small"
                              sx={{
                                height: 16,
                                fontSize: '0.58rem',
                                bgcolor: `${getProductivityColor(app.productivity)}12`,
                                color: getProductivityColor(app.productivity),
                              }}
                            />
                          </TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">
                            {fmtDuration(app.total_seconds)}
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </TableContainer>
              )}
            </Box>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderTeamProductivityWidget = (w: WidgetConfig) => {
    const teamsData = teamProductivity.slice(0, 10);
    return (
      <Card sx={{ height: 320, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1, whiteSpace: 'nowrap' }}>
              <TrendingUp fontSize="small" sx={{ color: '#2563EB' }} /> Team Productivity Comparison
            </Typography>
            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'horizontal_bar')} color={w.chartType === 'horizontal_bar' ? 'primary' : 'default'}>
                <BarChartIcon sx={{ transform: 'rotate(90deg)' }} fontSize="inherit" />
              </IconButton>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'table')} color={w.chartType === 'table' ? 'primary' : 'default'}>
                <TableChart fontSize="inherit" />
              </IconButton>
            </Box>
          </Box>

          {teamsData.length === 0 ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No team productivity data found</Typography>
            </Box>
          ) : (
            <Box sx={{ flex: 1, minHeight: 220 }}>
              {w.chartType !== 'table' ? (
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={teamsData} layout="vertical" margin={{ left: 10, right: 12, top: 5, bottom: 5 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                    <XAxis type="number" tickFormatter={(v) => fmtDuration(Number(v))} tick={{ fontSize: 9 }} />
                    <YAxis type="category" dataKey="team_name" width={105} tick={{ fontSize: 9 }} />
                    <Tooltip formatter={(v: any, name: any) => [fmtDuration(Number(v)), name]} />
                    <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem' }} />
                    <Bar dataKey="productive_seconds" name="Productive" stackId="a" fill={COLORS.Productive} />
                    <Bar dataKey="neutral_seconds" name="Neutral" stackId="a" fill={COLORS.Neutral} />
                    <Bar dataKey="unproductive_seconds" name="Unproductive" stackId="a" fill={COLORS.Unproductive} />
                    <Bar dataKey="uncategorized_seconds" name="Uncategorized" stackId="a" fill={COLORS.Uncategorized} radius={[0, 4, 4, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              ) : (
                <TableContainer component={Box} sx={{ maxHeight: 220, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Team</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Devices</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Productive</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Unproductive</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Score</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {teamsData.map((t) => (
                        <TableRow key={t.team_name} hover>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>{t.team_name}</TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }} align="right">{t.devices_count}</TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: COLORS.Productive, fontWeight: 600 }} align="right">
                            {fmtDuration(t.productive_seconds)}
                          </TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: COLORS.Unproductive }} align="right">
                            {fmtDuration(t.unproductive_seconds)}
                          </TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700 }} align="right">
                            {t.productivity_score}%
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </TableContainer>
              )}
            </Box>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderIdleActiveWidget = (w: WidgetConfig) => {
    const rows = idleActiveBreakdown;

    return (
      <Card sx={{ height: 360, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1, whiteSpace: 'nowrap' }}>
              <List fontSize="small" sx={{ color: '#2563EB' }} /> Idle vs. Active Time Breakdown
            </Typography>
            <Box sx={{ display: 'flex', gap: 0.5 }}>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'horizontal_bar')} color={w.chartType === 'horizontal_bar' ? 'primary' : 'default'}>
                <BarChartIcon sx={{ transform: 'rotate(90deg)' }} fontSize="inherit" />
              </IconButton>
              <IconButton size="small" onClick={() => switchWidgetView(w.id, 'table')} color={w.chartType === 'table' ? 'primary' : 'default'}>
                <TableChart fontSize="inherit" />
              </IconButton>
            </Box>
          </Box>

          {rows.length === 0 ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No active or idle activity recorded</Typography>
            </Box>
          ) : (
            <Box sx={{ flex: 1, height: 260 }}>
              {w.chartType !== 'table' ? (
                <ResponsiveContainer width="100%" height={260}>
                  <BarChart data={rows} layout="vertical" margin={{ left: 10, right: 12, top: 5, bottom: 5 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#F1F5F9" />
                    <XAxis type="number" tickFormatter={(v) => fmtDuration(Number(v))} tick={{ fontSize: 9 }} />
                    <YAxis type="category" dataKey="display_name" width={95} tick={{ fontSize: 9 }} />
                    <Tooltip formatter={(v: any, name: any) => [fmtDuration(Number(v)), name]} />
                    <Legend iconSize={8} wrapperStyle={{ fontSize: '0.65rem' }} />
                    <Bar dataKey="active_seconds" name="Active Time" stackId="a" fill="#2563EB" />
                    <Bar dataKey="idle_seconds" name="Idle Time" stackId="a" fill="#94A3B8" radius={[0, 4, 4, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              ) : (
                <TableContainer component={Box} sx={{ maxHeight: 280, overflowY: 'auto' }}>
                  <Table size="small" stickyHeader>
                    <TableHead>
                      <TableRow>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>User / Endpoint</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Active Time</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Idle Time</TableCell>
                        <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Total</TableCell>
                      </TableRow>
                    </TableHead>
                    <TableBody>
                      {rows.map((d) => (
                        <TableRow key={d.device_id} hover>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 600 }}>{d.display_name}</TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#2563EB', fontWeight: 600 }} align="right">
                            {fmtDuration(d.active_seconds)}
                          </TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', color: '#64748B' }} align="right">
                            {fmtDuration(d.idle_seconds)}
                          </TableCell>
                          <TableCell sx={{ py: 0.5, fontSize: '0.7rem', fontWeight: 700 }} align="right">
                            {fmtDuration(d.active_seconds + d.idle_seconds)}
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </TableContainer>
              )}
            </Box>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderEndpointsWidget = (w: WidgetConfig) => {
    return (
      <Card sx={{ minHeight: 380, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'stretch', sm: 'center' }, justifyContent: 'space-between', flexWrap: 'wrap', gap: 1, mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 0.75, whiteSpace: 'nowrap', flexShrink: 0 }}>
              <Devices fontSize="small" sx={{ color: '#2563EB' }} /> Endpoint Status Tracker
            </Typography>

            <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.75, alignItems: 'center' }}>
              <TextField
                size="small"
                placeholder="Search..."
                value={endpointSearch}
                onChange={(e) => setEndpointSearch(e.target.value)}
                slotProps={{
                  input: {
                    startAdornment: <Search fontSize="inherit" sx={{ color: 'text.secondary', mr: 0.5 }} />,
                    endAdornment: endpointSearch && (
                      <IconButton size="small" onClick={() => setEndpointSearch('')}>
                        <Clear fontSize="inherit" />
                      </IconButton>
                    )
                  }
                }}
                sx={{ width: 120 }}
              />

              <FormControl size="small" sx={{ width: 85 }}>
                <InputLabel>Status</InputLabel>
                <Select
                  value={endpointStatusFilter}
                  label="Status"
                  onChange={(e) => setEndpointStatusFilter(e.target.value as any)}
                >
                  <MenuItem value="All">All</MenuItem>
                  <MenuItem value="Online">Online</MenuItem>
                  <MenuItem value="Offline">Offline</MenuItem>
                </Select>
              </FormControl>

              <FormControl size="small" sx={{ width: 95 }}>
                <InputLabel>Sort By</InputLabel>
                <Select
                  value={endpointSortBy}
                  label="Sort By"
                  onChange={(e) => setEndpointSortBy(e.target.value as any)}
                >
                  <MenuItem value="hostname">Hostname</MenuItem>
                  <MenuItem value="user">User</MenuItem>
                  <MenuItem value="cpu">CPU Usage</MenuItem>
                  <MenuItem value="ram">RAM Usage</MenuItem>
                </Select>
              </FormControl>

              <IconButton
                size="small"
                onClick={() => setEndpointSortOrder(prev => prev === 'asc' ? 'desc' : 'asc')}
                sx={{ border: '1px solid #E2E8F0', borderRadius: 1.5, p: 0.5 }}
              >
                <Sort fontSize="small" sx={{ transform: endpointSortOrder === 'desc' ? 'scaleY(-1)' : 'none' }} />
              </IconButton>

              <Box sx={{ display: 'flex', gap: 0.5, ml: 0.5 }}>
                <IconButton size="small" onClick={() => switchWidgetView(w.id, 'table')} color={w.chartType === 'table' ? 'primary' : 'default'}>
                  <TableChart fontSize="inherit" />
                </IconButton>
                <IconButton size="small" onClick={() => switchWidgetView(w.id, 'grid')} color={w.chartType === 'grid' ? 'primary' : 'default'}>
                  <ViewModule fontSize="inherit" />
                </IconButton>
              </Box>
            </Box>
          </Box>

          {filteredAndSortedEndpoints.length === 0 ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', py: 4 }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No endpoints match filters</Typography>
            </Box>
          ) : w.chartType === 'grid' ? (
            <Grid container spacing={1.5} sx={{ maxHeight: 300, overflowY: 'auto', p: 0.5 }}>
              {filteredAndSortedEndpoints.map(d => (
                <Grid key={d.id} size={{ xs: 12, sm: 6 }}>
                  <Card sx={{ p: 1, bgcolor: '#F8FAFC', border: '1px solid #E2E8F0', transition: 'none' }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                        <Box sx={{ width: 8, height: 8, borderRadius: '50%', bgcolor: d.isOnline ? '#10B981' : '#EF4444' }} />
                        <Link to={`/device/${d.id}`} style={{ textDecoration: 'none' }}>
                          <Typography variant="body2" sx={{ fontWeight: 700, fontSize: '0.72rem', color: 'primary.main', '&:hover': { textDecoration: 'underline' } }}>
                            {d.hostname}
                          </Typography>
                        </Link>
                      </Box>
                      <Chip
                        label={d.isOnline ? 'Online' : 'Offline'}
                        size="small"
                        sx={{
                          height: 16,
                          fontSize: '0.55rem',
                          bgcolor: d.isOnline ? '#10B98112' : '#EF444412',
                          color: d.isOnline ? '#10B981' : '#EF4444',
                        }}
                      />
                    </Box>

                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.5, fontSize: '0.62rem' }}>
                      User: <strong>{d.user}</strong> | OS: {d.os}
                    </Typography>

                    <Box sx={{ display: 'flex', flexDirection: 'column', gap: 0.5 }}>
                      <Box>
                        <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.25 }}>
                          <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.58rem' }}>CPU Load</Typography>
                          <Typography variant="caption" sx={{ fontSize: '0.58rem', fontWeight: 700 }}>{d.cpu}%</Typography>
                        </Box>
                        <LinearProgress variant="determinate" value={d.cpu} sx={{ height: 3, borderRadius: 1 }} color={d.cpu > 80 ? 'error' : d.cpu > 50 ? 'warning' : 'primary'} />
                      </Box>
                      <Box>
                        <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.25 }}>
                          <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.58rem' }}>RAM Occupancy</Typography>
                          <Typography variant="caption" sx={{ fontSize: '0.58rem', fontWeight: 700 }}>{d.ram}%</Typography>
                        </Box>
                        <LinearProgress variant="determinate" value={d.ram} color="secondary" sx={{ height: 3, borderRadius: 1 }} />
                      </Box>
                    </Box>

                    {d.lastSeen && (
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 0.5, fontSize: '0.55rem', textAlign: 'right' }}>
                        Last seen: {new Date(d.lastSeen).toLocaleString()}
                      </Typography>
                    )}
                  </Card>
                </Grid>
              ))}
            </Grid>
          ) : (
            <TableContainer component={Box} sx={{ maxHeight: 300, overflowY: 'auto' }}>
              <Table size="small" stickyHeader>
                <TableHead>
                  <TableRow>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Status</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Hostname</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>User</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>IP Address</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>OS Details</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>CPU</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>RAM</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Last Seen</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filteredAndSortedEndpoints.map(d => (
                    <TableRow key={d.id} hover>
                      <TableCell sx={{ py: 0.5 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                          <Box sx={{ width: 6, height: 6, borderRadius: '50%', bgcolor: d.isOnline ? '#10B981' : '#EF4444' }} />
                          <Typography variant="caption" sx={{ fontSize: '0.6rem', fontWeight: 700, color: d.isOnline ? '#10B981' : '#EF4444' }}>
                            {d.isOnline ? 'Online' : 'Offline'}
                          </Typography>
                        </Box>
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Link to={`/device/${d.id}`} style={{ textDecoration: 'none' }}>
                          <Typography variant="body2" sx={{ fontSize: '0.7rem', fontWeight: 600, color: 'primary.main', '&:hover': { textDecoration: 'underline' } }}>
                            {d.hostname}
                          </Typography>
                        </Link>
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.7rem' }}>{d.user}</TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.65rem', color: 'text.secondary' }}>{d.ip}</TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.65rem', color: 'text.secondary' }}>{d.os}</TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                          <Typography variant="caption" sx={{ fontSize: '0.6rem', minWidth: 24 }}>{d.cpu}%</Typography>
                          <LinearProgress variant="determinate" value={d.cpu} sx={{ width: 40, height: 3, borderRadius: 1 }} color={d.cpu > 80 ? 'error' : d.cpu > 50 ? 'warning' : 'primary'} />
                        </Box>
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                          <Typography variant="caption" sx={{ fontSize: '0.6rem', minWidth: 24 }}>{d.ram}%</Typography>
                          <LinearProgress variant="determinate" value={d.ram} color="secondary" sx={{ width: 40, height: 3, borderRadius: 1 }} />
                        </Box>
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.65rem', color: 'text.secondary' }}>
                        {d.lastSeen ? new Date(d.lastSeen).toLocaleString() : 'Never'}
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderAlertsWidget = (w: WidgetConfig) => {
    return (
      <Card sx={{ minHeight: 380, display: 'flex', flexDirection: 'column' }}>
        <CardContent sx={{ flex: 1, display: 'flex', flexDirection: 'column', p: 1.5 }}>
          <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'stretch', sm: 'center' }, justifyItems: 'space-between', justifyContent: 'space-between', gap: 1.5, mb: 1.5 }}>
            <Typography variant="subtitle2" sx={{ color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
              <TrendingUp fontSize="small" sx={{ color: '#2563EB' }} /> Alerts Notification Center
            </Typography>

            <Box sx={{ display: 'flex', gap: 1, alignItems: 'center' }}>
              <FormControl size="small" sx={{ width: 110 }}>
                <InputLabel>Severity</InputLabel>
                <Select
                  value={alertSeverityFilter}
                  label="Severity"
                  onChange={(e) => setAlertSeverityFilter(e.target.value)}
                >
                  <MenuItem value="All">All Severities</MenuItem>
                  <MenuItem value="Critical">Critical</MenuItem>
                  <MenuItem value="High">High</MenuItem>
                  <MenuItem value="Medium">Medium</MenuItem>
                  <MenuItem value="Low">Low</MenuItem>
                </Select>
              </FormControl>

              <FormControl size="small" sx={{ width: 110 }}>
                <InputLabel>Status</InputLabel>
                <Select
                  value={alertStatusFilter}
                  label="Status"
                  onChange={(e) => setAlertStatusFilter(e.target.value as any)}
                >
                  <MenuItem value="All">All Statuses</MenuItem>
                  <MenuItem value="Unresolved">Active</MenuItem>
                  <MenuItem value="Resolved">Resolved</MenuItem>
                </Select>
              </FormControl>

              <Box sx={{ display: 'flex', gap: 0.5, ml: 0.5 }}>
                <IconButton size="small" onClick={() => switchWidgetView(w.id, 'feed')} color={w.chartType === 'feed' ? 'primary' : 'default'}>
                  <List fontSize="inherit" />
                </IconButton>
                <IconButton size="small" onClick={() => switchWidgetView(w.id, 'table')} color={w.chartType === 'table' ? 'primary' : 'default'}>
                  <TableChart fontSize="inherit" />
                </IconButton>
              </Box>
            </Box>
          </Box>

          {filteredAlerts.length === 0 ? (
            <Box sx={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', py: 4 }}>
              <Typography color="text.secondary" sx={{ fontSize: '0.72rem' }}>No alerts match filters</Typography>
            </Box>
          ) : w.chartType === 'feed' ? (
            <Box sx={{ maxHeight: 300, overflowY: 'auto', display: 'flex', flexDirection: 'column', gap: 1 }}>
              {filteredAlerts.map(a => (
                <Box
                  key={a.id}
                  sx={{
                    display: 'flex', alignItems: 'flex-start', gap: 1.5, p: 1,
                    borderBottom: '1px solid #F1F5F9',
                    bgcolor: a.resolved ? 'rgba(16, 185, 129, 0.01)' : 'transparent',
                    '&:last-child': { borderBottom: 'none' },
                  }}
                >
                  <Box
                    sx={{
                      width: 8, height: 8, borderRadius: '50%', mt: 0.6, flexShrink: 0,
                      bgcolor: SEVERITY_COLOR[a.severity] || '#475569',
                    }}
                  />
                  <Box sx={{ flex: 1, minWidth: 0 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, flexWrap: 'wrap', mb: 0.25 }}>
                      <Typography variant="body2" sx={{ fontWeight: 700, fontSize: '0.72rem', color: '#0F172A' }}>
                        {a.title}
                      </Typography>
                      <Chip
                        label={a.severity}
                        size="small"
                        sx={{
                          bgcolor: `${SEVERITY_COLOR[a.severity]}12`,
                          color: SEVERITY_COLOR[a.severity],
                          fontSize: '0.55rem',
                          fontWeight: 700,
                          height: 14,
                        }}
                      />
                      {a.resolved && (
                        <Chip
                          label="Resolved"
                          size="small"
                          color="success"
                          variant="outlined"
                          sx={{ fontSize: '0.55rem', height: 14, px: 0.5 }}
                        />
                      )}
                    </Box>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.25, fontSize: '0.66rem' }}>
                      {a.description}
                    </Typography>
                    <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.6rem', display: 'block' }}>
                      Type: {a.type} • Created: {new Date(a.created_at).toLocaleString()}
                    </Typography>
                  </Box>
                  {!a.resolved && (
                    <Button
                      variant="outlined"
                      color="success"
                      size="small"
                      startIcon={<Check fontSize="small" />}
                      onClick={() => handleResolveAlert(a.id)}
                      sx={{ py: 0.25, px: 0.75, fontSize: '0.58rem', height: 22, mt: 0.25 }}
                    >
                      Resolve
                    </Button>
                  )}
                </Box>
              ))}
            </Box>
          ) : (
            <TableContainer component={Box} sx={{ maxHeight: 300, overflowY: 'auto' }}>
              <Table size="small" stickyHeader>
                <TableHead>
                  <TableRow>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Severity</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Alert Details</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Category</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Created At</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }}>Status</TableCell>
                    <TableCell sx={{ py: 0.5, fontSize: '0.65rem' }} align="right">Action</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filteredAlerts.map(a => (
                    <TableRow key={a.id} hover>
                      <TableCell sx={{ py: 0.5 }}>
                        <Chip
                          label={a.severity}
                          size="small"
                          sx={{
                            bgcolor: `${SEVERITY_COLOR[a.severity]}12`,
                            color: SEVERITY_COLOR[a.severity],
                            fontSize: '0.58rem',
                            fontWeight: 700,
                            height: 16,
                          }}
                        />
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Typography variant="body2" sx={{ fontWeight: 600, fontSize: '0.72rem' }}>{a.title}</Typography>
                        <Typography variant="caption" color="text.secondary" sx={{ display: 'block', fontSize: '0.62rem' }}>
                          {a.description}
                        </Typography>
                      </TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.68rem', color: 'text.secondary' }}>{a.type}</TableCell>
                      <TableCell sx={{ py: 0.5, fontSize: '0.68rem', color: 'text.secondary' }}>
                        {new Date(a.created_at).toLocaleString()}
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }}>
                        <Chip
                          label={a.resolved ? 'Resolved' : 'Active'}
                          size="small"
                          color={a.resolved ? 'success' : 'error'}
                          variant="outlined"
                          sx={{ fontSize: '0.58rem', height: 16 }}
                        />
                      </TableCell>
                      <TableCell sx={{ py: 0.5 }} align="right">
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
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </CardContent>
      </Card>
    );
  };

  const renderWidget = (w: WidgetConfig) => {
    switch (w.id) {
      case 'summary_cards':
        return (
          <Grid container spacing={1.5}>
            <Grid size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCard title="Total Devices" value={summary?.total_devices ?? 0}
                icon={<Devices fontSize="small" />} color="#2563EB" />
            </Grid>
            <Grid size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCard title="Online Now" value={summary?.online_devices ?? 0}
                subtitle="Approved & heartbeating"
                icon={<CheckCircle fontSize="small" />} color="#10B981" />
            </Grid>
            <Grid size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCard title="Offline" value={summary?.offline_devices ?? 0}
                icon={<Warning fontSize="small" />} color="#EF4444" />
            </Grid>
            <Grid size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCard title="Active Alerts" value={summary?.active_alerts ?? 0}
                icon={<TrendingUp fontSize="small" />} color="#F59E0B" />
            </Grid>
          </Grid>
        );
      case 'productivity':
        return renderProductivityWidget(w);
      case 'top_apps':
        return renderTopAppsWidget(w);
      case 'team_productivity':
        return renderTeamProductivityWidget(w);
      case 'endpoints':
        return renderEndpointsWidget(w);
      case 'alerts':
        return renderAlertsWidget(w);
      case 'idle_active':
        return renderIdleActiveWidget(w);
      default:
        return null;
    }
  };

  if (initialLoading) {
    return (
      <Box sx={{ p: 0.5 }}>
        <Typography variant="h6" sx={{ mb: 2, fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A' }}>
          Live Dashboard
        </Typography>

        <Grid container spacing={1.5} sx={{ mb: 2 }}>
          {Array.from({ length: 4 }).map((_, i) => (
            <Grid key={i} size={{ xs: 12, sm: 6, md: 3 }}>
              <StatCardSkeleton />
            </Grid>
          ))}
        </Grid>

        <Grid container spacing={1.5} sx={{ mb: 2 }}>
          <Grid size={{ xs: 12, md: 4 }}>
            <ChartCardSkeleton height={260} />
          </Grid>
          <Grid size={{ xs: 12, md: 8 }}>
            <ChartCardSkeleton height={260} />
          </Grid>
        </Grid>

        <Grid container spacing={1.5}>
          <Grid size={{ xs: 12, md: 7 }}>
            <Card>
              <CardContent>
                <Skeleton variant="text" width="30%" height={20} sx={{ mb: 1 }} />
                <ListRowsSkeleton count={5} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 5 }}>
            <Card sx={{ height: '100%' }}>
              <CardContent>
                <Skeleton variant="text" width="40%" height={20} sx={{ mb: 1 }} />
                <ListRowsSkeleton count={5} />
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      </Box>
    );
  }

  return (
    <Box sx={{ p: 0.5 }}>
      {/* ── Header Toolbar ── */}
      <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'stretch', sm: 'center' }, justifyContent: 'space-between', gap: 2, mb: 2 }}>
        <Typography variant="h6" sx={{ fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A' }}>
          Live Dashboard
        </Typography>

        <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1, alignItems: 'center' }}>
          {/* Timeframe selector */}
          <FormControl size="small" sx={{ minWidth: 120 }}>
            <InputLabel id="timeframe-select-label">Timeframe</InputLabel>
            <Select
              labelId="timeframe-select-label"
              id="timeframe-select"
              value={timeframe}
              label="Timeframe"
              onChange={(e) => handleTimeframeChange(e.target.value)}
              disabled={!!(startDate && endDate)}
            >
              <MenuItem value="1">Last Hour</MenuItem>
              <MenuItem value="4">Last 4 Hours</MenuItem>
              <MenuItem value="8">Last 8 Hours</MenuItem>
              <MenuItem value="12">Last 12 Hours</MenuItem>
              <MenuItem value="24">Last 24 Hours</MenuItem>
              <MenuItem value="48">Last 48 Hours</MenuItem>
              <MenuItem value="72">Last 3 Days</MenuItem>
              <MenuItem value="168">Last 7 Days</MenuItem>
              <MenuItem value="336">Last 14 Days</MenuItem>
              <MenuItem value="720">Last 30 Days</MenuItem>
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
                if (val > 0) {
                  setHours(val);
                }
              }}
              sx={{ width: 80 }}
              slotProps={{ htmlInput: { min: 1 } }}
            />
          )}

          {/* Divider */}
          <Box sx={{ height: 28, width: '1px', bgcolor: 'divider', mx: 0.5 }} />

          {/* Date range pickers */}
          <TextField
            size="small"
            label="From"
            type="date"
            value={startDate}
            onChange={(e) => setStartDate(e.target.value)}
            sx={{ width: 145 }}
            slotProps={{ inputLabel: { shrink: true } }}
          />
          <TextField
            size="small"
            label="To"
            type="date"
            value={endDate}
            onChange={(e) => setEndDate(e.target.value)}
            sx={{ width: 145 }}
            slotProps={{ inputLabel: { shrink: true } }}
          />
          {startDate && (
            <>
              <Button
                variant="contained"
                size="small"
                onClick={handleDateRangeApply}
                sx={{ height: 38, px: 2, bgcolor: '#2563EB' }}
              >
                Apply
              </Button>
              <Button
                variant="outlined"
                size="small"
                startIcon={<Clear fontSize="small" />}
                onClick={handleDateRangeClear}
                sx={{ height: 38 }}
              >
                Clear
              </Button>
            </>
          )}

          <Button
            variant="outlined"
            onClick={() => fetchDashboardData(hours)}
            startIcon={<Refresh />}
            sx={{ height: 38 }}
          >
            Refresh
          </Button>

          <Button
            variant="contained"
            onClick={() => setCustomizerOpen(true)}
            startIcon={<DashboardCustomize />}
            sx={{ height: 38 }}
          >
            Customize
          </Button>
        </Box>
      </Box>

      {/* ── Background loading indicator ── */}
      {loading ? (
        <LinearProgress
          sx={{
            mb: 2,
            height: 3,
            borderRadius: 1,
            bgcolor: '#EFF6FF',
            '& .MuiLinearProgress-bar': { bgcolor: '#2563EB' }
          }}
        />
      ) : (
        <Box sx={{ height: 3, mb: 2 }} />
      )}

      {/* ── Grid Layout of Widgets ── */}
      <Grid container spacing={2}>
        {widgets
          .filter(w => w.visible)
          .map(w => (
            <Grid key={w.id} size={{ xs: 12, md: w.width }}>
              {renderWidget(w)}
            </Grid>
          ))}

        {widgets.filter(w => w.visible).length === 0 && (
          <Grid size={{ xs: 12 }}>
            <Card sx={{ p: 4, textAlign: 'center', borderStyle: 'dashed', borderColor: '#CBD5E1' }}>
              <Typography color="text.secondary" variant="body2">
                All dashboard widgets are currently hidden. Click "Customize" above to configure your dashboard.
              </Typography>
            </Card>
          </Grid>
        )}
      </Grid>

      {/* ── Customizer Dialog ── */}
      <Dialog open={customizerOpen} onClose={() => setCustomizerOpen(false)} maxWidth="sm" fullWidth>
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <DashboardCustomize sx={{ color: '#2563EB' }} /> Configure Dashboard Layout
        </DialogTitle>
        <DialogContent dividers>
          <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 2 }}>
            Toggle visibility, adjust grid size widths, select preferred visualization styles, and reorder widgets using the arrow keys.
          </Typography>

          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
            {widgetsState.map((w, index) => (
              <Card key={w.id} sx={{ p: 1.25, border: '1px solid #E2E8F0', boxShadow: 'none', '&:hover': { boxShadow: 'none' } }}>
                <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'flex-start', sm: 'center' }, justifyContent: 'space-between', gap: 1.5 }}>

                  {/* Left: Reorder and Title */}
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Box sx={{ display: 'flex', flexDirection: 'column' }}>
                      <IconButton
                        disabled={index === 0}
                        onClick={() => moveWidget(index, 'up')}
                        size="small"
                        sx={{ p: 0.1 }}
                      >
                        <ArrowUpward fontSize="inherit" />
                      </IconButton>
                      <IconButton
                        disabled={index === widgetsState.length - 1}
                        onClick={() => moveWidget(index, 'down')}
                        size="small"
                        sx={{ p: 0.1 }}
                      >
                        <ArrowDownward fontSize="inherit" />
                      </IconButton>
                    </Box>
                    <Typography variant="body2" sx={{ fontWeight: 700, color: w.visible ? 'text.primary' : 'text.secondary' }}>
                      {w.title} {!w.visible && '(Hidden)'}
                    </Typography>
                  </Box>

                  {/* Right: Controls */}
                  <Box sx={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 1.5 }}>
                    <FormControlLabel
                      control={
                        <Switch
                          checked={w.visible}
                          onChange={(e) => updateWidgetField(w.id, 'visible', e.target.checked)}
                          size="small"
                          color="primary"
                        />
                      }
                      label="Visible"
                      sx={{ m: 0, '& .MuiFormControlLabel-label': { fontSize: '0.72rem', fontWeight: 600 } }}
                    />

                    <FormControl size="small" disabled={!w.visible} sx={{ minWidth: 90 }}>
                      <InputLabel id={`width-label-${w.id}`}>Width</InputLabel>
                      <Select
                        labelId={`width-label-${w.id}`}
                        value={w.width}
                        label="Width"
                        onChange={(e) => updateWidgetField(w.id, 'width', Number(e.target.value))}
                        sx={{ fontSize: '0.7rem' }}
                      >
                        <MenuItem value={3}>1/4 size (3)</MenuItem>
                        <MenuItem value={4}>1/3 size (4)</MenuItem>
                        <MenuItem value={6}>1/2 size (6)</MenuItem>
                        <MenuItem value={8}>2/3 size (8)</MenuItem>
                        <MenuItem value={12}>Full width (12)</MenuItem>
                      </Select>
                    </FormControl>

                    <FormControl size="small" disabled={!w.visible || w.id === 'summary_cards'} sx={{ minWidth: 110 }}>
                      <InputLabel id={`style-label-${w.id}`}>Style</InputLabel>
                      <Select
                        labelId={`style-label-${w.id}`}
                        value={w.chartType}
                        label="Style"
                        onChange={(e) => updateWidgetField(w.id, 'chartType', e.target.value)}
                        sx={{ fontSize: '0.7rem' }}
                      >
                        {w.id === 'productivity' && [
                          <MenuItem key="donut" value="donut">Donut Chart</MenuItem>,
                          <MenuItem key="pie" value="pie">Pie Chart</MenuItem>,
                          <MenuItem key="bar" value="bar">Bar Chart</MenuItem>,
                          <MenuItem key="radial" value="radial">Radial Bar</MenuItem>
                        ]}
                        {(w.id === 'top_apps' || w.id === 'top_sites') && [
                          <MenuItem key="horizontal_bar" value="horizontal_bar">Bar (Horizontal)</MenuItem>,
                          <MenuItem key="vertical_bar" value="vertical_bar">Bar (Vertical)</MenuItem>,
                          <MenuItem key="table" value="table">Table List</MenuItem>
                        ]}
                        {w.id === 'endpoints' && [
                          <MenuItem key="table" value="table">Table List</MenuItem>,
                          <MenuItem key="grid" value="grid">Cards Grid</MenuItem>
                        ]}
                        {w.id === 'alerts' && [
                          <MenuItem key="feed" value="feed">Compact Feed</MenuItem>,
                          <MenuItem key="table" value="table">Table List</MenuItem>
                        ]}
                        {w.id === 'summary_cards' && [
                          <MenuItem key="standard" value="standard">Standard</MenuItem>
                        ]}
                      </Select>
                    </FormControl>
                  </Box>

                </Box>
              </Card>
            ))}
          </Box>
        </DialogContent>
        <DialogActions sx={{ justifyContent: 'space-between', p: 2 }}>
          <Button variant="text" color="error" onClick={resetWidgetsToDefault}>
            Reset Defaults
          </Button>
          <Box sx={{ display: 'flex', gap: 1 }}>
            <Button variant="outlined" onClick={() => setCustomizerOpen(false)}>
              Cancel
            </Button>
            <Button variant="contained" onClick={saveWidgetsLayout}>
              Save Layout
            </Button>
          </Box>
        </DialogActions>
      </Dialog>

      <Snackbar open={!!snack} autoHideDuration={4000} onClose={() => setSnack('')} message={snack} />
    </Box>
  );
}
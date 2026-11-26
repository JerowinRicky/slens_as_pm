import { useEffect, useState } from 'react';
import {
  Box, Typography, Card, Table, TableBody,
  TableCell, TableContainer, TableHead, TableRow, Chip,
  IconButton, Tooltip, Button, Tabs, Tab, Snackbar, CircularProgress,
  FormControl, InputLabel, Select, MenuItem,
} from '@mui/material';
import { CheckCircle, Refresh, DoneAll } from '@mui/icons-material';
import {
  getAlerts, resolveAlert, getDevices, resolveAllAlerts,
  getErrorMessage, type AlertItem
} from '../services/empApi';
import { TableRowsSkeleton } from '../components/Skeletons';
import LoadingOverlay from '../components/LoadingOverlay';

const SEVERITY_STYLE: Record<string, { color: string; bg: string }> = {
  Critical: { color: '#EF4444', bg: 'rgba(239,68,68,0.08)' },
  High:     { color: '#F97316', bg: 'rgba(249,115,22,0.08)' },
  Medium:   { color: '#F59E0B', bg: 'rgba(245,158,11,0.08)' },
  Low:      { color: '#3B82F6', bg: 'rgba(59,130,246,0.08)' },
};

export default function AlertsPage() {
  const [alerts, setAlerts] = useState<AlertItem[]>([]);
  const [tab, setTab] = useState(0); // 0 = Active, 1 = Resolved
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [resolvingId, setResolvingId] = useState<string | null>(null);
  const [snack, setSnack] = useState('');
  const [users, setUsers] = useState<string[]>([]);
  const [selectedUser, setSelectedUser] = useState<string>('All');
  const [resolvingAll, setResolvingAll] = useState(false);

  const fetchAlerts = (isRefresh = false) => {
    if (isRefresh) {
      setRefreshing(true);
    } else {
      setLoading(true);
    }
    getAlerts(tab === 1, selectedUser === 'All' ? undefined : selectedUser)
      .then((r) => setAlerts(r.data))
      .catch((err) => {
        console.error(err);
        setSnack(getErrorMessage(err));
      })
      .finally(() => {
        setLoading(false);
        setRefreshing(false);
      });
  };

  const fetchUsers = () => {
    getDevices()
      .then((r) => {
        const uniqueUsers = new Set<string>();
        r.data.forEach((d) => {
          const u = d.custom_user_name || d.status_state?.current_user;
          if (u) uniqueUsers.add(u);
        });
        setUsers(Array.from(uniqueUsers).sort());
      })
      .catch((err) => {
        console.error('Failed to fetch devices for users list:', err);
      });
  };

  useEffect(() => {
    fetchUsers();
  }, []);

  useEffect(() => {
    fetchAlerts();
  }, [tab, selectedUser]);

  const handleResolve = async (id: string) => {
    setResolvingId(id);
    try {
      await resolveAlert(id);
      setSnack('Alert resolved successfully');
      fetchAlerts(true);
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    } finally {
      setResolvingId(null);
    }
  };

  const handleResolveAll = async () => {
    setResolvingAll(true);
    try {
      const res = await resolveAllAlerts(selectedUser === 'All' ? undefined : selectedUser);
      setSnack(`Successfully resolved ${res.data.resolved_count} alert(s)`);
      fetchAlerts(true);
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    } finally {
      setResolvingAll(false);
    }
  };

  return (
    <Box sx={{ p: 0.5, position: 'relative', minHeight: loading ? '80vh' : undefined }}>
      {loading && <LoadingOverlay message="Loading security & activity alerts..." />}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
        <Typography variant="h6" sx={{ fontWeight: 700, letterSpacing: '-0.01em', color: '#13368A' }}>
          Security & Activity Alerts
        </Typography>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
          {/* User filter */}
          <FormControl size="small" sx={{ minWidth: 160 }}>
            <InputLabel id="user-filter-label" sx={{ fontSize: '0.72rem' }}>Filter by User</InputLabel>
            <Select
              labelId="user-filter-label"
              value={selectedUser}
              label="Filter by User"
              onChange={(e) => setSelectedUser(e.target.value)}
              sx={{ fontSize: '0.72rem', height: 32 }}
            >
              <MenuItem value="All" sx={{ fontSize: '0.72rem' }}>All Users</MenuItem>
              {users.map((u) => (
                <MenuItem key={u} value={u} sx={{ fontSize: '0.72rem' }}>{u}</MenuItem>
              ))}
            </Select>
          </FormControl>

          {/* Approve All button */}
          {tab === 0 && alerts.length > 0 && (
            <Button
              startIcon={resolvingAll ? <CircularProgress size={14} color="inherit" /> : <DoneAll />}
              onClick={handleResolveAll}
              disabled={resolvingAll}
              variant="contained"
              color="success"
              size="small"
              sx={{ py: 0.25, fontSize: '0.7rem', textTransform: 'none', height: 32 }}
            >
              Approve All
            </Button>
          )}

          <Button
            startIcon={refreshing ? <CircularProgress size={14} color="inherit" /> : <Refresh />}
            onClick={() => fetchAlerts(true)}
            disabled={refreshing}
            variant="outlined"
            size="small"
            sx={{ py: 0.25, fontSize: '0.7rem', height: 32 }}
          >
            Refresh
          </Button>
        </Box>
      </Box>

      <Box sx={{ borderBottom: '1px solid rgba(19, 54, 138, 0.08)', mb: 2 }}>
        <Tabs
          value={tab}
          onChange={(_, newTab) => setTab(newTab)}
          sx={{
            minHeight: 32,
            '& .MuiTab-root': {
              color: 'text.secondary',
              fontWeight: 600,
              fontSize: '0.72rem',
              py: 0.5,
              minHeight: 32,
            },
            '& .Mui-selected': { color: '#13368A !important' },
            '& .MuiTabs-indicator': { bgcolor: '#13368A' },
          }}
        >
          <Tab label="Active Alerts" id="tab-active" />
          <Tab label="Resolved Alerts" id="tab-resolved" />
        </Tabs>
      </Box>

      <Card>
        <TableContainer>
          <Table size="small">
            <TableHead>
              <TableRow>
                {['Alert Details', 'Type', 'Severity', 'Triggered At', 'Actions'].map((h) => (
                  <TableCell key={h}>{h}</TableCell>
                ))}
              </TableRow>
            </TableHead>
            <TableBody>
              {loading ? (
                <TableRowsSkeleton columns={5} rows={6} />
              ) : alerts.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                    <Typography color="text.secondary" sx={{ fontSize: '0.75rem' }}>No alerts found.</Typography>
                  </TableCell>
                </TableRow>
              ) : (
                alerts.map((a) => {
                  const sev = SEVERITY_STYLE[a.severity] ?? { color: '#475569', bg: 'rgba(71,85,105,0.06)' };
                  const isResolving = resolvingId === a.id;
                  return (
                    <TableRow key={a.id} hover sx={{ '&:hover': { bgcolor: 'rgba(19, 54, 138, 0.04)' } }}>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600, fontSize: '0.75rem' }}>{a.title}</Typography>
                        <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>{a.description}</Typography>
                        <Box sx={{ display: 'flex', gap: 1, mt: 0.5, flexWrap: 'wrap' }}>
                          <Chip
                            label={`User: ${a.device_username || 'Unknown'}`}
                            size="small"
                            sx={{ borderColor: 'rgba(19, 54, 138, 0.15)', color: '#13368A', fontWeight: 600, fontSize: '0.62rem', height: 16 }}
                            variant="outlined"
                          />
                          <Chip
                            label={`Host: ${a.device_hostname || 'Unknown'}`}
                            size="small"
                            sx={{ borderColor: 'rgba(19, 54, 138, 0.15)', color: 'text.secondary', fontSize: '0.62rem', height: 16 }}
                            variant="outlined"
                          />
                          <Chip
                            label={`ID: ${a.device_id.slice(0, 8)}…`}
                            size="small"
                            sx={{ borderColor: 'rgba(19, 54, 138, 0.15)', color: 'text.secondary', fontSize: '0.62rem', height: 16 }}
                            variant="outlined"
                          />
                        </Box>
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption" sx={{ color: 'text.secondary', fontSize: '0.68rem' }}>{a.type}</Typography>
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={a.severity}
                          size="small"
                          sx={{
                            bgcolor: sev.bg,
                            color: sev.color,
                            fontWeight: 700,
                            fontSize: '0.65rem',
                            height: 18,
                            border: `1px solid ${sev.color}25`,
                          }}
                        />
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.68rem' }}>
                          {new Date(a.created_at).toLocaleString()}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        {isResolving ? (
                          <CircularProgress size={16} color="primary" />
                        ) : !a.resolved ? (
                          <Tooltip title="Mark as Resolved">
                            <IconButton size="small" sx={{ color: '#10B981', p: 0.25 }} onClick={() => handleResolve(a.id)}>
                              <CheckCircle sx={{ fontSize: '1rem' }} />
                            </IconButton>
                          </Tooltip>
                        ) : (
                          <Typography variant="caption" sx={{ color: '#10B981', fontWeight: 600, fontSize: '0.68rem' }}>✓ Resolved</Typography>
                        )}
                      </TableCell>
                    </TableRow>
                  );
                })
              )}
            </TableBody>
          </Table>
        </TableContainer>
      </Card>

      <Snackbar open={!!snack} autoHideDuration={4000} onClose={() => setSnack('')} message={snack} />
    </Box>
  );
}
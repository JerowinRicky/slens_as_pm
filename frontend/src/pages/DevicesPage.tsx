import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Box, Typography, Card, Table, TableBody,
  TableCell, TableContainer, TableHead, TableRow, Chip,
  IconButton, Tooltip, Button, Skeleton,
  Dialog, DialogTitle, DialogContent, DialogActions,
  Grid, Divider, Select, MenuItem, FormControl, InputLabel,
  LinearProgress, TextField, Checkbox, ListItemText, OutlinedInput,
  Collapse, InputAdornment
} from '@mui/material';
import {
  CheckCircle, Block, Refresh, Info, Close, Edit, DeleteOutlined,
  History, InfoOutlined, Security, GroupWork, Add, Group,
  KeyboardArrowDown, KeyboardArrowUp, Search, Check
} from '@mui/icons-material';
import {
  getDevices, approveDevice, bulkApproveDevices, blockDevice, getPolicies,
  updateDeviceUserName, isDeviceOnline, deleteDevice, getDeletedDevices, updateDevicePolicy,
  getTeams, createTeam, updateTeam, deleteTeam, assignDeviceTeam,
  type Device, type Policy, type Team
} from '../services/empApi';
import { useAuth } from '../context/AuthContext';

const STATUS_STYLE: Record<string, { color: string; bg: string }> = {
  Approved: { color: '#10B981', bg: 'rgba(16,185,129,0.12)' },
  Blocked:  { color: '#EF4444', bg: 'rgba(239,68,68,0.12)' },
  Pending:  { color: '#F59E0B', bg: 'rgba(245,158,11,0.12)' },
};

const fmtBytes = (b?: number) =>
  b ? `${(b / 1024 ** 3).toFixed(1)} GB` : 'N/A';

export default function DevicesPage() {
  const { isAdminOrAbove } = useAuth();
  const [devices, setDevices] = useState<Device[]>([]);
  const [loading, setLoading] = useState(true);
  const [policies, setPolicies] = useState<Policy[]>([]);
  const [selectedDevice, setSelectedDevice] = useState<Device | null>(null);
  const [approvalPolicyId, setApprovalPolicyId] = useState<string>('');
  const [approvalTeamId, setApprovalTeamId] = useState<string>('');
  const [selectedDeviceIds, setSelectedDeviceIds] = useState<string[]>([]);
  const [bulkApproveOpen, setBulkApproveOpen] = useState(false);
  const [bulkPolicyId, setBulkPolicyId] = useState<string>('');
  const [bulkTeamId, setBulkTeamId] = useState<string>('');
  const [bulkApproving, setBulkApproving] = useState(false);
  const [editingDevice, setEditingDevice] = useState<Device | null>(null);
  const [editUserName, setEditUserName] = useState('');
  const [savingName, setSavingName] = useState(false);
  const [deviceToDelete, setDeviceToDelete] = useState<Device | null>(null);
  const [deleting, setDeleting] = useState(false);
  const [historyOpen, setHistoryOpen] = useState(false);
  const [deletedDevices, setDeletedDevices] = useState<Device[]>([]);
  const [loadingHistory, setLoadingHistory] = useState(false);
  const [viewingHistoryDevice, setViewingHistoryDevice] = useState<Device | null>(null);
  const [policyChangeDevice, setPolicyChangeDevice] = useState<Device | null>(null);
  const [selectedNewPolicyId, setSelectedNewPolicyId] = useState<string>('');
  const [selectedNewTeamId, setSelectedNewTeamId] = useState<string>('');
  const [policySaving, setPolicySaving] = useState(false);

  // Teams State
  const [teams, setTeams] = useState<Team[]>([]);
  const [selectedTeamFilter, setSelectedTeamFilter] = useState<string>('all');
  const [teamsPanelOpen, setTeamsPanelOpen] = useState(false);
  const [teamSearchQuery, setTeamSearchQuery] = useState('');
  const [teamModalOpen, setTeamModalOpen] = useState(false);
  const [editingTeam, setEditingTeam] = useState<Team | null>(null);
  const [teamFormName, setTeamFormName] = useState('');
  const [teamFormPolicyId, setTeamFormPolicyId] = useState('');
  const [teamFormDeviceIds, setTeamFormDeviceIds] = useState<string[]>([]);
  const [teamSaving, setTeamSaving] = useState(false);
  const [assignTeamModalDevice, setAssignTeamModalDevice] = useState<Device | null>(null);
  const [assignTeamSelectedId, setAssignTeamSelectedId] = useState<string>('');
  const [assignTeamSaving, setAssignTeamSaving] = useState(false);
  const [deleteTeamTarget, setDeleteTeamTarget] = useState<Team | null>(null);
  const [deleteTeamSaving, setDeleteTeamSaving] = useState(false);

  const handleOpenCreateTeam = () => {
    setEditingTeam(null);
    setTeamFormName('');
    setTeamFormPolicyId('');
    setTeamFormDeviceIds([]);
    setTeamModalOpen(true);
  };

  const handleOpenEditTeam = (team: Team, e?: React.MouseEvent) => {
    if (e) e.stopPropagation();
    setEditingTeam(team);
    setTeamFormName(team.name);
    setTeamFormPolicyId(team.policy_id || '');
    setTeamFormDeviceIds(team.devices?.map(d => d.id) || []);
    setTeamModalOpen(true);
  };

  const handleSaveTeam = async () => {
    if (!teamFormName.trim()) {
      alert('Please enter a team name');
      return;
    }
    setTeamSaving(true);
    try {
      if (editingTeam) {
        await updateTeam(editingTeam.id, {
          name: teamFormName.trim(),
          policy_id: teamFormPolicyId || undefined,
          device_ids: teamFormDeviceIds,
          apply_policy_to_devices: true,
        });
      } else {
        await createTeam({
          name: teamFormName.trim(),
          policy_id: teamFormPolicyId || undefined,
          device_ids: teamFormDeviceIds,
          apply_policy_to_devices: true,
        });
      }
      setTeamModalOpen(false);
      fetchDevices();
    } catch (err) {
      console.error('Failed to save team:', err);
      alert('Failed to save team');
    } finally {
      setTeamSaving(false);
    }
  };

  const handleDeleteTeam = async () => {
    if (!deleteTeamTarget) return;
    setDeleteTeamSaving(true);
    try {
      await deleteTeam(deleteTeamTarget.id);
      if (selectedTeamFilter === deleteTeamTarget.id) {
        setSelectedTeamFilter('all');
      }
      setDeleteTeamTarget(null);
      setTeamModalOpen(false);
      fetchDevices();
    } catch (err) {
      console.error('Failed to delete team:', err);
      alert('Failed to delete team');
    } finally {
      setDeleteTeamSaving(false);
    }
  };

  const handleOpenAssignTeam = (device: Device) => {
    setAssignTeamModalDevice(device);
    setAssignTeamSelectedId(device.team_id || '');
  };

  const handleSaveAssignTeam = async () => {
    if (!assignTeamModalDevice) return;
    setAssignTeamSaving(true);
    try {
      await assignDeviceTeam(assignTeamModalDevice.id, assignTeamSelectedId || null);
      if (selectedDevice && selectedDevice.id === assignTeamModalDevice.id) {
        const foundTeam = teams.find(t => t.id === assignTeamSelectedId);
        setSelectedDevice({
          ...selectedDevice,
          team_id: assignTeamSelectedId || undefined,
          team_name: foundTeam ? foundTeam.name : undefined,
        });
      }
      setAssignTeamModalDevice(null);
      fetchDevices();
    } catch (err) {
      console.error('Failed to assign team to device:', err);
      alert('Failed to assign team');
    } finally {
      setAssignTeamSaving(false);
    }
  };

  const getMatchingTeamsForPolicy = (policyId: string) =>
    policyId ? teams.filter((t) => t.policy_id === policyId) : [];

  const resolveDefaultTeamForPolicy = (policyId: string, fallbackTeamId = '') => {
    const matches = getMatchingTeamsForPolicy(policyId);
    return matches.length > 0 ? matches[0].id : fallbackTeamId;
  };

  const handleOpenPolicyChange = (device: Device) => {
    const initialPolicy = device.policy_id || '';
    setPolicyChangeDevice(device);
    setSelectedNewPolicyId(initialPolicy);
    setSelectedNewTeamId(device.team_id || resolveDefaultTeamForPolicy(initialPolicy, ''));
  };

  const handleSavePolicyChange = async () => {
    if (!policyChangeDevice) return;
    setPolicySaving(true);
    try {
      const res = await updateDevicePolicy(
        policyChangeDevice.id,
        selectedNewPolicyId || null,
        selectedNewTeamId || null,
        false
      );
      if (selectedDevice && selectedDevice.id === policyChangeDevice.id) {
        setSelectedDevice(res.data);
      }
      setPolicyChangeDevice(null);
      fetchDevices();
    } catch (err) {
      console.error('Failed to update device policy:', err);
    } finally {
      setPolicySaving(false);
    }
  };

  const fetchDevices = () => {
    setLoading(true);
    Promise.all([getDevices(), getTeams()])
      .then(([devRes, teamRes]) => {
        setDevices(devRes.data);
        setTeams(teamRes.data);
      })
      .catch((err) => console.error('Failed to fetch devices or teams:', err))
      .finally(() => setLoading(false));
  };

  const handleOpenHistory = async () => {
    setHistoryOpen(true);
    setLoadingHistory(true);
    try {
      const res = await getDeletedDevices();
      setDeletedDevices(res.data);
    } catch (err) {
      console.error('Failed to load deleted devices history:', err);
    } finally {
      setLoadingHistory(false);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deviceToDelete) return;
    setDeleting(true);
    try {
      await deleteDevice(deviceToDelete.id);
      setDeviceToDelete(null);
      fetchDevices();
    } catch (err) {
      console.error('Failed to delete device:', err);
      alert('Failed to delete device');
    } finally {
      setDeleting(false);
    }
  };

  useEffect(() => {
    fetchDevices();
    getPolicies()
      .then((r) => setPolicies(r.data))
      .catch((err) => console.error('Failed to load policies:', err));
  }, []);

  const handleApproveClick = (device: Device) => {
    const initialPolicy = device.policy_id || '';
    setSelectedDevice(device);
    setApprovalPolicyId(initialPolicy);
    setApprovalTeamId(device.team_id || resolveDefaultTeamForPolicy(initialPolicy, ''));
  };

  const handleOpenBulkApprove = () => {
    setBulkPolicyId('');
    setBulkTeamId('');
    setBulkApproveOpen(true);
  };

  const handleConfirmBulkApprove = async () => {
    const targetIds = selectedDeviceIds.filter((id) => {
      const dev = devices.find((d) => d.id === id);
      return dev && dev.status !== 'Approved';
    });
    if (targetIds.length === 0) return;

    setBulkApproving(true);
    try {
      await bulkApproveDevices({
        device_ids: targetIds,
        policy_id: bulkPolicyId || null,
        team_id: bulkTeamId || null,
        auto_assign_team: false,
      });
      setBulkApproveOpen(false);
      setSelectedDeviceIds([]);
      fetchDevices();
    } catch (err) {
      console.error('Failed to bulk approve devices:', err);
      alert('Failed to approve selected devices');
    } finally {
      setBulkApproving(false);
    }
  };

  const handleBlock = async (id: string) => {
    await blockDevice(id);
    fetchDevices();
  };

  const handleSaveUserName = async () => {
    if (!editingDevice) return;
    setSavingName(true);
    try {
      await updateDeviceUserName(editingDevice.id, editUserName);
      setEditingDevice(null);
      fetchDevices();
    } catch (err) {
      console.error('Failed to update device user name:', err);
      alert('Failed to update user name');
    } finally {
      setSavingName(false);
    }
  };

  const offlineCount = devices.filter(d => !isDeviceOnline(d.status_state)).length;
  const unapprovedCount = devices.filter(d => d.status === 'Pending').length;

  const filteredDevices = devices.filter((d) => {
    if (selectedTeamFilter === 'all') return true;
    if (selectedTeamFilter === 'unapproved') return d.status === 'Pending';
    if (selectedTeamFilter === 'unassigned') return !d.team_id;
    if (selectedTeamFilter === 'offline') return !isDeviceOnline(d.status_state);
    return d.team_id === selectedTeamFilter;
  });

  useEffect(() => {
    setSelectedDeviceIds([]);
  }, [selectedTeamFilter]);

  const visibleIds = filteredDevices.map((d) => d.id);
  const allVisibleSelected = visibleIds.length > 0 && visibleIds.every((id) => selectedDeviceIds.includes(id));
  const someVisibleSelected = visibleIds.some((id) => selectedDeviceIds.includes(id)) && !allVisibleSelected;
  const selectedApprovableIds = selectedDeviceIds.filter((id) => {
    const dev = devices.find((d) => d.id === id);
    return dev && dev.status !== 'Approved';
  });

  const toggleSelectAllVisible = (checked: boolean) => {
    if (checked) {
      setSelectedDeviceIds(visibleIds);
    } else {
      setSelectedDeviceIds([]);
    }
  };

  const toggleSelectRow = (id: string) => {
    setSelectedDeviceIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  };

  const renderPolicyAndTeamControls = (
    policyId: string,
    onPolicyChange: (id: string) => void,
    teamId: string,
    onTeamChange: (id: string) => void,
    idPrefix: string,
    emptyPolicyLabel = 'Default Policy'
  ) => {
    const matchingTeams = getMatchingTeamsForPolicy(policyId);
    const matchingIds = new Set(matchingTeams.map((t) => t.id));
    const otherTeams = teams.filter((t) => !matchingIds.has(t.id));
    const selectedTeamObj = teams.find((t) => t.id === teamId);

    return (
      <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
        <FormControl size="small" fullWidth>
          <InputLabel id={`${idPrefix}-policy-label`}>Monitoring Policy</InputLabel>
          <Select
            labelId={`${idPrefix}-policy-label`}
            value={policyId}
            label="Monitoring Policy"
            onChange={(e) => {
              const nextPolicy = e.target.value as string;
              onPolicyChange(nextPolicy);
              onTeamChange(resolveDefaultTeamForPolicy(nextPolicy, ''));
            }}
          >
            <MenuItem value=""><em>{emptyPolicyLabel}</em></MenuItem>
            {policies.map((p) => {
              const linkedCount = teams.filter((t) => t.policy_id === p.id).length;
              return (
                <MenuItem key={p.id} value={p.id}>
                  {p.name}{linkedCount > 0 ? ` (${linkedCount} ${linkedCount === 1 ? 'team' : 'teams'})` : ''}
                </MenuItem>
              );
            })}
          </Select>
        </FormControl>

        <FormControl size="small" fullWidth>
          <InputLabel id={`${idPrefix}-team-label`}>Assign Team</InputLabel>
          <Select
            labelId={`${idPrefix}-team-label`}
            value={teamId}
            label="Assign Team"
            onChange={(e) => onTeamChange(e.target.value as string)}
          >
            <MenuItem value=""><em>Keep Unassigned / Current</em></MenuItem>
            {matchingTeams.map((t) => (
              <MenuItem key={t.id} value={t.id}>
                {t.name} (Uses Selected Policy)
              </MenuItem>
            ))}
            {otherTeams.map((t) => (
              <MenuItem key={t.id} value={t.id}>
                {t.name}{t.policy_name ? ` • ${t.policy_name}` : ''}
              </MenuItem>
            ))}
          </Select>
        </FormControl>

        {policyId && (
          <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.7rem', mt: -0.5 }}>
            {matchingTeams.length === 1
              ? `Auto-matched to team "${matchingTeams[0].name}" (uses this policy).`
              : matchingTeams.length > 1
                ? `${matchingTeams.length} teams use this policy — pre-selected "${selectedTeamObj?.name || matchingTeams[0].name}". Switch above if needed.`
                : 'No team is linked to this policy yet. Leave as-is or pick a team above.'}
          </Typography>
        )}
      </Box>
    );
  };

  return (
    <Box>
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, letterSpacing: '-0.01em' }}>Device Inventory</Typography>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <Tooltip title="Device History">
            <IconButton
              onClick={handleOpenHistory}
              size="small"
              sx={{
                border: '1px solid rgba(252,250,237,0.2)',
                borderRadius: '8px',
                p: 0.8,
                color: 'text.secondary',
                '&:hover': { borderColor: 'secondary.main', color: 'secondary.main' }
              }}
            >
              <History fontSize="small" />
            </IconButton>
          </Tooltip>
          <Button
            startIcon={<Refresh />}
            onClick={fetchDevices}
            variant="outlined"
            size="small"
            sx={{ borderColor: 'rgba(252,250,237,0.2)', color: 'text.secondary', '&:hover': { borderColor: 'secondary.main', color: 'secondary.main' } }}
          >
            Refresh
          </Button>
        </Box>
      </Box>

      {/* Device Teams Filter & Management Bar (Open / Close UI) */}
      <Card sx={{ mb: 2.5, bgcolor: '#ffffff', border: '1px solid #e2e8f0', boxShadow: '0 1px 3px rgba(0,0,0,0.05)', overflow: 'hidden' }}>
        {/* Closed / Header Toolbar */}
        <Box sx={{ p: 1.5, px: 2, display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1.5 }}>
          {/* Left: Default Filter Chips & Active Team */}
          <Box sx={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 1 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.6, mr: 0.5 }}>
              <Group sx={{ fontSize: 20, color: '#2563EB' }} />
              <Typography variant="body2" sx={{ fontWeight: 700, color: '#0F172A' }}>
                Filter:
              </Typography>
            </Box>

            <Chip
              label={`All Devices (${devices.length})`}
              size="small"
              onClick={() => setSelectedTeamFilter('all')}
              sx={{
                fontWeight: 600,
                cursor: 'pointer',
                bgcolor: selectedTeamFilter === 'all' ? '#2563EB' : '#F1F5F9',
                color: selectedTeamFilter === 'all' ? '#ffffff' : '#334155',
                '&:hover': {
                  bgcolor: selectedTeamFilter === 'all' ? '#1D4ED8' : '#E2E8F0',
                },
              }}
            />

            <Chip
              label={`Unapproved (${unapprovedCount})`}
              size="small"
              onClick={() => setSelectedTeamFilter('unapproved')}
              sx={{
                fontWeight: 600,
                cursor: 'pointer',
                bgcolor: selectedTeamFilter === 'unapproved' ? '#F59E0B' : 'rgba(245,158,11,0.1)',
                color: selectedTeamFilter === 'unapproved' ? '#ffffff' : '#D97706',
                '&:hover': {
                  bgcolor: selectedTeamFilter === 'unapproved' ? '#D97706' : 'rgba(245,158,11,0.18)',
                },
              }}
            />

            <Chip
              label={`Unassigned (${devices.filter(d => !d.team_id).length})`}
              size="small"
              onClick={() => setSelectedTeamFilter('unassigned')}
              sx={{
                fontWeight: 600,
                cursor: 'pointer',
                bgcolor: selectedTeamFilter === 'unassigned' ? '#64748B' : 'rgba(100,116,139,0.08)',
                color: selectedTeamFilter === 'unassigned' ? '#ffffff' : '#475569',
                '&:hover': {
                  bgcolor: selectedTeamFilter === 'unassigned' ? '#475569' : 'rgba(100,116,139,0.15)',
                },
              }}
            />

            <Chip
              label={`Offline (${offlineCount})`}
              size="small"
              onClick={() => setSelectedTeamFilter('offline')}
              sx={{
                fontWeight: 600,
                cursor: 'pointer',
                bgcolor: selectedTeamFilter === 'offline' ? '#EF4444' : 'rgba(239,68,68,0.08)',
                color: selectedTeamFilter === 'offline' ? '#ffffff' : '#DC2626',
                '&:hover': {
                  bgcolor: selectedTeamFilter === 'offline' ? '#DC2626' : 'rgba(239,68,68,0.15)',
                },
              }}
            />

            {/* If a team is actively selected, show it here as active chip with clear button */}
            {(() => {
              const activeTeam = teams.find(t => t.id === selectedTeamFilter);
              if (!activeTeam) return null;
              const devCount = devices.filter(d => d.team_id === activeTeam.id).length;
              return (
                <Chip
                  label={
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.6 }}>
                      <span>Team: <strong>{activeTeam.name}</strong> ({devCount})</span>
                      {activeTeam.policy_name && (
                        <Box
                          component="span"
                          sx={{
                            fontSize: '0.68rem',
                            bgcolor: 'rgba(255,255,255,0.25)',
                            color: '#ffffff',
                            px: 0.6,
                            py: 0.1,
                            borderRadius: '4px',
                            fontWeight: 700,
                          }}
                        >
                          {activeTeam.policy_name}
                        </Box>
                      )}
                    </Box>
                  }
                  size="small"
                  onDelete={() => setSelectedTeamFilter('all')}
                  sx={{
                    fontWeight: 600,
                    bgcolor: '#2563EB',
                    color: '#ffffff',
                    '& .MuiChip-deleteIcon': { color: '#ffffff', '&:hover': { color: '#f1f5f9' } },
                  }}
                />
              );
            })()}
          </Box>

          {/* Right: Bulk Approve Selected + Open/Close Teams Dropdown Button */}
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
            {isAdminOrAbove && selectedApprovableIds.length > 0 && (
              <Button
                size="small"
                variant="contained"
                color="success"
                startIcon={<CheckCircle sx={{ fontSize: 16 }} />}
                onClick={handleOpenBulkApprove}
                sx={{
                  height: 30,
                  px: 1.5,
                  textTransform: 'none',
                  fontWeight: 700,
                  fontSize: '0.76rem',
                  borderRadius: '8px',
                }}
              >
                Approve Selected ({selectedApprovableIds.length})
              </Button>
            )}

            <Button
              size="small"
              variant={teamsPanelOpen ? "contained" : "outlined"}
              onClick={() => setTeamsPanelOpen(prev => !prev)}
              endIcon={teamsPanelOpen ? <KeyboardArrowUp sx={{ fontSize: 18 }} /> : <KeyboardArrowDown sx={{ fontSize: 18 }} />}
              sx={{
                height: 30,
                px: 1.5,
                textTransform: 'none',
                fontWeight: 600,
                fontSize: '0.78rem',
                borderRadius: '8px',
                bgcolor: teamsPanelOpen ? '#2563EB' : '#ffffff',
                color: teamsPanelOpen ? '#ffffff' : '#334155',
                borderColor: teamsPanelOpen ? '#2563EB' : '#E2E8F0',
                '&:hover': {
                  bgcolor: teamsPanelOpen ? '#1D4ED8' : '#F8FAFC',
                  borderColor: teamsPanelOpen ? '#1D4ED8' : '#CBD5E1',
                },
              }}
            >
              Teams ({teams.length})
            </Button>
          </Box>
        </Box>

        {/* Collapsible Dropdown Panel */}
        <Collapse in={teamsPanelOpen} timeout="auto" unmountOnExit>
          <Divider sx={{ borderColor: '#e2e8f0' }} />
          <Box sx={{ p: 2, bgcolor: '#f8fafc' }}>
            {/* Top Toolbar inside dropdown: Search + Create Team */}
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1.5, mb: 2 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, flex: 1, minWidth: 240, maxWidth: 420 }}>
                <TextField
                  placeholder="Search teams by name..."
                  size="small"
                  value={teamSearchQuery}
                  onChange={(e) => setTeamSearchQuery(e.target.value)}
                  fullWidth
                  slotProps={{
                    input: {
                      startAdornment: (
                        <InputAdornment position="start">
                          <Search sx={{ fontSize: 18, color: '#94a3b8' }} />
                        </InputAdornment>
                      ),
                    },
                  }}
                  sx={{
                    bgcolor: '#ffffff',
                    '& .MuiOutlinedInput-root': {
                      fontSize: '0.82rem',
                    },
                  }}
                />
                {teamSearchQuery && (
                  <Button
                    size="small"
                    onClick={() => setTeamSearchQuery('')}
                    sx={{ textTransform: 'none', minWidth: 'auto', color: '#64748B', fontSize: '0.75rem' }}
                  >
                    Clear
                  </Button>
                )}
              </Box>

              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <Typography variant="caption" color="text.secondary">
                  Click a team to filter devices.
                </Typography>
                {isAdminOrAbove && (
                  <Button
                    size="small"
                    variant="contained"
                    startIcon={<Add sx={{ fontSize: 17 }} />}
                    onClick={handleOpenCreateTeam}
                    sx={{
                      height: 30,
                      px: 1.5,
                      bgcolor: '#2563EB',
                      color: '#ffffff',
                      textTransform: 'none',
                      fontWeight: 600,
                      fontSize: '0.78rem',
                      borderRadius: '8px',
                      '&:hover': { bgcolor: '#1D4ED8' },
                    }}
                  >
                    Create Team
                  </Button>
                )}
              </Box>
            </Box>

            {/* List / Cards of Teams */}
            {teams.length === 0 ? (
              <Box sx={{ py: 3, textAlign: 'center', bgcolor: '#ffffff', borderRadius: 1.5, border: '1px dashed #cbd5e1' }}>
                <Typography variant="body2" color="text.secondary" sx={{ mb: 1 }}>
                  No device teams created yet. Group devices into teams to manage and apply monitoring policies together.
                </Typography>
                {isAdminOrAbove && (
                  <Button
                    size="small"
                    variant="outlined"
                    startIcon={<Add />}
                    onClick={handleOpenCreateTeam}
                    sx={{ textTransform: 'none', color: '#2563EB', borderColor: '#2563EB' }}
                  >
                    Create Your First Team
                  </Button>
                )}
              </Box>
            ) : (
              <Box
                sx={{
                  display: 'grid',
                  gridTemplateColumns: { xs: '1fr', sm: 'repeat(auto-fill, minmax(280px, 1fr))' },
                  gap: 1.5,
                  maxHeight: 340,
                  overflowY: 'auto',
                  pr: 0.5,
                }}
              >
                {teams
                  .filter(t => t.name.toLowerCase().includes(teamSearchQuery.toLowerCase()))
                  .map((t) => {
                    const isSelected = selectedTeamFilter === t.id;
                    const devCount = devices.filter(d => d.team_id === t.id).length;
                    return (
                      <Card
                        key={t.id}
                        onClick={() => setSelectedTeamFilter(isSelected ? 'all' : t.id)}
                        sx={{
                          p: 1.5,
                          cursor: 'pointer',
                          borderRadius: 2.5,
                          border: isSelected ? '1.5px solid #2563EB' : '1px solid #E2E8F0',
                          bgcolor: '#ffffff',
                          boxShadow: isSelected ? '0 4px 12px rgba(37, 99, 235, 0.1)' : '0 1px 2px rgba(15, 23, 42, 0.04)',
                          transition: 'all 0.15s ease',
                          '&:hover': {
                            borderColor: isSelected ? '#2563EB' : '#CBD5E1',
                            boxShadow: '0 4px 8px rgba(15, 23, 42, 0.06)',
                          },
                          display: 'flex',
                          flexDirection: 'column',
                          justifyContent: 'space-between',
                          gap: 1,
                        }}
                      >
                        <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 1 }}>
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                            <Box
                              sx={{
                                width: 28,
                                height: 28,
                                borderRadius: 1.5,
                                bgcolor: isSelected ? '#2563EB' : '#EFF6FF',
                                color: isSelected ? '#ffffff' : '#2563EB',
                                display: 'flex',
                                alignItems: 'center',
                                justifyContent: 'center',
                                fontWeight: 700,
                                fontSize: '0.85rem',
                              }}
                            >
                              {t.name.charAt(0).toUpperCase()}
                            </Box>
                            <Box>
                              <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A', lineHeight: 1.2 }}>
                                {t.name}
                              </Typography>
                              <Typography variant="caption" color="text.secondary">
                                {devCount} {devCount === 1 ? 'device' : 'devices'}
                              </Typography>
                            </Box>
                          </Box>

                          {isAdminOrAbove && (
                            <Tooltip title="Edit Team Name, Policy & Devices">
                              <IconButton
                                size="small"
                                onClick={(e) => handleOpenEditTeam(t, e)}
                                sx={{
                                  p: 0.5,
                                  color: '#64748B',
                                  '&:hover': { color: '#2563EB', bgcolor: '#EFF6FF' },
                                }}
                              >
                                <Edit sx={{ fontSize: 16 }} />
                              </IconButton>
                            </Tooltip>
                          )}
                        </Box>

                        <Divider sx={{ borderColor: '#f1f5f9' }} />

                        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 0.5 }}>
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.6 }}>
                            <Security sx={{ fontSize: 14, color: t.policy_name ? '#2563EB' : '#94a3b8' }} />
                            <Typography variant="caption" sx={{ fontWeight: 600, color: t.policy_name ? '#2563EB' : '#64748B' }}>
                              {t.policy_name ? `Policy: ${t.policy_name}` : 'Org Default Policy'}
                            </Typography>
                          </Box>

                          <Chip
                            size="small"
                            label={isSelected ? 'Active Filter' : 'Filter by Team'}
                            icon={isSelected ? <Check sx={{ fontSize: '13px !important' }} /> : undefined}
                            sx={{
                              height: 20,
                              fontSize: '0.68rem',
                              fontWeight: 700,
                              bgcolor: isSelected ? '#2563EB' : '#F1F5F9',
                              color: isSelected ? '#ffffff' : '#64748B',
                            }}
                          />
                        </Box>
                      </Card>
                    );
                  })}
              </Box>
            )}
          </Box>
        </Collapse>
      </Card>

      <Card>
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                {isAdminOrAbove && (
                  <TableCell padding="checkbox">
                    <Checkbox
                      size="small"
                      checked={allVisibleSelected}
                      indeterminate={someVisibleSelected}
                      onChange={(e) => toggleSelectAllVisible(e.target.checked)}
                      disabled={filteredDevices.length === 0}
                    />
                  </TableCell>
                )}
                {['Hostname', 'User name', 'Team', 'OS', 'CPU', 'RAM', 'Agent Version', 'Status', 'Online', 'IP', 'Actions'].map((h) => (
                  <TableCell key={h}>{h}</TableCell>
                ))}
              </TableRow>
            </TableHead>
            <TableBody>
              {loading
                ? [...Array(5)].map((_, i) => (
                  <TableRow key={i}>
                    {[...Array(isAdminOrAbove ? 12 : 11)].map((__, j) => (
                      <TableCell key={j}><Skeleton sx={{ bgcolor: '#F1F5F9' }} /></TableCell>
                    ))}
                  </TableRow>
                ))
                : filteredDevices.map((d) => {
                  const statusStyle = STATUS_STYLE[d.status] ?? { color: '#929cb0', bg: 'rgba(146,156,176,0.1)' };
                  const isChecked = selectedDeviceIds.includes(d.id);
                  return (
                    <TableRow
                      key={d.id}
                      hover
                      selected={isChecked}
                      sx={{ '&:hover': { bgcolor: '#F8FAFC' } }}
                    >
                      {isAdminOrAbove && (
                        <TableCell padding="checkbox">
                          <Checkbox
                            size="small"
                            checked={isChecked}
                            onChange={() => toggleSelectRow(d.id)}
                          />
                        </TableCell>
                      )}
                      <TableCell>
                        <Link to={`/device/${d.id}`} style={{ textDecoration: 'none' }}>
                          <Typography
                            variant="body2"
                            sx={{
                              fontWeight: 600,
                              color: 'primary.main',
                              '&:hover': { textDecoration: 'underline' }
                            }}
                          >
                            {d.hostname}
                          </Typography>
                        </Link>
                        <Typography variant="caption" color="text.secondary">{d.id.slice(0, 8)}…</Typography>
                      </TableCell>
                      <TableCell>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                          <Typography variant="body2" sx={{ fontWeight: d.custom_user_name ? 600 : 400 }}>
                            {d.custom_user_name || d.status_state?.current_user || '—'}
                          </Typography>
                          <Tooltip title="Edit assigned user name">
                            <IconButton
                              size="small"
                              onClick={() => {
                                setEditingDevice(d);
                                setEditUserName(d.custom_user_name || '');
                              }}
                              sx={{ opacity: 0.6, '&:hover': { opacity: 1, color: 'primary.main' } }}
                            >
                              <Edit sx={{ fontSize: '0.85rem' }} />
                            </IconButton>
                          </Tooltip>
                        </Box>
                      </TableCell>
                      <TableCell>
                        <Tooltip title={isAdminOrAbove ? "Click to change team" : ""}>
                          <Chip
                            size="small"
                            label={d.team_name || 'Unassigned'}
                            variant={d.team_name ? 'filled' : 'outlined'}
                            onClick={() => isAdminOrAbove && handleOpenAssignTeam(d)}
                            sx={{
                              bgcolor: d.team_name ? '#EFF6FF' : 'transparent',
                              color: d.team_name ? '#2563EB' : 'text.secondary',
                              borderColor: d.team_name ? '#DBEAFE' : '#E2E8F0',
                              fontWeight: 600,
                              fontSize: '0.72rem',
                              cursor: isAdminOrAbove ? 'pointer' : 'default',
                              '&:hover': isAdminOrAbove ? { bgcolor: '#DBEAFE' } : undefined,
                            }}
                          />
                        </Tooltip>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">{d.os_family}</Typography>
                        <Typography variant="caption" color="text.secondary">{d.os_version}</Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption">{d.cpu_model ?? 'N/A'}</Typography>
                      </TableCell>
                      <TableCell>{fmtBytes(d.ram_bytes)}</TableCell>
                      <TableCell>
                        <Chip label={d.agent_version} size="small" variant="outlined"
                          sx={{ borderColor: '#E2E8F0', color: 'text.secondary', fontSize: '0.7rem' }} />
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={d.status}
                          size="small"
                          sx={{
                            bgcolor: statusStyle.bg,
                            color: statusStyle.color,
                            fontWeight: 700,
                            fontSize: '0.72rem',
                            border: `1px solid ${statusStyle.color}40`,
                          }}
                        />
                      </TableCell>
                      <TableCell>
                        {(() => {
                          const online = isDeviceOnline(d.status_state);
                          const stopReason = !online ? d.status_state?.last_stop_reason : null;
                          return (
                            <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, flexWrap: 'wrap' }}>
                              <Box sx={{
                                width: 10, height: 10, borderRadius: '50%',
                                bgcolor: online ? '#10B981' : (stopReason ? '#EF4444' : '#929cb0'),
                                ...(online && {
                                  boxShadow: '0 0 0 0 rgba(16,185,129,0.6)',
                                  animation: 'ping 1.5s cubic-bezier(0, 0, 0.2, 1) infinite',
                                  '@keyframes ping': {
                                    '75%, 100%': { transform: 'scale(2)', opacity: 0 },
                                  },
                                }),
                              }} />
                              {stopReason && (
                                <Chip
                                  label={stopReason}
                                  size="small"
                                  color="error"
                                  variant="outlined"
                                  sx={{ height: 18, fontSize: '0.62rem', fontWeight: 700 }}
                                />
                              )}
                            </Box>
                          );
                        })()}
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption">{d.status_state?.public_ip ?? '—'}</Typography>
                      </TableCell>
                      <TableCell sx={{ whiteSpace: 'nowrap' }}>
                        <Box sx={{ display: 'inline-flex', alignItems: 'center', flexWrap: 'nowrap', gap: 0.25 }}>
                          <Tooltip title="View Details">
                            <IconButton size="small" sx={{ color: 'secondary.main' }} onClick={() => handleApproveClick(d)}>
                              <Info fontSize="small" />
                            </IconButton>
                          </Tooltip>
                          {isAdminOrAbove && (
                            <Tooltip title="Assign / Change Policy">
                              <IconButton size="small" sx={{ color: '#2563EB' }} onClick={() => handleOpenPolicyChange(d)}>
                                <Security fontSize="small" />
                              </IconButton>
                            </Tooltip>
                          )}
                          {d.status !== 'Approved' && (
                            <Tooltip title="Approve">
                              <IconButton size="small" sx={{ color: '#10B981' }} onClick={() => handleApproveClick(d)}>
                                <CheckCircle fontSize="small" />
                              </IconButton>
                            </Tooltip>
                          )}
                          {d.status !== 'Blocked' && (
                            <Tooltip title="Block">
                              <IconButton size="small" sx={{ color: '#EF4444' }} onClick={() => handleBlock(d.id)}>
                                <Block fontSize="small" />
                              </IconButton>
                            </Tooltip>
                          )}
                          {isAdminOrAbove && (
                            <Tooltip title="Delete Device">
                              <IconButton size="small" sx={{ color: '#EF4444' }} onClick={() => setDeviceToDelete(d)}>
                                <DeleteOutlined fontSize="small" />
                              </IconButton>
                            </Tooltip>
                          )}
                        </Box>
                      </TableCell>
                    </TableRow>
                  );
                })}
            </TableBody>
          </Table>
        </TableContainer>
        {!loading && devices.length === 0 && (
          <Box sx={{ py: 8, textAlign: 'center' }}>
            <Typography color="text.secondary">
              No devices registered yet. Install the agent on endpoints to begin monitoring.
            </Typography>
          </Box>
        )}
      </Card>

      {/* Device Details Dialog */}
      {selectedDevice && (
        <Dialog open={!!selectedDevice} onClose={() => setSelectedDevice(null)} maxWidth="md" fullWidth>
          <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="h6" component="div" sx={{ fontWeight: 700 }}>
              Device Details: {selectedDevice.hostname}
            </Typography>
            <IconButton aria-label="close" onClick={() => setSelectedDevice(null)} sx={{ color: 'text.secondary' }}>
              <Close />
            </IconButton>
          </DialogTitle>
          <DialogContent dividers sx={{ p: 3 }}>
            <Grid container spacing={3}>
              {/* Left Column: Metadata */}
              <Grid size={{ xs: 12, md: 6 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'secondary.main', textTransform: 'uppercase', letterSpacing: '0.05em' }}>
                  System Information
                </Typography>
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                  {[
                    { label: 'Device ID', value: selectedDevice.id, mono: true },
                    { label: 'Device Team', value: selectedDevice.team_name || 'Unassigned', bold: !!selectedDevice.team_name },
                    { label: 'MAC Address', value: 'N/A', mono: true },
                    { label: 'Operating System', value: `${selectedDevice.os_family} (${selectedDevice.os_version || 'N/A'})` },
                    { label: 'Processor (CPU)', value: selectedDevice.cpu_model || 'N/A' },
                    { label: 'Total Memory (RAM)', value: fmtBytes(selectedDevice.ram_bytes) },
                    { label: 'Agent Version', value: selectedDevice.agent_version },
                    { label: 'Registered At', value: selectedDevice.created_at ? new Date(selectedDevice.created_at).toLocaleString() : 'N/A' },
                    { label: 'Assignment Policy', value: selectedDevice.policy_id ? (policies.find(p => p.id === selectedDevice.policy_id)?.name || selectedDevice.policy_id) : 'Default Enrollment Policy', bold: true },
                  ].map(({ label, value, mono, bold }) => (
                    <Box key={label}>
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>{label}</Typography>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                        <Typography variant="body2" sx={{ fontFamily: mono ? 'monospace' : undefined, fontWeight: bold ? 600 : undefined }}>{value}</Typography>
                        {label === 'Device Team' && isAdminOrAbove && (
                          <Button
                            size="small"
                            variant="text"
                            sx={{ minWidth: 'auto', p: 0, px: 0.5, fontSize: '0.72rem', textTransform: 'none', color: '#2563EB', fontWeight: 600 }}
                            onClick={() => handleOpenAssignTeam(selectedDevice)}
                          >
                            Change Team
                          </Button>
                        )}
                        {label === 'Assignment Policy' && isAdminOrAbove && (
                          <Button
                            size="small"
                            variant="text"
                            sx={{ minWidth: 'auto', p: 0, px: 0.5, fontSize: '0.72rem', textTransform: 'none', color: '#2563EB', fontWeight: 600 }}
                            onClick={() => handleOpenPolicyChange(selectedDevice)}
                          >
                            Change Policy
                          </Button>
                        )}
                      </Box>
                    </Box>
                  ))}
                </Box>
              </Grid>

              {/* Right Column: Live Metrics */}
              <Grid size={{ xs: 12, md: 6 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, mb: 2, color: 'secondary.main', textTransform: 'uppercase', letterSpacing: '0.05em' }}>
                  Real-time Status & Telemetry
                </Typography>
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                  <Box>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Online Status</Typography>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mt: 0.5 }}>
                      {(() => {
                        const online = isDeviceOnline(selectedDevice.status_state);
                        return (
                          <>
                            <Box sx={{ width: 10, height: 10, borderRadius: '50%', bgcolor: online ? '#10B981' : '#929cb0' }} />
                            <Typography variant="body2" sx={{ fontWeight: 600 }}>
                              {online ? 'Online' : 'Offline'}
                            </Typography>
                          </>
                        );
                      })()}
                    </Box>
                  </Box>
                  {[
                    { label: 'Public IP Address', value: selectedDevice.status_state?.public_ip || '—' },
                    { label: 'Active User Context', value: selectedDevice.status_state?.current_user || '—' },
                    { label: 'Last Telemetry Check-in', value: selectedDevice.status_state?.last_seen_at ? new Date(selectedDevice.status_state.last_seen_at).toLocaleString() : '—' },
                  ].map(({ label, value }) => (
                    <Box key={label}>
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>{label}</Typography>
                      <Typography variant="body2">{value}</Typography>
                    </Box>
                  ))}

                  <Divider sx={{ my: 1 }} />
                  <Typography variant="body2" sx={{ fontWeight: 600, color: 'text.secondary' }}>Resource Performance</Typography>

                  {[
                    { label: 'CPU Utilization', value: selectedDevice.status_state?.cpu_usage_percent },
                    { label: 'Memory Utilization (RAM)', value: selectedDevice.status_state?.ram_usage_percent },
                  ].map(({ label, value }) => (
                    <Box key={label}>
                      <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
                        <Typography variant="caption" color="text.secondary">{label}</Typography>
                        <Typography variant="caption" sx={{ fontWeight: 600 }}>
                          {value != null ? `${value.toFixed(1)}%` : '—'}
                        </Typography>
                      </Box>
                      <LinearProgress
                        variant="determinate"
                        value={value || 0}
                        color={(value || 0) > 85 ? 'error' : 'secondary'}
                        sx={{ height: 6, borderRadius: 3, bgcolor: '#F1F5F9' }}
                      />
                    </Box>
                  ))}
                </Box>
              </Grid>
            </Grid>

            {/* Pending / Blocked approval section */}
            {selectedDevice.status !== 'Approved' && (
              <Box sx={{ mt: 4, p: 2, borderRadius: 2, border: `1px solid ${selectedDevice.status === 'Blocked' ? 'rgba(239,68,68,0.2)' : 'rgba(245,158,11,0.2)'}`, bgcolor: `${selectedDevice.status === 'Blocked' ? 'rgba(239,68,68,0.03)' : 'rgba(245,158,11,0.03)'}` }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 600, color: selectedDevice.status === 'Blocked' ? '#EF4444' : '#F59E0B', mb: 1 }}>
                  {selectedDevice.status === 'Blocked' ? 'Device is Blocked — Re-Activate to Approve' : 'Pending Device Enrollment Approval'}
                </Typography>
                <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 2 }}>
                  {selectedDevice.status === 'Blocked'
                    ? 'This device is currently blocked. Select a policy and approve to re-activate monitoring.'
                    : 'Choose a monitoring policy to apply to this endpoint before approving.'}
                </Typography>
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  {renderPolicyAndTeamControls(
                    approvalPolicyId,
                    setApprovalPolicyId,
                    approvalTeamId,
                    setApprovalTeamId,
                    'single-approve',
                    'Default Policy'
                  )}
                  <Box sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                    <Button
                      variant="contained"
                      color="success"
                      onClick={async () => {
                        await approveDevice(
                          selectedDevice.id,
                          approvalPolicyId || undefined,
                          approvalTeamId || null,
                          false
                        );
                        setSelectedDevice(null);
                        fetchDevices();
                      }}
                    >
                      Approve Device
                    </Button>
                  </Box>
                </Box>
              </Box>
            )}
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            {selectedDevice.status !== 'Blocked' && (
              <Button variant="outlined" color="error" onClick={async () => {
                await blockDevice(selectedDevice.id);
                setSelectedDevice(null);
                fetchDevices();
              }}>
                Block Device
              </Button>
            )}
            <Button variant="outlined" onClick={() => setSelectedDevice(null)}>Close</Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Edit User Name Dialog */}
      {editingDevice && (
        <Dialog open={!!editingDevice} onClose={() => setEditingDevice(null)} maxWidth="xs" fullWidth>
          <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="h6" component="div" sx={{ fontWeight: 700 }}>
              Edit User Name
            </Typography>
            <IconButton onClick={() => setEditingDevice(null)} sx={{ color: 'text.secondary' }}>
              <Close />
            </IconButton>
          </DialogTitle>
          <DialogContent dividers sx={{ p: 2.5 }}>
            <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 2 }}>
              Assign a custom name to identify this endpoint user in reports and alerts. Active context is <strong>{editingDevice.status_state?.current_user || 'None'}</strong>.
            </Typography>
            <TextField
              autoFocus
              margin="dense"
              label="Assigned User Name"
              type="text"
              fullWidth
              variant="outlined"
              size="small"
              value={editUserName}
              onChange={(e) => setEditUserName(e.target.value)}
              disabled={savingName}
            />
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button onClick={() => setEditingDevice(null)} disabled={savingName}>Cancel</Button>
            <Button
              variant="contained"
              onClick={handleSaveUserName}
              disabled={savingName}
              color="primary"
            >
              {savingName ? 'Saving...' : 'Save'}
            </Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Confirm Delete Device Dialog */}
      {deviceToDelete && (
        <Dialog open={!!deviceToDelete} onClose={() => setDeviceToDelete(null)} maxWidth="xs" fullWidth>
          <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="h6" component="div" sx={{ fontWeight: 700, color: 'error.main' }}>
              Delete Device
            </Typography>
            <IconButton onClick={() => setDeviceToDelete(null)} sx={{ color: 'text.secondary' }}>
              <Close />
            </IconButton>
          </DialogTitle>
          <DialogContent dividers sx={{ p: 2.5 }}>
            <Typography variant="body2" sx={{ mb: 1.5 }}>
              Are you sure you want to delete device <strong>{deviceToDelete.hostname}</strong>?
            </Typography>
            <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>
              This device will be removed from active monitoring. Its historical logs will remain accessible in the Device History view.
            </Typography>
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button onClick={() => setDeviceToDelete(null)} disabled={deleting}>Cancel</Button>
            <Button
              variant="contained"
              color="error"
              onClick={handleConfirmDelete}
              disabled={deleting}
            >
              {deleting ? 'Deleting...' : 'Delete Device'}
            </Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Device History Dialog */}
      <Dialog open={historyOpen} onClose={() => setHistoryOpen(false)} maxWidth="md" fullWidth>
        <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
            <History color="primary" />
            <Typography variant="h6" component="div" sx={{ fontWeight: 700 }}>
              Deleted Devices History
            </Typography>
            <Chip label={deletedDevices.length} size="small" sx={{ ml: 1, fontWeight: 700 }} />
          </Box>
          <IconButton aria-label="close" onClick={() => setHistoryOpen(false)} sx={{ color: 'text.secondary' }}>
            <Close />
          </IconButton>
        </DialogTitle>
        <DialogContent dividers sx={{ p: 0 }}>
          {loadingHistory ? (
            <Box sx={{ p: 3 }}>
              {[...Array(4)].map((_, i) => (
                <Skeleton key={i} height={45} sx={{ mb: 1, bgcolor: 'rgba(252,250,237,0.05)' }} />
              ))}
            </Box>
          ) : deletedDevices.length === 0 ? (
            <Box sx={{ py: 6, textAlign: 'center' }}>
              <Typography color="text.secondary">No deleted devices found in history.</Typography>
            </Box>
          ) : (
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    {['Hostname', 'User Name', 'OS', 'MAC Address', 'Deleted At', 'Action'].map((h) => (
                      <TableCell key={h} sx={{ fontWeight: 600 }}>{h}</TableCell>
                    ))}
                  </TableRow>
                </TableHead>
                <TableBody>
                  {deletedDevices.map((d) => (
                    <TableRow key={d.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {d.hostname}
                        </Typography>
                        <Typography variant="caption" color="text.secondary">
                          {d.id.slice(0, 8)}…
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">
                          {d.custom_user_name || d.status_state?.current_user || '—'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">{d.os_family}</Typography>
                        <Typography variant="caption" color="text.secondary">{d.os_version || 'N/A'}</Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption" sx={{ fontFamily: 'monospace' }}>
                          {d.mac_address}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption" color="text.secondary">
                          {d.updated_at ? new Date(d.updated_at).toLocaleString() : (d.created_at ? new Date(d.created_at).toLocaleString() : '—')}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Tooltip title="View Device Details">
                          <IconButton
                            size="small"
                            color="primary"
                            onClick={() => setViewingHistoryDevice(d)}
                          >
                            <InfoOutlined fontSize="small" />
                          </IconButton>
                        </Tooltip>
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </DialogContent>
        <DialogActions sx={{ p: 2 }}>
          <Button variant="outlined" onClick={() => setHistoryOpen(false)}>Close</Button>
        </DialogActions>
      </Dialog>

      {/* Individual Device History Info Dialog */}
      {viewingHistoryDevice && (
        <Dialog open={!!viewingHistoryDevice} onClose={() => setViewingHistoryDevice(null)} maxWidth="sm" fullWidth>
          <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Typography variant="h6" component="div" sx={{ fontWeight: 700 }}>
              Device History: {viewingHistoryDevice.hostname}
            </Typography>
            <IconButton aria-label="close" onClick={() => setViewingHistoryDevice(null)} sx={{ color: 'text.secondary' }}>
              <Close />
            </IconButton>
          </DialogTitle>
          <DialogContent dividers sx={{ p: 3 }}>
            <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', pb: 1, borderBottom: '1px solid #E2E8F0' }}>
                <Typography variant="caption" color="text.secondary">Current Status</Typography>
                <Chip label="Deleted" size="small" sx={{ bgcolor: 'rgba(239,68,68,0.12)', color: '#EF4444', fontWeight: 700, border: '1px solid #EF444440' }} />
              </Box>
              {[
                { label: 'Device ID', value: viewingHistoryDevice.id, mono: true },
                { label: 'Hostname', value: viewingHistoryDevice.hostname },
                { label: 'Assigned User', value: viewingHistoryDevice.custom_user_name || viewingHistoryDevice.status_state?.current_user || '—' },
                { label: 'MAC Address', value: viewingHistoryDevice.mac_address, mono: true },
                { label: 'Operating System', value: `${viewingHistoryDevice.os_family} (${viewingHistoryDevice.os_version || 'N/A'})` },
                { label: 'Processor (CPU)', value: viewingHistoryDevice.cpu_model || 'N/A' },
                { label: 'Total Memory (RAM)', value: fmtBytes(viewingHistoryDevice.ram_bytes) },
                { label: 'Agent Version', value: viewingHistoryDevice.agent_version },
                { label: 'Last Known IP', value: viewingHistoryDevice.status_state?.public_ip || '—' },
                { label: 'Enrolled At', value: viewingHistoryDevice.created_at ? new Date(viewingHistoryDevice.created_at).toLocaleString() : 'N/A' },
                { label: 'Deleted At', value: viewingHistoryDevice.updated_at ? new Date(viewingHistoryDevice.updated_at).toLocaleString() : 'N/A' },
              ].map(({ label, value, mono }) => (
                <Box key={label} sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', py: 0.5 }}>
                  <Typography variant="caption" color="text.secondary">{label}</Typography>
                  <Typography variant="body2" sx={{ fontFamily: mono ? 'monospace' : undefined, fontWeight: 500 }}>
                    {value}
                  </Typography>
                </Box>
              ))}
            </Box>
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button variant="outlined" onClick={() => setViewingHistoryDevice(null)}>Close</Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Change Policy Dialog */}
      <Dialog
        open={!!policyChangeDevice}
        onClose={() => setPolicyChangeDevice(null)}
        maxWidth="xs"
        fullWidth
      >
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <Security sx={{ fontSize: 20, color: '#2563EB' }} />
          Assign Monitoring Policy
        </DialogTitle>
        <DialogContent sx={{ pt: 1 }}>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            Assign a monitoring policy to <strong>{policyChangeDevice?.hostname}</strong>. Selecting a policy automatically matches any team using that policy.
          </Typography>
          {renderPolicyAndTeamControls(
            selectedNewPolicyId,
            setSelectedNewPolicyId,
            selectedNewTeamId,
            setSelectedNewTeamId,
            'change-policy',
            'Default Enrollment Policy'
          )}
        </DialogContent>
        <DialogActions sx={{ p: 2, pt: 0 }}>
          <Button onClick={() => setPolicyChangeDevice(null)} sx={{ textTransform: 'none', color: '#64748B' }}>
            Cancel
          </Button>
          <Button
            variant="contained"
            onClick={handleSavePolicyChange}
            disabled={policySaving}
            sx={{ textTransform: 'none', fontWeight: 600, bgcolor: '#2563EB', '&:hover': { bgcolor: '#1D4ED8' } }}
          >
            {policySaving ? 'Saving...' : 'Save Policy'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Create / Edit Team Dialog */}
      <Dialog
        open={teamModalOpen}
        onClose={() => setTeamModalOpen(false)}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
            <GroupWork sx={{ fontSize: 22, color: '#2563EB' }} />
            {editingTeam ? `Edit Team: ${editingTeam.name}` : 'Create Device Team'}
          </Box>
          <IconButton size="small" onClick={() => setTeamModalOpen(false)} sx={{ color: '#64748B' }}>
            <Close />
          </IconButton>
        </DialogTitle>
        <DialogContent dividers sx={{ p: 3 }}>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
            <TextField
              label="Team Name"
              required
              fullWidth
              size="small"
              value={teamFormName}
              onChange={(e) => setTeamFormName(e.target.value)}
              placeholder="e.g. Development, Operations, Support, Sales"
              helperText="Give this device team an identifiable name"
            />

            <FormControl fullWidth size="small">
              <InputLabel id="team-policy-select-label">Team Monitoring Policy</InputLabel>
              <Select
                labelId="team-policy-select-label"
                value={teamFormPolicyId}
                label="Team Monitoring Policy"
                onChange={(e) => setTeamFormPolicyId(e.target.value as string)}
              >
                <MenuItem value="">
                  <em>None (Use Organization Default)</em>
                </MenuItem>
                {policies.map((p) => (
                  <MenuItem key={p.id} value={p.id}>
                    {p.name} ({p.capture_screenshots ? `Screenshots ${p.screenshot_interval_minutes}m` : 'No Screenshots'}, Idle {p.idle_threshold_seconds / 60}m)
                  </MenuItem>
                ))}
              </Select>
              <Typography variant="caption" color="text.secondary" sx={{ mt: 0.5, display: 'block' }}>
                All devices assigned to this team will automatically inherit this monitoring policy.
              </Typography>
            </FormControl>

            <FormControl fullWidth size="small">
              <InputLabel id="team-devices-select-label">Assign Member Devices</InputLabel>
              <Select
                labelId="team-devices-select-label"
                multiple
                value={teamFormDeviceIds}
                onChange={(e) => {
                  const val = e.target.value;
                  setTeamFormDeviceIds(typeof val === 'string' ? val.split(',') : val);
                }}
                input={<OutlinedInput label="Assign Member Devices" />}
                renderValue={(selected) => (
                  <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5 }}>
                    {selected.map((val) => {
                      const dev = devices.find(d => d.id === val);
                      return (
                        <Chip
                          key={val}
                          size="small"
                          label={dev?.hostname || dev?.custom_user_name || val.slice(0, 8)}
                          sx={{ height: 22, fontSize: '0.72rem' }}
                        />
                      );
                    })}
                  </Box>
                )}
              >
                {devices.map((d) => (
                  <MenuItem key={d.id} value={d.id}>
                    <Checkbox checked={teamFormDeviceIds.indexOf(d.id) > -1} size="small" />
                    <ListItemText
                      primary={d.hostname}
                      secondary={
                        `${d.custom_user_name || d.status_state?.current_user || 'No user'} • ${d.team_name ? `Currently in: ${d.team_name}` : 'Unassigned'}`
                      }
                    />
                  </MenuItem>
                ))}
              </Select>
              <Typography variant="caption" color="text.secondary" sx={{ mt: 0.5, display: 'block' }}>
                Select the devices you want to include in this team ({teamFormDeviceIds.length} selected).
              </Typography>
            </FormControl>
          </Box>
        </DialogContent>
        <DialogActions sx={{ p: 2, justifyContent: 'space-between' }}>
          {editingTeam ? (
            <Button
              color="error"
              onClick={() => setDeleteTeamTarget(editingTeam)}
              startIcon={<DeleteOutlined />}
              sx={{ textTransform: 'none' }}
            >
              Delete Team
            </Button>
          ) : <Box />}
          <Box sx={{ display: 'flex', gap: 1 }}>
            <Button onClick={() => setTeamModalOpen(false)} sx={{ textTransform: 'none', color: '#64748B' }}>
              Cancel
            </Button>
            <Button
              variant="contained"
              onClick={handleSaveTeam}
              disabled={teamSaving}
              sx={{ textTransform: 'none', fontWeight: 600, bgcolor: '#2563EB', '&:hover': { bgcolor: '#1D4ED8' } }}
            >
              {teamSaving ? 'Saving...' : (editingTeam ? 'Save Changes' : 'Create Team')}
            </Button>
          </Box>
        </DialogActions>
      </Dialog>

      {/* Delete Team Confirmation Dialog */}
      {deleteTeamTarget && (
        <Dialog
          open={!!deleteTeamTarget}
          onClose={() => setDeleteTeamTarget(null)}
          maxWidth="xs"
          fullWidth
        >
          <DialogTitle sx={{ fontWeight: 700, color: '#EF4444' }}>
            Delete Device Team
          </DialogTitle>
          <DialogContent>
            <Typography variant="body2" color="text.secondary">
              Are you sure you want to delete the team <strong>{deleteTeamTarget.name}</strong>?
            </Typography>
            <Typography variant="caption" color="text.secondary" sx={{ mt: 1, display: 'block' }}>
              Devices in this team will become unassigned and will fall back to the organization default policy.
            </Typography>
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button onClick={() => setDeleteTeamTarget(null)} sx={{ textTransform: 'none', color: '#64748B' }}>
              Cancel
            </Button>
            <Button
              variant="contained"
              color="error"
              onClick={handleDeleteTeam}
              disabled={deleteTeamSaving}
              sx={{ textTransform: 'none', fontWeight: 600 }}
            >
              {deleteTeamSaving ? 'Deleting...' : 'Delete'}
            </Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Bulk Approve Selected Devices Dialog */}
      <Dialog
        open={bulkApproveOpen}
        onClose={() => !bulkApproving && setBulkApproveOpen(false)}
        maxWidth="xs"
        fullWidth
      >
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <CheckCircle sx={{ fontSize: 20, color: '#10B981' }} />
          Approve {selectedApprovableIds.length} Selected {selectedApprovableIds.length === 1 ? 'Device' : 'Devices'}
        </DialogTitle>
        <DialogContent sx={{ pt: 1 }}>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            Choose a monitoring policy to apply to all selected devices. If a team uses that policy, it will be assigned automatically.
          </Typography>
          {renderPolicyAndTeamControls(
            bulkPolicyId,
            setBulkPolicyId,
            bulkTeamId,
            setBulkTeamId,
            'bulk-approve',
            'Default Policy'
          )}
        </DialogContent>
        <DialogActions sx={{ p: 2, pt: 0 }}>
          <Button
            onClick={() => setBulkApproveOpen(false)}
            disabled={bulkApproving}
            sx={{ textTransform: 'none', color: '#64748B' }}
          >
            Cancel
          </Button>
          <Button
            variant="contained"
            color="success"
            onClick={handleConfirmBulkApprove}
            disabled={bulkApproving || selectedApprovableIds.length === 0}
            sx={{ textTransform: 'none', fontWeight: 700 }}
          >
            {bulkApproving
              ? 'Approving...'
              : `Approve ${selectedApprovableIds.length} ${selectedApprovableIds.length === 1 ? 'Device' : 'Devices'}`}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Quick Assign Device to Team Dialog */}
      <Dialog
        open={!!assignTeamModalDevice}
        onClose={() => setAssignTeamModalDevice(null)}
        maxWidth="xs"
        fullWidth
      >
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <GroupWork sx={{ fontSize: 20, color: '#2563EB' }} />
          Assign Device to Team
        </DialogTitle>
        <DialogContent sx={{ pt: 1 }}>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            Assign <strong>{assignTeamModalDevice?.hostname}</strong> to a team. If the team has a monitoring policy, this device will inherit it.
          </Typography>
          <FormControl fullWidth size="small">
            <InputLabel id="assign-device-team-select-label">Team</InputLabel>
            <Select
              labelId="assign-device-team-select-label"
              value={assignTeamSelectedId}
              label="Team"
              onChange={(e) => setAssignTeamSelectedId(e.target.value as string)}
            >
              <MenuItem value="">
                <em>None (Unassigned)</em>
              </MenuItem>
              {teams.map((t) => (
                <MenuItem key={t.id} value={t.id}>
                  {t.name} {t.policy_name ? `• Policy: ${t.policy_name}` : ''}
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </DialogContent>
        <DialogActions sx={{ p: 2, pt: 0 }}>
          <Button onClick={() => setAssignTeamModalDevice(null)} sx={{ textTransform: 'none', color: '#64748B' }}>
            Cancel
          </Button>
          <Button
            variant="contained"
            onClick={handleSaveAssignTeam}
            disabled={assignTeamSaving}
            sx={{ textTransform: 'none', fontWeight: 600, bgcolor: '#2563EB', '&:hover': { bgcolor: '#1D4ED8' } }}
          >
            {assignTeamSaving ? 'Saving...' : 'Save Assignment'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
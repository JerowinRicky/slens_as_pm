import { useEffect, useState, type SyntheticEvent } from 'react';
import {
  Box, Typography, Card, CardContent, Chip, MenuItem,
  TextField, Button, Snackbar, Alert, Grid, Select,
  InputLabel, FormControl, Tabs, Tab, type SelectChangeEvent,
  Table, TableHead, TableRow, TableCell, TableBody, TableContainer,
  Switch, Tooltip, IconButton, Dialog, DialogTitle, DialogContent,
  DialogActions, Skeleton,
} from '@mui/material';
import {
  Add, Business, PersonAdd, People, History, Security,
  DeleteOutlined, Close,
} from '@mui/icons-material';
import {
  getOrganizations, createOrganization,
  registerUser, getOrgUsers, setUserStatus, deleteUser, getDeletedUsers,
  getCustomRoles, getErrorMessage, type Organization,
  type UserAccount, type CustomRole, getAuditLogs, type AuditLog,
} from '../services/empApi';
import { useAuth } from '../context/AuthContext';
import { FormFieldSkeleton, TableRowsSkeleton } from '../components/Skeletons';
import RolesSection from '../components/RolesSection';

const BASE_ROLES = ['Admin', 'Employee'];
const SUPER_ROLES = ['SuperAdmin', 'Admin', 'Employee'];

function EmptyList({ text }: { text: string }) {
  return (
    <Card>
      <CardContent sx={{ textAlign: 'center', py: 5 }}>
        <Typography color="text.secondary" sx={{ fontSize: '0.75rem' }}>{text}</Typography>
      </CardContent>
    </Card>
  );
}

const ROLE_COLOR: Record<string, { color: string; bg: string }> = {
  SuperAdmin: { color: '#a78bfa', bg: 'rgba(167,139,250,0.12)' },
  Admin:      { color: '#60a5fa', bg: 'rgba(96,165,250,0.12)' },
  Employee:   { color: '#34d399', bg: 'rgba(52,211,153,0.12)' },
};

export default function OrganizationPage() {
  const { isSuperAdmin, isAdmin, user } = useAuth();

  // SuperAdmin tabs: Organizations | Users | Roles | Audit Logs
  // Admin tabs: Users | Roles
  const TABS = isSuperAdmin
    ? [
        { label: 'Organizations', icon: <Business fontSize="small" /> },
        { label: 'Users',         icon: <PersonAdd fontSize="small" /> },
        { label: 'Roles',         icon: <Security fontSize="small" /> },
        { label: 'Audit Logs',    icon: <History fontSize="small" /> },
      ]
    : [
        { label: 'Users',         icon: <People fontSize="small" /> },
        { label: 'Roles',         icon: <Security fontSize="small" /> },
      ];

  const [tab, setTab] = useState(0);
  const [organizations, setOrganizations] = useState<Organization[]>([]);
  const [orgUsers, setOrgUsers] = useState<UserAccount[]>([]);
  const [customRoles, setCustomRoles] = useState<CustomRole[]>([]);
  const [loading, setLoading] = useState(true);

  const [auditLogs, setAuditLogs] = useState<AuditLog[]>([]);
  const [loadingAudit, setLoadingAudit] = useState(false);
  const [auditSkip, setAuditSkip] = useState(0);
  const [auditLimit] = useState(50);
  const [snack, setSnack] = useState({ msg: '', severity: 'success' as 'success' | 'error' });

  const [orgName, setOrgName] = useState('');
  const [savingOrg, setSavingOrg] = useState(false);

  const [userForm, setUserForm] = useState({
    email: '', password: '', first_name: '', last_name: '',
    role: 'Employee', organization_id: '', custom_role_id: '',
  });
  const [savingUser, setSavingUser] = useState(false);
  const [userToDelete, setUserToDelete] = useState<UserAccount | null>(null);
  const [deletingUser, setDeletingUser] = useState(false);
  const [deletedHistoryOpen, setDeletedHistoryOpen] = useState(false);
  const [deletedUsers, setDeletedUsers] = useState<UserAccount[]>([]);
  const [loadingDeletedUsers, setLoadingDeletedUsers] = useState(false);

  useEffect(() => {
    setLoading(true);
    const orgId = user?.organization_id ?? '';

    Promise.all([
      getOrganizations().catch(() => ({ data: [] as Organization[] })),
      getOrgUsers().catch(() => ({ data: [] as UserAccount[] })),
      getCustomRoles().catch(() => ({ data: [] as CustomRole[] })),
    ]).then(([orgsRes, usersRes, rolesRes]) => {
      setOrganizations(orgsRes.data);
      setOrgUsers(usersRes.data);
      setCustomRoles(rolesRes.data);
      // Pre-fill Admin's org in forms
      if (!isSuperAdmin && orgId) {
        setUserForm(f => ({ ...f, organization_id: orgId }));
      }
    }).finally(() => setLoading(false));
  }, [isSuperAdmin, user?.organization_id]);

  const handleCreateOrg = async () => {
    if (!orgName.trim()) return;
    setSavingOrg(true);
    try {
      const res = await createOrganization(orgName.trim());
      setOrganizations(prev => [...prev, res.data]);
      setSnack({ msg: 'Organization created!', severity: 'success' });
      setOrgName('');
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setSavingOrg(false);
    }
  };

  const handleCreateUser = async () => {
    if (!userForm.email.trim() || !userForm.password || !userForm.organization_id) return;
    setSavingUser(true);
    try {
      await registerUser({
        email: userForm.email.trim(),
        password: userForm.password,
        first_name: userForm.first_name.trim(),
        last_name: userForm.last_name.trim(),
        role: userForm.role,
        organization_id: userForm.organization_id,
        custom_role_id: userForm.custom_role_id || undefined,
      });
      setSnack({ msg: 'User created successfully!', severity: 'success' });
      setUserForm(f => ({ ...f, email: '', password: '', first_name: '', last_name: '', custom_role_id: '' }));
      // Refresh user list
      getOrgUsers().then(r => setOrgUsers(r.data)).catch(() => {});
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setSavingUser(false);
    }
  };

  const handleToggleUser = async (userId: string, currentActive: boolean) => {
    try {
      await setUserStatus(userId, !currentActive);
      setOrgUsers(prev => prev.map(u => u.id === userId ? { ...u, is_active: !currentActive } : u));
      setSnack({ msg: `User ${!currentActive ? 'activated' : 'deactivated'}.`, severity: 'success' });
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    }
  };

  const handleConfirmDeleteUser = async () => {
    if (!userToDelete) return;
    setDeletingUser(true);
    try {
      await deleteUser(userToDelete.id);
      setOrgUsers(prev => prev.filter(u => u.id !== userToDelete.id));
      setSnack({ msg: 'User deleted and moved to history.', severity: 'success' });
      setUserToDelete(null);
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setDeletingUser(false);
    }
  };

  const handleOpenDeletedHistory = async () => {
    setDeletedHistoryOpen(true);
    setLoadingDeletedUsers(true);
    try {
      const res = await getDeletedUsers();
      setDeletedUsers(res.data);
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setLoadingDeletedUsers(false);
    }
  };

  // Resolve tab indices accounting for SuperAdmin offset
  const ORG_TAB   = 0;
  const USER_TAB  = isSuperAdmin ? 1 : 0;
  const ROLES_TAB = isSuperAdmin ? 2 : 1;
  const AUDIT_TAB = isSuperAdmin ? 3 : -1;

  useEffect(() => {
    if (isSuperAdmin && tab === AUDIT_TAB) {
      setLoadingAudit(true);
      getAuditLogs(auditSkip, auditLimit)
        .then(res => setAuditLogs(res.data))
        .catch(err => setSnack({ msg: getErrorMessage(err), severity: 'error' }))
        .finally(() => setLoadingAudit(false));
    }
  }, [isSuperAdmin, tab, auditSkip, auditLimit]);

  const handleAuditNext = () => setAuditSkip(prev => prev + auditLimit);
  const handleAuditPrev = () => setAuditSkip(prev => Math.max(0, prev - auditLimit));

  const roleOptions = isSuperAdmin ? SUPER_ROLES : BASE_ROLES;

  return (
    <Box sx={{ p: 0.5 }}>
      <Box sx={{ mb: 2 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, letterSpacing: '-0.02em' }}>
          Organization Management
        </Typography>
      </Box>

      <Tabs
        value={tab}
        onChange={(_: SyntheticEvent, v: number) => setTab(v)}
        sx={{
          mb: 2.5, minHeight: 36,
          borderBottom: '1px solid #E2E8F0',
          '& .MuiTab-root': { minHeight: 36, textTransform: 'none', fontWeight: 600, fontSize: '0.78rem', gap: 0.75 },
          '& .Mui-selected': { color: '#2563EB !important' },
          '& .MuiTabs-indicator': { bgcolor: '#2563EB', height: 2 },
        }}
      >
        {TABS.map(t => <Tab key={t.label} icon={t.icon} iconPosition="start" label={t.label} />)}
      </Tabs>

      {loading && tab !== ROLES_TAB && !(isSuperAdmin && tab === AUDIT_TAB) ? (
        <Grid container spacing={2}>
          <Grid size={{ xs: 12, md: 4 }}>
            <Card sx={{ borderRadius: 2 }}>
              <CardContent sx={{ p: 2 }}>
                <Skeleton variant="text" width={140} height={24} sx={{ mb: 2 }} />
                <FormFieldSkeleton height={38} />
                <FormFieldSkeleton height={38} />
                <FormFieldSkeleton height={38} />
                <FormFieldSkeleton height={36} sx={{ mb: 0 }} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 8 }}>
            <Card sx={{ borderRadius: 2 }}>
              <TableContainer>
                <Table size="small">
                  <TableBody>
                    <TableRowsSkeleton columns={6} rows={6} />
                  </TableBody>
                </Table>
              </TableContainer>
            </Card>
          </Grid>
        </Grid>
      ) : (
        <>
      {/* ── Organizations tab (SuperAdmin only) ── */}
      {isSuperAdmin && tab === ORG_TAB && (
        <Grid container spacing={2}>
          <Grid size={{ xs: 12, md: 5 }}>
            <Card sx={{ borderRadius: 2 }}>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle1" sx={{ fontWeight: 700, mb: 2 }}>Create Organization</Typography>
                <TextField id="org-name" label="Organization Name" fullWidth size="small" value={orgName}
                  onChange={e => setOrgName(e.target.value)} sx={{ mb: 2 }} />
                <Button id="org-save" variant="contained" fullWidth startIcon={<Add />}
                  onClick={handleCreateOrg} disabled={savingOrg || !orgName.trim()}
                  sx={{ height: 36, fontWeight: 700, borderRadius: 1.5 }}>
                  {savingOrg ? 'Creating…' : 'Create Organization'}
                </Button>
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 7 }}>
            <Typography variant="subtitle2" sx={{ mb: 1.5, fontWeight: 700, color: 'text.secondary' }}>
              All Organizations ({organizations.length})
            </Typography>
            {organizations.length === 0 ? <EmptyList text="No organizations yet." /> : (
              <Card sx={{ borderRadius: 2 }}>
                <CardContent sx={{ p: 1.5 }}>
                  <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1 }}>
                    {organizations.map(o => (
                      <Chip key={o.id} label={o.name}
                        sx={{ bgcolor: '#EFF6FF', color: '#2563EB', fontWeight: 600, fontSize: '0.72rem' }} />
                    ))}
                  </Box>
                </CardContent>
              </Card>
            )}
          </Grid>
        </Grid>
      )}

      {/* ── Users tab ── */}
      {tab === USER_TAB && (
        <Grid container spacing={2}>
          {/* Create user form */}
          <Grid size={{ xs: 12, md: 4 }}>
            <Card sx={{ borderRadius: 2 }}>
              <CardContent sx={{ p: 2 }}>
                <Typography variant="subtitle1" sx={{ fontWeight: 700, mb: 2 }}>Register User</Typography>
                <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
                  <Grid size={6}>
                    <TextField id="user-first-name" label="First Name" fullWidth size="small"
                      value={userForm.first_name} onChange={e => setUserForm(f => ({ ...f, first_name: e.target.value }))} />
                  </Grid>
                  <Grid size={6}>
                    <TextField id="user-last-name" label="Last Name" fullWidth size="small"
                      value={userForm.last_name} onChange={e => setUserForm(f => ({ ...f, last_name: e.target.value }))} />
                  </Grid>
                </Grid>
                <TextField id="user-email" label="Email" type="email" fullWidth size="small"
                  value={userForm.email} onChange={e => setUserForm(f => ({ ...f, email: e.target.value }))} sx={{ mb: 1.5 }} />
                <TextField id="user-password" label="Password" type="password" fullWidth size="small"
                  value={userForm.password} onChange={e => setUserForm(f => ({ ...f, password: e.target.value }))} sx={{ mb: 1.5 }} />

                <Grid container spacing={1.5} sx={{ mb: 1.5 }}>
                  {/* Tier role — SuperAdmin sees all options; Admin sees limited */}
                  <Grid size={6}>
                    <FormControl fullWidth size="small">
                      <InputLabel id="user-role-label">Tier Role</InputLabel>
                      <Select labelId="user-role-label" id="user-role" label="Tier Role"
                        value={userForm.role}
                        onChange={(e: SelectChangeEvent) => setUserForm(f => ({ ...f, role: e.target.value }))}>
                        {roleOptions.map(r => <MenuItem key={r} value={r}>{r}</MenuItem>)}
                      </Select>
                    </FormControl>
                  </Grid>
                  {/* Custom role — dynamic org roles */}
                  <Grid size={6}>
                    <FormControl fullWidth size="small" disabled={customRoles.length === 0}>
                      <InputLabel id="user-custom-role-label">Custom Role</InputLabel>
                      <Select labelId="user-custom-role-label" id="user-custom-role" label="Custom Role"
                        value={userForm.custom_role_id}
                        onChange={(e: SelectChangeEvent) => setUserForm(f => ({ ...f, custom_role_id: e.target.value }))}>
                        <MenuItem value="">None</MenuItem>
                        {customRoles.map(r => <MenuItem key={r.id} value={r.id}>{r.name}</MenuItem>)}
                      </Select>
                    </FormControl>
                  </Grid>
                </Grid>

                {/* Organization selector — SuperAdmin sees all; Admin locked to own */}
                {isSuperAdmin ? (
                  <FormControl fullWidth size="small" sx={{ mb: 1.5 }}>
                    <InputLabel id="user-org-label">Organization</InputLabel>
                    <Select labelId="user-org-label" id="user-organization" label="Organization"
                      value={userForm.organization_id}
                      onChange={(e: SelectChangeEvent) => setUserForm(f => ({ ...f, organization_id: e.target.value }))}>
                      {organizations.map(o => <MenuItem key={o.id} value={o.id}>{o.name}</MenuItem>)}
                    </Select>
                  </FormControl>
                ) : (
                  <TextField label="Organization" fullWidth size="small" sx={{ mb: 1.5 }}
                    value={organizations.find(o => o.id === user?.organization_id)?.name ?? ''}
                    disabled slotProps={{ input: { readOnly: true } }} />
                )}

                <Button id="user-save" variant="contained" fullWidth startIcon={<Add />}
                  onClick={handleCreateUser}
                  disabled={savingUser || !userForm.email.trim() || !userForm.password || !userForm.organization_id}
                  sx={{ height: 36, fontWeight: 700, borderRadius: 1.5 }}>
                  {savingUser ? 'Creating…' : 'Register User'}
                </Button>
              </CardContent>
            </Card>
          </Grid>

          {/* User list */}
          {(() => {
            const visibleUsers = isSuperAdmin
              ? orgUsers
              : orgUsers.filter(u => u.role !== 'SuperAdmin');
            return (
              <Grid size={{ xs: 12, md: 8 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
                  <Typography variant="subtitle2" sx={{ fontWeight: 700, color: 'text.secondary' }}>
                    {isSuperAdmin ? 'All Users' : 'Users in Organization'} ({visibleUsers.length})
                  </Typography>
                  <Tooltip title="Deleted Users History">
                    <IconButton
                      aria-label="Deleted Users History"
                      onClick={handleOpenDeletedHistory}
                      size="small"
                      sx={{
                        border: '1px solid #E2E8F0',
                        borderRadius: '8px',
                        p: 0.6,
                        color: 'text.secondary',
                        '&:hover': { borderColor: '#EF4444', color: '#EF4444', bgcolor: 'rgba(239,68,68,0.04)' },
                      }}
                    >
                      <DeleteOutlined fontSize="small" />
                    </IconButton>
                  </Tooltip>
                </Box>
                {visibleUsers.length === 0 ? <EmptyList text="No users found." /> : (
                  <Card sx={{ borderRadius: 2 }}>
                    <TableContainer sx={{ overflowX: 'visible' }}>
                      <Table size="small" sx={{ width: '100%' }}>
                        <TableHead>
                          <TableRow>
                            {['User', 'Role', 'Organization', 'Custom Role', 'Status', 'Actions'].map((h, idx) => (
                              <TableCell
                                key={h}
                                align={idx === 5 ? 'right' : 'left'}
                                sx={{ fontSize: '0.7rem', fontWeight: 700, color: 'text.secondary', py: 1, px: 1.25, whiteSpace: 'nowrap' }}
                              >
                                {h}
                              </TableCell>
                            ))}
                          </TableRow>
                        </TableHead>
                        <TableBody>
                          {visibleUsers.map(u => {
                        const roleStyle = ROLE_COLOR[u.role] ?? { color: '#94a3b8', bg: 'rgba(148,163,184,0.1)' };
                        const customRole = customRoles.find(r => r.id === u.custom_role_id);
                        const isSelf = u.id === user?.id;
                        const canModify = isSuperAdmin
                          ? !isSelf
                          : (isAdmin ? (u.role !== 'SuperAdmin' && u.role !== 'Admin') : false);
                        return (
                          <TableRow key={u.id} hover sx={{ opacity: u.is_active ? 1 : 0.5 }}>
                            <TableCell sx={{ px: 1.25, py: 0.9, maxWidth: 220 }}>
                              <Typography sx={{ fontSize: '0.78rem', fontWeight: 600, lineHeight: 1.25 }}>
                                {u.first_name} {u.last_name}
                              </Typography>
                              <Typography sx={{ fontSize: '0.68rem', color: 'text.secondary', overflowWrap: 'anywhere' }}>
                                {u.email}
                              </Typography>
                            </TableCell>
                            <TableCell sx={{ px: 1.25, py: 0.9, whiteSpace: 'nowrap' }}>
                              <Chip label={u.role} size="small"
                                sx={{ bgcolor: roleStyle.bg, color: roleStyle.color, fontWeight: 700, fontSize: '0.62rem', border: `1px solid ${roleStyle.color}30` }} />
                            </TableCell>
                            <TableCell sx={{ px: 1.25, py: 0.9, fontSize: '0.72rem', color: '#2563eb', fontWeight: 600 }}>
                              {u.organization_name || organizations.find(o => o.id === u.organization_id)?.name || '—'}
                            </TableCell>
                            <TableCell sx={{ px: 1.25, py: 0.9, fontSize: '0.7rem', color: 'text.secondary' }}>
                              {customRole ? (
                                <Chip label={customRole.name} size="small"
                                  sx={{ bgcolor: '#F1F5F9', fontSize: '0.62rem', color: 'text.secondary' }} />
                              ) : '—'}
                            </TableCell>
                            <TableCell sx={{ px: 1.25, py: 0.9, whiteSpace: 'nowrap' }}>
                              <Chip
                                  label={u.is_active ? 'Active' : 'Inactive'}
                                  size="small"
                                  sx={{
                                    bgcolor: u.is_active ? 'rgba(16,185,129,0.12)' : 'rgba(239,68,68,0.1)',
                                    color: u.is_active ? '#10B981' : '#EF4444',
                                    fontWeight: 700, fontSize: '0.62rem',
                                  }}
                              />
                            </TableCell>
                            <TableCell align="right" sx={{ px: 1.25, py: 0.9, whiteSpace: 'nowrap' }}>
                              <Box sx={{ display: 'inline-flex', alignItems: 'center', gap: 0.5 }}>
                                <Tooltip title={isSelf ? 'Cannot modify your own account' : !canModify ? 'Insufficient permissions' : u.is_active ? 'Deactivate user' : 'Activate user'}>
                                  <span>
                                    <Switch
                                      size="small"
                                      checked={u.is_active}
                                      disabled={!canModify}
                                      onChange={() => handleToggleUser(u.id, u.is_active)}
                                      sx={{
                                        '& .MuiSwitch-switchBase.Mui-checked': { color: '#10B981' },
                                        '& .MuiSwitch-switchBase.Mui-checked + .MuiSwitch-track': { bgcolor: '#10B981' },
                                      }}
                                    />
                                  </span>
                                </Tooltip>
                                <Tooltip title={isSelf ? 'Cannot delete your own account' : !canModify ? 'Insufficient permissions' : 'Delete user'}>
                                  <span>
                                    <IconButton
                                      size="small"
                                      color="error"
                                      disabled={!canModify}
                                      onClick={() => setUserToDelete(u)}
                                    >
                                      <DeleteOutlined fontSize="small" />
                                    </IconButton>
                                  </span>
                                </Tooltip>
                              </Box>
                            </TableCell>
                          </TableRow>
                        );
                      })}
                        </TableBody>
                      </Table>
                    </TableContainer>
                  </Card>
                )}
              </Grid>
            );
          })()}
        </Grid>
      )}

      {/* ── Roles tab ── */}
      {tab === ROLES_TAB && (
        <RolesSection
          onRolesChanged={() => {
            getCustomRoles().then(r => setCustomRoles(r.data)).catch(() => {});
          }}
        />
      )}

      {/* ── Audit Logs tab (SuperAdmin only) ── */}
      {isSuperAdmin && tab === AUDIT_TAB && (
        <Card sx={{ borderRadius: 2 }}>
          <CardContent sx={{ p: 0 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', p: 2 }}>
              <Typography variant="subtitle2" sx={{ fontWeight: 700, color: 'text.secondary' }}>
                System Audit Trail
              </Typography>
              <Button
                variant="outlined"
                size="small"
                startIcon={<History />}
                onClick={() => {
                  setLoadingAudit(true);
                  getAuditLogs(auditSkip, auditLimit)
                    .then(res => setAuditLogs(res.data))
                    .catch(err => setSnack({ msg: getErrorMessage(err), severity: 'error' }))
                    .finally(() => setLoadingAudit(false));
                }}
                sx={{ height: 30, textTransform: 'none', fontSize: '0.72rem' }}
              >
                Refresh Log
              </Button>
            </Box>
            
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    {['Timestamp', 'User', 'IP Address', 'Action', 'Target Entity', 'Details'].map(h => (
                      <TableCell key={h} sx={{ fontSize: '0.7rem', fontWeight: 700, color: 'text.secondary', py: 1 }}>{h}</TableCell>
                    ))}
                  </TableRow>
                </TableHead>
                <TableBody>
                  {loadingAudit ? (
                    <TableRowsSkeleton columns={6} rows={8} />
                  ) : auditLogs.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center" sx={{ py: 5 }}>
                        <Typography color="text.secondary" sx={{ fontSize: '0.75rem' }}>No audit logs recorded.</Typography>
                      </TableCell>
                    </TableRow>
                  ) : (
                    auditLogs.map(log => (
                      <TableRow key={log.id} hover>
                        <TableCell sx={{ fontSize: '0.7rem', color: 'text.secondary', whiteSpace: 'nowrap' }}>
                          {new Date(log.timestamp).toLocaleString()}
                        </TableCell>
                        <TableCell>
                          {log.user ? (
                            <Box>
                              <Typography variant="body2" sx={{ fontSize: '0.75rem', fontWeight: 600 }}>
                                {log.user.first_name} {log.user.last_name}
                              </Typography>
                              <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.62rem', display: 'block' }}>
                                {log.user.email}
                              </Typography>
                            </Box>
                          ) : (
                            <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.7rem', fontStyle: 'italic' }}>
                              System / Anonymous
                            </Typography>
                          )}
                        </TableCell>
                        <TableCell sx={{ fontSize: '0.72rem', color: 'text.secondary' }}>
                          {log.ip_address || '—'}
                        </TableCell>
                        <TableCell>
                          <Chip
                            label={log.action}
                            size="small"
                            sx={{
                              bgcolor: 'rgba(96,165,250,0.08)',
                              color: '#60a5fa',
                              fontWeight: 600,
                              fontSize: '0.65rem',
                              fontFamily: 'monospace',
                              height: 20
                            }}
                          />
                        </TableCell>
                        <TableCell sx={{ fontSize: '0.72rem', fontWeight: 500 }}>
                          {log.entity_affected || '—'}
                        </TableCell>
                        <TableCell sx={{ fontSize: '0.68rem', color: 'text.secondary', fontFamily: 'monospace' }}>
                          {log.details ? JSON.stringify(log.details) : '—'}
                        </TableCell>
                      </TableRow>
                    ))
                  )}
                </TableBody>
              </Table>
            </TableContainer>

            {/* Pagination controls */}
            <Box sx={{ display: 'flex', justifyContent: 'flex-end', alignItems: 'center', p: 1.5, gap: 1 }}>
              <Button
                size="small"
                disabled={auditSkip === 0}
                onClick={handleAuditPrev}
                sx={{ fontSize: '0.7rem' }}
              >
                Previous
              </Button>
              <Typography variant="caption" sx={{ fontSize: '0.7rem', color: 'text.secondary' }}>
                Page {Math.floor(auditSkip / auditLimit) + 1}
              </Typography>
              <Button
                size="small"
                disabled={auditLogs.length < auditLimit}
                onClick={handleAuditNext}
                sx={{ fontSize: '0.7rem' }}
              >
                Next
              </Button>
            </Box>
          </CardContent>
        </Card>
      )}
        </>
      )}

      {/* Delete User Confirmation Dialog */}
      {userToDelete && (
        <Dialog open onClose={() => !deletingUser && setUserToDelete(null)} maxWidth="xs" fullWidth>
          <DialogTitle sx={{ fontWeight: 700, color: '#0F172A' }}>Delete User</DialogTitle>
          <DialogContent dividers>
            <Typography variant="body2">
              Are you sure you want to delete{' '}
              <strong>{userToDelete.first_name} {userToDelete.last_name}</strong> ({userToDelete.email})?
              They will no longer be able to sign in and will appear in Deleted Users history.
            </Typography>
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button onClick={() => setUserToDelete(null)} disabled={deletingUser}>Cancel</Button>
            <Button
              variant="contained"
              color="error"
              onClick={handleConfirmDeleteUser}
              disabled={deletingUser}
            >
              {deletingUser ? 'Deleting…' : 'Delete User'}
            </Button>
          </DialogActions>
        </Dialog>
      )}

      {/* Deleted Users History Dialog */}
      <Dialog open={deletedHistoryOpen} onClose={() => setDeletedHistoryOpen(false)} maxWidth="md" fullWidth>
        <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
            <DeleteOutlined color="error" />
            <Typography variant="h6" component="div" sx={{ fontWeight: 700 }}>
              Deleted Users History
            </Typography>
            <Chip label={deletedUsers.length} size="small" sx={{ ml: 1, fontWeight: 700 }} />
          </Box>
          <IconButton aria-label="close" onClick={() => setDeletedHistoryOpen(false)} sx={{ color: 'text.secondary' }}>
            <Close />
          </IconButton>
        </DialogTitle>
        <DialogContent dividers sx={{ p: 0 }}>
          {loadingDeletedUsers ? (
            <Box sx={{ p: 3 }}>
              {[...Array(4)].map((_, i) => (
                <Skeleton key={i} height={45} sx={{ mb: 1 }} />
              ))}
            </Box>
          ) : (() => {
            const visibleDeleted = isSuperAdmin
              ? deletedUsers
              : deletedUsers.filter(u => u.role !== 'SuperAdmin');
            if (visibleDeleted.length === 0) {
              return (
                <Box sx={{ py: 6, textAlign: 'center' }}>
                  <Typography color="text.secondary">No deleted users found in history.</Typography>
                </Box>
              );
            }
            return (
              <TableContainer>
                <Table size="small">
                  <TableHead>
                    <TableRow sx={{ bgcolor: '#F8FAFC' }}>
                      {['Name', 'Email', 'Role', 'Organization', 'Deleted At', 'Status'].map(h => (
                        <TableCell key={h} sx={{ fontWeight: 700, fontSize: '0.72rem', color: 'text.secondary' }}>{h}</TableCell>
                      ))}
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {visibleDeleted.map(u => {
                      const roleStyle = ROLE_COLOR[u.role] ?? { color: '#94a3b8', bg: 'rgba(148,163,184,0.1)' };
                      return (
                        <TableRow key={u.id} hover>
                          <TableCell sx={{ fontSize: '0.78rem', fontWeight: 600 }}>
                            {u.first_name} {u.last_name}
                          </TableCell>
                          <TableCell sx={{ fontSize: '0.72rem', color: 'text.secondary' }}>{u.email}</TableCell>
                          <TableCell>
                            <Chip
                              label={u.role}
                              size="small"
                              sx={{ bgcolor: roleStyle.bg, color: roleStyle.color, fontWeight: 700, fontSize: '0.62rem', border: `1px solid ${roleStyle.color}30` }}
                            />
                          </TableCell>
                          <TableCell sx={{ fontSize: '0.72rem', color: '#2563eb', fontWeight: 600 }}>
                            {u.organization_name || organizations.find(o => o.id === u.organization_id)?.name || '—'}
                          </TableCell>
                          <TableCell sx={{ fontSize: '0.72rem', color: 'text.secondary' }}>
                            {u.deleted_at ? new Date(u.deleted_at).toLocaleString() : '—'}
                          </TableCell>
                          <TableCell>
                            <Chip
                              label="Deleted"
                              size="small"
                              sx={{ bgcolor: 'rgba(239,68,68,0.12)', color: '#EF4444', fontWeight: 700, fontSize: '0.62rem' }}
                            />
                          </TableCell>
                        </TableRow>
                      );
                    })}
                  </TableBody>
                </Table>
              </TableContainer>
            );
          })()}
        </DialogContent>
        <DialogActions sx={{ p: 2 }}>
          <Button variant="outlined" onClick={() => setDeletedHistoryOpen(false)}>Close</Button>
        </DialogActions>
      </Dialog>

      <Snackbar
        open={!!snack.msg}
        autoHideDuration={4000}
        onClose={() => setSnack(s => ({ ...s, msg: '' }))}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert severity={snack.severity} variant="filled" sx={{ borderRadius: 2, fontSize: '0.78rem' }}>
          {snack.msg}
        </Alert>
      </Snackbar>
    </Box>
  );
}

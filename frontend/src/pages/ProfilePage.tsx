import { useEffect, useState } from 'react';
import {
  Box, Typography, Card, CardContent, Grid, TextField, Button,
  Avatar, Chip, Alert, Divider, InputAdornment, IconButton,
  Table, TableBody, TableCell, TableContainer, TableHead, TableRow,
  CircularProgress, Tooltip, Skeleton,
} from '@mui/material';
import {
  Person, Lock, Security, CorporateFare, Group, Email,
  CalendarToday, ContentCopy, Check, Visibility, VisibilityOff,
  Save, History, CheckCircle, Computer,
} from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';
import {
  updateProfile, changePassword, getMySessions, getErrorMessage,
  type UserSession, type RolePermissions,
} from '../services/empApi';

const ROLE_BADGE: Record<string, { label: string; color: string; bg: string; border: string }> = {
  SuperAdmin: { label: 'Super Admin', color: '#7C3AED', bg: '#F5F3FF', border: '#DDD6FE' },
  Admin: { label: 'Admin', color: '#2563EB', bg: '#EFF6FF', border: '#DBEAFE' },
  Employee: { label: 'Employee', color: '#059669', bg: '#ECFDF5', border: '#A7F3D0' },
};

const PERMISSION_LABELS: Array<{ key: keyof RolePermissions; label: string }> = [
  { key: 'view_devices', label: 'View Devices' },
  { key: 'approve_devices', label: 'Approve Devices' },
  { key: 'block_devices', label: 'Block Devices' },
  { key: 'view_logs', label: 'View Activity Logs' },
  { key: 'view_screenshots', label: 'View Screenshots' },
  { key: 'export_reports', label: 'Export Reports' },
  { key: 'view_alerts', label: 'View Alerts' },
  { key: 'resolve_alerts', label: 'Resolve Alerts' },
  { key: 'view_policies', label: 'View Policies' },
  { key: 'manage_policies', label: 'Manage Policies' },
  { key: 'manage_users', label: 'Manage Users' },
  { key: 'view_audit_logs', label: 'View Audit Logs' },
];

function summarizeUserAgent(ua?: string | null): string {
  if (!ua) return 'Unknown client';
  if (ua.includes('Edg/')) return 'Microsoft Edge';
  if (ua.includes('Chrome/')) return 'Google Chrome';
  if (ua.includes('Firefox/')) return 'Mozilla Firefox';
  if (ua.includes('Safari/') && !ua.includes('Chrome/')) return 'Safari';
  if (ua.includes('Postman')) return 'Postman';
  if (ua.includes('curl')) return 'cURL';
  return ua.length > 42 ? `${ua.slice(0, 42)}…` : ua;
}

export default function ProfilePage() {
  const { user, refreshUser, isAdminOrAbove } = useAuth();

  // Profile form state
  const [firstName, setFirstName] = useState(user?.first_name ?? '');
  const [lastName, setLastName] = useState(user?.last_name ?? '');
  const [savingProfile, setSavingProfile] = useState(false);
  const [profileSuccess, setProfileSuccess] = useState('');
  const [profileError, setProfileError] = useState('');
  const [copiedId, setCopiedId] = useState(false);

  // Change password form state
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showCurrent, setShowCurrent] = useState(false);
  const [showNew, setShowNew] = useState(false);
  const [showConfirm, setShowConfirm] = useState(false);
  const [savingPassword, setSavingPassword] = useState(false);
  const [passwordSuccess, setPasswordSuccess] = useState('');
  const [passwordError, setPasswordError] = useState('');

  // Sessions state
  const [sessions, setSessions] = useState<UserSession[]>([]);
  const [loadingSessions, setLoadingSessions] = useState(true);

  useEffect(() => {
    setFirstName(user?.first_name ?? '');
    setLastName(user?.last_name ?? '');
  }, [user?.first_name, user?.last_name]);

  useEffect(() => {
    setLoadingSessions(true);
    getMySessions()
      .then((res) => setSessions(Array.isArray(res.data) ? res.data : []))
      .catch(() => setSessions([]))
      .finally(() => setLoadingSessions(false));
  }, []);

  const roleStyle = user?.role
    ? (ROLE_BADGE[user.role] ?? { label: user.role, color: '#475569', bg: '#F1F5F9', border: '#E2E8F0' })
    : ROLE_BADGE.Employee;

  const initials = `${user?.first_name?.[0] ?? ''}${user?.last_name?.[0] ?? ''}`.toUpperCase() || 'U';
  const isProfileDirty =
    firstName.trim() !== (user?.first_name ?? '') ||
    lastName.trim() !== (user?.last_name ?? '');

  const handleCopyId = () => {
    if (!user?.id) return;
    navigator.clipboard.writeText(user.id);
    setCopiedId(true);
    setTimeout(() => setCopiedId(false), 1800);
  };

  const handleSaveProfile = async (e: React.FormEvent) => {
    e.preventDefault();
    setProfileSuccess('');
    setProfileError('');
    if (!firstName.trim() || !lastName.trim()) {
      setProfileError('First name and last name are required.');
      return;
    }
    setSavingProfile(true);
    try {
      await updateProfile({ first_name: firstName.trim(), last_name: lastName.trim() });
      await refreshUser();
      setProfileSuccess('Profile details updated successfully.');
    } catch (err) {
      setProfileError(getErrorMessage(err));
    } finally {
      setSavingProfile(false);
    }
  };

  const handleChangePassword = async (e: React.FormEvent) => {
    e.preventDefault();
    setPasswordSuccess('');
    setPasswordError('');

    if (!currentPassword) {
      setPasswordError('Please enter your current password.');
      return;
    }
    if (newPassword.length < 8) {
      setPasswordError('New password must be at least 8 characters long.');
      return;
    }
    if (newPassword !== confirmPassword) {
      setPasswordError('New password and confirmation do not match.');
      return;
    }
    if (newPassword === currentPassword) {
      setPasswordError('New password must be different from your current password.');
      return;
    }

    setSavingPassword(true);
    try {
      const res = await changePassword({
        current_password: currentPassword,
        new_password: newPassword,
      });
      setPasswordSuccess(res.data?.message || 'Password updated successfully.');
      setCurrentPassword('');
      setNewPassword('');
      setConfirmPassword('');
    } catch (err) {
      setPasswordError(getErrorMessage(err));
    } finally {
      setSavingPassword(false);
    }
  };

  return (
    <Box sx={{ p: 0.5 }}>
      {/* Page Header */}
      <Box sx={{ mb: 2 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <Person sx={{ fontSize: 24, color: '#2563EB' }} />
          My Profile
        </Typography>
      </Box>

      {/* Profile Overview Card */}
      <Card sx={{ mb: 2.5 }}>
        <CardContent sx={{ p: 2.5 }}>
          <Box sx={{ display: 'flex', flexDirection: { xs: 'column', sm: 'row' }, alignItems: { xs: 'flex-start', sm: 'center' }, justifyContent: 'space-between', gap: 2 }}>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
              <Avatar
                sx={{
                  width: 56,
                  height: 56,
                  fontSize: '1.15rem',
                  fontWeight: 700,
                  bgcolor: '#2563EB',
                  color: '#ffffff',
                }}
              >
                {initials}
              </Avatar>
              <Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, flexWrap: 'wrap' }}>
                  <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', lineHeight: 1.2 }}>
                    {user?.first_name} {user?.last_name}
                  </Typography>
                  <Chip
                    label={roleStyle.label}
                    size="small"
                    sx={{
                      height: 20,
                      fontSize: '0.66rem',
                      fontWeight: 700,
                      bgcolor: roleStyle.bg,
                      color: roleStyle.color,
                      border: `1px solid ${roleStyle.border}`,
                      borderRadius: '9999px',
                    }}
                  />
                  <Chip
                    icon={<CheckCircle sx={{ fontSize: '12px !important', color: user?.is_active ? '#10B981 !important' : '#EF4444 !important' }} />}
                    label={user?.is_active ? 'Active' : 'Inactive'}
                    size="small"
                    sx={{
                      height: 20,
                      fontSize: '0.66rem',
                      fontWeight: 600,
                      bgcolor: user?.is_active ? '#ECFDF5' : '#FEF2F2',
                      color: user?.is_active ? '#059669' : '#DC2626',
                      border: `1px solid ${user?.is_active ? '#A7F3D0' : '#FECACA'}`,
                      borderRadius: '9999px',
                    }}
                  />
                </Box>
                <Typography variant="body2" color="text.secondary" sx={{ display: 'flex', alignItems: 'center', gap: 0.5, mt: 0.4 }}>
                  <Email sx={{ fontSize: 14, color: '#64748B' }} />
                  {user?.email}
                </Typography>
              </Box>
            </Box>

            <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1 }}>
              {user?.organization_name && (
                <Chip
                  icon={<CorporateFare sx={{ fontSize: '14px !important', color: '#2563EB !important' }} />}
                  label={user.organization_name}
                  variant="outlined"
                  sx={{ borderColor: '#E2E8F0', bgcolor: '#F8FAFC', color: '#334155', fontWeight: 600 }}
                />
              )}
              {user?.team_name && (
                <Chip
                  icon={<Group sx={{ fontSize: '14px !important', color: '#64748B !important' }} />}
                  label={`Team: ${user.team_name}`}
                  variant="outlined"
                  sx={{ borderColor: '#E2E8F0', bgcolor: '#F8FAFC', color: '#334155', fontWeight: 600 }}
                />
              )}
              {user?.created_at && (
                <Chip
                  icon={<CalendarToday sx={{ fontSize: '13px !important', color: '#64748B !important' }} />}
                  label={`Joined ${new Date(user.created_at).toLocaleDateString()}`}
                  variant="outlined"
                  sx={{ borderColor: '#E2E8F0', bgcolor: '#F8FAFC', color: '#64748B', fontWeight: 500 }}
                />
              )}
            </Box>
          </Box>
        </CardContent>
      </Card>

      <Grid container spacing={2.5} sx={{ mb: 2.5 }}>
        {/* Left: Personal Info & Account Metadata */}
        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 2.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 2 }}>
                <Box sx={{ width: 28, height: 28, borderRadius: 1.5, bgcolor: '#EFF6FF', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Person sx={{ fontSize: 16, color: '#2563EB' }} />
                </Box>
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A' }}>
                  Account Information
                </Typography>
              </Box>

              {profileSuccess && <Alert severity="success" sx={{ mb: 2 }}>{profileSuccess}</Alert>}
              {profileError && <Alert severity="error" sx={{ mb: 2 }}>{profileError}</Alert>}

              <Box component="form" onSubmit={handleSaveProfile}>
                <Grid container spacing={1.5} sx={{ mb: 2 }}>
                  <Grid size={{ xs: 12, sm: 6 }}>
                    <TextField
                      label="First Name"
                      fullWidth
                      required
                      value={firstName}
                      onChange={(e) => setFirstName(e.target.value)}
                      slotProps={{ htmlInput: { maxLength: 100 } }}
                    />
                  </Grid>
                  <Grid size={{ xs: 12, sm: 6 }}>
                    <TextField
                      label="Last Name"
                      fullWidth
                      required
                      value={lastName}
                      onChange={(e) => setLastName(e.target.value)}
                      slotProps={{ htmlInput: { maxLength: 100 } }}
                    />
                  </Grid>
                  <Grid size={{ xs: 12 }}>
                    <TextField
                      label="Email Address"
                      fullWidth
                      value={user?.email ?? ''}
                      disabled
                      helperText="Contact your administrator to change your login email."
                    />
                  </Grid>
                </Grid>

                <Box sx={{ display: 'flex', justifyContent: 'flex-end', mb: 2.5 }}>
                  <Button
                    type="submit"
                    variant="contained"
                    disabled={savingProfile || !isProfileDirty}
                    startIcon={savingProfile ? <CircularProgress size={14} color="inherit" /> : <Save />}
                  >
                    {savingProfile ? 'Saving...' : 'Save Changes'}
                  </Button>
                </Box>
              </Box>

              <Divider sx={{ mb: 2 }} />

              {/* Read-only account details */}
              <Grid container spacing={1.5}>
                <Grid size={{ xs: 12, sm: 6 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Organization</Typography>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#0F172A' }}>
                    {user?.organization_name || user?.organization_id || '—'}
                  </Typography>
                </Grid>
                <Grid size={{ xs: 12, sm: 6 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Team</Typography>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#0F172A' }}>
                    {user?.team_name || 'Unassigned'}
                  </Typography>
                </Grid>
                <Grid size={{ xs: 12, sm: 6 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Tier Role</Typography>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#0F172A' }}>
                    {roleStyle.label}
                  </Typography>
                </Grid>
                <Grid size={{ xs: 12, sm: 6 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>Custom Role</Typography>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#0F172A' }}>
                    {user?.custom_role_name || 'None'}
                  </Typography>
                </Grid>
                <Grid size={{ xs: 12 }}>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block' }}>User ID</Typography>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, mt: 0.25 }}>
                    <Typography variant="caption" sx={{ fontFamily: 'monospace', color: '#475569', bgcolor: '#F8FAFC', px: 1, py: 0.4, borderRadius: 1, border: '1px solid #E2E8F0' }}>
                      {user?.id || '—'}
                    </Typography>
                    {user?.id && (
                      <Tooltip title={copiedId ? 'Copied!' : 'Copy User ID'}>
                        <IconButton size="small" onClick={handleCopyId} sx={{ color: copiedId ? '#10B981' : '#64748B' }}>
                          {copiedId ? <Check sx={{ fontSize: 15 }} /> : <ContentCopy sx={{ fontSize: 15 }} />}
                        </IconButton>
                      </Tooltip>
                    )}
                  </Box>
                </Grid>
              </Grid>
            </CardContent>
          </Card>
        </Grid>

        {/* Right: Change Password */}
        <Grid size={{ xs: 12, md: 6 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 2.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 2 }}>
                <Box sx={{ width: 28, height: 28, borderRadius: 1.5, bgcolor: '#EFF6FF', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Lock sx={{ fontSize: 16, color: '#2563EB' }} />
                </Box>
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A' }}>
                  Change Password
                </Typography>
              </Box>

              {passwordSuccess && <Alert severity="success" sx={{ mb: 2 }}>{passwordSuccess}</Alert>}
              {passwordError && <Alert severity="error" sx={{ mb: 2 }}>{passwordError}</Alert>}

              <Box component="form" onSubmit={handleChangePassword}>
                <TextField
                  label="Current Password"
                  type={showCurrent ? 'text' : 'password'}
                  fullWidth
                  required
                  value={currentPassword}
                  onChange={(e) => setCurrentPassword(e.target.value)}
                  sx={{ mb: 2 }}
                  slotProps={{
                    input: {
                      endAdornment: (
                        <InputAdornment position="end">
                          <IconButton onClick={() => setShowCurrent(!showCurrent)} edge="end" size="small">
                            {showCurrent ? <VisibilityOff sx={{ fontSize: 18 }} /> : <Visibility sx={{ fontSize: 18 }} />}
                          </IconButton>
                        </InputAdornment>
                      ),
                    },
                  }}
                />

                <TextField
                  label="New Password"
                  type={showNew ? 'text' : 'password'}
                  fullWidth
                  required
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  helperText="Minimum 8 characters"
                  sx={{ mb: 2 }}
                  slotProps={{
                    input: {
                      endAdornment: (
                        <InputAdornment position="end">
                          <IconButton onClick={() => setShowNew(!showNew)} edge="end" size="small">
                            {showNew ? <VisibilityOff sx={{ fontSize: 18 }} /> : <Visibility sx={{ fontSize: 18 }} />}
                          </IconButton>
                        </InputAdornment>
                      ),
                    },
                  }}
                />

                <TextField
                  label="Confirm New Password"
                  type={showConfirm ? 'text' : 'password'}
                  fullWidth
                  required
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  error={!!confirmPassword && newPassword !== confirmPassword}
                  helperText={confirmPassword && newPassword !== confirmPassword ? 'Passwords do not match' : ' '}
                  sx={{ mb: 2 }}
                  slotProps={{
                    input: {
                      endAdornment: (
                        <InputAdornment position="end">
                          <IconButton onClick={() => setShowConfirm(!showConfirm)} edge="end" size="small">
                            {showConfirm ? <VisibilityOff sx={{ fontSize: 18 }} /> : <Visibility sx={{ fontSize: 18 }} />}
                          </IconButton>
                        </InputAdornment>
                      ),
                    },
                  }}
                />

                <Box sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                  <Button
                    type="submit"
                    variant="contained"
                    disabled={savingPassword || !currentPassword || !newPassword || !confirmPassword}
                    startIcon={savingPassword ? <CircularProgress size={14} color="inherit" /> : <Lock />}
                  >
                    {savingPassword ? 'Updating...' : 'Update Password'}
                  </Button>
                </Box>
              </Box>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Permissions & Recent Sessions */}
      <Grid container spacing={2.5}>
        {/* Effective Permissions */}
        <Grid size={{ xs: 12, md: 5 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 2.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Box sx={{ width: 28, height: 28, borderRadius: 1.5, bgcolor: '#EFF6FF', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                    <Security sx={{ fontSize: 16, color: '#2563EB' }} />
                  </Box>
                  <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A' }}>
                    Access & Permissions
                  </Typography>
                </Box>
                <Chip
                  label={isAdminOrAbove ? 'Full Access' : (user?.custom_role_name || 'Standard')}
                  size="small"
                  sx={{
                    bgcolor: isAdminOrAbove ? '#EFF6FF' : '#F1F5F9',
                    color: isAdminOrAbove ? '#2563EB' : '#475569',
                    fontWeight: 600,
                  }}
                />
              </Box>

              <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.75 }}>
                {PERMISSION_LABELS.map(({ key, label }) => {
                  const granted = isAdminOrAbove || !!user?.permissions?.[key];
                  return (
                    <Chip
                      key={key}
                      label={label}
                      size="small"
                      sx={{
                        bgcolor: granted ? '#ECFDF5' : '#F8FAFC',
                        color: granted ? '#059669' : '#94A3B8',
                        border: `1px solid ${granted ? '#A7F3D0' : '#E2E8F0'}`,
                        fontWeight: granted ? 600 : 500,
                        fontSize: '0.68rem',
                      }}
                    />
                  );
                })}
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Recent Login Sessions */}
        <Grid size={{ xs: 12, md: 7 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent sx={{ p: 0 }}>
              <Box sx={{ p: 2.5, pb: 1.5, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Box sx={{ width: 28, height: 28, borderRadius: 1.5, bgcolor: '#EFF6FF', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                    <History sx={{ fontSize: 16, color: '#2563EB' }} />
                  </Box>
                  <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', lineHeight: 1.2 }}>
                    Recent Sign-In Activity
                  </Typography>
                </Box>
              </Box>

              <TableContainer>
                <Table size="small">
                  <TableHead>
                    <TableRow>
                      <TableCell>Signed In</TableCell>
                      <TableCell>IP Address</TableCell>
                      <TableCell>Client</TableCell>
                      <TableCell align="right">Status</TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {loadingSessions ? (
                      Array.from({ length: 4 }).map((_, i) => (
                        <TableRow key={i}>
                          <TableCell><Skeleton width={110} /></TableCell>
                          <TableCell><Skeleton width={85} /></TableCell>
                          <TableCell><Skeleton width={100} /></TableCell>
                          <TableCell align="right"><Skeleton width={55} sx={{ ml: 'auto' }} /></TableCell>
                        </TableRow>
                      ))
                    ) : sessions.length === 0 ? (
                      <TableRow>
                        <TableCell colSpan={4} align="center" sx={{ py: 4 }}>
                          <Typography variant="body2" color="text.secondary">
                            No recent login sessions recorded.
                          </Typography>
                        </TableCell>
                      </TableRow>
                    ) : (
                      sessions.map((s, idx) => (
                        <TableRow key={s.id} hover sx={{ '&:hover': { bgcolor: '#F8FAFC' } }}>
                          <TableCell>
                            <Typography variant="body2" sx={{ fontWeight: 600, fontSize: '0.72rem', color: '#0F172A' }}>
                              {new Date(s.login_time).toLocaleString()}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <Typography variant="caption" sx={{ fontFamily: 'monospace', color: '#475569' }}>
                              {s.ip_address || '—'}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <Tooltip title={s.user_agent || 'Unknown'}>
                              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                                <Computer sx={{ fontSize: 13, color: '#64748B' }} />
                                <Typography variant="caption" color="text.secondary">
                                  {summarizeUserAgent(s.user_agent)}
                                </Typography>
                              </Box>
                            </Tooltip>
                          </TableCell>
                          <TableCell align="right">
                            <Chip
                              label={s.logout_time ? 'Signed Out' : idx === 0 ? 'Current' : 'Active'}
                              size="small"
                              sx={{
                                height: 18,
                                fontSize: '0.62rem',
                                fontWeight: 600,
                                bgcolor: s.logout_time ? '#F1F5F9' : '#ECFDF5',
                                color: s.logout_time ? '#64748B' : '#059669',
                              }}
                            />
                          </TableCell>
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
  );
}

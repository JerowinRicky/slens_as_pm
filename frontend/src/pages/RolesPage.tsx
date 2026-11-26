import React, { useEffect, useState, useCallback } from 'react';
import {
  Box, Typography, Card, CardContent, Chip, Button, IconButton,
  TextField, Switch, Tooltip,
  CircularProgress, Snackbar, Alert, Skeleton, Badge,
} from '@mui/material';
import {
  Add, Delete, Security, Save, Close, Shield,
  Visibility, Settings, Warning, People,
} from '@mui/icons-material';
import {
  getCustomRoles, createCustomRole, updateCustomRole, deleteCustomRole,
  getPermissionCatalogue, type CustomRole, type RolePermissions, getErrorMessage,
} from '../services/empApi';
import LoadingOverlay from '../components/LoadingOverlay';

// Permission groups for UI rendering
const PERMISSION_GROUPS: { label: string; icon: React.ReactNode; keys: (keyof RolePermissions)[] }[] = [
  {
    label: 'Devices',
    icon: <Settings fontSize="small" />,
    keys: ['view_devices', 'approve_devices', 'block_devices'],
  },
  {
    label: 'Monitoring',
    icon: <Visibility fontSize="small" />,
    keys: ['view_logs', 'view_screenshots', 'export_reports'],
  },
  {
    label: 'Alerts',
    icon: <Warning fontSize="small" />,
    keys: ['view_alerts', 'resolve_alerts'],
  },
  {
    label: 'Policies',
    icon: <Shield fontSize="small" />,
    keys: ['view_policies', 'manage_policies'],
  },
  {
    label: 'Organization',
    icon: <People fontSize="small" />,
    keys: ['manage_users', 'view_audit_logs'],
  },
];

const DEFAULT_PERMISSIONS: RolePermissions = {
  view_devices: false, approve_devices: false, block_devices: false,
  view_logs: false, view_screenshots: false, export_reports: false,
  view_alerts: false, resolve_alerts: false,
  view_policies: false, manage_policies: false,
  manage_users: false, view_audit_logs: false,
};

function formatKey(key: string): string {
  return key.split('_').map(w => w[0].toUpperCase() + w.slice(1)).join(' ');
}

export default function RolesPage() {
  const [roles, setRoles] = useState<CustomRole[]>([]);
  const [catalogue, setCatalogue] = useState<Record<string, string>>({});
  const [selectedRole, setSelectedRole] = useState<CustomRole | null>(null);
  const [isCreating, setIsCreating] = useState(false);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [snack, setSnack] = useState<{ msg: string; severity: 'success' | 'error' }>({ msg: '', severity: 'success' });

  // Draft state for the editor panel
  const [draftName, setDraftName] = useState('');
  const [draftDesc, setDraftDesc] = useState('');
  const [draftPerms, setDraftPerms] = useState<RolePermissions>({ ...DEFAULT_PERMISSIONS });

  const fetchRoles = useCallback(async () => {
    setLoading(true);
    try {
      const [rolesRes, catRes] = await Promise.all([getCustomRoles(), getPermissionCatalogue()]);
      setRoles(rolesRes.data);
      setCatalogue(catRes.data);
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetchRoles(); }, [fetchRoles]);

  const openRole = (role: CustomRole) => {
    setIsCreating(false);
    setSelectedRole(role);
    setDraftName(role.name);
    setDraftDesc(role.description ?? '');
    setDraftPerms({ ...DEFAULT_PERMISSIONS, ...role.permissions });
  };

  const openCreate = () => {
    setSelectedRole(null);
    setIsCreating(true);
    setDraftName('');
    setDraftDesc('');
    setDraftPerms({ ...DEFAULT_PERMISSIONS });
  };

  const closePanel = () => {
    setSelectedRole(null);
    setIsCreating(false);
  };

  const togglePerm = (key: keyof RolePermissions) => {
    setDraftPerms(prev => ({ ...prev, [key]: !prev[key] }));
  };

  const handleSave = async () => {
    if (!draftName.trim()) return;
    setSaving(true);
    try {
      if (isCreating) {
        const res = await createCustomRole({ name: draftName.trim(), description: draftDesc.trim() || undefined, permissions: draftPerms });
        setRoles(prev => [res.data, ...prev]);
        setSnack({ msg: `Role "${res.data.name}" created.`, severity: 'success' });
        setIsCreating(false);
        setSelectedRole(res.data);
      } else if (selectedRole) {
        const res = await updateCustomRole(selectedRole.id, { name: draftName.trim(), description: draftDesc.trim() || undefined, permissions: draftPerms });
        setRoles(prev => prev.map(r => r.id === res.data.id ? res.data : r));
        setSelectedRole(res.data);
        setSnack({ msg: `Role "${res.data.name}" saved.`, severity: 'success' });
      }
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async () => {
    if (!selectedRole) return;
    setDeleting(true);
    try {
      await deleteCustomRole(selectedRole.id);
      setRoles(prev => prev.filter(r => r.id !== selectedRole.id));
      setSnack({ msg: `Role "${selectedRole.name}" deleted.`, severity: 'success' });
      closePanel();
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setDeleting(false);
    }
  };

  const enabledCount = Object.values(draftPerms).filter(Boolean).length;

  return (
    <Box sx={{ position: 'relative', minHeight: '80vh' }}>
      {loading && <LoadingOverlay message="Loading roles..." />}

      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 700, letterSpacing: '-0.02em', mb: 0.25 }}>
            Role Management
          </Typography>
          <Typography variant="body2" color="text.secondary" sx={{ fontSize: '0.78rem' }}>
            Define custom roles with granular permission sets for your organization.
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<Add />}
          onClick={openCreate}
          sx={{
            borderRadius: 2, fontWeight: 700, px: 2.5,
            background: 'linear-gradient(135deg, #1a3fa8 0%, #2563eb 100%)',
            boxShadow: '0 4px 14px rgba(37,99,235,0.35)',
            '&:hover': { boxShadow: '0 6px 20px rgba(37,99,235,0.45)' },
          }}
        >
          New Role
        </Button>
      </Box>

      <Box sx={{ display: 'flex', gap: 2.5, alignItems: 'flex-start' }}>
        {/* ── Left Panel: Role List ── */}
        <Box sx={{ width: 280, flexShrink: 0 }}>
          {loading ? (
            Array.from({ length: 3 }).map((_, i) => (
              <Card key={i} sx={{ mb: 1.5, borderRadius: 2 }}>
                <CardContent sx={{ p: 2 }}>
                  <Skeleton width="60%" height={20} />
                  <Skeleton width="40%" height={16} sx={{ mt: 0.5 }} />
                </CardContent>
              </Card>
            ))
          ) : roles.length === 0 && !isCreating ? (
            <Card sx={{ borderRadius: 2, border: '1px dashed rgba(255,255,255,0.1)' }}>
              <CardContent sx={{ py: 5, textAlign: 'center' }}>
                <Security sx={{ fontSize: 38, color: 'text.disabled', mb: 1.5 }} />
                <Typography variant="body2" color="text.secondary" sx={{ fontSize: '0.78rem' }}>
                  No custom roles yet.<br />Click <strong>New Role</strong> to start.
                </Typography>
              </CardContent>
            </Card>
          ) : (
            roles.map(role => {
              const active = selectedRole?.id === role.id;
              const permCount = Object.values(role.permissions).filter(Boolean).length;
              return (
                <Card
                  key={role.id}
                  onClick={() => openRole(role)}
                  sx={{
                    mb: 1.5, borderRadius: 2, cursor: 'pointer',
                    border: active
                      ? '1px solid rgba(37,99,235,0.5)'
                      : '1px solid rgba(255,255,255,0.05)',
                    background: active
                      ? 'linear-gradient(135deg, rgba(37,99,235,0.12) 0%, rgba(37,99,235,0.06) 100%)'
                      : 'rgba(255,255,255,0.03)',
                    transition: 'all 0.18s ease',
                    '&:hover': {
                      border: '1px solid rgba(37,99,235,0.3)',
                      background: 'rgba(37,99,235,0.06)',
                      transform: 'translateX(2px)',
                    },
                  }}
                >
                  <CardContent sx={{ p: 1.75, '&:last-child': { pb: 1.75 } }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                      <Typography sx={{ fontWeight: 700, fontSize: '0.85rem', color: active ? '#60a5fa' : 'text.primary' }}>
                        {role.name}
                      </Typography>
                      <Badge
                        badgeContent={role.user_count}
                        color="primary"
                        sx={{ '& .MuiBadge-badge': { fontSize: '0.6rem', minWidth: 16, height: 16, bgcolor: 'rgba(37,99,235,0.7)' } }}
                      >
                        <People sx={{ fontSize: '1rem', color: 'text.disabled' }} />
                      </Badge>
                    </Box>
                    {role.description && (
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 0.25, fontSize: '0.7rem', lineHeight: 1.3 }}>
                        {role.description}
                      </Typography>
                    )}
                    <Box sx={{ mt: 1, display: 'flex', gap: 0.5, flexWrap: 'wrap' }}>
                      <Chip
                        label={`${permCount} permission${permCount !== 1 ? 's' : ''}`}
                        size="small"
                        sx={{
                          height: 18, fontSize: '0.62rem', fontWeight: 600,
                          bgcolor: permCount > 0 ? 'rgba(16,185,129,0.12)' : 'rgba(255,255,255,0.06)',
                          color: permCount > 0 ? '#10B981' : 'text.disabled',
                        }}
                      />
                    </Box>
                  </CardContent>
                </Card>
              );
            })
          )}
        </Box>

        {/* ── Right Panel: Role Editor ── */}
        {(isCreating || selectedRole) && (
          <Card
            sx={{
              flex: 1, borderRadius: 2,
              border: '1px solid rgba(37,99,235,0.2)',
              background: 'rgba(255,255,255,0.02)',
              backdropFilter: 'blur(12px)',
            }}
          >
            <CardContent sx={{ p: 0 }}>
              {/* Editor Header */}
              <Box sx={{
                display: 'flex', alignItems: 'center', justifyContent: 'space-between',
                p: 2.5, borderBottom: '1px solid rgba(255,255,255,0.07)',
              }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
                  <Box sx={{
                    width: 38, height: 38, borderRadius: 1.5,
                    background: 'linear-gradient(135deg, rgba(37,99,235,0.3) 0%, rgba(37,99,235,0.15) 100%)',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}>
                    <Security sx={{ fontSize: '1.2rem', color: '#60a5fa' }} />
                  </Box>
                  <Box>
                    <Typography sx={{ fontWeight: 700, fontSize: '0.95rem', lineHeight: 1.2 }}>
                      {isCreating ? 'Create New Role' : `Edit: ${selectedRole?.name}`}
                    </Typography>
                    <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.7rem' }}>
                      {enabledCount} of {Object.keys(DEFAULT_PERMISSIONS).length} permissions enabled
                    </Typography>
                  </Box>
                </Box>
                <Box sx={{ display: 'flex', gap: 1 }}>
                  {!isCreating && selectedRole && (
                    <Tooltip title={selectedRole.user_count > 0 ? `${selectedRole.user_count} user(s) assigned — cannot delete` : 'Delete role'}>
                      <span>
                        <IconButton
                          size="small"
                          onClick={handleDelete}
                          disabled={deleting || selectedRole.user_count > 0}
                          sx={{ color: '#EF4444', '&:hover': { bgcolor: 'rgba(239,68,68,0.1)' } }}
                        >
                          {deleting ? <CircularProgress size={16} /> : <Delete fontSize="small" />}
                        </IconButton>
                      </span>
                    </Tooltip>
                  )}
                  <IconButton size="small" onClick={closePanel} sx={{ color: 'text.secondary' }}>
                    <Close fontSize="small" />
                  </IconButton>
                </Box>
              </Box>

              {/* Name & Description */}
              <Box sx={{ p: 2.5, pb: 0 }}>
                <Box sx={{ display: 'flex', gap: 2, mb: 2 }}>
                  <TextField
                    label="Role Name"
                    value={draftName}
                    onChange={e => setDraftName(e.target.value)}
                    size="small"
                    sx={{ flex: 1 }}
                    slotProps={{ htmlInput: { maxLength: 100 } }}
                  />
                  <TextField
                    label="Description (optional)"
                    value={draftDesc}
                    onChange={e => setDraftDesc(e.target.value)}
                    size="small"
                    sx={{ flex: 2 }}
                    slotProps={{ htmlInput: { maxLength: 500 } }}
                  />
                </Box>
              </Box>

              {/* Permission Groups */}
              <Box sx={{ p: 2.5, pt: 1.5 }}>
                <Typography sx={{ fontSize: '0.75rem', fontWeight: 700, color: 'text.secondary', mb: 1.5, textTransform: 'uppercase', letterSpacing: '0.08em' }}>
                  Permissions
                </Typography>

                <Box sx={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(280px, 1fr))', gap: 2 }}>
                  {PERMISSION_GROUPS.map(group => (
                    <Card
                      key={group.label}
                      sx={{
                        borderRadius: 2,
                        border: '1px solid rgba(255,255,255,0.07)',
                        background: 'rgba(255,255,255,0.02)',
                      }}
                    >
                      <CardContent sx={{ p: 1.75, '&:last-child': { pb: 1.75 } }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1.5 }}>
                          <Box sx={{ color: '#60a5fa', display: 'flex' }}>{group.icon}</Box>
                          <Typography sx={{ fontWeight: 700, fontSize: '0.8rem' }}>{group.label}</Typography>
                        </Box>
                        {group.keys.map(key => {
                          const enabled = draftPerms[key];
                          const desc = catalogue[key] || formatKey(key as string);
                          return (
                            <Box
                              key={key as string}
                              onClick={() => togglePerm(key)}
                              sx={{
                                display: 'flex', alignItems: 'center', justifyContent: 'space-between',
                                py: 0.75, px: 1, mb: 0.5, borderRadius: 1.5, cursor: 'pointer',
                                transition: 'background 0.15s ease',
                                background: enabled ? 'rgba(16,185,129,0.08)' : 'transparent',
                                '&:hover': { background: enabled ? 'rgba(16,185,129,0.14)' : 'rgba(255,255,255,0.04)' },
                              }}
                            >
                              <Typography sx={{ fontSize: '0.75rem', color: enabled ? '#d1fae5' : 'text.secondary', fontWeight: enabled ? 600 : 400, lineHeight: 1.3 }}>
                                {desc}
                              </Typography>
                              <Switch
                                size="small"
                                checked={enabled}
                                onChange={() => togglePerm(key)}
                                onClick={e => e.stopPropagation()}
                                sx={{
                                  '& .MuiSwitch-switchBase.Mui-checked': { color: '#10B981' },
                                  '& .MuiSwitch-switchBase.Mui-checked + .MuiSwitch-track': { bgcolor: '#10B981' },
                                }}
                              />
                            </Box>
                          );
                        })}
                      </CardContent>
                    </Card>
                  ))}
                </Box>
              </Box>

              {/* Footer Save */}
              <Box sx={{
                p: 2.5, pt: 2,
                borderTop: '1px solid rgba(255,255,255,0.07)',
                display: 'flex', justifyContent: 'flex-end', gap: 1.5,
              }}>
                <Button variant="text" onClick={closePanel} sx={{ color: 'text.secondary', fontWeight: 600 }}>
                  Cancel
                </Button>
                <Button
                  variant="contained"
                  startIcon={saving ? <CircularProgress size={14} color="inherit" /> : <Save />}
                  onClick={handleSave}
                  disabled={saving || !draftName.trim()}
                  sx={{
                    borderRadius: 1.5, fontWeight: 700, px: 3,
                    background: 'linear-gradient(135deg, #1a3fa8 0%, #2563eb 100%)',
                    boxShadow: '0 4px 14px rgba(37,99,235,0.3)',
                    '&:hover': { boxShadow: '0 6px 20px rgba(37,99,235,0.45)' },
                  }}
                >
                  {saving ? 'Saving…' : isCreating ? 'Create Role' : 'Save Changes'}
                </Button>
              </Box>
            </CardContent>
          </Card>
        )}
      </Box>

      <Snackbar
        open={!!snack.msg}
        autoHideDuration={4000}
        onClose={() => setSnack({ msg: '', severity: snack.severity })}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert severity={snack.severity} variant="filled" sx={{ borderRadius: 2, fontSize: '0.78rem' }}>
          {snack.msg}
        </Alert>
      </Snackbar>
    </Box>
  );
}

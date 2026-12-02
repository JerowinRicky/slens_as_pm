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
import { FormFieldSkeleton } from './Skeletons';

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

export default function RolesSection({ onRolesChanged }: { onRolesChanged?: () => void }) {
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
        onRolesChanged?.();
      } else if (selectedRole) {
        const res = await updateCustomRole(selectedRole.id, { name: draftName.trim(), description: draftDesc.trim() || undefined, permissions: draftPerms });
        setRoles(prev => prev.map(r => r.id === res.data.id ? res.data : r));
        setSelectedRole(res.data);
        setSnack({ msg: `Role "${res.data.name}" saved.`, severity: 'success' });
        onRolesChanged?.();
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
      onRolesChanged?.();
    } catch (e) {
      setSnack({ msg: getErrorMessage(e), severity: 'error' });
    } finally {
      setDeleting(false);
    }
  };

  const enabledCount = Object.values(draftPerms).filter(Boolean).length;

  return (
    <Box sx={{ minHeight: '60vh' }}>
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 700, letterSpacing: '-0.02em' }}>
            Role Management
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<Add />}
          onClick={openCreate}
          sx={{
            borderRadius: 2, fontWeight: 600, px: 2.5,
            bgcolor: '#2563EB',
            '&:hover': { bgcolor: '#1D4ED8' },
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
            <Card sx={{ borderRadius: 3, border: '1px dashed #CBD5E1' }}>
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
                    mb: 1.5, borderRadius: 3, cursor: 'pointer',
                    border: active
                      ? '1px solid #2563EB'
                      : '1px solid #E2E8F0',
                    background: active
                      ? '#EFF6FF'
                      : '#ffffff',
                    transition: 'all 0.18s ease',
                    '&:hover': {
                      border: '1px solid #93C5FD',
                      background: active ? '#EFF6FF' : '#F8FAFC',
                      transform: 'translateX(2px)',
                    },
                  }}
                >
                  <CardContent sx={{ p: 1.75, '&:last-child': { pb: 1.75 } }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                      <Typography sx={{ fontWeight: 700, fontSize: '0.85rem', color: active ? '#2563EB' : '#0F172A' }}>
                        {role.name}
                      </Typography>
                      <Badge
                        badgeContent={role.user_count}
                        color="primary"
                        sx={{ '& .MuiBadge-badge': { fontSize: '0.6rem', minWidth: 16, height: 16, bgcolor: '#2563EB' } }}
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
                          bgcolor: permCount > 0 ? '#ECFDF5' : '#F1F5F9',
                          color: permCount > 0 ? '#059669' : '#64748B',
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
        {loading ? (
          <Card sx={{ flex: 1, borderRadius: 3, border: '1px solid #E2E8F0', background: '#ffffff' }}>
            <CardContent sx={{ p: 2.5 }}>
              <Skeleton variant="text" width={180} height={28} sx={{ mb: 2 }} />
              <FormFieldSkeleton height={40} />
              <FormFieldSkeleton height={40} />
              <Skeleton variant="text" width={140} height={20} sx={{ mb: 1.5 }} />
              {Array.from({ length: 4 }).map((_, idx) => (
                <Skeleton key={idx} variant="rounded" height={52} sx={{ mb: 1.25, borderRadius: 2 }} />
              ))}
            </CardContent>
          </Card>
        ) : (isCreating || selectedRole) && (
          <Card
            sx={{
              flex: 1, borderRadius: 3,
              border: '1px solid #E2E8F0',
              background: '#ffffff',
            }}
          >
            <CardContent sx={{ p: 0 }}>
              {/* Editor Header */}
              <Box sx={{
                display: 'flex', alignItems: 'center', justifyContent: 'space-between',
                p: 2.5, borderBottom: '1px solid #E2E8F0',
              }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
                  <Box sx={{
                    width: 38, height: 38, borderRadius: 2,
                    background: '#EFF6FF',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}>
                    <Security sx={{ fontSize: '1.2rem', color: '#2563EB' }} />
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
                        borderRadius: 2.5,
                        border: '1px solid #E2E8F0',
                        background: '#ffffff',
                      }}
                    >
                      <CardContent sx={{ p: 1.75, '&:last-child': { pb: 1.75 } }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1.5 }}>
                          <Box sx={{ color: '#2563EB', display: 'flex' }}>{group.icon}</Box>
                          <Typography sx={{ fontWeight: 700, fontSize: '0.8rem', color: '#0F172A' }}>{group.label}</Typography>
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
                                background: enabled ? '#ECFDF5' : 'transparent',
                                '&:hover': { background: enabled ? '#D1FAE5' : '#F8FAFC' },
                              }}
                            >
                              <Typography sx={{ fontSize: '0.75rem', color: enabled ? '#065F46' : 'text.secondary', fontWeight: enabled ? 600 : 400, lineHeight: 1.3 }}>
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
                borderTop: '1px solid #E2E8F0',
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
                    borderRadius: 2, fontWeight: 600, px: 3,
                    bgcolor: '#2563EB',
                    '&:hover': { bgcolor: '#1D4ED8' },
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

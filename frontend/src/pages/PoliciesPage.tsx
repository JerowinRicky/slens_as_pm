import { useEffect, useState } from 'react';
import { Navigate } from 'react-router-dom';
import {
  Box, Typography, Card, CardContent, Chip,
  TextField, Button, Switch, Slider,
  Autocomplete, Divider, Snackbar, Grid,
  IconButton, Tooltip, Dialog, DialogTitle,
  DialogContent, DialogContentText, DialogActions,
  Tabs, Tab
} from '@mui/material';
import {
  Save, Add, Policy as PolicyIcon, EditOutlined, DeleteOutlined, Close,
  CheckCircle, AccessTime, Block, Apps, Language
} from '@mui/icons-material';
import {
  getPolicies, createPolicy, updatePolicy, deletePolicy,
  getDiscoveredActivities, getErrorMessage,
  type Policy
} from '../services/empApi';
import { FormFieldSkeleton, PolicyCardSkeleton } from '../components/Skeletons';
import LoadingOverlay from '../components/LoadingOverlay';
import { useAuth } from '../context/AuthContext';

const DEFAULT_FORM = {
  name: '',
  capture_screenshots: true,
  screenshot_interval_minutes: 10,
  screenshot_quality: 80,
  idle_threshold_seconds: 300,
  productive_applications: [] as string[],
  productive_websites: [] as string[],
  neutral_applications: [] as string[],
  neutral_websites: [] as string[],
  unproductive_applications: [] as string[],
  unproductive_websites: [] as string[],
  blacklisted_websites: [] as string[],
  blacklisted_applications: [] as string[],
  track_input_activity: false,
  keyboard_tracked_apps: [] as string[],
  track_mouse_movement: false,
  detect_mouse_jiggler: false,
};

export default function PoliciesPage() {
  const { isAdminOrAbove } = useAuth();
  const [policies, setPolicies] = useState<Policy[]>([]);
  const [loading, setLoading] = useState(true);
  const [form, setForm] = useState({ ...DEFAULT_FORM });
  const [editingPolicyId, setEditingPolicyId] = useState<string | null>(null);
  const [deletePolicyTarget, setDeletePolicyTarget] = useState<Policy | null>(null);
  const [saving, setSaving] = useState(false);
  const [snack, setSnack] = useState('');

  // Discovered client activities for autocomplete
  const [discoveredApps, setDiscoveredApps] = useState<string[]>([]);
  const [discoveredSites, setDiscoveredSites] = useState<string[]>([]);

  // Category Tab state: 0 = Productive, 1 = Neutral, 2 = Unproductive
  const [categoryTab, setCategoryTab] = useState<number>(0);

  // Temporary input state for quick-adding
  const [inputApp, setInputApp] = useState<string>('');
  const [inputSite, setInputSite] = useState<string>('');

  const fetchPolicies = () => {
    setLoading(true);
    getPolicies()
      .then((r) => setPolicies(r.data))
      .catch((err) => {
        console.error(err);
        setSnack(getErrorMessage(err));
      })
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    if (!isAdminOrAbove) return;
    fetchPolicies();
    getDiscoveredActivities()
      .then((res) => {
        setDiscoveredApps(res.data.applications || []);
        setDiscoveredSites(res.data.websites || []);
      })
      .catch((err) => {
        console.warn('Could not load discovered client activities:', err);
      });
  }, [isAdminOrAbove]);

  if (!isAdminOrAbove) {
    return <Navigate to="/" replace />;
  }

  const handleStartEdit = (p: Policy) => {
    setEditingPolicyId(p.id);
    const unprodApps = p.unproductive_applications && p.unproductive_applications.length > 0
      ? p.unproductive_applications
      : (p.blacklisted_applications || []);
    const unprodSites = p.unproductive_websites && p.unproductive_websites.length > 0
      ? p.unproductive_websites
      : (p.blacklisted_websites || []);

    const prodApps = p.productive_applications || [];
    const prodSites = p.productive_websites || [];
    const neutApps = p.neutral_applications || [];
    const neutSites = p.neutral_websites || [];

    setForm({
      name: p.name,
      capture_screenshots: p.capture_screenshots,
      screenshot_interval_minutes: p.screenshot_interval_minutes,
      screenshot_quality: p.screenshot_quality,
      idle_threshold_seconds: p.idle_threshold_seconds,
      productive_applications: prodApps,
      productive_websites: prodSites,
      neutral_applications: neutApps,
      neutral_websites: neutSites,
      unproductive_applications: unprodApps,
      unproductive_websites: unprodSites,
      blacklisted_websites: unprodSites,
      blacklisted_applications: unprodApps,
      track_input_activity: !!p.track_input_activity,
      keyboard_tracked_apps: p.keyboard_tracked_apps || [],
      track_mouse_movement: !!p.track_mouse_movement,
      detect_mouse_jiggler: !!p.detect_mouse_jiggler,
    });

    setInputApp('');
    setInputSite('');

    // Automatically navigate to the tab that has items if Productive is empty
    const prodCount = prodApps.length + prodSites.length;
    const neutCount = neutApps.length + neutSites.length;
    const unprodCount = unprodApps.length + unprodSites.length;

    if (prodCount === 0 && unprodCount > 0) {
      setCategoryTab(2); // Unproductive
    } else if (prodCount === 0 && neutCount > 0) {
      setCategoryTab(1); // Neutral
    } else {
      setCategoryTab(0); // Productive
    }
  };

  const handleCancelEdit = () => {
    setEditingPolicyId(null);
    setForm({ ...DEFAULT_FORM });
    setInputApp('');
    setInputSite('');
  };

  // Helper to add app to current category tab
  const handleAddApp = (explicitVal?: string) => {
    const raw = (explicitVal !== undefined ? explicitVal : inputApp).trim();
    if (!raw) return;

    setForm((prev) => {
      if (categoryTab === 0) {
        if (prev.productive_applications.includes(raw)) return prev;
        return { ...prev, productive_applications: [...prev.productive_applications, raw] };
      } else if (categoryTab === 1) {
        if (prev.neutral_applications.includes(raw)) return prev;
        return { ...prev, neutral_applications: [...prev.neutral_applications, raw] };
      } else {
        if (prev.unproductive_applications.includes(raw)) return prev;
        const updated = [...prev.unproductive_applications, raw];
        return {
          ...prev,
          unproductive_applications: updated,
          blacklisted_applications: updated,
        };
      }
    });

    setInputApp('');
  };

  // Helper to add site to current category tab
  const handleAddSite = (explicitVal?: string) => {
    let raw = (explicitVal !== undefined ? explicitVal : inputSite).trim();
    if (!raw) return;

    setForm((prev) => {
      if (categoryTab === 0) {
        if (prev.productive_websites.includes(raw)) return prev;
        return { ...prev, productive_websites: [...prev.productive_websites, raw] };
      } else if (categoryTab === 1) {
        if (prev.neutral_websites.includes(raw)) return prev;
        return { ...prev, neutral_websites: [...prev.neutral_websites, raw] };
      } else {
        if (prev.unproductive_websites.includes(raw)) return prev;
        const updated = [...prev.unproductive_websites, raw];
        return {
          ...prev,
          unproductive_websites: updated,
          blacklisted_websites: updated,
        };
      }
    });

    setInputSite('');
  };

  // Remove app from category
  const handleRemoveApp = (category: 'productive' | 'neutral' | 'unproductive', appName: string) => {
    setForm((prev) => {
      if (category === 'productive') {
        return { ...prev, productive_applications: prev.productive_applications.filter((a) => a !== appName) };
      } else if (category === 'neutral') {
        return { ...prev, neutral_applications: prev.neutral_applications.filter((a) => a !== appName) };
      } else {
        const updated = prev.unproductive_applications.filter((a) => a !== appName);
        return {
          ...prev,
          unproductive_applications: updated,
          blacklisted_applications: updated,
        };
      }
    });
  };

  // Remove site from category
  const handleRemoveSite = (category: 'productive' | 'neutral' | 'unproductive', siteName: string) => {
    setForm((prev) => {
      if (category === 'productive') {
        return { ...prev, productive_websites: prev.productive_websites.filter((s) => s !== siteName) };
      } else if (category === 'neutral') {
        return { ...prev, neutral_websites: prev.neutral_websites.filter((s) => s !== siteName) };
      } else {
        const updated = prev.unproductive_websites.filter((s) => s !== siteName);
        return {
          ...prev,
          unproductive_websites: updated,
          blacklisted_websites: updated,
        };
      }
    });
  };

  const handleSave = async () => {
    if (!form.name.trim()) return;
    setSaving(true);

    // Auto-commit any pending typed input in the boxes so user doesn't lose what they just typed
    let pendingProdApps = [...form.productive_applications];
    let pendingProdSites = [...form.productive_websites];
    let pendingNeutApps = [...form.neutral_applications];
    let pendingNeutSites = [...form.neutral_websites];
    let pendingUnprodApps = [...form.unproductive_applications];
    let pendingUnprodSites = [...form.unproductive_websites];

    const trimmedApp = inputApp.trim();
    if (trimmedApp) {
      if (categoryTab === 0 && !pendingProdApps.includes(trimmedApp)) pendingProdApps.push(trimmedApp);
      if (categoryTab === 1 && !pendingNeutApps.includes(trimmedApp)) pendingNeutApps.push(trimmedApp);
      if (categoryTab === 2 && !pendingUnprodApps.includes(trimmedApp)) pendingUnprodApps.push(trimmedApp);
    }

    const trimmedSite = inputSite.trim();
    if (trimmedSite) {
      if (categoryTab === 0 && !pendingProdSites.includes(trimmedSite)) pendingProdSites.push(trimmedSite);
      if (categoryTab === 1 && !pendingNeutSites.includes(trimmedSite)) pendingNeutSites.push(trimmedSite);
      if (categoryTab === 2 && !pendingUnprodSites.includes(trimmedSite)) pendingUnprodSites.push(trimmedSite);
    }

    const payload = {
      ...form,
      productive_applications: pendingProdApps,
      productive_websites: pendingProdSites,
      neutral_applications: pendingNeutApps,
      neutral_websites: pendingNeutSites,
      unproductive_applications: pendingUnprodApps,
      unproductive_websites: pendingUnprodSites,
      blacklisted_applications: pendingUnprodApps,
      blacklisted_websites: pendingUnprodSites,
    };

    try {
      if (editingPolicyId) {
        await updatePolicy(editingPolicyId, payload);
        setSnack('Policy updated successfully! Telemetry classification will apply changes.');
        setEditingPolicyId(null);
      } else {
        await createPolicy(payload);
        setSnack('Policy created successfully!');
      }
      setForm({ ...DEFAULT_FORM });
      setInputApp('');
      setInputSite('');
      fetchPolicies();
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    } finally {
      setSaving(false);
    }
  };

  const confirmDelete = async () => {
    if (!deletePolicyTarget) return;
    try {
      await deletePolicy(deletePolicyTarget.id);
      setSnack(`Policy "${deletePolicyTarget.name}" deleted.`);
      if (editingPolicyId === deletePolicyTarget.id) {
        handleCancelEdit();
      }
      setDeletePolicyTarget(null);
      fetchPolicies();
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    }
  };

  // Helper arrays for current category tab
  const activeCategory = categoryTab === 0 ? 'productive' : categoryTab === 1 ? 'neutral' : 'unproductive';
  const currentCategoryApps =
    categoryTab === 0 ? form.productive_applications : categoryTab === 1 ? form.neutral_applications : form.unproductive_applications;
  const currentCategorySites =
    categoryTab === 0 ? form.productive_websites : categoryTab === 1 ? form.neutral_websites : form.unproductive_websites;

  const currentThemeColor =
    categoryTab === 0 ? '#10B981' : categoryTab === 1 ? '#F59E0B' : '#EF4444';

  return (
    <Box sx={{ p: 0.5, position: 'relative', minHeight: loading ? '80vh' : undefined }}>
      {loading && <LoadingOverlay message="Loading monitoring policies..." />}
      <Typography variant="h6" sx={{ mb: 1.5, fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
        <PolicyIcon fontSize="small" sx={{ color: '#2563EB' }} />
        Policy & Productivity Management
      </Typography>

      {loading ? (
        <Grid container spacing={1.5}>
          <Grid size={{ xs: 12, md: 5 }}>
            <Card>
              <CardContent sx={{ p: 1.5 }}>
                <FormFieldSkeleton />
                <FormFieldSkeleton height={28} />
                <FormFieldSkeleton height={28} />
                <FormFieldSkeleton height={28} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 7 }}>
            <PolicyCardSkeleton />
            <PolicyCardSkeleton />
          </Grid>
        </Grid>
      ) : (
      <Grid container spacing={1.5}>
        {/* Policy Creator / Editor */}
        <Grid size={{ xs: 12, md: 5.5 }}>
          <Card>
            <CardContent sx={{ p: 1.5 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1.5 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Box sx={{
                    width: 26, height: 26, borderRadius: 1.5, bgcolor: '#EFF6FF',
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}>
                    {editingPolicyId ? (
                      <EditOutlined sx={{ color: '#2563EB', fontSize: 16 }} />
                    ) : (
                      <Add sx={{ color: '#2563EB', fontSize: 16 }} />
                    )}
                  </Box>
                  <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A' }}>
                    {editingPolicyId ? 'Edit Monitoring Policy' : 'Create Monitoring Policy'}
                  </Typography>
                </Box>
                {editingPolicyId && (
                  <Button
                    size="small"
                    startIcon={<Close sx={{ fontSize: 13 }} />}
                    onClick={handleCancelEdit}
                    sx={{ textTransform: 'none', color: '#64748B', fontSize: '0.7rem', py: 0.2 }}
                  >
                    Cancel
                  </Button>
                )}
              </Box>

              <TextField
                id="policy-name"
                label="Policy Name"
                fullWidth
                size="small"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                sx={{ mb: 1.5, '& .MuiOutlinedInput-root': { height: 32, fontSize: '0.75rem' } }}
              />

              {/* Subsection: Screenshots */}
              <Box sx={{
                p: 1.25, mb: 1.5, borderRadius: 2,
                bgcolor: '#F8FAFC',
                border: '1px solid #E2E8F0'
              }}>
                <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                  <Typography variant="body2" sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.72rem' }}>
                    Desktop Screen Capture
                  </Typography>
                  <Switch
                    id="policy-screenshots"
                    checked={form.capture_screenshots}
                    onChange={(e) => setForm({ ...form, capture_screenshots: e.target.checked })}
                    color="primary"
                    size="small"
                  />
                </Box>
                
                {form.capture_screenshots ? (
                  <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1, mt: 0.5 }}>
                    <Box>
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.25, fontSize: '0.65rem' }}>
                        Periodic Capture: <strong style={{ color: '#2563EB' }}>Every {form.screenshot_interval_minutes}m</strong>
                      </Typography>
                      <Slider
                        id="policy-screenshot-interval"
                        min={1} max={60} step={1}
                        value={form.screenshot_interval_minutes}
                        onChange={(_, v) => setForm({ ...form, screenshot_interval_minutes: v as number })}
                        sx={{ py: 0.25 }}
                        size="small"
                      />
                    </Box>

                    <Box>
                      <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.25, fontSize: '0.65rem' }}>
                        Image Compression Quality: <strong style={{ color: '#2563EB' }}>{form.screenshot_quality}%</strong>
                      </Typography>
                      <Slider
                        min={20} max={100} step={5}
                        value={form.screenshot_quality}
                        onChange={(_, v) => setForm({ ...form, screenshot_quality: v as number })}
                        sx={{ py: 0.25 }}
                        size="small"
                      />
                    </Box>
                  </Box>
                ) : (
                  <Typography variant="caption" color="text.secondary" sx={{ fontStyle: 'italic', display: 'block', fontSize: '0.65rem' }}>
                    Screenshot monitoring is disabled for endpoints under this policy.
                  </Typography>
                )}
              </Box>

              {/* Subsection: Idle Threshold */}
              <Box sx={{
                p: 1.25, mb: 1.5, borderRadius: 2,
                bgcolor: '#F8FAFC',
                border: '1px solid #E2E8F0'
              }}>
                <Typography variant="body2" sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.72rem', mb: 0.5 }}>
                  Activity Idle Timeout
                </Typography>
                <Box>
                  <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.25, fontSize: '0.65rem' }}>
                    Idle Trigger: <strong style={{ color: '#2563EB' }}>{Math.round(form.idle_threshold_seconds / 60)} minutes without mouse/keyboard input</strong>
                  </Typography>
                  <Slider
                    min={60} max={3600} step={60}
                    value={form.idle_threshold_seconds}
                    onChange={(_, v) => setForm({ ...form, idle_threshold_seconds: v as number })}
                    sx={{ py: 0.25 }}
                    size="small"
                  />
                </Box>
              </Box>

              {/* Subsection: Input Activity & Mouse Telemetry */}
              <Box sx={{
                p: 1.25, mb: 1.5, borderRadius: 2,
                bgcolor: '#F8FAFC',
                border: '1px solid #E2E8F0'
              }}>
                <Typography variant="body2" sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.72rem', mb: 0.75 }}>
                  Input Activity & Mouse Telemetry
                </Typography>

                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 0.5 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                    <Typography variant="caption" sx={{ fontWeight: 600, fontSize: '0.68rem', color: '#0F172A' }}>
                      Keyboard Typing Counts (All or Selected Apps)
                    </Typography>
                    <Switch
                      checked={form.track_input_activity}
                      onChange={(e) => setForm({ ...form, track_input_activity: e.target.checked })}
                      color="primary"
                      size="small"
                    />
                  </Box>

                  {form.track_input_activity && (
                    <TextField
                      size="small"
                      fullWidth
                      placeholder="Specific apps (e.g. Code.exe, chrome.exe) — leave empty for all"
                      value={form.keyboard_tracked_apps.join(', ')}
                      onChange={(e) =>
                        setForm({
                          ...form,
                          keyboard_tracked_apps: e.target.value
                            .split(',')
                            .map((s) => s.trim())
                            .filter(Boolean),
                        })
                      }
                      sx={{
                        my: 0.5,
                        '& .MuiOutlinedInput-root': { bgcolor: '#FFFFFF', fontSize: '0.7rem' },
                      }}
                    />
                  )}

                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                    <Typography variant="caption" sx={{ fontWeight: 600, fontSize: '0.68rem', color: '#0F172A' }}>
                      Mouse Movement & Click Tracking
                    </Typography>
                    <Switch
                      checked={form.track_mouse_movement}
                      onChange={(e) => setForm({ ...form, track_mouse_movement: e.target.checked })}
                      color="primary"
                      size="small"
                    />
                  </Box>

                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                    <Typography variant="caption" sx={{ fontWeight: 600, fontSize: '0.68rem', color: '#0F172A' }}>
                      Mouse-Jiggler Detection Alerts
                    </Typography>
                    <Switch
                      checked={form.detect_mouse_jiggler}
                      onChange={(e) => setForm({ ...form, detect_mouse_jiggler: e.target.checked })}
                      color="primary"
                      size="small"
                    />
                  </Box>
                </Box>
              </Box>

              {/* Subsection: 3-Tier Productivity & Activity Classification */}
              <Box sx={{
                p: 1.25, mb: 2, borderRadius: 2,
                bgcolor: '#F8FAFC',
                border: '1px solid #E2E8F0'
              }}>
                <Typography variant="body2" sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.72rem', mb: 1 }}>
                  Productivity Classification Rules
                </Typography>

                {/* Classification Category Tabs */}
                <Tabs
                  value={categoryTab}
                  onChange={(_, val) => setCategoryTab(val)}
                  sx={{
                    minHeight: 30,
                    mb: 1.5,
                    borderBottom: '1px solid #E2E8F0',
                    '& .MuiTab-root': {
                      minHeight: 30,
                      py: 0.25,
                      px: 1,
                      fontSize: '0.68rem',
                      fontWeight: 700,
                      textTransform: 'none',
                    },
                  }}
                >
                  <Tab
                    icon={<CheckCircle sx={{ fontSize: 13, color: categoryTab === 0 ? '#10B981' : '#64748B' }} />}
                    iconPosition="start"
                    label={`Productive (${form.productive_applications.length + form.productive_websites.length})`}
                    sx={{ '&.Mui-selected': { color: '#10B981' } }}
                  />
                  <Tab
                    icon={<AccessTime sx={{ fontSize: 13, color: categoryTab === 1 ? '#F59E0B' : '#64748B' }} />}
                    iconPosition="start"
                    label={`Neutral (${form.neutral_applications.length + form.neutral_websites.length})`}
                    sx={{ '&.Mui-selected': { color: '#F59E0B' } }}
                  />
                  <Tab
                    icon={<Block sx={{ fontSize: 13, color: categoryTab === 2 ? '#EF4444' : '#64748B' }} />}
                    iconPosition="start"
                    label={`Unproductive (${form.unproductive_applications.length + form.unproductive_websites.length})`}
                    sx={{ '&.Mui-selected': { color: '#EF4444' } }}
                  />
                </Tabs>

                {/* ── Sub-panel 1: Software Applications ── */}
                <Box sx={{ mb: 1.5, p: 1, bgcolor: '#ffffff', borderRadius: 1.5, border: '1px solid #E2E8F0' }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                      <Apps sx={{ fontSize: 14, color: currentThemeColor }} />
                      <Typography variant="caption" sx={{ fontWeight: 700, fontSize: '0.7rem', color: '#0F172A' }}>
                        Software / Executables
                      </Typography>
                    </Box>
                    <Chip
                      label={`${currentCategoryApps.length} added`}
                      size="small"
                      sx={{ height: 16, fontSize: '0.55rem', bgcolor: `${currentThemeColor}15`, color: currentThemeColor, fontWeight: 700 }}
                    />
                  </Box>

                  {/* Input + Add button */}
                  <Box sx={{ display: 'flex', gap: 0.75 }}>
                    <Autocomplete
                      freeSolo
                      size="small"
                      fullWidth
                      options={discoveredApps}
                      inputValue={inputApp}
                      onInputChange={(_, newInputValue) => setInputApp(newInputValue)}
                      onChange={(_, selectedOption) => {
                        if (selectedOption) handleAddApp(String(selectedOption));
                      }}
                      sx={{ '& .MuiOutlinedInput-root': { height: 32, fontSize: '0.72rem' } }}
                      renderInput={(params) => (
                        <TextField
                          {...params}
                          placeholder="Select or type app (e.g. Code.exe, steam.exe)"
                          size="small"
                          value={inputApp}
                          onChange={(e) => setInputApp(e.target.value)}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') {
                              e.preventDefault();
                              handleAddApp();
                            }
                          }}
                        />
                      )}
                    />
                    <Button
                      variant="contained"
                      size="small"
                      onClick={() => handleAddApp()}
                      startIcon={<Add sx={{ fontSize: 14 }} />}
                      sx={{
                        height: 32,
                        minWidth: 70,
                        fontSize: '0.68rem',
                        fontWeight: 700,
                        bgcolor: currentThemeColor,
                        '&:hover': { bgcolor: currentThemeColor },
                      }}
                    >
                      Add
                    </Button>
                  </Box>

                  {/* Added Applications Chip Tag List */}
                  {currentCategoryApps.length > 0 && (
                    <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5, maxHeight: 120, overflowY: 'auto', p: 0.25, mt: 0.75 }}>
                      {currentCategoryApps.map((app) => (
                        <Chip
                          key={app}
                          label={app}
                          size="small"
                          onDelete={() => handleRemoveApp(activeCategory, app)}
                          sx={{
                            fontSize: '0.62rem',
                            height: 22,
                            bgcolor: `${currentThemeColor}12`,
                            color: currentThemeColor,
                            borderColor: `${currentThemeColor}30`,
                            borderWidth: 1,
                            borderStyle: 'solid',
                            fontWeight: 600,
                            '& .MuiChip-deleteIcon': {
                              fontSize: 14,
                              color: currentThemeColor,
                              '&:hover': { color: '#0F172A' },
                            },
                          }}
                        />
                      ))}
                    </Box>
                  )}
                </Box>

                {/* ── Sub-panel 2: Websites & Domains ── */}
                <Box sx={{ p: 1, bgcolor: '#ffffff', borderRadius: 1.5, border: '1px solid #E2E8F0' }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                      <Language sx={{ fontSize: 14, color: currentThemeColor }} />
                      <Typography variant="caption" sx={{ fontWeight: 700, fontSize: '0.7rem', color: '#0F172A' }}>
                        Websites / Domains / URLs
                      </Typography>
                    </Box>
                    <Chip
                      label={`${currentCategorySites.length} added`}
                      size="small"
                      sx={{ height: 16, fontSize: '0.55rem', bgcolor: `${currentThemeColor}15`, color: currentThemeColor, fontWeight: 700 }}
                    />
                  </Box>

                  {/* Input + Add button */}
                  <Box sx={{ display: 'flex', gap: 0.75 }}>
                    <Autocomplete
                      freeSolo
                      size="small"
                      fullWidth
                      options={discoveredSites}
                      inputValue={inputSite}
                      onInputChange={(_, newInputValue) => setInputSite(newInputValue)}
                      onChange={(_, selectedOption) => {
                        if (selectedOption) handleAddSite(String(selectedOption));
                      }}
                      sx={{ '& .MuiOutlinedInput-root': { height: 32, fontSize: '0.72rem' } }}
                      renderInput={(params) => (
                        <TextField
                          {...params}
                          placeholder="Select or type domain (e.g. github.com, youtube.com)"
                          size="small"
                          value={inputSite}
                          onChange={(e) => setInputSite(e.target.value)}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') {
                              e.preventDefault();
                              handleAddSite();
                            }
                          }}
                        />
                      )}
                    />
                    <Button
                      variant="contained"
                      size="small"
                      onClick={() => handleAddSite()}
                      startIcon={<Add sx={{ fontSize: 14 }} />}
                      sx={{
                        height: 32,
                        minWidth: 70,
                        fontSize: '0.68rem',
                        fontWeight: 700,
                        bgcolor: currentThemeColor,
                        '&:hover': { bgcolor: currentThemeColor },
                      }}
                    >
                      Add
                    </Button>
                  </Box>

                  {/* Added Websites Chip Tag List */}
                  {currentCategorySites.length > 0 && (
                    <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5, maxHeight: 120, overflowY: 'auto', p: 0.25, mt: 0.75 }}>
                      {currentCategorySites.map((site) => (
                        <Chip
                          key={site}
                          label={site}
                          size="small"
                          onDelete={() => handleRemoveSite(activeCategory, site)}
                          sx={{
                            fontSize: '0.62rem',
                            height: 22,
                            bgcolor: `${currentThemeColor}12`,
                            color: currentThemeColor,
                            borderColor: `${currentThemeColor}30`,
                            borderWidth: 1,
                            borderStyle: 'solid',
                            fontWeight: 600,
                            maxWidth: '100%',
                            '& .MuiChip-label': {
                              overflow: 'hidden',
                              textOverflow: 'ellipsis',
                              whiteSpace: 'nowrap',
                            },
                            '& .MuiChip-deleteIcon': {
                              fontSize: 14,
                              color: currentThemeColor,
                              '&:hover': { color: '#0F172A' },
                            },
                          }}
                        />
                      ))}
                    </Box>
                  )}
                </Box>
              </Box>

              <Box sx={{ display: 'flex', gap: 1 }}>
                {editingPolicyId && (
                  <Button
                    variant="outlined"
                    onClick={handleCancelEdit}
                    sx={{ height: 32, fontSize: '0.72rem', textTransform: 'none', color: '#64748B', borderColor: '#CBD5E1' }}
                  >
                    Cancel
                  </Button>
                )}
                <Button
                  id="policy-save"
                  variant="contained"
                  fullWidth
                  startIcon={<Save fontSize="small" />}
                  onClick={handleSave}
                  disabled={saving || !form.name.trim()}
                  sx={{ height: 32, fontSize: '0.72rem', fontWeight: 700 }}
                >
                  {saving ? 'Saving…' : (editingPolicyId ? 'Update Policy' : 'Create Policy')}
                </Button>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        {/* Existing Policies List */}
        <Grid size={{ xs: 12, md: 6.5 }}>
          <Typography variant="subtitle2" sx={{ mb: 1, fontWeight: 700, color: '#0F172A' }}>
            Existing Enforced Policies ({policies.length})
          </Typography>

          {policies.length === 0 ? (
            <Card>
              <CardContent sx={{ textAlign: 'center', py: 6 }}>
                <PolicyIcon sx={{ fontSize: 36, color: '#CBD5E1', mb: 1 }} />
                <Typography color="text.secondary" sx={{ fontSize: '0.75rem' }}>No policies configured yet.</Typography>
              </CardContent>
            </Card>
          ) : (
            policies.map((p) => {
              const prodAppCount = p.productive_applications?.length || 0;
              const prodSiteCount = p.productive_websites?.length || 0;
              const neutAppCount = p.neutral_applications?.length || 0;
              const neutSiteCount = p.neutral_websites?.length || 0;
              const unprodAppCount = p.unproductive_applications?.length || p.blacklisted_applications?.length || 0;
              const unprodSiteCount = p.unproductive_websites?.length || p.blacklisted_websites?.length || 0;

              return (
                <Card key={p.id} sx={{ mb: 1.5, border: editingPolicyId === p.id ? '1.5px solid #2563EB' : undefined }}>
                  <CardContent sx={{ p: 1.5 }}>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 1 }}>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                        <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A' }}>{p.name}</Typography>
                        {editingPolicyId === p.id && (
                          <Chip label="Editing" size="small" color="primary" sx={{ height: 16, fontSize: '0.58rem', fontWeight: 600 }} />
                        )}
                      </Box>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                        <Chip
                          label={p.capture_screenshots ? '📸 Screenshots On' : 'Screenshots Off'}
                          size="small"
                          sx={{
                            bgcolor: p.capture_screenshots ? 'rgba(16,185,129,0.08)' : 'rgba(71,85,105,0.06)',
                            color: p.capture_screenshots ? '#10B981' : 'text.secondary',
                            fontWeight: 600, fontSize: '0.62rem',
                            height: 18,
                            mr: 0.5,
                          }}
                        />
                        <Tooltip title="Edit Policy">
                          <IconButton
                            size="small"
                            onClick={() => handleStartEdit(p)}
                            sx={{
                              color: editingPolicyId === p.id ? '#2563EB' : '#64748B',
                              bgcolor: editingPolicyId === p.id ? '#EFF6FF' : 'transparent',
                              '&:hover': { bgcolor: '#EFF6FF', color: '#2563EB' },
                              p: 0.5
                            }}
                          >
                            <EditOutlined sx={{ fontSize: 16 }} />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Delete Policy">
                          <IconButton
                            size="small"
                            onClick={() => setDeletePolicyTarget(p)}
                            sx={{
                              color: '#94A3B8',
                              '&:hover': { bgcolor: 'rgba(239,68,68,0.1)', color: '#EF4444' },
                              p: 0.5
                            }}
                          >
                            <DeleteOutlined sx={{ fontSize: 16 }} />
                          </IconButton>
                        </Tooltip>
                      </Box>
                    </Box>

                    {/* Productivity Classification Badge Summary */}
                    <Box sx={{ display: 'flex', gap: 0.75, flexWrap: 'wrap', mb: 1 }}>
                      <Chip
                        icon={<CheckCircle sx={{ fontSize: 12, color: '#10B981 !important' }} />}
                        label={`Productive: ${prodAppCount} apps, ${prodSiteCount} sites`}
                        size="small"
                        sx={{
                          bgcolor: 'rgba(16, 185, 129, 0.08)',
                          color: '#10B981',
                          fontWeight: 600,
                          fontSize: '0.62rem',
                          height: 20
                        }}
                      />
                      <Chip
                        icon={<AccessTime sx={{ fontSize: 12, color: '#F59E0B !important' }} />}
                        label={`Neutral: ${neutAppCount} apps, ${neutSiteCount} sites`}
                        size="small"
                        sx={{
                          bgcolor: 'rgba(245, 158, 11, 0.08)',
                          color: '#F59E0B',
                          fontWeight: 600,
                          fontSize: '0.62rem',
                          height: 20
                        }}
                      />
                      <Chip
                        icon={<Block sx={{ fontSize: 12, color: '#EF4444 !important' }} />}
                        label={`Unproductive: ${unprodAppCount} apps, ${unprodSiteCount} sites`}
                        size="small"
                        sx={{
                          bgcolor: 'rgba(239, 68, 68, 0.08)',
                          color: '#EF4444',
                          fontWeight: 600,
                          fontSize: '0.62rem',
                          height: 20
                        }}
                      />
                    </Box>

                    {/* Preview chips for classified software and websites */}
                    {/* 🟢 Productive Previews */}
                    {((p.productive_applications && p.productive_applications.length > 0) || (p.productive_websites && p.productive_websites.length > 0)) && (
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, flexWrap: 'wrap', mb: 0.5 }}>
                        <Typography variant="caption" sx={{ fontSize: '0.6rem', color: '#10B981', fontWeight: 700 }}>Focus:</Typography>
                        {p.productive_applications?.slice(0, 4).map((app) => (
                          <Chip key={app} label={app} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(16, 185, 129, 0.06)', color: '#10B981' }} />
                        ))}
                        {p.productive_websites?.slice(0, 4).map((site) => (
                          <Chip key={site} label={site} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(16, 185, 129, 0.06)', color: '#10B981' }} />
                        ))}
                        {(prodAppCount + prodSiteCount) > 8 && (
                          <Typography variant="caption" sx={{ fontSize: '0.58rem', color: '#94A3B8' }}>+{(prodAppCount + prodSiteCount) - 8} more</Typography>
                        )}
                      </Box>
                    )}

                    {/* 🟡 Neutral Previews */}
                    {((p.neutral_applications && p.neutral_applications.length > 0) || (p.neutral_websites && p.neutral_websites.length > 0)) && (
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, flexWrap: 'wrap', mb: 0.5 }}>
                        <Typography variant="caption" sx={{ fontSize: '0.6rem', color: '#F59E0B', fontWeight: 700 }}>Neutral:</Typography>
                        {p.neutral_applications?.slice(0, 4).map((app) => (
                          <Chip key={app} label={app} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(245, 158, 11, 0.06)', color: '#F59E0B' }} />
                        ))}
                        {p.neutral_websites?.slice(0, 4).map((site) => (
                          <Chip key={site} label={site} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(245, 158, 11, 0.06)', color: '#F59E0B' }} />
                        ))}
                        {(neutAppCount + neutSiteCount) > 8 && (
                          <Typography variant="caption" sx={{ fontSize: '0.58rem', color: '#94A3B8' }}>+{(neutAppCount + neutSiteCount) - 8} more</Typography>
                        )}
                      </Box>
                    )}

                    {/* 🔴 Unproductive Previews */}
                    {((unprodAppCount > 0) || (unprodSiteCount > 0)) && (
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, flexWrap: 'wrap', mb: 0.5 }}>
                        <Typography variant="caption" sx={{ fontSize: '0.6rem', color: '#EF4444', fontWeight: 700 }}>Blocked:</Typography>
                        {(p.unproductive_applications?.length ? p.unproductive_applications : p.blacklisted_applications)?.slice(0, 4).map((app) => (
                          <Chip key={app} label={app} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(239, 68, 68, 0.06)', color: '#EF4444' }} />
                        ))}
                        {(p.unproductive_websites?.length ? p.unproductive_websites : p.blacklisted_websites)?.slice(0, 4).map((site) => (
                          <Chip key={site} label={site} size="small" sx={{ height: 16, fontSize: '0.55rem', bgcolor: 'rgba(239, 68, 68, 0.06)', color: '#EF4444' }} />
                        ))}
                        {(unprodAppCount + unprodSiteCount) > 8 && (
                          <Typography variant="caption" sx={{ fontSize: '0.58rem', color: '#94A3B8' }}>+{(unprodAppCount + unprodSiteCount) - 8} more</Typography>
                        )}
                      </Box>
                    )}

                    <Divider sx={{ borderColor: '#F1F5F9', my: 0.75 }} />
                    <Box sx={{ display: 'flex', gap: 1.5, flexWrap: 'wrap' }}>
                      <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>⏱ Interval: {p.screenshot_interval_minutes}m</Typography>
                      <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>💤 Idle Trigger: {p.idle_threshold_seconds / 60}m</Typography>
                      {p.track_input_activity && (
                        <Typography variant="caption" sx={{ fontSize: '0.65rem', color: '#2563EB', fontWeight: 600 }}>
                          ⌨ Typing Count: {p.keyboard_tracked_apps?.length ? p.keyboard_tracked_apps.join(', ') : 'All Apps'}
                        </Typography>
                      )}
                      {p.track_mouse_movement && (
                        <Typography variant="caption" sx={{ fontSize: '0.65rem', color: '#059669', fontWeight: 600 }}>
                          🖱 Mouse Tracking On
                        </Typography>
                      )}
                      {p.detect_mouse_jiggler && (
                        <Typography variant="caption" sx={{ fontSize: '0.65rem', color: '#D97706', fontWeight: 600 }}>
                          🛡 Jiggler Alerts On
                        </Typography>
                      )}
                    </Box>
                  </CardContent>
                </Card>
              );
            })
          )}
        </Grid>
      </Grid>
      )}

      {/* Delete Confirmation Dialog */}
      <Dialog
        open={!!deletePolicyTarget}
        onClose={() => setDeletePolicyTarget(null)}
        maxWidth="xs"
        fullWidth
      >
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', fontSize: '0.9rem' }}>
          Delete Monitoring Policy
        </DialogTitle>
        <DialogContent>
          <DialogContentText sx={{ fontSize: '0.75rem' }}>
            Are you sure you want to delete policy <strong>"{deletePolicyTarget?.name}"</strong>? Any enrolled machines using this policy will revert to organization default rules.
          </DialogContentText>
        </DialogContent>
        <DialogActions sx={{ p: 1.5, pt: 0 }}>
          <Button onClick={() => setDeletePolicyTarget(null)} sx={{ textTransform: 'none', color: '#64748B', fontSize: '0.72rem' }}>
            Cancel
          </Button>
          <Button onClick={confirmDelete} color="error" variant="contained" sx={{ textTransform: 'none', fontWeight: 600, fontSize: '0.72rem' }}>
            Delete
          </Button>
        </DialogActions>
      </Dialog>

      <Snackbar open={!!snack} autoHideDuration={4000} onClose={() => setSnack('')}
        message={snack} />
    </Box>
  );
}

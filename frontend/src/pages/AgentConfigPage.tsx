import React, { useState, useEffect } from 'react';
import {
  Box, Card, CardContent, Typography, TextField, Button, Grid,
  FormControl, InputLabel, Select, MenuItem, FormControlLabel, Switch,
  Alert, CircularProgress, Divider, Chip, Tooltip, IconButton,
  Dialog, DialogTitle, DialogContent, DialogActions, LinearProgress,
  Table, TableBody, TableCell, TableContainer, TableHead, TableRow, Skeleton
} from '@mui/material';
import {
  Build, Download, Email, ContentCopy, CheckCircle,
  CloudDone, Computer, Send, History, Close, Save
} from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';
import {
  getOrganizations, getEnrollmentToken, packageAgent, sendAgentMail, pushAgentUpdate, getAgentUpdateStatus,
  getOrgUsers, getAgentBuildHistory, getLatestAgentBuild, getAgentBuildConfig,
  getAgentDeviceLimit, updateAgentDeviceLimit, getErrorMessage,
  type Organization, type UserAccount, type AgentBuildResult, type AgentUpdateStatusItem
} from '../services/empApi';
import { FormFieldSkeleton } from '../components/Skeletons';

export default function AgentConfigPage() {
  const { user } = useAuth();
  const isSuperAdmin = user?.role === 'SuperAdmin';

  // Organizations
  const [loading, setLoading] = useState(true);
  const [orgs, setOrgs] = useState<Organization[]>([]);
  const [selectedOrgId, setSelectedOrgId] = useState<string>('');
  const [enrollmentToken, setEnrollmentToken] = useState<string>('');
  const [tokenCopied, setTokenCopied] = useState(false);

  // Configuration Fields
  const defaultBackend = window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
    ? `${window.location.protocol}//${window.location.hostname}:8000`
    : window.location.origin;

  const [backendUrl, setBackendUrl] = useState(defaultBackend);
  const [updateInterval, setUpdateInterval] = useState(60);
  const [idleThreshold, setIdleThreshold] = useState(300);
  const [captureScreenshots, setCaptureScreenshots] = useState(true);
  const [screenshotInterval, setScreenshotInterval] = useState(300);
  const [wsBridgePort, setWsBridgePort] = useState(5005);
  const [trackInputActivity, setTrackInputActivity] = useState(false);
  const [keyboardTrackedAppsInput, setKeyboardTrackedAppsInput] = useState('');
  const [trackMouseMovement, setTrackMouseMovement] = useState(false);
  const [detectMouseJiggler, setDetectMouseJiggler] = useState(false);
  const [maxDevicesInput, setMaxDevicesInput] = useState<string>('');
  const [savingLimit, setSavingLimit] = useState(false);
  const [limitFeedback, setLimitFeedback] = useState<{ type: 'success' | 'error'; text: string } | null>(null);
  const [compileBinary, setCompileBinary] = useState(false);
  const [buildMode, setBuildMode] = useState<'debug' | 'release'>('debug');
  const [showLogDialog, setShowLogDialog] = useState(false);

  // Build state
  const [building, setBuilding] = useState(false);
  const [buildStep, setBuildStep] = useState<string>('');
  const [buildResult, setBuildResult] = useState<AgentBuildResult | null>(null);
  const [buildError, setBuildError] = useState('');

  // History state
  const [historyOpen, setHistoryOpen] = useState(false);
  const [buildHistory, setBuildHistory] = useState<AgentBuildResult[]>([]);
  const [loadingHistory, setLoadingHistory] = useState(false);
  const [buildComments, setBuildComments] = useState('');

  // Email dialog state
  const [mailDialogOpen, setMailDialogOpen] = useState(false);
  const [selectedRecipients, setSelectedRecipients] = useState<{ email: string; name?: string }[]>([]);
  const [recipientInput, setRecipientInput] = useState('');
  const [customMessage, setCustomMessage] = useState('');
  const [sendingMail, setSendingMail] = useState(false);
  const [mailSuccess, setMailSuccess] = useState('');
  const [mailError, setMailError] = useState('');

  // Org Users for auto-completion
  const [orgUsers, setOrgUsers] = useState<UserAccount[]>([]);

  useEffect(() => {
    loadOrganizations();
  }, []);

  useEffect(() => {
    if (!selectedOrgId) return;
    let active = true;
    const loadOrgData = async () => {
      setLoading(true);
      await Promise.allSettled([
        loadEnrollmentToken(selectedOrgId),
        loadOrgUsers(),
        loadSavedConfig(selectedOrgId),
        loadDeviceLimitStatus(selectedOrgId),
        loadLatestBuild(selectedOrgId),
      ]);
      if (active) {
        setLoading(false);
      }
    };
    loadOrgData();
    return () => {
      active = false;
    };
  }, [selectedOrgId]);

  const loadDeviceLimitStatus = async (orgId: string) => {
    try {
      setLimitFeedback(null);
      const res = await getAgentDeviceLimit(orgId);
      setMaxDevicesInput(res.data.max_devices != null ? String(res.data.max_devices) : '');
    } catch {
      // Ignore fallback
    }
  };

  const loadSavedConfig = async (orgId: string) => {
    try {
      const res = await getAgentBuildConfig(orgId);
      if (res.data) {
        setBackendUrl(res.data.backend_url);
        setUpdateInterval(res.data.update_interval_seconds);
        setIdleThreshold(res.data.idle_threshold_seconds);
        setCaptureScreenshots(res.data.capture_screenshots);
        setScreenshotInterval(res.data.screenshot_interval_seconds);
        setWsBridgePort(res.data.ws_bridge_port);
        setTrackInputActivity(!!res.data.track_input_activity);
        setKeyboardTrackedAppsInput((res.data.keyboard_tracked_apps || []).join(', '));
        setTrackMouseMovement(!!res.data.track_mouse_movement);
        setDetectMouseJiggler(!!res.data.detect_mouse_jiggler);
        if (res.data.max_devices !== undefined) {
          setMaxDevicesInput(res.data.max_devices != null ? String(res.data.max_devices) : '');
        }
      } else {
        setBackendUrl(defaultBackend);
        setUpdateInterval(60);
        setIdleThreshold(300);
        setCaptureScreenshots(true);
        setScreenshotInterval(300);
        setWsBridgePort(5005);
        setTrackInputActivity(false);
        setKeyboardTrackedAppsInput('');
        setTrackMouseMovement(false);
        setDetectMouseJiggler(false);
      }
    } catch (err) {
      // Fall back to default parameters if no saved config exists
    }
  };

  const loadLatestBuild = async (orgId: string) => {
    try {
      const res = await getLatestAgentBuild(orgId);
      setBuildResult(res.data || null);
    } catch (err) {
      setBuildResult(null);
    }
  };

  const handleOpenHistory = async () => {
    setHistoryOpen(true);
    setLoadingHistory(true);
    try {
      const res = await getAgentBuildHistory(selectedOrgId);
      setBuildHistory(res.data);
    } catch (err) {
      console.error('Failed to load build history', err);
    } finally {
      setLoadingHistory(false);
    }
  };

  const loadOrganizations = async () => {
    setLoading(true);
    try {
      const res = await getOrganizations();
      setOrgs(res.data);
      if (res.data.length > 0) {
        // SuperAdmin can pick; regular Admin defaults to their own org
        const initialOrg = isSuperAdmin
          ? res.data[0].id
          : (res.data.find(o => o.id === user?.organization_id)?.id || res.data[0].id);
        setSelectedOrgId(initialOrg);
      } else {
        setLoading(false);
      }
    } catch (err) {
      console.error('Failed to load organizations', err);
      setLoading(false);
    }
  };

  const loadEnrollmentToken = async (orgId: string) => {
    try {
      const res = await getEnrollmentToken(orgId);
      setEnrollmentToken(res.data.enrollment_token);
    } catch (err) {
      console.error('Failed to fetch enrollment token', err);
    }
  };

  const loadOrgUsers = async () => {
    try {
      const res = await getOrgUsers();
      setOrgUsers(res.data);
    } catch (err) {
      console.error('Failed to load users', err);
    }
  };

  const copyTokenToClipboard = () => {
    if (!enrollmentToken) return;
    navigator.clipboard.writeText(enrollmentToken);
    setTokenCopied(true);
    setTimeout(() => setTokenCopied(false), 2500);
  };

  const parseMaxDevicesValue = (): number | null | 'invalid' => {
    const trimmed = maxDevicesInput.trim();
    if (!trimmed) return null;
    const parsed = Number(trimmed);
    if (!Number.isInteger(parsed) || parsed < 1) {
      return 'invalid';
    }
    return parsed;
  };

  const handleSaveDeviceLimit = async () => {
    if (!isSuperAdmin || !selectedOrgId) return;
    const parsed = parseMaxDevicesValue();
    if (parsed === 'invalid') {
      setLimitFeedback({ type: 'error', text: 'Max devices must be a whole number of at least 1, or leave blank for unlimited.' });
      return;
    }
    setSavingLimit(true);
    setLimitFeedback(null);
    try {
      const res = await updateAgentDeviceLimit({
        organization_id: selectedOrgId,
        max_devices: parsed,
      });
      setMaxDevicesInput(res.data.max_devices != null ? String(res.data.max_devices) : '');
      setLimitFeedback({
        type: 'success',
        text: res.data.max_devices != null
          ? `Device limit saved (${res.data.max_devices} devices max for new builds & org cap).`
          : 'Device limit cleared (unlimited).',
      });
    } catch (err: any) {
      setLimitFeedback({
        type: 'error',
        text: err.response?.data?.detail || 'Failed to update device limit.',
      });
    } finally {
      setSavingLimit(false);
    }
  };

  const handleBuildAgent = async () => {
    setBuilding(true);
    setBuildError('');
    setBuildResult(null);

    try {
      let parsedMaxDevices: number | null | undefined = undefined;
      if (isSuperAdmin) {
        const checked = parseMaxDevicesValue();
        if (checked === 'invalid') {
          setBuildError('Max devices limit must be a whole number >= 1, or leave blank for unlimited.');
          setBuilding(false);
          return;
        }
        parsedMaxDevices = checked;
      }

      setBuildStep('Validating organization enrollment token...');
      await new Promise(r => setTimeout(r, 200));

      if (compileBinary) {
        setBuildStep(`Compiling Rust Agent using Cargo (${buildMode} mode)...`);
      } else {
        setBuildStep('Staging pre-compiled binary into isolated sandbox...');
      }

      const parsedTrackedApps = keyboardTrackedAppsInput
        .split(/[,\n]+/)
        .map(s => s.trim())
        .filter(Boolean);

      const res = await packageAgent({
        organization_id: selectedOrgId,
        backend_url: backendUrl,
        update_interval_seconds: updateInterval,
        idle_threshold_seconds: idleThreshold,
        capture_screenshots: captureScreenshots,
        screenshot_interval_seconds: screenshotInterval,
        ws_bridge_port: wsBridgePort,
        track_input_activity: trackInputActivity,
        keyboard_tracked_apps: parsedTrackedApps,
        track_mouse_movement: trackMouseMovement,
        detect_mouse_jiggler: detectMouseJiggler,
        ...(isSuperAdmin ? { max_devices: parsedMaxDevices } : {}),
        compile_binary: compileBinary,
        build_mode: buildMode,
        comments: buildComments.trim() || undefined,
      });

      setBuildResult(res.data);
      setBuildComments('');
      if (res.data.config_summary?.backend_url) {
        setBackendUrl(res.data.config_summary.backend_url);
      }
      loadDeviceLimitStatus(selectedOrgId);
      setBuildStep('Build completed successfully!');
    } catch (err: any) {
      setBuildError(err.response?.data?.detail || 'Failed to build agent package. Ensure Cargo is available and backend is restarted.');
    } finally {
      setBuilding(false);
    }
  };

  const handleDownload = () => {
    if (!buildResult) return;
    window.location.href = buildResult.download_url;
  };

  const handleDownloadExe = () => {
    if (!buildResult) return;
    const exeUrl = buildResult.exe_download_url || buildResult.download_url.replace('/download/', '/download-exe/');
    window.location.href = exeUrl;
  };

  const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

  const parseRecipientsFromInput = (
    raw: string,
    existing: { email: string; name?: string }[]
  ) => {
    const tokens = raw
      .split(/[\s,;]+/)
      .map(t => t.trim())
      .filter(Boolean);
    const next = [...existing];
    const seen = new Set(existing.map(r => r.email.toLowerCase()));
    const invalid: string[] = [];

    for (const token of tokens) {
      if (!EMAIL_REGEX.test(token)) {
        invalid.push(token);
        continue;
      }
      const key = token.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      const matchedUser = orgUsers.find(u => u.email.toLowerCase() === key);
      next.push({
        email: token,
        name: matchedUser ? `${matchedUser.first_name} ${matchedUser.last_name}`.trim() : undefined,
      });
    }
    return { next, invalid };
  };

  const handleAddRecipientInput = () => {
    if (!recipientInput.trim()) return;
    const { next, invalid } = parseRecipientsFromInput(recipientInput, selectedRecipients);
    setSelectedRecipients(next);
    if (invalid.length > 0) {
      setRecipientInput(invalid.join(', '));
      setMailError(`Invalid email address: ${invalid.join(', ')}`);
    } else {
      setRecipientInput('');
      setMailError('');
    }
  };

  const openSendMailDialog = () => {
    setMailSuccess('');
    setMailError('');
    setMailDialogOpen(true);
  };

  const [pushingUpdate, setPushingUpdate] = useState(false);
  const [pushUpdateMsg, setPushUpdateMsg] = useState<string>('');
  const [updateStatuses, setUpdateStatuses] = useState<AgentUpdateStatusItem[]>([]);

  const handlePushUpdate = async () => {
    setPushingUpdate(true);
    setPushUpdateMsg('');
    setUpdateStatuses([]);
    try {
      const res = await pushAgentUpdate();
      setPushUpdateMsg(res.data.message || `Update sent to ${res.data.notified_count} online device(s).`);
      if (res.data.notified_count > 0) {
        const pollStatus = async (attemptsLeft: number) => {
          try {
            const stRes = await getAgentUpdateStatus();
            const items = stRes.data.items || [];
            setUpdateStatuses(items);
            const allDone = items.length > 0 && items.every((i) => i.status === 'completed' || i.status === 'failed');
            if (!allDone && attemptsLeft > 0) {
              setTimeout(() => pollStatus(attemptsLeft - 1), 2000);
            }
          } catch {
            // ignore transient polling error
          }
        };
        setTimeout(() => pollStatus(15), 1000);
      }
    } catch (err) {
      setPushUpdateMsg(getErrorMessage(err));
    } finally {
      setPushingUpdate(false);
    }
  };

  const handleSendMail = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!buildResult) return;

    let finalRecipients = selectedRecipients;
    if (recipientInput.trim()) {
      const { next, invalid } = parseRecipientsFromInput(recipientInput, selectedRecipients);
      finalRecipients = next;
      setSelectedRecipients(next);
      if (invalid.length > 0) {
        setRecipientInput(invalid.join(', '));
        setMailError(`Invalid email address: ${invalid.join(', ')}`);
        return;
      }
      setRecipientInput('');
    }

    if (finalRecipients.length === 0) {
      setMailError('Please select or add at least one recipient email.');
      return;
    }

    setSendingMail(true);
    setMailSuccess('');
    setMailError('');

    try {
      const res = await sendAgentMail({
        build_id: buildResult.build_id,
        recipients: finalRecipients,
        custom_message: customMessage || undefined,
      });

      if (res.data.status === 'partial') {
        setMailError(res.data.message);
      } else {
        setMailSuccess(res.data.message || 'Email sent successfully!');
        setTimeout(() => {
          setMailDialogOpen(false);
          setSelectedRecipients([]);
          setRecipientInput('');
          setCustomMessage('');
        }, 2000);
      }
    } catch (err: any) {
      setMailError(err.response?.data?.detail || 'Failed to send email. Ensure Mail settings are configured in Settings.');
    } finally {
      setSendingMail(false);
    }
  };

  const selectedOrg = orgs.find(o => o.id === selectedOrgId);

  return (
    <Box sx={{ p: 2 }}>
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
            <Build sx={{ fontSize: 26, color: '#2563EB' }} />
            Agent Configuration & Build
          </Typography>
        </Box>
        <Tooltip title="View past builds for this organization">
          <Button
            variant="outlined"
            startIcon={<History />}
            onClick={handleOpenHistory}
            disabled={loading}
            sx={{
              borderColor: '#E2E8F0',
              color: '#334155',
              fontWeight: 600,
              '&:hover': { borderColor: '#CBD5E1', bgcolor: '#F8FAFC' }
            }}
          >
            Build History
          </Button>
        </Tooltip>
      </Box>

      {loading ? (
        <Grid container spacing={3}>
          <Grid size={{ xs: 12, md: 7 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Skeleton variant="text" width={220} height={28} sx={{ mb: 2.5 }} />
                <FormFieldSkeleton />
                <FormFieldSkeleton />
                <FormFieldSkeleton height={72} />
                <FormFieldSkeleton height={90} />
                <FormFieldSkeleton height={90} sx={{ mb: 0 }} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 5 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Skeleton variant="text" width={180} height={28} sx={{ mb: 2 }} />
                <FormFieldSkeleton height={44} />
                <Skeleton variant="rounded" width="100%" height={140} />
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      ) : (
      <Grid container spacing={3}>
        {/* Left Column: Organization & Config */}
        <Grid size={{ xs: 12, md: 7 }}>
          <Card sx={{ mb: 3 }}>
            <CardContent sx={{ p: 3 }}>
              <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 2 }}>
                1. Target Organization & Enrollment
              </Typography>

              <Grid container spacing={2}>
                <Grid size={{ xs: 12 }}>
                  <FormControl fullWidth size="small">
                    <InputLabel>Select Organization</InputLabel>
                    <Select
                      label="Select Organization"
                      value={selectedOrgId}
                      disabled={!isSuperAdmin && orgs.length <= 1}
                      onChange={(e) => setSelectedOrgId(e.target.value)}
                    >
                      {orgs.map(org => (
                        <MenuItem key={org.id} value={org.id}>
                          {org.name} {org.id === user?.organization_id ? '(Your Organization)' : ''}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                </Grid>

                <Grid size={{ xs: 12 }}>
                  <Box sx={{ bgcolor: '#F8FAFC', border: '1px solid #E2E8F0', borderRadius: 2, p: 2 }}>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 1 }}>
                      <Typography variant="caption" sx={{ fontWeight: 700, color: '#0F172A', textTransform: 'uppercase' }}>
                        Active Organization Enrollment Token
                      </Typography>
                      <Tooltip title={tokenCopied ? "Copied!" : "Copy Token"}>
                        <Button
                          size="small"
                          startIcon={tokenCopied ? <CheckCircle color="success" sx={{ fontSize: 16 }} /> : <ContentCopy sx={{ fontSize: 16 }} />}
                          onClick={copyTokenToClipboard}
                          sx={{ fontSize: '0.7rem', py: 0.25 }}
                        >
                          {tokenCopied ? 'Copied' : 'Copy'}
                        </Button>
                      </Tooltip>
                    </Box>
                    <Typography
                      variant="body2"
                      sx={{
                        fontFamily: 'monospace',
                        fontSize: '0.72rem',
                        wordBreak: 'break-all',
                        color: 'text.secondary',
                        bgcolor: '#ffffff',
                        p: 1,
                        borderRadius: 1,
                        border: '1px solid rgba(0,0,0,0.06)'
                      }}
                    >
                      {enrollmentToken || 'Fetching token...'}
                    </Typography>
                    <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mt: 1, fontSize: '0.68rem' }}>
                      Endpoints using this token will automatically join <strong>{selectedOrg?.name || 'this organization'}</strong>.
                    </Typography>
                  </Box>
                </Grid>
              </Grid>

              <Divider sx={{ my: 3 }} />

              <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 2 }}>
                2. Agent Runtime Parameters
              </Typography>

              <Grid container spacing={2}>
                <Grid size={{ xs: 12 }}>
                  <TextField
                    label="Backend Server URL"
                    fullWidth
                    required
                    helperText={
                      !backendUrl.match(/:\d+$/) && !backendUrl.startsWith('https://')
                        ? '⚠️ If running locally or on LAN, ensure you include the port (e.g. http://192.168.1.107:8000)'
                        : 'The public or LAN URL that endpoints will connect to.'
                    }
                    value={backendUrl}
                    onChange={(e) => setBackendUrl(e.target.value)}
                  />
                </Grid>

                <Grid size={{ xs: 12, sm: 6 }}>
                  <TextField
                    label="Log Sync Interval (seconds)"
                    type="number"
                    fullWidth
                    helperText="How often cached activity is uploaded to server."
                    value={updateInterval}
                    onChange={(e) => setUpdateInterval(parseInt(e.target.value) || 60)}
                  />
                </Grid>

                <Grid size={{ xs: 12, sm: 6 }}>
                  <TextField
                    label="Inactivity Threshold (seconds)"
                    type="number"
                    fullWidth
                    helperText="Inactivity time before user is marked idle (default: 300s = 5m)."
                    value={idleThreshold}
                    onChange={(e) => setIdleThreshold(parseInt(e.target.value) || 300)}
                  />
                </Grid>

                <Grid size={{ xs: 12, sm: 6 }}>
                  <FormControlLabel
                    control={
                      <Switch
                        checked={captureScreenshots}
                        onChange={(e) => setCaptureScreenshots(e.target.checked)}
                        color="primary"
                      />
                    }
                    label={
                      <Typography sx={{ fontSize: '0.8rem', fontWeight: 600 }}>
                        Enable Endpoint Screenshots
                      </Typography>
                    }
                  />
                </Grid>

                <Grid size={{ xs: 12, sm: 6 }}>
                  <TextField
                    label="Screenshot Interval (seconds)"
                    type="number"
                    fullWidth
                    disabled={!captureScreenshots}
                    helperText="Frequency of screen capture (default: 300s = 5m)."
                    value={screenshotInterval}
                    onChange={(e) => setScreenshotInterval(parseInt(e.target.value) || 300)}
                  />
                </Grid>

                <Grid size={{ xs: 12, sm: 6 }}>
                  <TextField
                    label="Browser WebSocket Port"
                    type="number"
                    fullWidth
                    helperText="Local port for Chrome Extension communication."
                    value={wsBridgePort}
                    onChange={(e) => setWsBridgePort(parseInt(e.target.value) || 5005)}
                  />
                </Grid>

                <Grid size={{ xs: 12 }}>
                  <Box sx={{ mt: 1, p: 2, bgcolor: '#F8FAFC', borderRadius: 2, border: '1px solid #E2E8F0' }}>
                    <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A', mb: 1.5 }}>
                      Device Installation Limit
                    </Typography>

                    {limitFeedback && (
                      <Alert severity={limitFeedback.type} sx={{ mb: 1.5, py: 0.25, fontSize: '0.75rem' }}>
                        {limitFeedback.text}
                      </Alert>
                    )}

                    <Box sx={{ display: 'flex', gap: 1.5, alignItems: 'center' }}>
                      <TextField
                        label="Max Allowed Devices"
                        type="number"
                        size="small"
                        fullWidth
                        disabled={!isSuperAdmin}
                        placeholder="Leave blank for unlimited"
                        slotProps={{ htmlInput: { min: 1, step: 1 } }}
                        value={maxDevicesInput}
                        onChange={(e) => setMaxDevicesInput(e.target.value)}
                        sx={{ bgcolor: isSuperAdmin ? '#FFFFFF' : '#F1F5F9' }}
                      />
                      {isSuperAdmin && (
                        <Button
                          variant="outlined"
                          size="small"
                          disabled={savingLimit || !selectedOrgId}
                          onClick={handleSaveDeviceLimit}
                          startIcon={savingLimit ? <CircularProgress size={14} /> : <Save sx={{ fontSize: 16 }} />}
                          sx={{ px: 1.5, py: 0.6, minWidth: 0, flexShrink: 0, fontSize: '0.75rem', fontWeight: 600, whiteSpace: 'nowrap' }}
                        >
                          Save Limit
                        </Button>
                      )}
                    </Box>
                  </Box>
                </Grid>

                <Grid size={{ xs: 12 }}>
                  <Box sx={{ mt: 1, p: 2, bgcolor: '#F8FAFC', borderRadius: 2, border: '1px solid #E2E8F0' }}>
                    <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A', mb: 1 }}>
                      Input Activity & Anti-Idle Telemetry
                    </Typography>

                    <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1 }}>
                      <Box>
                        <FormControlLabel
                          control={
                            <Switch
                              checked={trackInputActivity}
                              onChange={(e) => setTrackInputActivity(e.target.checked)}
                              color="primary"
                              size="small"
                            />
                          }
                          label={
                            <Typography sx={{ fontSize: '0.8rem', fontWeight: 600 }}>
                              Enable Keyboard Activity Counting
                            </Typography>
                          }
                        />
                        <Typography variant="caption" color="text.secondary" sx={{ display: 'block', ml: 4, mt: -0.5, fontSize: '0.7rem' }}>
                          Records keystroke counts & active typing seconds only — typed text and passwords are never captured.
                        </Typography>
                      </Box>

                      {trackInputActivity && (
                        <TextField
                          label="Specific Applications for Keyboard Count (Optional)"
                          fullWidth
                          size="small"
                          placeholder="e.g. Code.exe, chrome.exe, WINWORD.EXE"
                          helperText="Leave blank to count typing across all applications, or list comma-separated apps."
                          value={keyboardTrackedAppsInput}
                          onChange={(e) => setKeyboardTrackedAppsInput(e.target.value)}
                          sx={{ mt: 0.5, bgcolor: '#FFFFFF' }}
                        />
                      )}

                      <FormControlLabel
                        control={
                          <Switch
                            checked={trackMouseMovement}
                            onChange={(e) => setTrackMouseMovement(e.target.checked)}
                            color="primary"
                            size="small"
                          />
                        }
                        label={
                          <Typography sx={{ fontSize: '0.8rem', fontWeight: 600 }}>
                            Enable Mouse Movement & Click Tracking
                          </Typography>
                        }
                      />

                      <FormControlLabel
                        control={
                          <Switch
                            checked={detectMouseJiggler}
                            onChange={(e) => setDetectMouseJiggler(e.target.checked)}
                            color="primary"
                            size="small"
                          />
                        }
                        label={
                          <Typography sx={{ fontSize: '0.8rem', fontWeight: 600 }}>
                            Enable Mouse-Jiggler Detection Alerts
                          </Typography>
                        }
                      />
                    </Box>
                  </Box>
                </Grid>
              </Grid>
            </CardContent>
          </Card>
        </Grid>

        {/* Right Column: Build, Package & Distribute */}
        <Grid size={{ xs: 12, md: 5 }}>
          <Card sx={{ height: '100%', display: 'flex', flexDirection: 'column' }}>
            <CardContent sx={{ p: 3, flex: 1 }}>
              <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 2.5 }}>
                3. Build & Package Agent
              </Typography>

              <Box sx={{ mb: 2.5, p: 2, bgcolor: '#F8FAFC', borderRadius: 2, border: '1px solid #E2E8F0' }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 700, color: '#0F172A', mb: 1.5 }}>
                  Compiler & Packaging Options
                </Typography>
                <Grid container spacing={1.5}>
                  <Grid size={{ xs: 12 }}>
                    <FormControlLabel
                      control={
                        <Switch
                          checked={compileBinary}
                          onChange={(e) => setCompileBinary(e.target.checked)}
                          color="primary"
                        />
                      }
                      label={
                        <Typography sx={{ fontSize: '0.78rem', fontWeight: 600 }}>
                          Recompile Rust Agent from source (Optional, defaults to pre-compiled binary)
                        </Typography>
                      }
                    />
                  </Grid>

                  {compileBinary && (
                    <Grid size={{ xs: 12 }}>
                      <FormControl fullWidth size="small">
                        <InputLabel>Build Profile</InputLabel>
                        <Select
                          label="Build Profile"
                          value={buildMode}
                          onChange={(e) => setBuildMode(e.target.value as 'debug' | 'release')}
                        >
                          <MenuItem value="debug">Fast Incremental (Debug - Faster Build)</MenuItem>
                          <MenuItem value="release">Optimized Production (Release - Smallest binary)</MenuItem>
                        </Select>
                      </FormControl>
                    </Grid>
                  )}
                </Grid>
              </Box>

              {buildError && <Alert severity="error" sx={{ mb: 2 }}>{buildError}</Alert>}

              {building && (
                <Box sx={{ my: 3, p: 2, bgcolor: '#EFF6FF', border: '1px solid #DBEAFE', borderRadius: 2 }}>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#2563EB', mb: 1 }}>
                    {buildStep}
                  </Typography>
                  <LinearProgress sx={{ borderRadius: 1 }} />
                </Box>
              )}

              <TextField
                fullWidth
                size="small"
                label="Build Comments"
                placeholder="e.g. Fixed idle grace period & Windows updater"
                value={buildComments}
                onChange={(e) => setBuildComments(e.target.value)}
                disabled={building}
                sx={{ mb: 2 }}
              />

              <Button
                variant="contained"
                fullWidth
                size="large"
                disabled={building || !selectedOrgId}
                onClick={handleBuildAgent}
                startIcon={building ? <CircularProgress size={20} color="inherit" /> : <Build />}
                sx={{ py: 1.5, mb: 3, fontWeight: 700 }}
              >
                {building ? 'Building Agent Package...' : 'Build Agent Package'}
              </Button>

              {buildResult && (
                <Box sx={{ border: '1px solid rgba(16, 185, 129, 0.3)', bgcolor: 'rgba(16, 185, 129, 0.04)', borderRadius: 2, p: 2.5 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1.5 }}>
                    <CloudDone color="success" sx={{ fontSize: 24 }} />
                    <Typography variant="subtitle1" sx={{ fontWeight: 700, color: '#059669' }}>
                      Agent Package Ready
                    </Typography>
                  </Box>

                  <Typography variant="body2" sx={{ fontSize: '0.75rem', mb: 0.5 }}>
                    <strong>Package:</strong> {buildResult.filename}
                  </Typography>
                  <Typography variant="body2" sx={{ fontSize: '0.75rem', mb: 0.5 }}>
                    <strong>Size:</strong> {(buildResult.file_size_bytes / (1024 * 1024)).toFixed(2)} MB
                  </Typography>
                  <Typography variant="body2" sx={{ fontSize: '0.75rem', mb: 0.5 }}>
                    <strong>Organization:</strong> {buildResult.organization_name}
                  </Typography>
                  <Typography variant="body2" sx={{ fontSize: '0.75rem', mb: 2 }}>
                    <strong>Install Quota:</strong>{' '}
                    {buildResult.max_devices != null
                      ? `${buildResult.enrolled_devices ?? 0} / ${buildResult.max_devices} devices used`
                      : `${buildResult.enrolled_devices ?? 0} installed (Unlimited)`}
                  </Typography>

                  {buildResult.was_compiled && (
                    <Box sx={{ mb: 2, display: 'flex', alignItems: 'center', gap: 1 }}>
                      <Chip
                        label="Compiled with Cargo"
                        color="success"
                        size="small"
                        sx={{ fontSize: '0.68rem', fontWeight: 600 }}
                      />
                      {buildResult.build_log && (
                        <Button
                          size="small"
                          variant="text"
                          onClick={() => setShowLogDialog(true)}
                          sx={{ fontSize: '0.68rem', textTransform: 'none', py: 0 }}
                        >
                          View Cargo Output
                        </Button>
                      )}
                    </Box>
                  )}

                  <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                    <Button
                      variant="contained"
                      color="primary"
                      fullWidth
                      size="large"
                      startIcon={<Download />}
                      onClick={handleDownloadExe}
                      sx={{ py: 1.2, fontWeight: 700, fontSize: '0.88rem' }}
                    >
                      Download Standalone Agent (.exe)
                    </Button>
                    <Typography variant="caption" color="text.secondary" sx={{ textAlign: 'center', mt: -0.8, mb: 0.5, fontSize: '0.72rem' }}>
                      Single-file executable: double-click to automatically configure, install, and run in background.
                    </Typography>

                    <Button
                      variant="outlined"
                      color="primary"
                      fullWidth
                      startIcon={<Download />}
                      onClick={handleDownload}
                      sx={{ py: 0.8 }}
                    >
                      Download Agent ZIP (Full Package)
                    </Button>

                    <Button
                      variant="outlined"
                      color="primary"
                      fullWidth
                      startIcon={<Email />}
                      onClick={openSendMailDialog}
                      sx={{ py: 0.8 }}
                    >
                      Send via Email to Employee
                    </Button>

                    <Button
                      variant="contained"
                      color="secondary"
                      fullWidth
                      disabled={pushingUpdate}
                      onClick={handlePushUpdate}
                      sx={{ py: 0.8 }}
                    >
                      {pushingUpdate ? 'Pushing Update...' : 'Update Agent (Online Devices)'}
                    </Button>

                    {pushUpdateMsg && (
                      <Typography variant="caption" color="text.secondary" sx={{ textAlign: 'center', fontSize: '0.75rem' }}>
                        {pushUpdateMsg}
                      </Typography>
                    )}

                    {updateStatuses.length > 0 && (
                      <Box sx={{ mt: 0.5, p: 1, borderRadius: 1.5, bgcolor: '#F8FAFC', border: '1px solid #E2E8F0', display: 'flex', flexDirection: 'column', gap: 0.5 }}>
                        {updateStatuses.map((u) => (
                          <Box key={u.device_id} sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 1 }}>
                            <Typography variant="caption" sx={{ fontWeight: 600 }}>
                              {u.device_name}
                            </Typography>
                            <Chip
                              label={u.status.toUpperCase()}
                              size="small"
                              color={
                                u.status === 'completed'
                                  ? 'success'
                                  : u.status === 'failed'
                                  ? 'error'
                                  : 'info'
                              }
                              sx={{ height: 18, fontSize: '0.62rem', fontWeight: 700 }}
                            />
                          </Box>
                        ))}
                      </Box>
                    )}
                  </Box>
                </Box>
              )}

              {!buildResult && !building && (
                <Box sx={{ p: 2, border: '1px dashed #CBD5E1', borderRadius: 2, textAlign: 'center', bgcolor: '#F8FAFC' }}>
                  <Computer sx={{ fontSize: 40, color: 'text.secondary', opacity: 0.4, mb: 1 }} />
                  <Typography variant="body2" color="text.secondary" sx={{ fontSize: '0.75rem' }}>
                    Click <strong>"Build Agent Package"</strong> to generate the deployable ZIP archive.
                  </Typography>
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>
      </Grid>
      )}

      {/* Send via Email Dialog */}
      <Dialog open={mailDialogOpen} onClose={() => setMailDialogOpen(false)} maxWidth="sm" fullWidth>
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <Email sx={{ color: '#2563EB' }} />
          Send Agent Setup Invitation
        </DialogTitle>
        <Box component="form" onSubmit={handleSendMail}>
          <DialogContent dividers>
            {mailSuccess && <Alert severity="success" sx={{ mb: 2 }}>{mailSuccess}</Alert>}
            {mailError && <Alert severity="error" sx={{ mb: 2 }}>{mailError}</Alert>}

            <Grid container spacing={2}>
              <Grid size={{ xs: 12 }}>
                <Box sx={{ display: 'flex', gap: 1, alignItems: 'flex-start' }}>
                  <TextField
                    label="Add Recipient Email(s)"
                    size="small"
                    fullWidth
                    placeholder="john.doe@company.com, jane.doe@company.com"
                    helperText="Enter one or more comma-separated email addresses and press Enter or Add"
                    value={recipientInput}
                    onChange={(e) => setRecipientInput(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter' || e.key === ',') {
                        e.preventDefault();
                        handleAddRecipientInput();
                      }
                    }}
                  />
                  <Button
                    variant="outlined"
                    size="small"
                    onClick={handleAddRecipientInput}
                    disabled={!recipientInput.trim() || sendingMail}
                    sx={{ height: 40, minWidth: 0, px: 1.75, flexShrink: 0 }}
                  >
                    Add
                  </Button>
                </Box>
              </Grid>

              {selectedRecipients.length > 0 && (
                <Grid size={{ xs: 12 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 0.75 }}>
                    <Typography variant="caption" sx={{ color: '#0F172A', fontWeight: 600 }}>
                      Selected Recipients ({selectedRecipients.length})
                    </Typography>
                    <Button
                      size="small"
                      onClick={() => setSelectedRecipients([])}
                      disabled={sendingMail}
                      sx={{ minWidth: 0, p: 0, fontSize: '0.72rem', textTransform: 'none' }}
                    >
                      Clear all
                    </Button>
                  </Box>
                  <Box
                    sx={{
                      display: 'flex',
                      flexWrap: 'wrap',
                      gap: 0.75,
                      p: 1.25,
                      borderRadius: 1.5,
                      border: '1px solid #E2E8F0',
                      bgcolor: '#F8FAFC',
                      maxHeight: 120,
                      overflowY: 'auto',
                    }}
                  >
                    {selectedRecipients.map((r) => (
                      <Chip
                        key={r.email}
                        label={r.name ? `${r.name} (${r.email})` : r.email}
                        size="small"
                        color="primary"
                        variant="outlined"
                        onDelete={
                          sendingMail
                            ? undefined
                            : () =>
                                setSelectedRecipients(prev =>
                                  prev.filter(item => item.email.toLowerCase() !== r.email.toLowerCase())
                                )
                        }
                        sx={{ fontSize: '0.72rem', bgcolor: '#FFFFFF' }}
                      />
                    ))}
                  </Box>
                </Grid>
              )}

              <Grid size={{ xs: 12 }}>
                <TextField
                  label="Custom Message (Optional)"
                  fullWidth
                  multiline
                  rows={2}
                  placeholder="Add custom notes or instructions for the employees..."
                  value={customMessage}
                  onChange={(e) => setCustomMessage(e.target.value)}
                />
              </Grid>
            </Grid>
          </DialogContent>
          <DialogActions sx={{ p: 2 }}>
            <Button onClick={() => setMailDialogOpen(false)} disabled={sendingMail}>
              Cancel
            </Button>
            <Button
              type="submit"
              variant="contained"
              disabled={sendingMail || (selectedRecipients.length === 0 && !recipientInput.trim())}
              startIcon={sendingMail ? <CircularProgress size={16} color="inherit" /> : <Send />}
            >
              {sendingMail
                ? 'Sending...'
                : selectedRecipients.length > 1
                ? `Send to ${selectedRecipients.length} Recipients`
                : 'Send Setup Email'}
            </Button>
          </DialogActions>
        </Box>
      </Dialog>

      {/* Cargo Build Log Dialog */}
      <Dialog open={showLogDialog} onClose={() => setShowLogDialog(false)} maxWidth="md" fullWidth>
        <DialogTitle sx={{ fontWeight: 700, color: '#0F172A' }}>
          Cargo Compilation Output
        </DialogTitle>
        <DialogContent dividers>
          <Box
            component="pre"
            sx={{
              p: 2,
              bgcolor: '#F8FAFC',
              color: '#0F172A',
              border: '1px solid #E2E8F0',
              borderRadius: 2,
              fontFamily: 'monospace',
              fontSize: '0.72rem',
              overflow: 'auto',
              maxHeight: 400,
              whiteSpace: 'pre-wrap',
            }}
          >
            {buildResult?.build_log || 'No build logs available.'}
          </Box>
        </DialogContent>
        <DialogActions sx={{ p: 2 }}>
          <Button onClick={() => setShowLogDialog(false)} variant="contained">
            Close
          </Button>
        </DialogActions>
      </Dialog>

      {/* Build History Dialog */}
      <Dialog open={historyOpen} onClose={() => setHistoryOpen(false)} maxWidth="md" fullWidth>
        <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
            <History color="primary" />
            <Typography variant="h6" component="div" sx={{ fontWeight: 700, color: '#0F172A' }}>
              Agent Build History
            </Typography>
            <Chip label={buildHistory.length} size="small" color="primary" sx={{ ml: 1, fontWeight: 700 }} />
          </Box>
          <IconButton aria-label="close" onClick={() => setHistoryOpen(false)} sx={{ color: 'text.secondary' }}>
            <Close />
          </IconButton>
        </DialogTitle>
        <DialogContent dividers sx={{ p: 0 }}>
          {loadingHistory ? (
            <Box sx={{ p: 3 }}>
              {[...Array(4)].map((_, i) => (
                <Skeleton key={i} height={50} sx={{ mb: 1, bgcolor: '#F1F5F9' }} />
              ))}
            </Box>
          ) : buildHistory.length === 0 ? (
            <Box sx={{ py: 6, textAlign: 'center' }}>
              <Computer sx={{ fontSize: 48, color: 'text.secondary', opacity: 0.3, mb: 1 }} />
              <Typography color="text.secondary">No build packages found for this organization.</Typography>
            </Box>
          ) : (
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow sx={{ bgcolor: '#F8FAFC' }}>
                    <TableCell sx={{ fontWeight: 700 }}>Build Date & Time</TableCell>
                    <TableCell sx={{ fontWeight: 700 }}>Organization</TableCell>
                    <TableCell sx={{ fontWeight: 700 }}>Package / Size</TableCell>
                    <TableCell sx={{ fontWeight: 700 }}>Install Quota</TableCell>
                    <TableCell sx={{ fontWeight: 700 }}>Comments</TableCell>
                    <TableCell sx={{ fontWeight: 700 }}>Target Server</TableCell>
                    <TableCell sx={{ fontWeight: 700, textAlign: 'center' }}>Actions</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {buildHistory.map((b) => (
                    <TableRow key={b.build_id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {new Date(b.created_at).toLocaleString()}
                        </Typography>
                        <Typography variant="caption" color="text.secondary" sx={{ fontFamily: 'monospace' }}>
                          {b.build_id.slice(0, 8)}…
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2">{b.organization_name}</Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600, color: 'primary.main' }}>
                          {b.filename}
                        </Typography>
                        <Typography variant="caption" color="text.secondary">
                          {(b.file_size_bytes / (1024 * 1024)).toFixed(2)} MB
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Chip
                          size="small"
                          label={
                            b.max_devices != null
                              ? `${b.enrolled_devices ?? 0} / ${b.max_devices}`
                              : `${b.enrolled_devices ?? 0} / ∞`
                          }
                          color={
                            b.max_devices != null && (b.enrolled_devices ?? 0) >= b.max_devices
                              ? 'error'
                              : 'default'
                          }
                          variant="outlined"
                          sx={{ fontSize: '0.72rem', fontWeight: 600 }}
                        />
                      </TableCell>
                      <TableCell sx={{ maxWidth: 220 }}>
                        <Typography variant="body2" color={b.comments ? 'text.primary' : 'text.secondary'} sx={{ fontSize: '0.78rem', wordBreak: 'break-word' }}>
                          {b.comments || '—'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Typography variant="caption" sx={{ fontFamily: 'monospace', display: 'block' }}>
                          {b.config_summary?.backend_url || '—'}
                        </Typography>
                        <Typography variant="caption" color="text.secondary">
                          Interval: {b.config_summary?.screenshot_interval_seconds}s | Idle: {b.config_summary?.idle_threshold_seconds}s
                        </Typography>
                      </TableCell>
                      <TableCell sx={{ textAlign: 'center' }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1 }}>
                          <Button
                            size="small"
                            variant="contained"
                            startIcon={<Download />}
                            onClick={() => {
                              window.location.href = b.download_url;
                            }}
                            sx={{ fontSize: '0.75rem', py: 0.5 }}
                          >
                            Download
                          </Button>
                          <Tooltip title="Send via Email">
                            <IconButton
                              size="small"
                              color="primary"
                              onClick={() => {
                                setBuildResult(b);
                                setHistoryOpen(false);
                                openSendMailDialog();
                              }}
                            >
                              <Email fontSize="small" />
                            </IconButton>
                          </Tooltip>
                        </Box>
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
    </Box>
  );
}

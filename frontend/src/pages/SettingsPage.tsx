import React, { useState, useEffect } from 'react';
import {
  Box, Card, CardContent, Typography, TextField, Button, Grid,
  FormControl, InputLabel, Select, MenuItem, InputAdornment, IconButton,
  Alert, CircularProgress, Tabs, Tab, Chip, Skeleton
} from '@mui/material';
import {
  Email, Save, Send, Visibility, VisibilityOff, Settings as SettingsIcon
} from '@mui/icons-material';
import {
  getMailSettings, updateMailSettings, sendTestEmail,
  getMailTemplates, updateMailTemplates,
  type MailConfig, type MailTemplatesConfig
} from '../services/empApi';
import { FormFieldSkeleton } from '../components/Skeletons';

const DEFAULT_TEMPLATES: MailTemplatesConfig = {
  agent_invitation: {
    subject: '[Action Required] Download SAMPAT Agent (emp-agent.exe) for {org_name}',
    body:
      'Hello {recipient_name},\n\n' +
      'You have been invited to install the SAMPAT Endpoint Agent (emp-agent.exe) for {org_name}.\n\n' +
      '{custom_message}\n\n' +
      'Direct download link:\n{download_link}\n\n' +
      'Quick Installation Steps:\n' +
      '1. Click Download emp-agent.exe above to download the installer executable.\n' +
      '2. Right-click emp-agent.exe and select "Run as administrator" (or double-click to launch).\n' +
      '3. The agent is pre-configured and will automatically install and run in the background.',
  },
  password_reset: {
    subject: '[SAMPAT] Password Reset Verification Code',
    body:
      'Hello {first_name},\n\n' +
      'Use the verification code below to reset your SAMPAT password. This code expires in 2 minutes.\n\n' +
      'Verification Code: {code}\n\n' +
      'If you did not request a password reset, you can safely ignore this email.',
  },
  test_email: {
    subject: '[SAMPAT] SMTP Configuration Test',
    body:
      'Hello,\n\n' +
      'This is a test notification confirming that your SMTP outgoing email server is correctly configured and working.\n\n' +
      'Sent by {sender_email} from SAMPAT.',
  },
};

const TEMPLATE_META: Array<{
  key: keyof MailTemplatesConfig;
  label: string;
  placeholders: string[];
}> = [
  {
    key: 'agent_invitation',
    label: 'Agent Setup Invitation',
    placeholders: ['{recipient_name}', '{org_name}', '{download_link}', '{custom_message}'],
  },
  {
    key: 'password_reset',
    label: 'Password Reset Code',
    placeholders: ['{first_name}', '{code}'],
  },
  {
    key: 'test_email',
    label: 'SMTP Test Email',
    placeholders: ['{sender_email}'],
  },
];

export default function SettingsPage() {
  const [tabValue, setTabValue] = useState(0);

  // Mail config state
  const [mailConfig, setMailConfig] = useState<MailConfig>({
    smtp_host: '',
    smtp_port: 587,
    encryption: 'tls',
    smtp_user: '',
    smtp_password: '',
    has_password: false,
    sender_email: '',
    sender_name: 'SAMPAT',
  });

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [saveSuccess, setSaveSuccess] = useState('');
  const [saveError, setSaveError] = useState('');

  // Test mail state
  const [testEmail, setTestEmail] = useState('');
  const [testing, setTesting] = useState(false);
  const [testSuccess, setTestSuccess] = useState('');
  const [testError, setTestError] = useState('');

  // Editable email templates state
  const [mailTemplates, setMailTemplates] = useState<MailTemplatesConfig>(DEFAULT_TEMPLATES);
  const [activeTemplateIdx, setActiveTemplateIdx] = useState(0);
  const [savingTemplates, setSavingTemplates] = useState(false);
  const [templateSuccess, setTemplateSuccess] = useState('');
  const [templateError, setTemplateError] = useState('');

  useEffect(() => {
    fetchMailSettings();
  }, []);

  const fetchMailSettings = async () => {
    setLoading(true);
    try {
      const [mailRes, tplRes] = await Promise.allSettled([
        getMailSettings(),
        getMailTemplates(),
      ]);
      if (mailRes.status === 'fulfilled') {
        setMailConfig({
          ...mailRes.value.data,
          smtp_password: mailRes.value.data.has_password ? '********' : '',
        });
      } else {
        setSaveError('Failed to load mail settings');
      }
      if (tplRes.status === 'fulfilled' && tplRes.value.data) {
        setMailTemplates(tplRes.value.data);
      }
    } catch (err: any) {
      setSaveError(err.response?.data?.detail || 'Failed to load mail settings');
    } finally {
      setLoading(false);
    }
  };

  const handleSaveMail = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setSaveSuccess('');
    setSaveError('');

    try {
      const res = await updateMailSettings(mailConfig);
      setMailConfig({
        ...res.data,
        smtp_password: res.data.has_password ? '********' : '',
      });
      setSaveSuccess('Mail configuration saved successfully.');
    } catch (err: any) {
      setSaveError(err.response?.data?.detail || 'Failed to save mail settings');
    } finally {
      setSaving(false);
    }
  };

  const handleTestMail = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!testEmail) return;
    setTesting(true);
    setTestSuccess('');
    setTestError('');

    try {
      const res = await sendTestEmail(testEmail);
      setTestSuccess(res.data.message || 'Test email sent successfully!');
    } catch (err: any) {
      setTestError(err.response?.data?.detail || 'Failed to send test email. Check your SMTP settings.');
    } finally {
      setTesting(false);
    }
  };

  const activeTemplateMeta = TEMPLATE_META[activeTemplateIdx] || TEMPLATE_META[0];
  const activeTemplate = mailTemplates[activeTemplateMeta.key];

  const handleSaveTemplates = async (e: React.FormEvent) => {
    e.preventDefault();
    setSavingTemplates(true);
    setTemplateSuccess('');
    setTemplateError('');
    try {
      const res = await updateMailTemplates(mailTemplates);
      setMailTemplates(res.data);
      setTemplateSuccess('Email content templates saved successfully.');
    } catch (err: any) {
      setTemplateError(err.response?.data?.detail || 'Failed to save email templates.');
    } finally {
      setSavingTemplates(false);
    }
  };

  const handleResetActiveTemplate = () => {
    const key = activeTemplateMeta.key;
    setMailTemplates((prev) => ({
      ...prev,
      [key]: { ...DEFAULT_TEMPLATES[key] },
    }));
    setTemplateSuccess('');
    setTemplateError('');
  };

  return (
    <Box sx={{ p: 2 }}>
      {/* Header */}
      <Box sx={{ mb: 2 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <SettingsIcon sx={{ fontSize: 28, color: '#2563EB' }} />
          System Settings
        </Typography>
      </Box>

      {/* Tabs */}
      <Box sx={{ borderBottom: 1, borderColor: 'divider', mb: 3 }}>
        <Tabs value={tabValue} onChange={(_, val) => setTabValue(val)}>
          <Tab
            icon={<Email sx={{ fontSize: 18 }} />}
            iconPosition="start"
            label="Mail Config"
            sx={{ textTransform: 'none', fontWeight: 600, fontSize: '0.8rem' }}
          />
        </Tabs>
      </Box>

      {tabValue === 0 && loading ? (
        <Grid container spacing={3}>
          <Grid size={{ xs: 12, md: 8 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Skeleton variant="text" width={220} height={28} sx={{ mb: 2.5 }} />
                <FormFieldSkeleton />
                <FormFieldSkeleton />
                <FormFieldSkeleton />
                <FormFieldSkeleton height={44} sx={{ mb: 0 }} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12, md: 4 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Skeleton variant="text" width={160} height={28} sx={{ mb: 2 }} />
                <FormFieldSkeleton />
                <FormFieldSkeleton height={42} sx={{ mb: 0 }} />
              </CardContent>
            </Card>
          </Grid>
          <Grid size={{ xs: 12 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Skeleton variant="text" width={210} height={28} sx={{ mb: 2 }} />
                <FormFieldSkeleton />
                <FormFieldSkeleton height={160} sx={{ mb: 0 }} />
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      ) : tabValue === 0 && (
        <Grid container spacing={3}>
          {/* Main SMTP Configuration Card */}
          <Grid size={{ xs: 12, md: 8 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 2.5 }}>
                  Outbound SMTP Mail Server
                </Typography>

                {saveSuccess && <Alert severity="success" sx={{ mb: 2 }}>{saveSuccess}</Alert>}
                {saveError && <Alert severity="error" sx={{ mb: 2 }}>{saveError}</Alert>}

                <Box component="form" onSubmit={handleSaveMail}>
                  <Grid container spacing={2}>
                    <Grid size={{ xs: 12, sm: 8 }}>
                      <TextField
                        label="SMTP Host"
                        fullWidth
                        required
                        placeholder="e.g. smtp.gmail.com or smtp.office365.com"
                        value={mailConfig.smtp_host}
                        onChange={(e) => setMailConfig({ ...mailConfig, smtp_host: e.target.value })}
                      />
                    </Grid>
                    <Grid size={{ xs: 12, sm: 4 }}>
                      <TextField
                        label="SMTP Port"
                        type="number"
                        fullWidth
                        required
                        placeholder="587"
                        value={mailConfig.smtp_port}
                        onChange={(e) => setMailConfig({ ...mailConfig, smtp_port: parseInt(e.target.value) || 587 })}
                      />
                    </Grid>

                    <Grid size={{ xs: 12, sm: 6 }}>
                      <FormControl fullWidth size="small">
                        <InputLabel>Encryption</InputLabel>
                        <Select
                          label="Encryption"
                          value={mailConfig.encryption}
                          onChange={(e) => setMailConfig({ ...mailConfig, encryption: e.target.value })}
                        >
                          <MenuItem value="tls">STARTTLS (Port 587 - Recommended)</MenuItem>
                          <MenuItem value="ssl">SSL / TLS (Port 465)</MenuItem>
                          <MenuItem value="none">None / Unencrypted (Port 25)</MenuItem>
                        </Select>
                      </FormControl>
                    </Grid>

                    <Grid size={{ xs: 12, sm: 6 }}>
                      <TextField
                        label="Sender Display Name"
                        fullWidth
                        placeholder="SAMPAT Admin"
                        value={mailConfig.sender_name}
                        onChange={(e) => setMailConfig({ ...mailConfig, sender_name: e.target.value })}
                      />
                    </Grid>

                    <Grid size={{ xs: 12, sm: 6 }}>
                      <TextField
                        label="Sender / From Email"
                        fullWidth
                        type="email"
                        placeholder="notifications@yourcompany.com"
                        value={mailConfig.sender_email}
                        onChange={(e) => setMailConfig({ ...mailConfig, sender_email: e.target.value })}
                      />
                    </Grid>

                    <Grid size={{ xs: 12, sm: 6 }}>
                      <TextField
                        label="SMTP Username"
                        fullWidth
                        placeholder="Usually your email address"
                        value={mailConfig.smtp_user}
                        onChange={(e) => setMailConfig({ ...mailConfig, smtp_user: e.target.value })}
                      />
                    </Grid>

                    <Grid size={{ xs: 12 }}>
                      <TextField
                        label="SMTP Password / App Password"
                        fullWidth
                        type={showPassword ? 'text' : 'password'}
                        placeholder={mailConfig.has_password ? 'Password saved (enter new to change)' : 'Enter SMTP password'}
                        value={mailConfig.smtp_password}
                        onChange={(e) => setMailConfig({ ...mailConfig, smtp_password: e.target.value })}
                        slotProps={{
                          input: {
                            endAdornment: (
                              <InputAdornment position="end">
                                <IconButton onClick={() => setShowPassword(!showPassword)} edge="end" size="small">
                                  {showPassword ? <VisibilityOff sx={{ fontSize: 18 }} /> : <Visibility sx={{ fontSize: 18 }} />}
                                </IconButton>
                              </InputAdornment>
                            ),
                          }
                        }}
                      />
                    </Grid>
                  </Grid>

                  <Box sx={{ mt: 3, display: 'flex', justifyContent: 'flex-end' }}>
                    <Button
                      type="submit"
                      variant="contained"
                      disabled={saving}
                      startIcon={saving ? <CircularProgress size={16} color="inherit" /> : <Save />}
                      sx={{ px: 3, py: 1 }}
                    >
                      {saving ? 'Saving...' : 'Save Configuration'}
                    </Button>
                  </Box>
                </Box>
              </CardContent>
            </Card>
          </Grid>

          {/* Test Email Card */}
          <Grid size={{ xs: 12, md: 4 }}>
            <Card sx={{ height: '100%' }}>
              <CardContent sx={{ p: 3 }}>
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 2 }}>
                  Test Outbound Email
                </Typography>

                {testSuccess && <Alert severity="success" sx={{ mb: 2 }}>{testSuccess}</Alert>}
                {testError && <Alert severity="error" sx={{ mb: 2 }}>{testError}</Alert>}

                <Box component="form" onSubmit={handleTestMail}>
                  <TextField
                    label="Recipient Test Email"
                    fullWidth
                    type="email"
                    required
                    placeholder="your.email@company.com"
                    value={testEmail}
                    onChange={(e) => setTestEmail(e.target.value)}
                    sx={{ mb: 2 }}
                  />

                  <Button
                    type="submit"
                    variant="outlined"
                    fullWidth
                    disabled={testing || !mailConfig.smtp_host}
                    startIcon={testing ? <CircularProgress size={16} color="inherit" /> : <Send />}
                    sx={{ py: 1 }}
                  >
                    {testing ? 'Sending Test...' : 'Send Test Email'}
                  </Button>
                </Box>
              </CardContent>
            </Card>
          </Grid>

          {/* Email Content Templates (Bottom) */}
          <Grid size={{ xs: 12 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 1, mb: 2 }}>
                  <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A' }}>
                    Email Content Templates
                  </Typography>
                  <Button
                    size="small"
                    variant="text"
                    onClick={handleResetActiveTemplate}
                    disabled={savingTemplates}
                    sx={{ textTransform: 'none', fontWeight: 600 }}
                  >
                    Reset to Default
                  </Button>
                </Box>

                <Box sx={{ borderBottom: 1, borderColor: 'divider', mb: 2.5 }}>
                  <Tabs
                    value={activeTemplateIdx}
                    onChange={(_, val) => {
                      setActiveTemplateIdx(val);
                      setTemplateSuccess('');
                      setTemplateError('');
                    }}
                  >
                    {TEMPLATE_META.map((tpl) => (
                      <Tab
                        key={tpl.key}
                        label={tpl.label}
                        sx={{ textTransform: 'none', fontWeight: 600, fontSize: '0.8rem' }}
                      />
                    ))}
                  </Tabs>
                </Box>

                {templateSuccess && <Alert severity="success" sx={{ mb: 2 }}>{templateSuccess}</Alert>}
                {templateError && <Alert severity="error" sx={{ mb: 2 }}>{templateError}</Alert>}

                <Box component="form" onSubmit={handleSaveTemplates}>
                  <Grid container spacing={2}>
                    <Grid size={{ xs: 12 }}>
                      <TextField
                        label="Email Subject"
                        fullWidth
                        required
                        value={activeTemplate.subject}
                        onChange={(e) =>
                          setMailTemplates((prev) => ({
                            ...prev,
                            [activeTemplateMeta.key]: {
                              ...prev[activeTemplateMeta.key],
                              subject: e.target.value,
                            },
                          }))
                        }
                      />
                    </Grid>

                    <Grid size={{ xs: 12 }}>
                      <TextField
                        label="Email Body Content"
                        fullWidth
                        required
                        multiline
                        rows={7}
                        value={activeTemplate.body}
                        onChange={(e) =>
                          setMailTemplates((prev) => ({
                            ...prev,
                            [activeTemplateMeta.key]: {
                              ...prev[activeTemplateMeta.key],
                              body: e.target.value,
                            },
                          }))
                        }
                      />
                    </Grid>

                    <Grid size={{ xs: 12 }}>
                      <Box sx={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 0.75 }}>
                        <Typography variant="caption" color="text.secondary" sx={{ fontWeight: 600 }}>
                          Available Placeholders:
                        </Typography>
                        {activeTemplateMeta.placeholders.map((ph) => (
                          <Chip
                            key={ph}
                            label={ph}
                            size="small"
                            clickable
                            onClick={() =>
                              setMailTemplates((prev) => ({
                                ...prev,
                                [activeTemplateMeta.key]: {
                                  ...prev[activeTemplateMeta.key],
                                  body: `${prev[activeTemplateMeta.key].body}${prev[activeTemplateMeta.key].body.endsWith('\n') || prev[activeTemplateMeta.key].body === '' ? '' : ' '}${ph}`,
                                },
                              }))
                            }
                            sx={{
                              fontFamily: 'monospace',
                              fontSize: '0.7rem',
                              bgcolor: '#F8FAFC',
                              border: '1px solid #E2E8F0',
                            }}
                          />
                        ))}
                      </Box>
                    </Grid>

                    <Grid size={{ xs: 12 }} sx={{ display: 'flex', justifyContent: 'flex-end', mt: 0.5 }}>
                      <Button
                        type="submit"
                        variant="contained"
                        disabled={savingTemplates}
                        startIcon={savingTemplates ? <CircularProgress size={16} color="inherit" /> : <Save />}
                        sx={{ px: 3, py: 1 }}
                      >
                        {savingTemplates ? 'Saving...' : 'Save Email Content'}
                      </Button>
                    </Grid>
                  </Grid>
                </Box>
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      )}
    </Box>
  );
}

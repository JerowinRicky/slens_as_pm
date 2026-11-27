import React, { useState, useEffect } from 'react';
import {
  Box, Card, CardContent, Typography, TextField, Button, Grid,
  FormControl, InputLabel, Select, MenuItem, InputAdornment, IconButton,
  Alert, CircularProgress, Divider, Tabs, Tab
} from '@mui/material';
import {
  Email, Save, Send, Visibility, VisibilityOff, Settings as SettingsIcon
} from '@mui/icons-material';
import { getMailSettings, updateMailSettings, sendTestEmail, type MailConfig } from '../services/empApi';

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

  useEffect(() => {
    fetchMailSettings();
  }, []);

  const fetchMailSettings = async () => {
    setLoading(true);
    try {
      const res = await getMailSettings();
      setMailConfig({
        ...res.data,
        smtp_password: res.data.has_password ? '********' : '',
      });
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

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', alignItems: 'center', minHeight: 300 }}>
        <CircularProgress size={32} />
      </Box>
    );
  }

  return (
    <Box sx={{ p: 2 }}>
      {/* Header */}
      <Box sx={{ mb: 2 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, color: '#0F172A', display: 'flex', alignItems: 'center', gap: 1 }}>
          <SettingsIcon sx={{ fontSize: 28, color: '#2563EB' }} />
          System Settings
        </Typography>
        <Typography variant="body2" color="text.secondary">
          Manage system configurations, outbound mail services, and integrations.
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

      {tabValue === 0 && (
        <Grid container spacing={3}>
          {/* Main SMTP Configuration Card */}
          <Grid size={{ xs: 12, md: 8 }}>
            <Card>
              <CardContent sx={{ p: 3 }}>
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 0.5 }}>
                  Outbound SMTP Mail Server
                </Typography>
                <Typography variant="body2" color="text.secondary" sx={{ mb: 3 }}>
                  Configure your SMTP credentials to send automated employee agent invitations and alert notifications.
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
                <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', mb: 0.5 }}>
                  Test Outbound Email
                </Typography>
                <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
                  Verify that your SMTP connection, credentials, and firewall settings are properly configured.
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

                <Divider sx={{ my: 3 }} />

                <Box sx={{ bgcolor: '#F8FAFC', border: '1px solid #E2E8F0', p: 1.5, borderRadius: 2 }}>
                  <Typography variant="subtitle2" sx={{ color: '#0F172A', fontWeight: 700, mb: 0.5 }}>
                    Quick SMTP Guide:
                  </Typography>
                  <Typography variant="caption" sx={{ color: 'text.secondary', display: 'block', lineHeight: 1.5 }}>
                    • <strong>Google / Gmail:</strong> Use Host <code>smtp.gmail.com</code>, Port <code>587</code>, STARTTLS, and generate an <em>App Password</em> in Google Account security.
                    <br />
                    • <strong>Microsoft 365:</strong> Use Host <code>smtp.office365.com</code>, Port <code>587</code>, STARTTLS.
                  </Typography>
                </Box>
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      )}
    </Box>
  );
}

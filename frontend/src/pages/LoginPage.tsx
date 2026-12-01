import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Box, Card, CardContent, TextField, Button, Typography,
  InputAdornment, IconButton, Alert, CircularProgress,
} from '@mui/material';
import { Visibility, VisibilityOff, ArrowBack } from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';
import {
  login as apiLogin,
  forgotPassword as apiForgotPassword,
  resetPassword as apiResetPassword,
  getErrorMessage,
} from '../services/empApi';

type AuthView = 'login' | 'forgot' | 'reset';

function formatCountdown(seconds: number): string {
  const mins = Math.floor(seconds / 60);
  const secs = seconds % 60;
  return `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
}

export default function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const [view, setView] = useState<AuthView>('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPass, setShowPass] = useState(false);

  // Forgot / Reset Password state
  const [resetEmail, setResetEmail] = useState('');
  const [resetCode, setResetCode] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmNewPassword, setConfirmNewPassword] = useState('');
  const [showNewPass, setShowNewPass] = useState(false);
  const [showConfirmPass, setShowConfirmPass] = useState(false);
  const [secondsLeft, setSecondsLeft] = useState(0);

  const [error, setError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (view !== 'reset' || secondsLeft <= 0) return;
    const timer = setInterval(() => {
      setSecondsLeft((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(timer);
  }, [view, secondsLeft]);

  const switchView = (next: AuthView) => {
    setError('');
    setSuccessMsg('');
    if (next === 'forgot') {
      setResetEmail(email || resetEmail);
    }
    setView(next);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setSuccessMsg('');
    setLoading(true);
    try {
      const res = await apiLogin(email, password);
      await login(res.data.access_token, res.data.refresh_token);
      navigate('/', { replace: true });
    } catch (err: any) {
      setError(getErrorMessage(err));
    } finally {
      setLoading(false);
    }
  };

  const handleSendResetCode = async (e?: React.FormEvent) => {
    if (e) e.preventDefault();
    setError('');
    setSuccessMsg('');
    if (!resetEmail.trim()) {
      setError('Please enter your email address.');
      return;
    }
    setLoading(true);
    try {
      const res = await apiForgotPassword(resetEmail.trim());
      const ttl = res.data?.expires_in_seconds ?? 120;
      setSecondsLeft(ttl);
      setResetCode('');
      setNewPassword('');
      setConfirmNewPassword('');
      setView('reset');
      setSuccessMsg(res.data?.message || 'Verification code sent to your email. It expires in 2 minutes.');
    } catch (err: any) {
      setError(getErrorMessage(err));
    } finally {
      setLoading(false);
    }
  };

  const handleResetPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setSuccessMsg('');

    if (resetCode.trim().length !== 6) {
      setError('Please enter the 6-digit verification code from your email.');
      return;
    }
    if (newPassword.length < 8) {
      setError('New password must be at least 8 characters.');
      return;
    }
    if (newPassword !== confirmNewPassword) {
      setError('New password and confirmation do not match.');
      return;
    }
    if (secondsLeft <= 0) {
      setError('Verification code has expired. Please request a new code.');
      return;
    }

    setLoading(true);
    try {
      const res = await apiResetPassword({
        email: resetEmail.trim(),
        code: resetCode.trim(),
        new_password: newPassword,
      });
      setEmail(resetEmail.trim());
      setPassword('');
      setResetCode('');
      setNewPassword('');
      setConfirmNewPassword('');
      setSecondsLeft(0);
      setView('login');
      setSuccessMsg(res.data?.message || 'Password reset successfully. You can now sign in.');
    } catch (err: any) {
      setError(getErrorMessage(err));
    } finally {
      setLoading(false);
    }
  };

  return (
    <Box
      sx={{
        minHeight: '100vh',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: '#F8FAFC',
        position: 'relative',
        overflow: 'hidden',
        '&::before': {
          content: '""',
          position: 'absolute',
          width: 700,
          height: 700,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(37, 99, 235, 0.06) 0%, transparent 75%)',
          top: -250,
          left: -250,
        },
        '&::after': {
          content: '""',
          position: 'absolute',
          width: 500,
          height: 500,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(37, 99, 235, 0.04) 0%, transparent 70%)',
          bottom: -150,
          right: -150,
        },
      }}
    >
      <Card
        sx={{
          width: 390,
          zIndex: 1,
          background: '#ffffff',
          border: '1px solid #E2E8F0',
          borderRadius: 3,
          boxShadow: '0 10px 25px -5px rgba(15, 23, 42, 0.06), 0 4px 10px -6px rgba(15, 23, 42, 0.04)',
        }}
      >
        <CardContent sx={{ p: 4 }}>
          {/* Logo & Title */}
          <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', mb: 3, textAlign: 'center' }}>
            <Box
              component="img"
              src="/full_logo.svg"
              alt="Logo"
              sx={{
                width: 150,
                height: 70,
                mb: .5,
                objectFit: 'contain',
                transition: 'transform 0.3s ease',
                '&:hover': {
                  transform: 'scale(1.05)',
                },
              }}
            />
            <Typography variant="caption" color="text.secondary" sx={{ letterSpacing: '0.08em', textTransform: 'uppercase', fontSize: '0.62rem' }}>
              Productivity Monitoring Platform
            </Typography>
          </Box>

          <Box sx={{ mb: 2.5, textAlign: 'center' }}>
            <Typography variant="body2" color="text.secondary">
              {view === 'login' && 'Sign in to access your administration panel.'}
              {view === 'forgot' && 'Enter your account email to receive a 6-digit verification code.'}
              {view === 'reset' && `Enter the 6-digit code sent to ${resetEmail} and set a new password.`}
            </Typography>
          </Box>

          {successMsg && (
            <Alert severity="success" sx={{ mb: 2, borderRadius: 1.5, fontSize: '0.72rem', py: 0.5 }}>
              {successMsg}
            </Alert>
          )}
          {error && (
            <Alert severity="error" sx={{ mb: 2, borderRadius: 1.5, fontSize: '0.72rem', py: 0.5 }}>
              {error}
            </Alert>
          )}

          {view === 'login' && (
            <Box component="form" onSubmit={handleSubmit}>
              <TextField
                id="login-email"
                label="Email address"
                type="email"
                fullWidth
                size="small"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                sx={{ mb: 2 }}
                autoFocus
              />
              <TextField
                id="login-password"
                label="Password"
                type={showPass ? 'text' : 'password'}
                fullWidth
                size="small"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
                sx={{ mb: 1 }}
                slotProps={{
                  input: {
                    endAdornment: (
                      <InputAdornment position="end">
                        <IconButton onClick={() => setShowPass(!showPass)} edge="end" size="small">
                          {showPass ? <VisibilityOff sx={{ fontSize: '1rem' }} /> : <Visibility sx={{ fontSize: '1rem' }} />}
                        </IconButton>
                      </InputAdornment>
                    ),
                  },
                }}
              />

              <Box sx={{ display: 'flex', justifyContent: 'flex-end', mb: 2.5 }}>
                <Button
                  type="button"
                  variant="text"
                  size="small"
                  onClick={() => switchView('forgot')}
                  sx={{ p: 0, minWidth: 'auto', fontSize: '0.72rem', fontWeight: 600 }}
                >
                  Forgot password?
                </Button>
              </Box>

              <Button
                id="login-submit"
                type="submit"
                variant="contained"
                fullWidth
                disabled={loading}
                sx={{
                  height: 38,
                  borderRadius: 2,
                  fontSize: '0.75rem',
                  fontWeight: 700,
                }}
              >
                {loading ? <CircularProgress size={18} color="inherit" /> : 'Sign In'}
              </Button>
            </Box>
          )}

          {view === 'forgot' && (
            <Box component="form" onSubmit={handleSendResetCode}>
              <TextField
                id="forgot-email"
                label="Account Email Address"
                type="email"
                fullWidth
                size="small"
                value={resetEmail}
                onChange={(e) => setResetEmail(e.target.value)}
                required
                sx={{ mb: 2.5 }}
                autoFocus
              />
              <Button
                type="submit"
                variant="contained"
                fullWidth
                disabled={loading}
                sx={{ height: 38, borderRadius: 2, fontSize: '0.75rem', fontWeight: 700, mb: 1.5 }}
              >
                {loading ? <CircularProgress size={18} color="inherit" /> : 'Send Verification Code'}
              </Button>
              <Button
                type="button"
                variant="text"
                fullWidth
                startIcon={<ArrowBack sx={{ fontSize: '0.9rem' }} />}
                onClick={() => switchView('login')}
                sx={{ fontSize: '0.72rem', color: '#64748B' }}
              >
                Back to Sign In
              </Button>
            </Box>
          )}

          {view === 'reset' && (
            <Box component="form" onSubmit={handleResetPassword}>
              <Box
                sx={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  mb: 2,
                  px: 1.5,
                  py: 0.75,
                  borderRadius: 1.5,
                  bgcolor: secondsLeft > 0 ? '#EFF6FF' : '#FEF2F2',
                  border: `1px solid ${secondsLeft > 0 ? '#DBEAFE' : '#FECACA'}`,
                }}
              >
                <Typography
                  variant="caption"
                  sx={{
                    fontWeight: 600,
                    color: secondsLeft > 0 ? '#2563EB' : '#DC2626',
                    fontSize: '0.7rem',
                  }}
                >
                  {secondsLeft > 0
                    ? `Code expires in ${formatCountdown(secondsLeft)}`
                    : 'Verification code expired'}
                </Typography>
                <Button
                  type="button"
                  variant="text"
                  size="small"
                  disabled={loading}
                  onClick={() => handleSendResetCode()}
                  sx={{ p: 0, minWidth: 'auto', fontSize: '0.7rem', fontWeight: 700 }}
                >
                  Resend
                </Button>
              </Box>

              <TextField
                id="reset-code"
                label="6-Digit Verification Code"
                fullWidth
                size="small"
                value={resetCode}
                onChange={(e) => setResetCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                required
                sx={{ mb: 2 }}
                slotProps={{
                  htmlInput: {
                    maxLength: 6,
                    inputMode: 'numeric',
                    style: { letterSpacing: '0.25em', fontWeight: 700, fontFamily: 'monospace' },
                  },
                }}
                autoFocus
              />

              <TextField
                id="reset-new-password"
                label="New Password"
                type={showNewPass ? 'text' : 'password'}
                fullWidth
                size="small"
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                required
                helperText="Minimum 8 characters"
                sx={{ mb: 1.5 }}
                slotProps={{
                  input: {
                    endAdornment: (
                      <InputAdornment position="end">
                        <IconButton onClick={() => setShowNewPass(!showNewPass)} edge="end" size="small">
                          {showNewPass ? <VisibilityOff sx={{ fontSize: '1rem' }} /> : <Visibility sx={{ fontSize: '1rem' }} />}
                        </IconButton>
                      </InputAdornment>
                    ),
                  },
                }}
              />

              <TextField
                id="reset-confirm-password"
                label="Confirm New Password"
                type={showConfirmPass ? 'text' : 'password'}
                fullWidth
                size="small"
                value={confirmNewPassword}
                onChange={(e) => setConfirmNewPassword(e.target.value)}
                required
                error={!!confirmNewPassword && newPassword !== confirmNewPassword}
                helperText={confirmNewPassword && newPassword !== confirmNewPassword ? 'Passwords do not match' : ' '}
                sx={{ mb: 2 }}
                slotProps={{
                  input: {
                    endAdornment: (
                      <InputAdornment position="end">
                        <IconButton onClick={() => setShowConfirmPass(!showConfirmPass)} edge="end" size="small">
                          {showConfirmPass ? <VisibilityOff sx={{ fontSize: '1rem' }} /> : <Visibility sx={{ fontSize: '1rem' }} />}
                        </IconButton>
                      </InputAdornment>
                    ),
                  },
                }}
              />

              <Button
                type="submit"
                variant="contained"
                fullWidth
                disabled={loading || secondsLeft <= 0}
                sx={{ height: 38, borderRadius: 2, fontSize: '0.75rem', fontWeight: 700, mb: 1.5 }}
              >
                {loading ? <CircularProgress size={18} color="inherit" /> : 'Reset Password'}
              </Button>
              <Button
                type="button"
                variant="text"
                fullWidth
                startIcon={<ArrowBack sx={{ fontSize: '0.9rem' }} />}
                onClick={() => switchView('login')}
                sx={{ fontSize: '0.72rem', color: '#64748B' }}
              >
                Back to Sign In
              </Button>
            </Box>
          )}
        </CardContent>
      </Card>
    </Box>
  );
}

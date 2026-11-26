import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Box, Card, CardContent, TextField, Button, Typography,
  InputAdornment, IconButton, Alert, CircularProgress,
} from '@mui/material';
import { Visibility, VisibilityOff } from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';
import { login as apiLogin, getErrorMessage } from '../services/empApi';

export default function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPass, setShowPass] = useState(false);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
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

  return (
    <Box
      sx={{
        minHeight: '100vh',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: 'linear-gradient(135deg, #F8FAFC 0%, #EFF6FF 50%, #F0F4F8 100%)',
        position: 'relative',
        overflow: 'hidden',
        '&::before': {
          content: '""',
          position: 'absolute',
          width: 700,
          height: 700,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(19, 54, 138, 0.08) 0%, transparent 75%)',
          top: -250,
          left: -250,
        },
        '&::after': {
          content: '""',
          position: 'absolute',
          width: 500,
          height: 500,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(19, 54, 138, 0.04) 0%, transparent 70%)',
          bottom: -150,
          right: -150,
        },
      }}
    >
      <Card
        sx={{
          width: 380,
          zIndex: 1,
          backdropFilter: 'blur(20px)',
          background: 'rgba(255, 255, 255, 0.85)',
          border: '1px solid rgba(19, 54, 138, 0.1)',
          borderRadius: 3,
          boxShadow: '0 12px 32px rgba(19, 54, 138, 0.06)',
        }}
      >
        <CardContent sx={{ p: 4 }}>
          {/* Logo & Title */}
          <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', mb: 3, textAlign: 'center' }}>
            <Box
              component="img"
              src="/full_logo.png"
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
            <Typography variant="h5" sx={{ fontWeight: 800, color: '#13368A', mb: 0.25 }}>
              SAMPAT
            </Typography>
            <Typography variant="caption" color="text.secondary" sx={{ letterSpacing: '0.08em', textTransform: 'uppercase', fontSize: '0.62rem' }}>
              Employee Monitoring Platform
            </Typography>
          </Box>

          <Box sx={{ mb: 3, textAlign: 'center' }}>
            {/* <Typography variant="subtitle1" sx={{ mb: 0.25, fontWeight: 700, color: '#13368A' }}>Welcome back</Typography> */}
            <Typography variant="body2" color="text.secondary" sx={{ mb: 2.5 }}>
              Sign in to access your administration panel.
            </Typography>
          </Box>

          {error && <Alert severity="error" sx={{ mb: 2.5, borderRadius: 1.5, fontSize: '0.72rem', py: 0.5 }}>{error}</Alert>}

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
              sx={{ mb: 3 }}
              slotProps={{
                input: {
                  endAdornment: (
                    <InputAdornment position="end">
                      <IconButton onClick={() => setShowPass(!showPass)} edge="end" size="small">
                        {showPass ? <VisibilityOff sx={{ fontSize: '1rem' }} /> : <Visibility sx={{ fontSize: '1rem' }} />}
                      </IconButton>
                    </InputAdornment>
                  ),
                }
              }}
            />
            <Button
              id="login-submit"
              type="submit"
              variant="contained"
              fullWidth
              disabled={loading}
              sx={{
                height: 38,
                borderRadius: 1,
                fontSize: '0.75rem',
                fontWeight: 700,
              }}
            >
              {loading ? <CircularProgress size={18} color="inherit" /> : 'Sign In'}
            </Button>
          </Box>
        </CardContent>
      </Card>
    </Box>
  );
}
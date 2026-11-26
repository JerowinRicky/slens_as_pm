import { useState, type ReactNode } from 'react';
import { useNavigate, useLocation, Link } from 'react-router-dom';
import {
  Drawer, Box, List, ListItemButton,
  ListItemIcon, ListItemText, Avatar, Typography,
  Tooltip, IconButton, Divider,
} from '@mui/material';
import {
  Dashboard, TrendingUp, Devices, Policy, Assessment,
  Logout, ChevronLeft, ChevronRight,
  Warning, CorporateFare, Security, CameraAlt,
  Build, Settings as SettingsIcon, Videocam,
} from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';

const DRAWER_WIDTH = 215;
const MINI_WIDTH = 56;

interface NavItem {
  label: string;
  icon: React.ReactNode;
  path: string;
  /** If set, only users whose role is in this list can see the item */
  roles?: string[];
}

const NAV_ITEMS: NavItem[] = [
  { label: 'Dashboard', icon: <Dashboard fontSize="small" />, path: '/' },
  { label: 'Productivity', icon: <TrendingUp fontSize="small" />, path: '/productivity' },
  { label: 'Devices', icon: <Devices fontSize="small" />, path: '/devices' },
  { label: 'Policies', icon: <Policy fontSize="small" />, path: '/policies' },
  { label: 'Reports', icon: <Assessment fontSize="small" />, path: '/reports' },
  { label: 'Alerts', icon: <Warning fontSize="small" />, path: '/alerts' },
  {
    label: 'Roles',
    icon: <Security fontSize="small" />,
    path: '/roles',
    roles: ['SuperAdmin', 'Admin'],
  },
  {
    label: 'Screenshots',
    icon: <CameraAlt fontSize="small" />,
    path: '/screenshots',
    roles: ['SuperAdmin', 'Admin'],
  },
  {
    label: 'Live View',
    icon: <Videocam fontSize="small" />,
    path: '/live-monitoring',
    roles: ['SuperAdmin', 'Admin'],
  },
  {
    label: 'Organization',
    icon: <CorporateFare fontSize="small" />,
    path: '/organization',
    roles: ['SuperAdmin', 'Admin'],
  },
  {
    label: 'Agent Config',
    icon: <Build fontSize="small" />,
    path: '/agent-config',
    roles: ['SuperAdmin', 'Admin'],
  },
  {
    label: 'Settings',
    icon: <SettingsIcon fontSize="small" />,
    path: '/settings',
    roles: ['SuperAdmin', 'Admin'],
  },
];

const ROLE_BADGE: Record<string, { label: string; color: string }> = {
  SuperAdmin: { label: 'Super Admin', color: '#a78bfa' },
  Admin: { label: 'Admin', color: '#60a5fa' },
  Employee: { label: 'Employee', color: '#34d399' },
};

export default function AppLayout({ children }: { children: ReactNode }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [collapsed, setCollapsed] = useState(false);
  const drawerWidth = collapsed ? MINI_WIDTH : DRAWER_WIDTH;

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const visibleItems = NAV_ITEMS.filter(item =>
    !item.roles || (user?.role && item.roles.includes(user.role))
  );

  const roleBadge = user?.role ? (ROLE_BADGE[user.role] ?? { label: user.role, color: '#94a3b8' }) : null;

  return (
    <Box sx={{ display: 'flex', minHeight: '100vh', bgcolor: 'background.default' }}>
      <Drawer
        variant="permanent"
        sx={{
          width: drawerWidth,
          flexShrink: 0,
          '& .MuiDrawer-paper': {
            width: drawerWidth,
            boxSizing: 'border-box',
            background: '#13368A',
            border: 'none',
            borderRight: '1px solid rgba(255,255,255,0.12)',
            transition: 'width 0.2s ease',
            overflowX: 'hidden',
          },
        }}
      >
        {/* Logo */}
        <Box
          sx={{
            display: 'flex',
            alignItems: 'center',
            gap: 1,
            p: 1.5,
            pb: 1,
            minHeight: 52,
          }}
        >
          {/* Seize Lens Icon */}
          <Box
            component="img"
            src="/slens_icon.png"
            alt="Seize Lens"
            sx={{
              width: 30,
              height: 30,
              objectFit: 'contain',
              flexShrink: 0,
              transform: collapsed ? 'rotate(180deg)' : 'rotate(0deg)',
              transition: 'transform 0.3s ease',
            }}
          />

          {!collapsed && (
            <Box sx={{ minWidth: 0 }}>
              <Typography
                variant="body2"
                sx={{
                  fontWeight: 700,
                  lineHeight: 1.1,
                  color: '#fff',
                  fontSize: '0.8rem',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                SAMPAT
              </Typography>

              {roleBadge && (
                <Typography
                  variant="caption"
                  sx={{
                    fontSize: '0.6rem',
                    color: roleBadge.color,
                    display: 'block',
                    lineHeight: 1,
                    fontWeight: 700,
                  }}
                >
                  {roleBadge.label}
                </Typography>
              )}
            </Box>
          )}
        </Box>

        <Divider sx={{ borderColor: 'rgba(255,255,255,0.12)', mb: 0.5 }} />

        {/* Nav Items */}
        <List sx={{ px: 0.75, flex: 1 }}>
          {visibleItems.map(item => {
            const active = location.pathname === item.path;
            return (
              <Tooltip key={item.path} title={collapsed ? item.label : ''} placement="right">
                <ListItemButton
                  component={Link}
                  to={item.path}
                  sx={{
                    borderRadius: 1,
                    mb: 0.25,
                    py: 0.5,
                    px: collapsed ? 1.25 : 1.5,
                    justifyContent: collapsed ? 'center' : 'flex-start',
                    background: active ? 'rgba(255,255,255,0.15)' : 'transparent',
                    border: active ? '1px solid rgba(255,255,255,0.2)' : '1px solid transparent',
                    '&:hover': { background: 'rgba(255,255,255,0.08)' },
                    '& .MuiListItemIcon-root': {
                      color: active ? '#fff' : 'rgba(255,255,255,0.7)',
                      minWidth: collapsed ? 'auto' : 32,
                    },
                  }}
                >
                  <ListItemIcon>{item.icon}</ListItemIcon>
                  {!collapsed && (
                    <ListItemText
                      primary={
                        <Typography sx={{ fontSize: '0.75rem', fontWeight: active ? 600 : 400, color: active ? '#fff' : 'rgba(255,255,255,0.85)' }}>
                          {item.label}
                        </Typography>
                      }
                    />
                  )}
                </ListItemButton>
              </Tooltip>
            );
          })}
        </List>

        {/* Footer */}
        <Divider sx={{ borderColor: 'rgba(255,255,255,0.12)' }} />
        <Box sx={{ p: 0.75 }}>
          {!collapsed && (
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, p: 0.75, mb: 0.5 }}>
              <Avatar sx={{ width: 26, height: 26, fontSize: '0.7rem', bgcolor: 'primary.light', border: '1px solid rgba(255,255,255,0.3)', color: '#fff' }}>
                {user?.first_name?.[0]}{user?.last_name?.[0]}
              </Avatar>
              <Box sx={{ overflow: 'hidden', flex: 1 }}>
                <Typography variant="body2" sx={{ fontWeight: 600, lineHeight: 1.1, whiteSpace: 'nowrap', color: '#fff', fontSize: '0.72rem' }}>
                  {user?.first_name} {user?.last_name}
                </Typography>
                <Typography variant="caption" sx={{ whiteSpace: 'nowrap', color: 'rgba(255,255,255,0.6)', fontSize: '0.6rem', display: 'block' }}>
                  {user?.email}
                </Typography>
              </Box>
            </Box>
          )}
          <Box sx={{ display: 'flex', gap: 0.25, justifyContent: collapsed ? 'center' : 'flex-end' }}>
            <Tooltip title="Sign out">
              <IconButton onClick={handleLogout} size="small" sx={{ color: 'rgba(255,255,255,0.7)', p: 0.5 }}>
                <Logout sx={{ fontSize: '1rem' }} />
              </IconButton>
            </Tooltip>
            <Tooltip title={collapsed ? 'Expand' : 'Collapse'}>
              <IconButton onClick={() => setCollapsed(!collapsed)} size="small" sx={{ color: 'rgba(255,255,255,0.7)', p: 0.5 }}>
                {collapsed ? <ChevronRight sx={{ fontSize: '1rem' }} /> : <ChevronLeft sx={{ fontSize: '1rem' }} />}
              </IconButton>
            </Tooltip>
          </Box>
        </Box>
      </Drawer>

      <Box component="main" sx={{ flexGrow: 1, p: 2, minHeight: '100vh', overflow: 'auto' }}>
        {children}
      </Box>
    </Box>
  );
}
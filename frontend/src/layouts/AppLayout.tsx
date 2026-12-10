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
  Warning, CorporateFare, CameraAlt,
  Build, Settings as SettingsIcon, Videocam, FolderCopy,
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
  {
    label: 'Policies',
    icon: <Policy fontSize="small" />,
    path: '/policies',
    roles: ['SuperAdmin', 'Admin'],
  },
  { label: 'Reports', icon: <Assessment fontSize="small" />, path: '/reports' },
  {
    label: 'Files Log',
    icon: <FolderCopy fontSize="small" />,
    path: '/files-log',
    roles: ['SuperAdmin', 'Admin'],
  },
  { label: 'Alerts', icon: <Warning fontSize="small" />, path: '/alerts' },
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
  SuperAdmin: { label: 'Super Admin', color: '#7C3AED' },
  Admin: { label: 'Admin', color: '#2563EB' },
  Employee: { label: 'Employee', color: '#059669' },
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

  const roleBadge = user?.role ? (ROLE_BADGE[user.role] ?? { label: user.role, color: '#64748B' }) : null;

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
            background: '#ffffff',
            border: 'none',
            borderRight: '1px solid #E2E8F0',
            transition: 'width 0.2s ease',
            overflowX: 'hidden',
          },
        }}
      >
        {/* Logo */}
        <Box
          sx={{
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 0.4,
            px: collapsed ? 1 : 1.5,
            py: 1.5,
            pb: 1.25,
            minHeight: 54,
          }}
        >
          {collapsed ? (
            <Box
              component="img"
              src="/logo.svg"
              alt="SAMPAT"
              sx={{
                width: 30,
                height: 30,
                objectFit: 'contain',
                flexShrink: 0,
              }}
            />
          ) : (
            <Box
              component="img"
              src="/full_logo.svg"
              alt="SAMPAT"
              sx={{
                height: 30,
                width: 'auto',
                maxWidth: 150,
                objectFit: 'contain',
                display: 'block',
              }}
            />
          )}
        </Box>

        <Divider sx={{ borderColor: '#E2E8F0', mb: 0.75 }} />

        {/* Nav Items */}
        <List sx={{ px: 1, flex: 1 }}>
          {visibleItems.map(item => {
            const active = location.pathname === item.path;
            return (
              <Tooltip key={item.path} title={collapsed ? item.label : ''} placement="right">
                <ListItemButton
                  component={Link}
                  to={item.path}
                  sx={{
                    borderRadius: '10px',
                    mb: 0.4,
                    py: 0.65,
                    px: collapsed ? 1.25 : 1.5,
                    justifyContent: collapsed ? 'center' : 'flex-start',
                    background: active ? '#EFF6FF' : 'transparent',
                    border: active ? '1px solid #DBEAFE' : '1px solid transparent',
                    '&:hover': { background: active ? '#EFF6FF' : '#F8FAFC' },
                    '& .MuiListItemIcon-root': {
                      color: active ? '#2563EB' : '#64748B',
                      minWidth: collapsed ? 'auto' : 32,
                    },
                  }}
                >
                  <ListItemIcon>{item.icon}</ListItemIcon>
                  {!collapsed && (
                    <ListItemText
                      primary={
                        <Typography sx={{ fontSize: '0.78rem', fontWeight: active ? 600 : 500, color: active ? '#2563EB' : '#475569' }}>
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
        <Divider sx={{ borderColor: '#E2E8F0' }} />
        <Box sx={{ p: 0.75 }}>
          {collapsed ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', mb: 0.5 }}>
              <Tooltip title="My Profile" placement="right">
                <Avatar
                  component={Link}
                  to="/profile"
                  sx={{
                    width: 28,
                    height: 28,
                    fontSize: '0.7rem',
                    bgcolor: '#2563EB',
                    color: '#fff',
                    fontWeight: 700,
                    textDecoration: 'none',
                    outline: location.pathname === '/profile' ? '2px solid #93C5FD' : 'none',
                  }}
                >
                  {user?.first_name?.[0]}{user?.last_name?.[0]}
                </Avatar>
              </Tooltip>
            </Box>
          ) : (
            <Box
              component={Link}
              to="/profile"
              sx={{
                display: 'flex',
                alignItems: 'center',
                gap: 1,
                p: 0.75,
                mb: 0.5,
                borderRadius: '10px',
                textDecoration: 'none',
                bgcolor: location.pathname === '/profile' ? '#EFF6FF' : 'transparent',
                border: location.pathname === '/profile' ? '1px solid #DBEAFE' : '1px solid transparent',
                transition: 'background 0.15s ease',
                '&:hover': { bgcolor: location.pathname === '/profile' ? '#EFF6FF' : '#F8FAFC' },
              }}
            >
              <Avatar sx={{ width: 28, height: 28, fontSize: '0.7rem', bgcolor: '#2563EB', color: '#fff', fontWeight: 700 }}>
                {user?.first_name?.[0]}{user?.last_name?.[0]}
              </Avatar>
              <Box sx={{ overflow: 'hidden', flex: 1, minWidth: 0 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.6, minWidth: 0 }}>
                  <Typography
                    variant="body2"
                    sx={{
                      fontWeight: 600,
                      lineHeight: 1.2,
                      whiteSpace: 'nowrap',
                      overflow: 'hidden',
                      textOverflow: 'ellipsis',
                      color: '#0F172A',
                      fontSize: '0.72rem',
                    }}
                  >
                    {user?.first_name} {user?.last_name}
                  </Typography>
                  {roleBadge && (
                    <Box
                      component="span"
                      sx={{
                        fontSize: '0.56rem',
                        fontWeight: 600,
                        lineHeight: 1.2,
                        px: 0.6,
                        py: 0.15,
                        borderRadius: '9999px',
                        bgcolor: `${roleBadge.color}14`,
                        color: roleBadge.color,
                        border: `1px solid ${roleBadge.color}30`,
                        whiteSpace: 'nowrap',
                        flexShrink: 0,
                      }}
                    >
                      {roleBadge.label}
                    </Box>
                  )}
                </Box>
                <Typography variant="caption" sx={{ whiteSpace: 'nowrap', color: '#64748B', fontSize: '0.62rem', display: 'block', overflow: 'hidden', textOverflow: 'ellipsis', mt: 0.15 }}>
                  {user?.email}
                </Typography>
              </Box>
            </Box>
          )}
          <Box sx={{ display: 'flex', gap: 0.25, justifyContent: collapsed ? 'center' : 'flex-end' }}>
            <Tooltip title="Sign out">
              <IconButton onClick={handleLogout} size="small" sx={{ color: '#64748B', p: 0.5, '&:hover': { bgcolor: '#F1F5F9', color: '#0F172A' } }}>
                <Logout sx={{ fontSize: '1rem' }} />
              </IconButton>
            </Tooltip>
            <Tooltip title={collapsed ? 'Expand' : 'Collapse'}>
              <IconButton onClick={() => setCollapsed(!collapsed)} size="small" sx={{ color: '#64748B', p: 0.5, '&:hover': { bgcolor: '#F1F5F9', color: '#0F172A' } }}>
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
import type { ReactNode } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import { ThemeProvider, CssBaseline } from '@mui/material';
import theme from './theme/theme';
import { AuthProvider, useAuth } from './context/AuthContext';
import AuthGuard from './components/AuthGuard';
import AppLayout from './layouts/AppLayout';
import LoginPage from './pages/LoginPage';
import DashboardPage from './pages/DashboardPage';
import ProductivityPage from './pages/ProductivityPage';
import DevicesPage from './pages/DevicesPage';
import PoliciesPage from './pages/PoliciesPage';
import ReportsPage from './pages/ReportsPage';
import AlertsPage from './pages/AlertsPage';
import OrganizationPage from './pages/OrganizationPage';
import ScreenshotsPage from './pages/ScreenshotsPage';
import LiveMonitoringPage from './pages/LiveMonitoringPage';
import DeviceDetailsPage from './pages/DeviceDetailsPage';
import AgentConfigPage from './pages/AgentConfigPage';
import SettingsPage from './pages/SettingsPage';
import ProfilePage from './pages/ProfilePage';
import FilesLogPage from './pages/FilesLogPage';

function AdminRoute({ children }: { children: ReactNode }) {
  const { isAdminOrAbove } = useAuth();
  if (!isAdminOrAbove) {
    return <Navigate to="/" replace />;
  }
  return <>{children}</>;
}

export default function App() {
  return (
    <ThemeProvider theme={theme}>
      <CssBaseline />
      <AuthProvider>
        <Router>
          <Routes>
            {/* Public route */}
            <Route path="/login" element={<LoginPage />} />

            {/* Protected routes wrapped in the AuthGuard + AppLayout */}
            <Route
              path="/*"
              element={
                <AuthGuard>
                  <AppLayout>
                    <Routes>
                      <Route path="/" element={<DashboardPage />} />
                      <Route path="/productivity" element={<ProductivityPage />} />
                      <Route path="/devices" element={<DevicesPage />} />
                      <Route path="/device/:deviceId" element={<DeviceDetailsPage />} />
                      <Route
                        path="/policies"
                        element={
                          <AdminRoute>
                            <PoliciesPage />
                          </AdminRoute>
                        }
                      />
                      <Route path="/reports" element={<ReportsPage />} />
                      <Route path="/files-log" element={<FilesLogPage />} />
                      <Route path="/alerts" element={<AlertsPage />} />
                      <Route path="/organization" element={<OrganizationPage />} />
                      <Route path="/screenshots" element={<ScreenshotsPage />} />
                      <Route path="/live-monitoring" element={<LiveMonitoringPage />} />
                      <Route path="/agent-config" element={<AgentConfigPage />} />
                      <Route path="/settings" element={<SettingsPage />} />
                      <Route path="/profile" element={<ProfilePage />} />
                    </Routes>
                  </AppLayout>
                </AuthGuard>
              }
            />
          </Routes>
        </Router>
      </AuthProvider>
    </ThemeProvider>
  );
}

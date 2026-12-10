import api from './api';
import type { AxiosResponse } from 'axios';

// ─────────────────────────────────────────────
// Type Interfaces
// ─────────────────────────────────────────────

export interface RolePermissions {
  view_devices: boolean;
  approve_devices: boolean;
  block_devices: boolean;
  view_logs: boolean;
  view_screenshots: boolean;
  export_reports: boolean;
  view_alerts: boolean;
  resolve_alerts: boolean;
  view_policies: boolean;
  manage_policies: boolean;
  manage_users: boolean;
  view_audit_logs: boolean;
  [key: string]: boolean;
}

export interface User {
  id: string;
  email: string;
  first_name: string;
  last_name: string;
  role: string;              // 'SuperAdmin' | 'Admin' | 'Employee'
  is_active: boolean;
  organization_id: string;
  organization_name?: string | null;
  team_id?: string | null;
  team_name?: string | null;
  custom_role_id?: string | null;
  custom_role_name?: string | null;
  permissions?: Partial<RolePermissions>;
  created_at?: string;
}

export interface UserSession {
  id: string;
  ip_address?: string | null;
  user_agent?: string | null;
  login_time: string;
  logout_time?: string | null;
}

export interface ProfileUpdatePayload {
  first_name: string;
  last_name: string;
}

export interface ChangePasswordPayload {
  current_password: string;
  new_password: string;
}

export interface ResetPasswordPayload {
  email: string;
  code: string;
  new_password: string;
}

export interface CustomRole {
  id: string;
  organization_id: string;
  name: string;
  description?: string | null;
  permissions: RolePermissions;
  user_count: number;
  created_at: string;
  updated_at: string;
}

export interface CustomRoleCreatePayload {
  name: string;
  description?: string;
  permissions: Partial<RolePermissions>;
}

export interface CustomRoleUpdatePayload {
  name?: string;
  description?: string;
  permissions?: Partial<RolePermissions>;
}

export interface Organization {
  id: string;
  name: string;
  created_at: string;
}

export interface Department {
  id: string;
  organization_id: string;
  name: string;
}

export interface TeamDeviceSummary {
  id: string;
  hostname: string;
  status: string;
  custom_user_name?: string;
  policy_id?: string;
  os_family?: string;
}

export interface Team {
  id: string;
  organization_id?: string;
  department_id?: string;
  policy_id?: string;
  policy_name?: string;
  name: string;
  device_count: number;
  devices: TeamDeviceSummary[];
  created_at?: string;
}

export interface TeamCreatePayload {
  name: string;
  organization_id?: string;
  policy_id?: string;
  device_ids?: string[];
  apply_policy_to_devices?: boolean;
}

export interface TeamUpdatePayload {
  name?: string;
  policy_id?: string;
  device_ids?: string[];
  apply_policy_to_devices?: boolean;
}

export interface UserAccount {
  id: string;
  email: string;
  first_name: string;
  last_name: string;
  role: string;
  is_active: boolean;
  is_deleted?: boolean;
  deleted_at?: string | null;
  organization_id: string;
  organization_name?: string | null;
  team_id?: string | null;
  custom_role_id?: string | null;
  permissions?: Partial<RolePermissions>;
  created_at: string;
}

export interface UserCreatePayload {
  email: string;
  password: string;
  first_name: string;
  last_name: string;
  role?: string;
  organization_id: string;
  team_id?: string;
  custom_role_id?: string;
}

export interface DeviceStatusState {
  is_online?: boolean;
  current_user?: string;
  public_ip?: string;
  cpu_usage_percent?: number;
  ram_usage_percent?: number;
  last_seen_at?: string;
  last_stop_reason?: string | null;
  last_stop_at?: string | null;
}

export const isDeviceOnline = (status?: DeviceStatusState): boolean => {
  if (!status?.is_online) return false;
  if (!status.last_seen_at) return false;
  const lastSeen = new Date(status.last_seen_at).getTime();
  if (isNaN(lastSeen)) return false;
  return (Date.now() - lastSeen) <= 3 * 60 * 1000;
};

export interface Device {
  id: string;
  hostname: string;
  os_family: string;
  os_version: string;
  cpu_model?: string;
  ram_bytes?: number;
  agent_version: string;
  mac_address: string;
  status: 'Approved' | 'Blocked' | 'Pending' | string;
  policy_id?: string;
  team_id?: string;
  team_name?: string;
  status_state?: DeviceStatusState;
  custom_user_name?: string;
  created_at?: string;
  updated_at?: string;
}

export interface Policy {
  id: string;
  organization_id: string;
  name: string;
  capture_screenshots: boolean;
  screenshot_interval_minutes: number;
  screenshot_quality: number;
  idle_threshold_seconds: number;
  blacklisted_websites: string[];
  blacklisted_applications: string[];
  productive_applications?: string[];
  productive_websites?: string[];
  neutral_applications?: string[];
  neutral_websites?: string[];
  unproductive_applications?: string[];
  unproductive_websites?: string[];
  track_input_activity?: boolean;
  keyboard_tracked_apps?: string[];
  track_mouse_movement?: boolean;
  detect_mouse_jiggler?: boolean;
  created_at?: string;
  updated_at?: string;
}

export interface PolicyCreatePayload {
  name: string;
  capture_screenshots?: boolean;
  screenshot_interval_minutes?: number;
  screenshot_quality?: number;
  idle_threshold_seconds?: number;
  blacklisted_websites?: string[];
  blacklisted_applications?: string[];
  productive_applications?: string[];
  productive_websites?: string[];
  neutral_applications?: string[];
  neutral_websites?: string[];
  unproductive_applications?: string[];
  unproductive_websites?: string[];
  track_input_activity?: boolean;
  keyboard_tracked_apps?: string[];
  track_mouse_movement?: boolean;
  detect_mouse_jiggler?: boolean;
}

export interface DiscoveredActivities {
  applications: string[];
  websites: string[];
}

export interface AlertItem {
  id: string;
  device_id: string;
  type: string;
  severity: 'Critical' | 'High' | 'Medium' | 'Low' | string;
  title: string;
  description: string;
  created_at: string;
  resolved: boolean;
  device_hostname?: string;
  device_username?: string;
}

export interface DashboardSummaryData {
  online_devices: number;
  offline_devices: number;
  total_devices: number;
  active_alerts: number;
  devices_online_now: Array<{
    device_id: string;
    hostname: string;
    user: string;
    cpu: number;
    ram: number;
    ip: string;
    last_seen: string;
  }>;
}

export interface ProductivityOverview {
  productive: number;
  neutral: number;
  unproductive: number;
  uncategorized?: number;
  period_hours?: number;
}

export interface ProductivityAnalyticsSummary {
  total_time_seconds: number;
  active_time_seconds: number;
  productive_seconds: number;
  neutral_seconds: number;
  unproductive_seconds: number;
  uncategorized_seconds?: number;
  idle_seconds: number;
  productivity_score: number;
  idle_ratio: number;
  devices_count: number;
  active_users_count: number;
}

export interface HourlyTimelineItem {
  hour: string;
  productive_minutes: number;
  neutral_minutes: number;
  unproductive_minutes: number;
  uncategorized_minutes?: number;
  idle_minutes: number;
  employees_count?: number;
}

export interface CategoryBreakdownItem {
  name: string;
  productivity: string;
  total_seconds: number;
  percentage: number;
}

export interface DeviceProductivityItem {
  device_id: string;
  hostname: string;
  user_name: string;
  team_id?: string | null;
  team_name: string;
  active_seconds: number;
  productive_seconds: number;
  neutral_seconds: number;
  unproductive_seconds: number;
  uncategorized_seconds?: number;
  idle_seconds: number;
  productivity_score: number;
  is_online: boolean;
}

export interface TeamProductivityItem {
  team_id?: string | null;
  team_name: string;
  devices_count: number;
  active_seconds: number;
  productive_seconds: number;
  neutral_seconds: number;
  unproductive_seconds: number;
  uncategorized_seconds?: number;
  idle_seconds: number;
  productivity_score: number;
}

export interface DevicePowerSession {
  status: 'ON' | 'OFF';
  start: string;
  end: string;
  start_time?: string;
  end_time?: string;
  duration_seconds: number;
}

export interface DevicePowerTimeline {
  device_id: string;
  hostname: string;
  user_name: string;
  team_name?: string;
  current_status: 'Online' | 'Offline';
  is_currently_online?: boolean;
  first_on?: string | null;
  last_seen?: string | null;
  first_on_time?: string | null;
  last_seen_time?: string | null;
  total_heartbeats?: number;
  total_on_seconds: number;
  total_off_seconds: number;
  sessions: DevicePowerSession[];
}

export interface ProductivityAnalyticsData {
  summary: ProductivityAnalyticsSummary;
  hourly_timeline: HourlyTimelineItem[];
  categories: CategoryBreakdownItem[];
  top_apps: TopApp[];
  top_sites: TopSite[];
  device_productivity: DeviceProductivityItem[];
  team_productivity: TeamProductivityItem[];
  device_power_sessions?: DevicePowerTimeline[];
  recent_apps?: DeviceAppLog[];
  input_activity?: DeviceInputActivityResponse;
}

export interface TopApp {
  app_name: string;
  category?: string;
  productivity?: string;
  total_seconds: number;
}

export interface TopSite {
  domain: string;
  category?: string;
  productivity?: string;
  total_seconds: number;
}

export interface ReportExport {
  id: string;
  type: string;
  format: 'PDF' | 'Excel' | 'CSV' | string;
  status: 'Completed' | 'Processing' | 'Pending' | 'Failed' | string;
  created_at: string;
  completed_at?: string | null;
  download?: string | null;
}

export interface ReportRequestPayload {
  report_type: string;
  format: string;
  start_date: string;
  end_date: string;
}

export interface DateRange {
  startDate: string; // ISO date string e.g. "2026-08-01"
  endDate: string;   // ISO date string e.g. "2026-08-24"
}

export interface DeviceAppLog {
  id: number;
  device_id?: string;
  hostname?: string;
  user_identity: string;
  app_name: string;
  window_title?: string;
  executable_path?: string;
  start_time: string;
  end_time: string;
  duration_seconds: number;
  productivity_status: string;
  category: string;
}

export interface DeviceBrowserLog {
  id: number;
  user_identity: string;
  browser_name: string;
  url: string;
  domain: string;
  page_title?: string;
  start_time: string;
  end_time: string;
  duration_seconds: number;
  productivity_status: string;
  category: string;
}

export interface AuditLogUser {
  id: string;
  email: string;
  first_name: string;
  last_name: string;
}

export interface AuditLog {
  id: number;
  user_id?: string | null;
  user?: AuditLogUser | null;
  action: string;
  entity_affected?: string | null;
  details?: Record<string, any> | null;
  ip_address?: string | null;
  timestamp: string;
}

// ─────────────────────────────────────────────
// Utility
// ─────────────────────────────────────────────

export const getErrorMessage = (error: any): string => {
  if (!error) return 'An unknown error occurred.';
  if (typeof error === 'string') return error;
  if (error.response?.data?.detail) {
    const detail = error.response.data.detail;
    if (typeof detail === 'string') return detail;
    if (Array.isArray(detail)) return detail.map((d: any) => d.msg || JSON.stringify(d)).join(', ');
    return JSON.stringify(detail);
  }
  if (error.message) return error.message;
  return 'A network or server error occurred.';
};

// ─────────────────────────────────────────────
// Auth APIs
// ─────────────────────────────────────────────

export const login = (email: string, password: string) =>
  api.post<{ access_token: string; refresh_token: string; token_type: string }>('/auth/login', { email, password });

export const refreshTokens = (refresh_token: string) =>
  api.post<{ access_token: string; refresh_token: string }>('/auth/refresh', { refresh_token });

export const logout = (refresh_token: string) =>
  api.post('/auth/logout', { refresh_token });

export const getMe = (): Promise<AxiosResponse<User>> =>
  api.get<User>('/auth/me');

export const updateProfile = (data: ProfileUpdatePayload): Promise<AxiosResponse<User>> =>
  api.patch<User>('/auth/me', data);

export const changePassword = (data: ChangePasswordPayload): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.post<{ status: string; message: string }>('/auth/change-password', data);

export const getMySessions = (): Promise<AxiosResponse<UserSession[]>> =>
  api.get<UserSession[]>('/auth/sessions');

export const forgotPassword = (email: string): Promise<AxiosResponse<{ status: string; message: string; expires_in_seconds: number }>> =>
  api.post<{ status: string; message: string; expires_in_seconds: number }>('/auth/forgot-password', { email });

export const resetPassword = (data: ResetPasswordPayload): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.post<{ status: string; message: string }>('/auth/reset-password', data);

// ─────────────────────────────────────────────
// Organization APIs
// ─────────────────────────────────────────────

export const getOrganizations = (): Promise<AxiosResponse<Organization[]>> =>
  api.get<Organization[]>('/auth/organizations');

export const createOrganization = (name: string): Promise<AxiosResponse<Organization>> =>
  api.post<Organization>('/auth/organizations', { name });

// ─────────────────────────────────────────────
// User APIs
// ─────────────────────────────────────────────

export const getOrgUsers = (): Promise<AxiosResponse<UserAccount[]>> =>
  api.get<UserAccount[]>('/auth/users');

export const registerUser = (payload: UserCreatePayload): Promise<AxiosResponse<UserAccount>> =>
  api.post<UserAccount>('/auth/register', payload);

export const setUserStatus = (userId: string, is_active: boolean): Promise<AxiosResponse<UserAccount>> =>
  api.patch<UserAccount>(`/auth/users/${userId}/status`, { is_active });

export const deleteUser = (userId: string): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.delete<{ status: string; message: string }>(`/auth/users/${userId}`);

export const getDeletedUsers = (): Promise<AxiosResponse<UserAccount[]>> =>
  api.get<UserAccount[]>('/auth/users/history');

// ─────────────────────────────────────────────
// Teams / Device Groups APIs
// ─────────────────────────────────────────────

export const getTeams = (): Promise<AxiosResponse<Team[]>> =>
  api.get<Team[]>('/teams');

export const createTeam = (payload: TeamCreatePayload): Promise<AxiosResponse<Team>> =>
  api.post<Team>('/teams', payload);

export const updateTeam = (id: string, payload: TeamUpdatePayload): Promise<AxiosResponse<Team>> =>
  api.put<Team>(`/teams/${id}`, payload);

export const deleteTeam = (id: string): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.delete(`/teams/${id}`);

export const addDevicesToTeam = (teamId: string, deviceIds: string[]): Promise<AxiosResponse<Team>> =>
  api.post<Team>(`/teams/${teamId}/devices`, { device_ids: deviceIds });

export const removeDeviceFromTeam = (teamId: string, deviceId: string): Promise<AxiosResponse<Team>> =>
  api.delete<Team>(`/teams/${teamId}/devices/${deviceId}`);

export const assignDeviceTeam = (deviceId: string, teamId: string | null): Promise<AxiosResponse<Device>> =>
  api.put<Device>(`/devices/${deviceId}/team`, { team_id: teamId });

// ─────────────────────────────────────────────
// Custom Roles APIs
// ─────────────────────────────────────────────

export const getPermissionCatalogue = (): Promise<AxiosResponse<Record<string, string>>> =>
  api.get<Record<string, string>>('/roles/permissions');

export const getCustomRoles = (): Promise<AxiosResponse<CustomRole[]>> =>
  api.get<CustomRole[]>('/roles/');

export const createCustomRole = (payload: CustomRoleCreatePayload): Promise<AxiosResponse<CustomRole>> =>
  api.post<CustomRole>('/roles/', payload);

export const updateCustomRole = (id: string, payload: CustomRoleUpdatePayload): Promise<AxiosResponse<CustomRole>> =>
  api.put<CustomRole>(`/roles/${id}`, payload);

export const deleteCustomRole = (id: string): Promise<AxiosResponse<void>> =>
  api.delete<void>(`/roles/${id}`);

// ─────────────────────────────────────────────
// Devices APIs
// ─────────────────────────────────────────────

export const getDevices = (): Promise<AxiosResponse<Device[]>> =>
  api.get<Device[]>('/devices');

export const getEnrollmentToken = (orgId?: string): Promise<AxiosResponse<{ enrollment_token: string }>> =>
  api.get<{ enrollment_token: string }>(`/devices/enrollment-token${orgId ? `?org_id=${orgId}` : ''}`);

export const approveDevice = (
  id: string,
  policy_id?: string,
  team_id?: string | null,
  auto_assign_team = true
): Promise<AxiosResponse<Device>> =>
  api.put<Device>(`/devices/${id}/approve`, { policy_id, team_id, auto_assign_team });

export const bulkApproveDevices = (payload: {
  device_ids: string[];
  policy_id?: string | null;
  team_id?: string | null;
  auto_assign_team?: boolean;
}): Promise<AxiosResponse<Device[]>> =>
  api.put<Device[]>('/devices/bulk-approve', {
    auto_assign_team: true,
    ...payload,
  });

export const blockDevice = (id: string): Promise<AxiosResponse<Device>> =>
  api.put<Device>(`/devices/${id}/block`);

export const updateDeviceUserName = (id: string, custom_user_name: string): Promise<AxiosResponse<Device>> =>
  api.put<Device>(`/devices/${id}/user-name`, { custom_user_name });

export const deleteDevice = (id: string): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.delete<{ status: string; message: string }>(`/devices/${id}`);

export const getDeletedDevices = (): Promise<AxiosResponse<Device[]>> =>
  api.get<Device[]>('/devices/history');

export const updateDevicePolicy = (
  id: string,
  policy_id: string | null,
  team_id?: string | null,
  auto_assign_team = true
): Promise<AxiosResponse<Device>> =>
  api.put<Device>(`/devices/${id}/policy`, { policy_id, team_id, auto_assign_team });

// ─────────────────────────────────────────────
// Policies APIs
// ─────────────────────────────────────────────

export const getPolicies = (): Promise<AxiosResponse<Policy[]>> =>
  api.get<Policy[]>('/policies');

export const createPolicy = (payload: PolicyCreatePayload): Promise<AxiosResponse<Policy>> =>
  api.post<Policy>('/policies', payload);

export const updatePolicy = (id: string, payload: Partial<PolicyCreatePayload>): Promise<AxiosResponse<Policy>> =>
  api.put<Policy>(`/policies/${id}`, payload);

export const deletePolicy = (id: string): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.delete<{ status: string; message: string }>(`/policies/${id}`);

export const getDiscoveredActivities = (): Promise<AxiosResponse<DiscoveredActivities>> =>
  api.get<DiscoveredActivities>('/policies/discovered-activities');

// ─────────────────────────────────────────────
// Dashboard APIs
// ─────────────────────────────────────────────

export const getDashboardSummary = (): Promise<AxiosResponse<DashboardSummaryData>> =>
  api.get<DashboardSummaryData>('/dashboard/summary');

export const getProductivity = (hours = 8, dateRange?: DateRange): Promise<AxiosResponse<ProductivityOverview>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange?.startDate) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<ProductivityOverview>(`/dashboard/productivity?${params}`);
};

export const getProductivityAnalytics = (params?: {
  timeframe?: string;
  start_date?: string;
  end_date?: string;
  start_time?: string;
  end_time?: string;
  team_id?: string;
  device_id?: string;
  productivity_filter?: string;
  tz_offset_minutes?: number;
}): Promise<AxiosResponse<ProductivityAnalyticsData>> => {
  const mergedParams = {
    tz_offset_minutes: -new Date().getTimezoneOffset(),
    ...params,
  };
  return api.get<ProductivityAnalyticsData>('/dashboard/productivity-analytics', { params: mergedParams });
};

export const getTopApps = (hours = 8, dateRange?: DateRange): Promise<AxiosResponse<TopApp[]>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange?.startDate) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<TopApp[]>(`/dashboard/top-apps?${params}`);
};

export interface IdleActiveBreakdownItem {
  device_id: string;
  hostname: string;
  display_name: string;
  active_seconds: number;
  idle_seconds: number;
  total_seconds: number;
}

export interface DashboardTeamIdleSummary {
  team_productivity: TeamProductivityItem[];
  idle_active_breakdown: IdleActiveBreakdownItem[];
}

export const getDashboardTeamIdleSummary = (
  hours = 8,
  dateRange?: DateRange
): Promise<AxiosResponse<DashboardTeamIdleSummary>> => {
  const params = new URLSearchParams({
    hours: String(hours),
    tz_offset_minutes: String(-new Date().getTimezoneOffset()),
  });
  if (dateRange?.startDate) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<DashboardTeamIdleSummary>(`/dashboard/team-idle-summary?${params}`);
};

export const getTopSites = (hours = 8, dateRange?: DateRange): Promise<AxiosResponse<TopSite[]>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange?.startDate) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<TopSite[]>(`/dashboard/top-sites?${params}`);
};

export const getAlerts = (resolved = false, user?: string): Promise<AxiosResponse<AlertItem[]>> =>
  api.get<AlertItem[]>(`/dashboard/alerts?resolved=${resolved}${user ? `&user=${encodeURIComponent(user)}` : ''}`);

export const resolveAlert = (id: string): Promise<AxiosResponse<{ status: string }>> =>
  api.put<{ status: string }>(`/dashboard/alerts/${id}/resolve`);

export const resolveAllAlerts = (user?: string): Promise<AxiosResponse<{ status: string; resolved_count: number }>> =>
  api.put<{ status: string; resolved_count: number }>(`/dashboard/alerts/resolve-all${user ? `?user=${encodeURIComponent(user)}` : ''}`);

// ─────────────────────────────────────────────
// Reports APIs
// ─────────────────────────────────────────────

export const requestReport = (payload: ReportRequestPayload) =>
  api.post('/reports/export', payload);

export const getReports = (): Promise<AxiosResponse<ReportExport[]>> =>
  api.get<ReportExport[]>('/reports/');

export const getReportStatus = (id: string) =>
  api.get(`/reports/${id}`);

// ─────────────────────────────────────────────
// Single Device APIs
// ─────────────────────────────────────────────

export const getDevice = (id: string): Promise<AxiosResponse<Device>> =>
  api.get<Device>(`/devices/${id}`);

export const getDeviceTopApps = (id: string, hours = 24, dateRange?: DateRange): Promise<AxiosResponse<TopApp[]>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange) {
    params.set('start_date', dateRange.startDate);
    params.set('end_date', dateRange.endDate);
  }
  return api.get<TopApp[]>(`/devices/${id}/top-apps?${params}`);
};

export const getDeviceTopSites = (id: string, hours = 24, dateRange?: DateRange): Promise<AxiosResponse<TopSite[]>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange) {
    params.set('start_date', dateRange.startDate);
    params.set('end_date', dateRange.endDate);
  }
  return api.get<TopSite[]>(`/devices/${id}/top-sites?${params}`);
};
export const getDeviceRecentApps = (id: string, limit = 50): Promise<AxiosResponse<DeviceAppLog[]>> =>
  api.get<DeviceAppLog[]>(`/devices/${id}/recent-apps?limit=${limit}`);

export const getDeviceRecentSites = (id: string, limit = 50): Promise<AxiosResponse<DeviceBrowserLog[]>> =>
  api.get<DeviceBrowserLog[]>(`/devices/${id}/recent-sites?limit=${limit}`);

export interface DeviceInputActivitySummary {
  total_keystrokes: number;
  active_typing_seconds: number;
  total_mouse_distance_px: number;
  mouse_active_seconds: number;
  total_mouse_clicks: number;
  jiggler_events: number;
}

export interface DeviceInputAppSummary {
  app_name: string;
  duration_seconds: number;
  keystroke_count: number;
  active_typing_seconds: number;
  mouse_distance_px: number;
  mouse_active_seconds: number;
  mouse_clicks: number;
  jiggler_events: number;
}

export interface DeviceInputRecentLog {
  id: number;
  device_id?: string;
  hostname?: string;
  user_identity: string;
  app_name: string;
  window_title?: string | null;
  start_time: string;
  end_time: string;
  duration_seconds: number;
  keystroke_count: number;
  active_typing_seconds: number;
  mouse_distance_px: number;
  mouse_active_seconds: number;
  mouse_clicks: number;
  jiggler_suspected: boolean;
}

export interface DeviceInputActivityResponse {
  summary: DeviceInputActivitySummary;
  by_app: DeviceInputAppSummary[];
  recent: DeviceInputRecentLog[];
}

export const getDeviceInputActivity = (
  id: string,
  hours = 24,
  dateRange?: DateRange
): Promise<AxiosResponse<DeviceInputActivityResponse>> => {
  const params = new URLSearchParams({ hours: String(hours) });
  if (dateRange) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<DeviceInputActivityResponse>(`/devices/${id}/input-activity?${params}`);
};

export interface DeviceHeartbeatRecord {
  id: number;
  timestamp: string;
  cpu_usage?: number | null;
  ram_usage?: number | null;
  disk_usage?: number | null;
  active_user?: string | null;
  network_ip?: string | null;
}

export interface DeviceHeartbeatsSummary {
  total_heartbeats: number;
  first_on?: string | null;
  last_seen?: string | null;
  first_on_time?: string | null;
  last_seen_time?: string | null;
  total_on_seconds: number;
  total_off_seconds: number;
  sessions: DevicePowerSession[];
}

export interface DeviceHeartbeatsResponse {
  summary: DeviceHeartbeatsSummary;
  today_summary: DeviceHeartbeatsSummary;
  recent: DeviceHeartbeatRecord[];
}

export const getDeviceHeartbeats = (
  id: string,
  hours = 24,
  dateRange?: DateRange,
  limit = 200
): Promise<AxiosResponse<DeviceHeartbeatsResponse>> => {
  const params = new URLSearchParams({
    hours: String(hours),
    limit: String(limit),
    tz_offset_minutes: String(-new Date().getTimezoneOffset()),
  });
  if (dateRange?.startDate) {
    params.set('start_date', dateRange.startDate);
    if (dateRange.endDate) params.set('end_date', dateRange.endDate);
  }
  return api.get<DeviceHeartbeatsResponse>(`/devices/${id}/heartbeats?${params}`);
};

export const getDeviceAlerts = (id: string, limit = 50): Promise<AxiosResponse<AlertItem[]>> =>
  api.get<AlertItem[]>(`/devices/${id}/alerts?limit=${limit}`);

// ─────────────────────────────────────────────
// Audit Log APIs
// ─────────────────────────────────────────────

export const getAuditLogs = (skip = 0, limit = 100): Promise<AxiosResponse<AuditLog[]>> =>
  api.get<AuditLog[]>(`/audit?skip=${skip}&limit=${limit}`);

// ─────────────────────────────────────────────
// Mail Settings & Agent Build APIs
// ─────────────────────────────────────────────

export interface MailConfig {
  smtp_host: string;
  smtp_port: number;
  encryption: string;
  smtp_user: string;
  has_password?: boolean;
  smtp_password?: string;
  sender_email: string;
  sender_name: string;
}

export interface AgentBuildConfig {
  organization_id?: string;
  backend_url: string;
  update_interval_seconds: number;
  idle_threshold_seconds: number;
  capture_screenshots: boolean;
  screenshot_interval_seconds: number;
  ws_bridge_port: number;
  track_input_activity?: boolean;
  keyboard_tracked_apps?: string[];
  track_mouse_movement?: boolean;
  detect_mouse_jiggler?: boolean;
  max_devices?: number | null;
  compile_binary?: boolean;
  build_mode?: 'debug' | 'release';
  comments?: string;
}

export interface AgentBuildResult {
  build_id: string;
  organization_id: string;
  organization_name: string;
  filename: string;
  file_size_bytes: number;
  download_url: string;
  exe_download_url?: string;
  created_at: string;
  max_devices?: number | null;
  enrolled_devices?: number;
  comments?: string | null;
  was_compiled?: boolean;
  build_log?: string | null;
  config_summary: {
    backend_url: string;
    enrollment_token_preview: string;
    capture_screenshots: boolean;
    screenshot_interval_seconds: number;
    idle_threshold_seconds: number;
    max_devices?: number | null;
  };
}

export interface SavedAgentConfig {
  organization_id: string;
  backend_url: string;
  update_interval_seconds: number;
  idle_threshold_seconds: number;
  capture_screenshots: boolean;
  screenshot_interval_seconds: number;
  ws_bridge_port: number;
  track_input_activity: boolean;
  keyboard_tracked_apps: string[];
  track_mouse_movement: boolean;
  detect_mouse_jiggler: boolean;
  max_devices?: number | null;
  active_devices_count?: number;
  updated_at: string;
}

export interface DeviceLimitStatus {
  organization_id: string;
  max_devices: number | null;
  active_devices_count: number;
}

export interface MailRecipientPayload {
  email: string;
  name?: string;
}

export interface SendAgentMailPayload {
  build_id: string;
  recipients?: MailRecipientPayload[];
  recipient_emails?: string[];
  recipient_email?: string;
  recipient_name?: string;
  custom_message?: string;
}

export interface SendAgentMailResponse {
  status: string;
  message: string;
  sent_to?: string[];
  failed?: { email: string; error: string }[];
}

export interface MailTemplateItem {
  subject: string;
  body: string;
}

export interface MailTemplatesConfig {
  agent_invitation: MailTemplateItem;
  password_reset: MailTemplateItem;
  test_email: MailTemplateItem;
}

export const getMailSettings = (): Promise<AxiosResponse<MailConfig>> =>
  api.get<MailConfig>('/settings/mail');

export const updateMailSettings = (data: MailConfig): Promise<AxiosResponse<MailConfig>> =>
  api.post<MailConfig>('/settings/mail', data);

export const sendTestEmail = (recipient_email: string): Promise<AxiosResponse<{ status: string; message: string }>> =>
  api.post<{ status: string; message: string }>('/settings/mail/test', { recipient_email });

export const getMailTemplates = (): Promise<AxiosResponse<MailTemplatesConfig>> =>
  api.get<MailTemplatesConfig>('/settings/mail-templates');

export const updateMailTemplates = (data: MailTemplatesConfig): Promise<AxiosResponse<MailTemplatesConfig>> =>
  api.post<MailTemplatesConfig>('/settings/mail-templates', data);

export const packageAgent = (data: AgentBuildConfig): Promise<AxiosResponse<AgentBuildResult>> =>
  api.post<AgentBuildResult>('/agent-build/package', data);

export const getAgentBuildConfig = (orgId?: string): Promise<AxiosResponse<SavedAgentConfig | null>> =>
  api.get<SavedAgentConfig | null>(`/agent-build/config${orgId ? `?org_id=${orgId}` : ''}`);

export const getAgentDeviceLimit = (orgId?: string): Promise<AxiosResponse<DeviceLimitStatus>> =>
  api.get<DeviceLimitStatus>(`/agent-build/device-limit${orgId ? `?org_id=${orgId}` : ''}`);

export const updateAgentDeviceLimit = (data: { organization_id?: string; max_devices: number | null }): Promise<AxiosResponse<DeviceLimitStatus>> =>
  api.put<DeviceLimitStatus>('/agent-build/device-limit', data);

export const getAgentBuildHistory = (orgId?: string): Promise<AxiosResponse<AgentBuildResult[]>> =>
  api.get<AgentBuildResult[]>(`/agent-build/history${orgId ? `?org_id=${orgId}` : ''}`);

export const getLatestAgentBuild = (orgId?: string): Promise<AxiosResponse<AgentBuildResult | null>> =>
  api.get<AgentBuildResult | null>(`/agent-build/latest${orgId ? `?org_id=${orgId}` : ''}`);

export const sendAgentMail = (data: SendAgentMailPayload): Promise<AxiosResponse<SendAgentMailResponse>> =>
  api.post<SendAgentMailResponse>('/agent-build/send-mail', data);

export interface PushAgentUpdateResponse {
  status: string;
  notified_count: number;
  sha256: string;
  message: string;
}

export const pushAgentUpdate = (): Promise<AxiosResponse<PushAgentUpdateResponse>> =>
  api.post<PushAgentUpdateResponse>('/agent-build/push-update');

export interface AgentUpdateStatusItem {
  device_id: string;
  device_name: string;
  status: 'sent' | 'downloading' | 'installing' | 'completed' | 'failed' | string;
  message: string;
  updated_at?: string;
}

export const getAgentUpdateStatus = (): Promise<AxiosResponse<{ items: AgentUpdateStatusItem[] }>> =>
  api.get<{ items: AgentUpdateStatusItem[] }>('/agent-build/update-status');

export interface FileActivityLogItem {
  id: number;
  device_id: string;
  hostname: string;
  user_identity: string;
  team_id?: string | null;
  team_name: string;
  action: 'COPY' | 'CUT' | 'CREATE' | 'DELETE' | 'RENAME' | string;
  file_name: string;
  file_extension?: string | null;
  source_path: string;
  destination_path?: string | null;
  file_size_bytes?: number | null;
  is_directory: boolean;
  occurred_at: string;
}

export interface FileActivitySummary {
  total: number;
  copied: number;
  cut: number;
  created: number;
  deleted: number;
  renamed: number;
  modified: number;
}

export interface FileActivityResponse {
  total: number;
  page: number;
  page_size: number;
  summary: FileActivitySummary;
  items: FileActivityLogItem[];
}

export const getFileLogs = (params?: {
  team_id?: string;
  device_id?: string;
  action?: string;
  search?: string;
  start_date?: string;
  end_date?: string;
  page?: number;
  page_size?: number;
}): Promise<AxiosResponse<FileActivityResponse>> => {
  const merged = {
    tz_offset_minutes: -new Date().getTimezoneOffset(),
    ...params,
  };
  return api.get<FileActivityResponse>('/tracking/file-logs', { params: merged });
};



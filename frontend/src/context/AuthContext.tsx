import { createContext, useContext, useState, useEffect, useCallback, type ReactNode } from 'react';
import { getMe, type User, type RolePermissions } from '../services/empApi';

interface AuthContextType {
  user: User | null;
  loading: boolean;
  login: (accessToken: string, refreshToken: string) => Promise<void>;
  logout: () => void;
  refreshUser: () => Promise<void>;
  isAuthenticated: boolean;
  /** True if the logged-in user is a platform-level SuperAdmin */
  isSuperAdmin: boolean;
  /** True if the logged-in user is an Admin (org-scoped admin) */
  isAdmin: boolean;
  /** True if SuperAdmin or Admin */
  isAdminOrAbove: boolean;
  /** Check a granular permission key. SuperAdmin and Admin always return true. */
  hasPermission: (key: keyof RolePermissions) => boolean;
}

const AuthContext = createContext<AuthContextType | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const token = localStorage.getItem('access_token');
    if (token) {
      getMe()
        .then((res) => setUser(res.data))
        .catch(() => {
          localStorage.clear();
          setUser(null);
        })
        .finally(() => setLoading(false));
    } else {
      setLoading(false);
    }
  }, []);

  const login = async (accessToken: string, refreshToken: string) => {
    setLoading(true);
    try {
      localStorage.setItem('access_token', accessToken);
      localStorage.setItem('refresh_token', refreshToken);
      const res = await getMe();
      setUser(res.data);
    } finally {
      setLoading(false);
    }
  };

  const logout = () => {
    const refresh = localStorage.getItem('refresh_token');
    localStorage.removeItem('access_token');
    localStorage.removeItem('refresh_token');
    setUser(null);
    if (refresh) {
      import('../services/empApi').then(({ logout: apiLogout }) =>
        apiLogout(refresh).catch(() => {})
      );
    }
  };

  const refreshUser = useCallback(async () => {
    const res = await getMe();
    setUser(res.data);
  }, []);

  const isSuperAdmin = user?.role === 'SuperAdmin';
  const isAdmin = user?.role === 'Admin';
  const isAdminOrAbove = isSuperAdmin || isAdmin;

  const hasPermission = useCallback(
    (key: keyof RolePermissions): boolean => {
      if (!user) return false;
      if (isSuperAdmin || isAdmin) return true;
      return !!(user.permissions?.[key]);
    },
    [user, isSuperAdmin, isAdmin]
  );

  return (
    <AuthContext.Provider
      value={{
        user,
        loading,
        login,
        logout,
        refreshUser,
        isAuthenticated: !!user,
        isSuperAdmin,
        isAdmin,
        isAdminOrAbove,
        hasPermission,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}

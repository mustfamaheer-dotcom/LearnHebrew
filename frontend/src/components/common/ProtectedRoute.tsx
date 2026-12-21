import React from 'react';
import { Navigate, Outlet } from 'react-router-dom';
import { useAuthStore } from '../../store/authStore';
import { Role } from '../../types';

interface ProtectedRouteProps {
  allowedRoles?: Role[];
}

export const ProtectedRoute: React.FC<ProtectedRouteProps> = ({ allowedRoles }) => {
  const user = useAuthStore((s) => s.user);
  const accessToken = useAuthStore((s) => s.accessToken);
  const storedToken = typeof window !== 'undefined' ? localStorage.getItem('learnhebrew_token') : null;
  const storedUserRaw = typeof window !== 'undefined' ? localStorage.getItem('learnhebrew_user') : null;

  let parsedStoredUser: any = null;
  if (storedUserRaw) {
    try {
      parsedStoredUser = JSON.parse(storedUserRaw);
    } catch {
      try {
        localStorage.removeItem('learnhebrew_user');
      } catch {
        // Ignore storage errors
      }
    }
  }

  const effectiveToken = accessToken || storedToken;
  const effectiveUser = user || parsedStoredUser;

  if (!effectiveToken || !effectiveUser) {
    return <Navigate to="/login" replace />;
  }

  if (allowedRoles && allowedRoles.length > 0) {
    if (effectiveUser.role !== 'SUPER_ADMIN' && !allowedRoles.includes(effectiveUser.role)) {
      if (effectiveUser.role === 'ADMIN') return <Navigate to="/admin" replace />;
      if (effectiveUser.role === 'TEACHER') return <Navigate to="/teacher" replace />;
      if (effectiveUser.role === 'STUDENT') return <Navigate to="/student" replace />;
      if (effectiveUser.role === 'SALES') return <Navigate to="/sales" replace />;
      if (effectiveUser.role === 'CS') return <Navigate to="/cs" replace />;
      return <Navigate to="/" replace />;
    }
  }

  return <Outlet />;
};

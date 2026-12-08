'use client';

import React, {
  createContext,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
} from 'react';
import {
  ADMIN_SESSION_CHANGED_EVENT,
  clearAdminSession,
  getAdminMe,
  getStoredAdminSession,
  saveAdminSession,
} from '../../lib/admin-api';
import type { AdminUser } from '../../types/admin';

export const ADMIN_SESSION_VERIFY_TTL_MS = 60_000;

export interface AdminSessionContextValue {
  admin: AdminUser | null;
  verifiedAt: number;
  verifiedAccessToken: string | null;
  setAdminUser: (user: AdminUser | null) => void;
  clearVerifiedSession: () => void;
  verifySession: (force?: boolean) => Promise<AdminUser | null>;
}

export const AdminSessionContext =
  createContext<AdminSessionContextValue | null>(null);

export function readAdminSessionContext(
  contextReader?: typeof React.useContext,
): AdminSessionContextValue | null {
  if (typeof contextReader !== 'function') {
    return null;
  }
  return contextReader(AdminSessionContext);
}

export function AdminSessionProvider({
  children,
}: {
  children: React.ReactNode;
}): React.ReactElement {
  const [admin, setAdmin] = useState<AdminUser | null>(null);
  const [verifiedAt, setVerifiedAt] = useState<number>(0);
  const [verifiedAccessToken, setVerifiedAccessToken] = useState<string | null>(
    null,
  );
  const stateRef = useRef<{
    admin: AdminUser | null;
    verifiedAt: number;
    verifiedAccessToken: string | null;
  }>({ admin: null, verifiedAt: 0, verifiedAccessToken: null });
  stateRef.current = { admin, verifiedAt, verifiedAccessToken };

  const inFlightRef = useRef<{
    token: string;
    userId: string;
    epoch: number;
    promise: Promise<AdminUser | null>;
  } | null>(null);
  const sessionEpochRef = useRef<number>(0);
  const trackedUserIdRef = useRef<string | null>(null);

  const clearVerifiedSession = useCallback(() => {
    sessionEpochRef.current += 1;
    trackedUserIdRef.current = null;
    inFlightRef.current = null;
    setAdmin(null);
    setVerifiedAt(0);
    setVerifiedAccessToken(null);
  }, []);

  const setAdminUser = useCallback((user: AdminUser | null) => {
    const stored = getStoredAdminSession();
    sessionEpochRef.current += 1;
    trackedUserIdRef.current = user?.id ?? null;
    inFlightRef.current = null;
    setAdmin(user);
    if (user && stored?.accessToken) {
      setVerifiedAt(Date.now());
      setVerifiedAccessToken(stored.accessToken);
    } else if (!user) {
      setVerifiedAt(0);
      setVerifiedAccessToken(null);
    }
  }, []);

  const verifySession = useCallback(
    async (force = false): Promise<AdminUser | null> => {
      const stored = getStoredAdminSession();
      if (!stored) {
        clearVerifiedSession();
        return null;
      }

      const startedAccessToken = stored.accessToken;
      const startedUserId = stored.user.id;
      if (
        trackedUserIdRef.current !== null &&
        trackedUserIdRef.current !== startedUserId
      ) {
        sessionEpochRef.current += 1;
      }
      trackedUserIdRef.current = startedUserId;
      const startedEpoch = sessionEpochRef.current;

      const current = stateRef.current;
      const isFresh =
        !force &&
        current.admin !== null &&
        current.admin.id === startedUserId &&
        current.verifiedAccessToken === startedAccessToken &&
        Date.now() - current.verifiedAt < ADMIN_SESSION_VERIFY_TTL_MS;

      if (isFresh) {
        return current.admin;
      }

      const pending = inFlightRef.current;
      if (
        pending &&
        pending.token === startedAccessToken &&
        pending.userId === startedUserId &&
        pending.epoch === startedEpoch
      ) {
        return pending.promise;
      }

      const isStillSameUnrefreshedSession = (): boolean => {
        if (sessionEpochRef.current !== startedEpoch) return false;
        const latest = getStoredAdminSession();
        return (
          latest !== null &&
          latest.user.id === startedUserId &&
          latest.accessToken === startedAccessToken
        );
      };

      const entry: {
        token: string;
        userId: string;
        epoch: number;
        promise: Promise<AdminUser | null>;
      } = {
        token: startedAccessToken,
        userId: startedUserId,
        epoch: startedEpoch,
        promise: Promise.resolve(null),
      };

      const work = (async (): Promise<AdminUser | null> => {
        try {
          const freshAdmin = await getAdminMe();
          if (sessionEpochRef.current !== startedEpoch) {
            return null;
          }
          const latestSession = getStoredAdminSession();
          if (!latestSession || latestSession.user.id !== startedUserId) {
            return null;
          }
          if (freshAdmin.role !== 'ADMIN') {
            if (isStillSameUnrefreshedSession()) {
              clearAdminSession();
              clearVerifiedSession();
            }
            return null;
          }
          if (latestSession.user.id !== freshAdmin.id) {
            return null;
          }
          if (
            latestSession.user.name !== freshAdmin.name ||
            latestSession.user.email !== freshAdmin.email ||
            latestSession.user.avatarUrl !== freshAdmin.avatarUrl ||
            latestSession.user.role !== freshAdmin.role ||
            latestSession.user.status !== freshAdmin.status
          ) {
            saveAdminSession({ ...latestSession, user: freshAdmin });
          }
          setAdmin(freshAdmin);
          setVerifiedAt(Date.now());
          setVerifiedAccessToken(latestSession.accessToken);
          return freshAdmin;
        } catch {
          // Chỉ đăng xuất nếu phiên hiện tại trong localStorage vẫn chính là phiên đã gửi request lỗi.
          // Nếu người dùng đã đổi sang tài khoản mới hoặc vừa đăng nhập lại token mới, tuyệt đối không xóa phiên mới.
          if (isStillSameUnrefreshedSession()) {
            clearAdminSession();
            clearVerifiedSession();
          }
          return null;
        }
      })().finally(() => {
        if (inFlightRef.current === entry) {
          inFlightRef.current = null;
        }
      });

      entry.promise = work;
      inFlightRef.current = entry;
      return work;
    },
    [clearVerifiedSession],
  );

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const syncFromStorage = (): void => {
      const latest = getStoredAdminSession();
      if (!latest || latest.user.role !== 'ADMIN') {
        clearVerifiedSession();
        return;
      }
      if (
        trackedUserIdRef.current !== null &&
        trackedUserIdRef.current !== latest.user.id
      ) {
        // Đã đổi sang tài khoản khác: tăng epoch để vô hiệu hóa mọi request verify cũ đang bay.
        sessionEpochRef.current += 1;
        trackedUserIdRef.current = latest.user.id;
        inFlightRef.current = null;
        setAdmin(null);
        setVerifiedAt(0);
        setVerifiedAccessToken(null);
        return;
      }
      trackedUserIdRef.current = latest.user.id;
      if (stateRef.current.verifiedAccessToken !== latest.accessToken) {
        if (stateRef.current.admin?.id !== latest.user.id) {
          sessionEpochRef.current += 1;
          inFlightRef.current = null;
          setAdmin(null);
          setVerifiedAt(0);
          setVerifiedAccessToken(null);
        } else {
          setAdmin(latest.user);
          setVerifiedAccessToken(latest.accessToken);
        }
      } else if (stateRef.current.admin) {
        setAdmin(latest.user);
      }
    };

    const handleStorage = (event: StorageEvent): void => {
      if (event.key !== null && event.key !== 'lingoroad_admin_session') return;
      syncFromStorage();
    };

    window.addEventListener('storage', handleStorage);
    window.addEventListener(ADMIN_SESSION_CHANGED_EVENT, syncFromStorage);
    return () => {
      window.removeEventListener('storage', handleStorage);
      window.removeEventListener(ADMIN_SESSION_CHANGED_EVENT, syncFromStorage);
    };
  }, [clearVerifiedSession]);

  const value = useMemo<AdminSessionContextValue>(
    () => ({
      admin,
      verifiedAt,
      verifiedAccessToken,
      setAdminUser,
      clearVerifiedSession,
      verifySession,
    }),
    [
      admin,
      verifiedAt,
      verifiedAccessToken,
      setAdminUser,
      clearVerifiedSession,
      verifySession,
    ],
  );

  return (
    <AdminSessionContext.Provider value={value}>
      {children}
    </AdminSessionContext.Provider>
  );
}

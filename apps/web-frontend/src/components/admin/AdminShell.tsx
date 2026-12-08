'use client';

import React, { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import {
  BookOpen,
  ClipboardList,
  FileUp,
  GitBranch,
  Globe,
  History,
  KeyRound,
  Layers,
  LayoutGrid,
  LogOut,
  Menu,
  Mic,
  Server,
  Tags,
  Users,
  X,
} from 'lucide-react';
import {
  adminLogout,
  clearAdminSession,
  getAdminMe,
  getStoredAdminSession,
  resolveAdminMediaUrl,
  saveAdminSession,
} from '@/lib/admin-api';
import type { AdminUser } from '@/types/admin';
import { AdminProfileModal } from './AdminProfileModal';
import {
  ADMIN_SESSION_VERIFY_TTL_MS,
  readAdminSessionContext,
} from './AdminSessionContext';
import { AdminToastProvider } from './AdminToast';
import { LingoRoadWordmark } from './LingoRoadWordmark';

interface AdminShellProps {
  title: string;
  subtitle?: string;
  actions?: React.ReactNode;
  onAuthenticated?: (admin: AdminUser) => void;
  children: (currentAdmin: AdminUser) => React.ReactNode;
}

const PRIMARY_NAV = [
  {
    href: '/admin',
    label: 'Tổng quan',
    icon: LayoutGrid,
    exact: true,
  },
  {
    href: '/admin/users',
    label: 'Người dùng',
    icon: Users,
    exact: false,
  },
  {
    href: '/admin/system',
    label: 'Hệ thống & AI',
    icon: Server,
    exact: false,
  },
  {
    href: '/admin/ai-config',
    label: 'Cấu hình AI',
    icon: KeyRound,
    exact: false,
  },
  {
    href: '/admin/audit-logs',
    label: 'Nhật ký hệ thống',
    icon: History,
    exact: false,
  },
] as const;

const CONTENT_NAV = [
  {
    href: '/admin/units',
    label: 'Chương học',
    icon: Layers,
    exact: false,
  },
  {
    href: '/admin/lessons',
    label: 'Bài học',
    icon: BookOpen,
    exact: false,
  },
  {
    href: '/admin/grammar',
    label: 'Ngữ pháp',
    icon: GitBranch,
    exact: false,
  },
  {
    href: '/admin/vocabulary',
    label: 'Từ vựng',
    icon: Tags,
    exact: false,
  },
  {
    href: '/admin/speaking',
    label: 'Luyện nói',
    icon: Mic,
    exact: false,
  },
  {
    href: '/admin/items',
    label: 'Ngân hàng đề',
    icon: ClipboardList,
    exact: false,
  },
] as const;

const DATA_OPS_NAV = [
  {
    href: '/admin/import',
    label: 'Import & Export',
    icon: FileUp,
    exact: false,
  },
] as const;

type NavItem =
  | (typeof PRIMARY_NAV)[number]
  | (typeof CONTENT_NAV)[number]
  | (typeof DATA_OPS_NAV)[number];

function getInitials(name: string): string {
  const parts = name.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return 'AD';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

export function AdminShell({
  title,
  subtitle,
  actions,
  onAuthenticated,
  children,
}: AdminShellProps): React.ReactElement {
  const router = useRouter();
  const pathname = usePathname();
  const sessionCtx = readAdminSessionContext(React.useContext);
  const initialStored = sessionCtx ? getStoredAdminSession() : null;
  const initialVerifiedAdmin =
    sessionCtx?.admin &&
    initialStored &&
    initialStored.user.id === sessionCtx.admin.id &&
    initialStored.accessToken === sessionCtx.verifiedAccessToken
      ? sessionCtx.admin
      : null;

  const [admin, setAdmin] = useState<AdminUser | null>(initialVerifiedAdmin);
  const [checking, setChecking] = useState(initialVerifiedAdmin === null);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [profileModalOpen, setProfileModalOpen] = useState(false);
  const [avatarFailed, setAvatarFailed] = useState(false);
  const onAuthenticatedRef = useRef(onAuthenticated);
  onAuthenticatedRef.current = onAuthenticated;
  const sessionCtxRef = useRef(sessionCtx);
  sessionCtxRef.current = sessionCtx;

  useEffect(() => {
    let active = true;
    const verify = async (): Promise<void> => {
      const session = getStoredAdminSession();
      if (!session) {
        sessionCtxRef.current?.clearVerifiedSession();
        router.replace('/admin/login');
        return;
      }

      const startedUserId = session.user.id;
      const startedAccessToken = session.accessToken;
      const hasSwitchedSession = (): boolean => {
        const latest = getStoredAdminSession();
        return (
          latest !== null &&
          (latest.user.id !== startedUserId ||
            latest.accessToken !== startedAccessToken)
        );
      };

      const ctx = sessionCtxRef.current;
      if (ctx) {
        const hasMatchingVerified =
          ctx.admin !== null &&
          ctx.admin.id === startedUserId &&
          ctx.verifiedAccessToken === startedAccessToken;

        if (hasMatchingVerified && ctx.admin) {
          setAdmin(ctx.admin);
          setChecking(false);
          onAuthenticatedRef.current?.(ctx.admin);
          if (Date.now() - ctx.verifiedAt >= ADMIN_SESSION_VERIFY_TTL_MS) {
            const refreshed = await ctx.verifySession(true);
            if (!active) return;
            if (!refreshed) {
              if (hasSwitchedSession()) {
                return;
              }
              setAdmin(null);
              router.replace('/admin/login');
              return;
            }
            setAdmin(refreshed);
          }
          return;
        }

        const freshAdmin = await ctx.verifySession(false);
        if (!active) return;
        if (!freshAdmin) {
          if (hasSwitchedSession()) {
            const nextAdmin = await ctx.verifySession(false);
            if (!active) return;
            if (nextAdmin) {
              setAdmin(nextAdmin);
              setChecking(false);
              onAuthenticatedRef.current?.(nextAdmin);
              return;
            }
          }
          router.replace('/admin/login');
          setChecking(false);
          return;
        }
        setAdmin(freshAdmin);
        setChecking(false);
        onAuthenticatedRef.current?.(freshAdmin);
        return;
      }

      try {
        const freshAdmin = await getAdminMe();
        if (!active) return;
        const latestSession = getStoredAdminSession();
        if (!latestSession) {
          router.replace('/admin/login');
          return;
        }
        if (freshAdmin.role !== 'ADMIN') {
          if (
            latestSession.user.id === startedUserId &&
            latestSession.accessToken === startedAccessToken
          ) {
            clearAdminSession();
            router.replace('/admin/login');
          }
          return;
        }
        if (latestSession.user.id !== freshAdmin.id) {
          if (latestSession.user.id === startedUserId) {
            router.replace('/admin/login');
          }
          return;
        }
        saveAdminSession({ ...latestSession, user: freshAdmin });
        setAdmin(freshAdmin);
        onAuthenticatedRef.current?.(freshAdmin);
      } catch {
        if (!active) return;
        if (!hasSwitchedSession()) {
          clearAdminSession();
          router.replace('/admin/login');
        }
      } finally {
        if (active) setChecking(false);
      }
    };

    void verify();
    return () => {
      active = false;
    };
  }, [router]);

  useEffect(() => {
    if (typeof window === 'undefined') return;
    const handleStorage = (event: StorageEvent): void => {
      if (event.key !== null && event.key !== 'lingoroad_admin_session') return;
      if (event.newValue === null) {
        setProfileModalOpen(false);
        setAdmin(null);
        router.replace('/admin/login');
        return;
      }
      const latest = getStoredAdminSession();
      if (!latest || latest.user.role !== 'ADMIN') {
        setProfileModalOpen(false);
        setAdmin(null);
        router.replace('/admin/login');
        return;
      }
      setAdmin(latest.user);
    };
    window.addEventListener('storage', handleStorage);
    return () => {
      window.removeEventListener('storage', handleStorage);
    };
  }, [router]);

  useEffect(() => {
    setAvatarFailed(false);
  }, [admin?.avatarUrl]);

  const handleLogout = async (): Promise<void> => {
    await adminLogout();
    sessionCtxRef.current?.clearVerifiedSession();
    router.replace('/admin/login');
  };

  if (checking || !admin) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-slateDark-25 px-4">
        <div className="rounded-2xl border border-slateDark-100 bg-white px-8 py-6 text-center shadow-sm">
          <div className="mx-auto mb-3 h-8 w-8 animate-spin rounded-full border-2 border-brand-500 border-t-transparent" />
          <p className="text-sm font-medium text-slateDark-800">
            Đang xác thực phiên Quản trị viên...
          </p>
        </div>
      </div>
    );
  }

  const resolvedAvatarUrl =
    !avatarFailed && admin.avatarUrl?.trim()
      ? typeof resolveAdminMediaUrl === 'function'
        ? resolveAdminMediaUrl(admin.avatarUrl)
        : admin.avatarUrl.trim()
      : '';

  const sidebarFocusClass =
    'transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-brand-500 motion-reduce:transition-none';
  const accountActionClass =
    `flex min-h-12 min-w-0 items-center justify-center gap-1 rounded-lg px-1 py-2 text-center text-[13px] font-medium leading-tight ${sidebarFocusClass}`;

  const renderNavItem = (
    item: NavItem,
    onNavigate?: () => void,
  ): React.ReactElement => {
    const isActive = item.exact
      ? pathname === item.href
      : pathname.startsWith(item.href);
    const Icon = item.icon;
    return (
      <Link
        key={item.href}
        href={item.href}
        onClick={onNavigate}
        aria-current={isActive ? 'page' : undefined}
        className={`flex min-h-12 items-center gap-3 rounded-xl px-3.5 py-2 text-sm lg:min-h-0 ${sidebarFocusClass} ${
          isActive
            ? 'bg-brand-50 font-semibold text-brand-800'
            : 'font-medium text-slateDark-800 hover:bg-slateDark-50 hover:text-slateDark-900'
        }`}
      >
        <Icon
          aria-hidden="true"
          className={`size-4 shrink-0 ${isActive ? 'text-brand-600' : 'text-slateDark-600'}`}
        />
        <span>{item.label}</span>
      </Link>
    );
  };

  const renderSidebarBody = (onNavigate?: () => void): React.ReactElement => (
    <>
      <div className="shrink-0 px-5 pb-3 pt-4">
        <Link href="/admin" onClick={onNavigate}>
          <LingoRoadWordmark variant="dark" subtitle="Admin Portal" />
        </Link>
      </div>

      <nav
        aria-label="Điều hướng quản trị"
        className="min-h-0 flex-1 space-y-4 overflow-y-auto px-3 py-2"
      >
        <div>
          <p className="px-3.5 pb-1.5 text-[10px] font-bold uppercase tracking-[0.12em] text-slateDark-600">
            Quản trị
          </p>
          <div className="space-y-1">
            {PRIMARY_NAV.map((item) => renderNavItem(item, onNavigate))}
          </div>
        </div>

        <div>
          <p className="px-3.5 pb-1.5 text-[10px] font-bold uppercase tracking-[0.12em] text-slateDark-600">
            Kho Học liệu
          </p>
          <div className="space-y-1">
            {CONTENT_NAV.map((item) => renderNavItem(item, onNavigate))}
          </div>
        </div>

        <div>
          <p className="px-3.5 pb-1.5 text-[10px] font-bold uppercase tracking-[0.12em] text-slateDark-600">
            Vận hành Dữ liệu
          </p>
          <div className="space-y-1">
            {DATA_OPS_NAV.map((item) => renderNavItem(item, onNavigate))}
          </div>
        </div>
      </nav>

      <div className="shrink-0 p-3">
        <div
          role="group"
          aria-label="Tài khoản và thao tác"
          className="rounded-2xl border border-slateDark-100 bg-slateDark-25 p-1"
        >
          <button
            type="button"
            onClick={() => {
              onNavigate?.();
              setProfileModalOpen(true);
            }}
            aria-label={`${admin.name} · Mở hồ sơ quản trị viên`}
            aria-haspopup="dialog"
            className={`flex min-h-12 w-full items-center gap-2 rounded-xl px-2 py-2 text-left text-slateDark-900 hover:bg-white ${sidebarFocusClass}`}
          >
            {resolvedAvatarUrl ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={resolvedAvatarUrl}
                alt=""
                onError={() => setAvatarFailed(true)}
                className="size-8 shrink-0 rounded-full border border-slateDark-100 object-cover"
              />
            ) : (
              <span
                aria-hidden="true"
                className="flex size-8 shrink-0 items-center justify-center rounded-full bg-brand-100 text-xs font-bold text-brand-800"
              >
                {getInitials(admin.name)}
              </span>
            )}
            <span className="min-w-0 break-words text-[13px] font-semibold leading-tight">{admin.name}</span>
          </button>

          <div className="grid grid-cols-[minmax(0,6fr)_minmax(0,5fr)] gap-1 border-t border-slateDark-100 pt-1">
            <Link
              href="/"
              onClick={onNavigate}
              className={`${accountActionClass} text-slateDark-800 hover:bg-white hover:text-slateDark-900`}
            >
              <Globe aria-hidden="true" className="size-3.5 shrink-0 text-slateDark-600" />
              <span className="whitespace-nowrap">Landing page</span>
            </Link>

            <button
              type="button"
              onClick={() => void handleLogout()}
              className={`${accountActionClass} text-slateDark-800 hover:bg-red-50 hover:text-red-700`}
            >
              <LogOut aria-hidden="true" className="size-3.5 shrink-0" />
              <span>Đăng xuất</span>
            </button>
          </div>
        </div>
      </div>
    </>
  );

  return (
    <AdminToastProvider>
      <div className="min-h-screen bg-slateDark-25 text-slateDark-900">
        <aside className="hidden w-64 flex-col border-r border-slateDark-100 bg-white lg:fixed lg:inset-y-0 lg:left-0 lg:z-30 lg:flex">
          {renderSidebarBody()}
        </aside>

        {mobileMenuOpen && (
          <div className="fixed inset-0 z-50 flex lg:hidden">
            <div
              className="fixed inset-0 bg-slateDark-900/40"
              onClick={() => setMobileMenuOpen(false)}
            />
            <aside className="relative z-10 flex w-64 max-w-[calc(100%-1rem)] flex-col bg-white shadow-xl">
              <button
                type="button"
                aria-label="Đóng menu"
                onClick={() => setMobileMenuOpen(false)}
                className="absolute right-2 top-3 flex size-12 items-center justify-center rounded-xl text-slateDark-800 hover:bg-slateDark-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-brand-500"
              >
                <X className="h-5 w-5" />
              </button>
              {renderSidebarBody(() => setMobileMenuOpen(false))}
            </aside>
          </div>
        )}

        <div className="flex min-h-screen min-w-0 flex-1 flex-col lg:pl-64">
          <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-6 sm:px-8">
            <div className="mb-6 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
              <div className="min-w-0">
                <div className="flex items-center gap-3">
                  <button
                    type="button"
                    aria-label="Mở menu điều hướng"
                    aria-expanded={mobileMenuOpen}
                    onClick={() => setMobileMenuOpen(true)}
                    className="inline-flex size-12 shrink-0 items-center justify-center rounded-xl border border-slateDark-200 bg-white text-slateDark-900 hover:bg-slateDark-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-brand-500 lg:hidden"
                  >
                    <Menu aria-hidden="true" className="size-5" />
                  </button>
                  <h1 className="min-w-0 text-2xl font-extrabold tracking-tight text-slateDark-900 sm:text-[28px]">
                    {title}
                  </h1>
                </div>
                {subtitle && (
                  <p className="mt-1 text-sm text-slateDark-800">{subtitle}</p>
                )}
              </div>
              {actions && (
                <div className="flex flex-wrap items-center gap-2.5">
                  {actions}
                </div>
              )}
            </div>

            {children(admin)}
          </main>
        </div>

        <AdminProfileModal
          open={profileModalOpen}
          admin={admin}
          onClose={() => setProfileModalOpen(false)}
          onProfileUpdated={(updated) => {
            setAdmin(updated);
            sessionCtxRef.current?.setAdminUser(updated);
          }}
          onSessionUpdated={(session) => {
            setAdmin(session.user);
            sessionCtxRef.current?.setAdminUser(session.user);
          }}
          onLoggedOutAll={() => {
            setProfileModalOpen(false);
            setAdmin(null);
            sessionCtxRef.current?.clearVerifiedSession();
            router.replace('/admin/login');
          }}
        />
      </div>
    </AdminToastProvider>
  );
}

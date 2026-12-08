import React from 'react';
import { AdminSessionProvider } from '@/components/admin/AdminSessionContext';

export default function AdminLayout({
  children,
}: {
  children: React.ReactNode;
}): React.ReactElement {
  return <AdminSessionProvider>{children}</AdminSessionProvider>;
}

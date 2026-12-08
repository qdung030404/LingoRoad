import { useCallback, useEffect, useMemo, useState } from 'react';

export interface ClientPaginationSlice<T> {
  page: number;
  limit: number;
  total: number;
  totalPages: number;
  paginatedItems: T[];
}

export interface ClientPaginationResult<T> extends ClientPaginationSlice<T> {
  setPage: (nextPage: number) => void;
  setLimit: (nextLimit: number) => void;
}

/**
 * Computes a deterministic client-side slice matching GlobalPagination bounds.
 */
export function sliceClientPage<T>(
  items: readonly T[],
  requestedPage: number,
  limit: number,
): ClientPaginationSlice<T> {
  const safeLimit = limit > 0 ? Math.floor(limit) : 10;
  const total = items.length;
  const totalPages = total === 0 ? 0 : Math.ceil(total / safeLimit);
  const safePage =
    totalPages === 0
      ? 1
      : Math.min(Math.max(Math.floor(requestedPage) || 1, 1), totalPages);
  const startIndex = (safePage - 1) * safeLimit;
  const paginatedItems = items.slice(startIndex, startIndex + safeLimit);

  return {
    page: safePage,
    limit: safeLimit,
    total,
    totalPages,
    paginatedItems,
  };
}

/**
 * Manages client-side pagination state for Admin Portal tables backed by full-list endpoints.
 */
export function useClientPagination<T>(
  items: readonly T[],
  initialLimit = 10,
  resetKey?: string | number | boolean | null,
): ClientPaginationResult<T> {
  const [page, setPageState] = useState<number>(1);
  const [limit, setLimitState] = useState<number>(initialLimit);

  useEffect(() => {
    setPageState(1);
  }, [resetKey]);

  const slice = useMemo(
    () => sliceClientPage(items, page, limit),
    [items, page, limit],
  );

  useEffect(() => {
    if (slice.page !== page) {
      setPageState(slice.page);
    }
  }, [slice.page, page]);

  const setPage = useCallback((nextPage: number): void => {
    setPageState(nextPage);
  }, []);

  const setLimit = useCallback((nextLimit: number): void => {
    setLimitState(nextLimit);
    setPageState(1);
  }, []);

  return {
    ...slice,
    setPage,
    setLimit,
  };
}

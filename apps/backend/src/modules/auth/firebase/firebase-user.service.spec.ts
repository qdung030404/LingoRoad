import { ConflictException, ForbiddenException, UnauthorizedException } from '@nestjs/common';
import { AuthProvider, CefrLevel, Prisma, UserRole, UserStatus } from '@prisma/client';
import { DecodedIdToken } from 'firebase-admin/auth';
import { PrismaService } from '../../prisma/prisma.service';
import { FirebaseTokenService } from './firebase-token.service';
import { FirebaseUserService } from './firebase-user.service';

describe('Firebase account ownership', () => {
  const row = { id: 'internal-uuid', firebaseUid: 'uid', email: 'learner@example.com', name: 'Learner', avatarUrl: null as string | null, role: UserRole.LEARNER, status: UserStatus.ACTIVE, provider: AuthProvider.GOOGLE };
  const token = { uid: 'uid', email: row.email, name: 'Learner', role: 'ADMIN', email_verified: true, firebase: { sign_in_provider: 'google.com' } } as unknown as DecodedIdToken;
  const prisma = { user: { findUnique: jest.fn(), create: jest.fn(), update: jest.fn() } };
  const service = new FirebaseUserService(prisma as unknown as PrismaService);
  beforeEach(() => {
    jest.resetAllMocks();
    service.invalidateCache();
  });
  it('preserves internal UUID ownership and database roles', async () => {
    prisma.user.findUnique.mockResolvedValue(row);
    await expect(service.resolve(token)).resolves.toEqual({ sub: row.id, email: row.email, role: 'LEARNER', firebaseUid: 'uid' });
    expect(prisma.user.create).not.toHaveBeenCalled();
  });
  it('provisions a profile without storing a password and sets domain defaults', async () => {
    prisma.user.findUnique.mockResolvedValue(null); prisma.user.create.mockResolvedValue(row);
    await service.resolve(token);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data).toMatchObject({
      firebaseUid: 'uid',
      provider: AuthProvider.GOOGLE,
      role: UserRole.LEARNER,
      status: UserStatus.ACTIVE,
      profile: {
        create: {
          targetCefr: CefrLevel.B1,
          dailyGoalMinutes: 10,
          reminderEnabled: true,
        },
      },
    });
    expect(data.passwordHash).toBeUndefined();
  });
  it('rejects an unverified email token for google provider', async () => {
    const unverifiedGoogleToken = {
      ...token,
      email_verified: false,
      firebase: { sign_in_provider: 'google.com' },
    } as unknown as DecodedIdToken;
    await expect(service.resolve(unverifiedGoogleToken)).rejects.toBeInstanceOf(UnauthorizedException);
    expect(prisma.user.findUnique).not.toHaveBeenCalled();
  });
  it('permits non-google provider and sets provider to LOCAL', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue({ ...row, provider: AuthProvider.LOCAL });
    const passwordToken = {
      ...token,
      firebase: { sign_in_provider: 'password' },
    } as unknown as DecodedIdToken;
    const result = await service.resolve(passwordToken);
    expect(result).toMatchObject({ sub: row.id });
    expect(prisma.user.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          provider: AuthProvider.LOCAL,
        }),
      }),
    );
  });
  it('rejects google sso login for admin account', async () => {
    prisma.user.findUnique.mockResolvedValue({ ...row, role: UserRole.ADMIN });
    await expect(service.resolve(token)).rejects.toThrow(
      new ForbiddenException({
        code: 'AUTH_ADMIN_GOOGLE_LINK_RESTRICTED',
        message: 'Tài khoản Quản trị viên không được phép đăng nhập qua Google SSO.',
      }),
    );
  });
  it('never links an existing account by email alone', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockRejectedValue(new Prisma.PrismaClientKnownRequestError('unique', { code: 'P2002', clientVersion: '5' }));
    await expect(service.resolve(token)).rejects.toBeInstanceOf(ConflictException);
    expect(prisma.user.findUnique).toHaveBeenLastCalledWith({ where: { firebaseUid: 'uid' } });
  });
  it('recovers concurrent provisioning of the same verified UID', async () => {
    prisma.user.findUnique.mockResolvedValueOnce(null).mockResolvedValueOnce(row);
    prisma.user.create.mockRejectedValue(new Prisma.PrismaClientKnownRequestError('unique', { code: 'P2002', clientVersion: '5' }));
    await expect(service.resolve(token)).resolves.toMatchObject({ sub: row.id });
  });
  it('falls back to email prefix when token name is empty or whitespace', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue(row);
    const emptyNameToken = { ...token, name: '   ' } as unknown as DecodedIdToken;
    await service.resolve(emptyNameToken);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data.name).toBe('learner');
  });
  it('rejects google sso login for admin account even after P2002 race recovery', async () => {
    prisma.user.findUnique.mockResolvedValueOnce(null).mockResolvedValueOnce({ ...row, role: UserRole.ADMIN });
    prisma.user.create.mockRejectedValue(new Prisma.PrismaClientKnownRequestError('unique', { code: 'P2002', clientVersion: '5' }));
    await expect(service.resolve(token)).rejects.toThrow(
      new ForbiddenException({
        code: 'AUTH_ADMIN_GOOGLE_LINK_RESTRICTED',
        message: 'Tài khoản Quản trị viên không được phép đăng nhập qua Google SSO.',
      }),
    );
  });
  it('rejects token with missing or whitespace-only uid or email', async () => {
    const invalidToken1 = { ...token, uid: '   ' } as unknown as DecodedIdToken;
    await expect(service.resolve(invalidToken1)).rejects.toBeInstanceOf(UnauthorizedException);

    const invalidToken2 = { ...token, email: undefined } as unknown as DecodedIdToken;
    await expect(service.resolve(invalidToken2)).rejects.toBeInstanceOf(UnauthorizedException);

    const invalidToken3 = { ...token, email: '   ' } as unknown as DecodedIdToken;
    await expect(service.resolve(invalidToken3)).rejects.toBeInstanceOf(UnauthorizedException);
  });
  it('converts uppercase email to lowercase on create', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue(row);
    const upperToken = { ...token, email: 'TEST.LEARNER@EXAMPLE.COM' } as unknown as DecodedIdToken;
    await service.resolve(upperToken);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data.email).toBe('test.learner@example.com');
  });
  it('drops insecure http avatarUrl to null', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue(row);
    const httpPictureToken = { ...token, picture: 'http://insecure.com/avatar.png' } as unknown as DecodedIdToken;
    await service.resolve(httpPictureToken);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data.avatarUrl).toBeNull();
  });
  it('truncates name exceeding 100 characters to 100 characters', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue(row);
    const longName = 'a'.repeat(120);
    const longNameToken = { ...token, name: longName } as unknown as DecodedIdToken;
    await service.resolve(longNameToken);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data.name).toHaveLength(100);
    expect(data.name).toBe('a'.repeat(100));
  });
  it('truncates avatarUrl exceeding 500 characters to 500 characters', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    prisma.user.create.mockResolvedValue(row);
    const longPicture = `https://example.com/${'p'.repeat(600)}`;
    const longPicToken = { ...token, picture: longPicture } as unknown as DecodedIdToken;
    await service.resolve(longPicToken);
    const data = prisma.user.create.mock.calls[0][0].data;
    expect(data.avatarUrl).toHaveLength(500);
    expect(data.avatarUrl.startsWith('https://')).toBe(true);
  });
  it('does not grant a suspended learner access', async () => {
    prisma.user.findUnique.mockResolvedValue({ ...row, status: UserStatus.SUSPENDED });
    await expect(service.resolve(token)).rejects.toBeInstanceOf(ForbiddenException);
  });
  it('does not grant a deleted learner access', async () => {
    prisma.user.findUnique.mockResolvedValue({ ...row, status: UserStatus.DELETED });
    await expect(service.resolve(token)).rejects.toBeInstanceOf(ForbiddenException);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });
  it('upgrades existing LOCAL provider to GOOGLE and backfills missing avatarUrl from Google token', async () => {
    const existingLocal = { ...row, provider: AuthProvider.LOCAL, avatarUrl: null };
    const googlePic = 'https://lh3.googleusercontent.com/a/avatar=s96-c';
    const googleToken = { ...token, picture: googlePic } as unknown as DecodedIdToken;
    prisma.user.findUnique.mockResolvedValue(existingLocal);
    prisma.user.update.mockResolvedValue({ ...existingLocal, provider: AuthProvider.GOOGLE, avatarUrl: googlePic });

    await expect(service.resolve(googleToken)).resolves.toEqual({
      sub: row.id,
      email: row.email,
      role: UserRole.LEARNER,
      firebaseUid: 'uid',
    });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: row.id },
      data: {
        provider: AuthProvider.GOOGLE,
        avatarUrl: googlePic,
      },
    });
  });
  it('preserves existing custom avatarUrl and skips update when provider is already GOOGLE', async () => {
    const existingCustom = { ...row, provider: AuthProvider.GOOGLE, avatarUrl: 'https://cdn.example.com/custom.png' };
    const googleToken = { ...token, picture: 'https://lh3.googleusercontent.com/a/other=s96-c' } as unknown as DecodedIdToken;
    prisma.user.findUnique.mockResolvedValue(existingCustom);

    await expect(service.resolve(googleToken)).resolves.toMatchObject({ sub: row.id });
    expect(prisma.user.update).not.toHaveBeenCalled();
  });
  it('never updates provider or avatarUrl when existing account is suspended or admin on google sign-in', async () => {
    const googleToken = { ...token, picture: 'https://lh3.googleusercontent.com/a/avatar=s96-c' } as unknown as DecodedIdToken;
    prisma.user.findUnique.mockResolvedValue({ ...row, provider: AuthProvider.LOCAL, avatarUrl: null, role: UserRole.ADMIN });
    await expect(service.resolve(googleToken)).rejects.toBeInstanceOf(ForbiddenException);

    prisma.user.findUnique.mockResolvedValue({ ...row, provider: AuthProvider.LOCAL, avatarUrl: null, status: UserStatus.SUSPENDED });
    await expect(service.resolve(googleToken)).rejects.toBeInstanceOf(ForbiddenException);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('caches resolved active users for 60s and clears immediately on invalidateCache', async () => {
    jest.useFakeTimers().setSystemTime(new Date('2026-11-28T10:00:00Z'));
    try {
      prisma.user.findUnique.mockResolvedValue(row);

      await expect(service.resolve(token)).resolves.toEqual({
        sub: row.id,
        email: row.email,
        role: UserRole.LEARNER,
        firebaseUid: 'uid',
      });
      expect(prisma.user.findUnique).toHaveBeenCalledTimes(1);

      // Subsequent calls within 60s hit the in-memory cache with zero DB reads.
      await expect(service.resolve(token)).resolves.toEqual({
        sub: row.id,
        email: row.email,
        role: UserRole.LEARNER,
        firebaseUid: 'uid',
      });
      expect(prisma.user.findUnique).toHaveBeenCalledTimes(1);

      // Invalidation by internal userId takes effect immediately (e.g. admin suspension).
      service.invalidateCache(row.id);
      prisma.user.findUnique.mockResolvedValueOnce({ ...row, status: UserStatus.SUSPENDED });
      await expect(service.resolve(token)).rejects.toBeInstanceOf(ForbiddenException);
      expect(prisma.user.findUnique).toHaveBeenCalledTimes(2);

      // Re-cache active user, then verify 60s TTL expiry triggers fresh DB lookup.
      prisma.user.findUnique.mockResolvedValue(row);
      await service.resolve(token);
      expect(prisma.user.findUnique).toHaveBeenCalledTimes(3);

      jest.advanceTimersByTime(60_000);
      await service.resolve(token);
      expect(prisma.user.findUnique).toHaveBeenCalledTimes(4);
    } finally {
      jest.useRealTimers();
    }
  });

  it('bypasses cache when Google identity sync is needed or email changes and bounds cache at 1,000 entries', async () => {
    prisma.user.findUnique.mockResolvedValue({
      ...row,
      provider: AuthProvider.LOCAL,
      avatarUrl: null,
    });
    const passwordToken = {
      ...token,
      firebase: { sign_in_provider: 'password' },
    } as unknown as DecodedIdToken;
    await service.resolve(passwordToken);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(1);

    // Next sign-in via Google needs provider/avatar sync -> must bypass cache and update DB.
    prisma.user.update.mockResolvedValue({
      ...row,
      provider: AuthProvider.GOOGLE,
      avatarUrl: 'https://cdn.example.com/pic.png',
    });
    await service.resolve({
      ...token,
      picture: 'https://cdn.example.com/pic.png',
    } as unknown as DecodedIdToken);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(2);
    expect(prisma.user.update).toHaveBeenCalledTimes(1);

    // Changing email in token bypasses cached entry.
    await service.resolve({
      ...token,
      email: 'changed@example.com',
      picture: 'https://cdn.example.com/pic.png',
    } as unknown as DecodedIdToken);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(3);

    // Capacity bound (1,000): inserting 1,001 distinct users evicts the oldest entry.
    service.invalidateCache();
    prisma.user.findUnique.mockReset();
    for (let i = 0; i < 1001; i += 1) {
      const uid = `uid-${i}`;
      prisma.user.findUnique.mockResolvedValueOnce({
        ...row,
        id: `user-${i}`,
        firebaseUid: uid,
        email: `u${i}@example.com`,
      });
      await service.resolve({
        ...token,
        uid,
        email: `u${i}@example.com`,
      } as unknown as DecodedIdToken);
    }
    // uid-1000 is cached (no extra DB call), while uid-0 was evicted (triggers DB call).
    await service.resolve({
      ...token,
      uid: 'uid-1000',
      email: 'u1000@example.com',
    } as unknown as DecodedIdToken);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(1001);

    prisma.user.findUnique.mockResolvedValueOnce({
      ...row,
      id: 'user-0',
      firebaseUid: 'uid-0',
      email: 'u0@example.com',
    });
    await service.resolve({
      ...token,
      uid: 'uid-0',
      email: 'u0@example.com',
    } as unknown as DecodedIdToken);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(1002);
  });

  it('verifies revocation/existence before auto-provisioning so stale JWTs cannot resurrect deleted users', async () => {
    const verify = jest.fn().mockRejectedValueOnce(
      new UnauthorizedException({ code: 'AUTH_INVALID_TOKEN', message: 'Phiên đăng nhập hết hạn hoặc không hợp lệ.' }),
    );
    const guardedService = new FirebaseUserService(
      prisma as unknown as PrismaService,
      { enabled: true, verify } as unknown as FirebaseTokenService,
    );
    prisma.user.findUnique.mockResolvedValueOnce(null);

    await expect(guardedService.resolve(token, 'stale-jwt-after-delete')).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
    expect(verify).toHaveBeenCalledWith('stale-jwt-after-delete', true);
    expect(prisma.user.create).not.toHaveBeenCalled();

    verify.mockResolvedValueOnce(token);
    prisma.user.findUnique.mockResolvedValueOnce(null);
    prisma.user.create.mockResolvedValueOnce(row);
    await expect(guardedService.resolve(token, 'fresh-jwt')).resolves.toMatchObject({ sub: row.id });
    expect(verify).toHaveBeenLastCalledWith('fresh-jwt', true);
    expect(prisma.user.create).toHaveBeenCalledTimes(1);
  });
});

import { useQueryClient } from '@tanstack/react-query';
import * as SecureStore from 'expo-secure-store';
import { createContext, type ReactNode, useCallback, useContext, useEffect, useMemo, useState } from 'react';

import { setAuthToken } from '../api/client';
import { api } from '../api/endpoints';
import { queryKeys } from '../api/hooks';
import type { User } from '../api/types';

const TOKEN_KEY = 'roadlink.token';

type AuthState = {
  user: User | null;
  ready: boolean;
  login: (email: string, password: string) => Promise<void>;
  signup: (input: { email: string; password: string; full_name: string; locale: string }) => Promise<void>;
  logout: () => Promise<void>;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [ready, setReady] = useState(false);
  const queryClient = useQueryClient();

  // Restore the session from the device keychain / keystore.
  useEffect(() => {
    (async () => {
      try {
        const token = await SecureStore.getItemAsync(TOKEN_KEY);
        if (token) {
          setAuthToken(token);
          setUser(await api.me());
        }
      } catch {
        setAuthToken(null);
        await SecureStore.deleteItemAsync(TOKEN_KEY).catch(() => undefined);
      } finally {
        setReady(true);
      }
    })();
  }, []);

  const persist = useCallback(async (token: string, nextUser: User) => {
    // Readable only while the device is unlocked, and never restored on another device.
    await SecureStore.setItemAsync(TOKEN_KEY, token, {
      keychainAccessible: SecureStore.WHEN_UNLOCKED_THIS_DEVICE_ONLY,
    });
    setAuthToken(token);
    setUser(nextUser);
  }, []);

  const value = useMemo<AuthState>(
    () => ({
      user,
      ready,
      login: async (email, password) => {
        const session = await api.login(email, password);
        await persist(session.token, session.user);
      },
      signup: async (input) => {
        const session = await api.signup(input);
        await persist(session.token, session.user);
      },
      logout: async () => {
        // Revoke the token server-side; being offline must not prevent a local logout.
        api.logout().catch(() => undefined);
        setAuthToken(null);
        setUser(null);
        // The next person using this device must not see cached bookings.
        queryClient.removeQueries({ queryKey: queryKeys.bookings });
        await SecureStore.deleteItemAsync(TOKEN_KEY);
      },
    }),
    [user, ready, persist, queryClient],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside <AuthProvider>');
  return ctx;
}

import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react-native';
import * as SecureStore from 'expo-secure-store';
import type { ReactNode } from 'react';

import { queryKeys } from '../api/hooks';
import { AuthProvider, useAuth } from '../auth/AuthContext';

it('revokes the token and forgets cached bookings on logout', async () => {
  const fetch = (globalThis.fetch = jest.fn().mockResolvedValue({
    ok: true,
    status: 200,
    json: async () => ({ token: 'jwt-1', user: { id: 1, email: 'a@example.com' } }),
  }) as jest.Mock);
  const client = new QueryClient();
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>
      <AuthProvider>{children}</AuthProvider>
    </QueryClientProvider>
  );
  const { result } = await renderHook(() => useAuth(), { wrapper });
  await waitFor(() => expect(result.current.ready).toBe(true));

  await act(() => result.current.login('a@example.com', 'password123'));
  client.setQueryData(queryKeys.bookings, [{ reference: 'RL-1' }]);
  client.setQueryData(queryKeys.booking('RL-1'), { reference: 'RL-1' });

  await act(() => result.current.logout());

  const [url, init] = fetch.mock.calls.at(-1);
  expect(url).toContain('/api/v1/auth/logout');
  expect(init.headers.Authorization).toBe('Bearer jwt-1');
  expect(result.current.user).toBeNull();
  expect(client.getQueryData(queryKeys.bookings)).toBeUndefined();
  expect(client.getQueryData(queryKeys.booking('RL-1'))).toBeUndefined();
  expect(await SecureStore.getItemAsync('roadlink.token')).toBeNull();
});

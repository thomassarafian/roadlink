import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { useState } from 'react';

import { ApiError } from '../api/client';
import { AuthProvider } from '../auth/AuthContext';
import { colors } from '../components/theme';
import { t } from '../i18n';

export default function RootLayout() {
  const [queryClient] = useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: {
            // Don't hammer the API on 4xx; retry transient failures (network, 5xx) twice.
            retry: (count, error) => !(error instanceof ApiError && error.status >= 400 && error.status < 500) && count < 2,
          },
        },
      }),
  );

  return (
    <QueryClientProvider client={queryClient}>
      <AuthProvider>
        <StatusBar style="light" />
        <Stack
          screenOptions={{
            headerStyle: { backgroundColor: colors.primary },
            headerTintColor: '#fff',
            contentStyle: { backgroundColor: colors.background },
          }}
        >
          <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
          <Stack.Screen name="results" options={{ title: t('results.title') }} />
          <Stack.Screen name="trip/[id]" options={{ title: '' }} />
          <Stack.Screen name="booking/[reference]" options={{ title: '' }} />
          <Stack.Screen name="login" options={{ presentation: 'modal', title: t('auth.login') }} />
        </Stack>
      </AuthProvider>
    </QueryClientProvider>
  );
}

import { router } from 'expo-router';
import { ActivityIndicator, FlatList, StyleSheet, Text, View } from 'react-native';

import { useBookings } from '../../api/hooks';
import { useAuth } from '../../auth/AuthContext';
import { Button } from '../../components/Button';
import { ErrorBanner } from '../../components/ErrorBanner';
import { colors, spacing } from '../../components/theme';
import { TripCard } from '../../components/TripCard';
import { t } from '../../i18n';

export default function BookingsScreen() {
  const { user } = useAuth();
  const bookings = useBookings(!!user);

  if (!user) {
    return (
      <View style={styles.center}>
        <Button title={t('auth.login')} onPress={() => router.push('/login')} />
      </View>
    );
  }
  if (bookings.isPending) return <ActivityIndicator style={styles.loader} color={colors.primary} />;
  if (bookings.isError) return <ErrorBanner error={bookings.error} onRetry={() => bookings.refetch()} />;

  return (
    <FlatList
      data={bookings.data}
      keyExtractor={(b) => b.reference}
      contentContainerStyle={styles.list}
      refreshing={bookings.isRefetching}
      onRefresh={() => bookings.refetch()}
      ListEmptyComponent={<Text style={styles.empty}>{t('booking.none')}</Text>}
      renderItem={({ item }) => (
        <View style={styles.item}>
          <Text style={styles.meta}>
            {item.reference} · {t(`booking.status.${item.status}`)}
          </Text>
          <TripCard
            trip={item.trip}
            onPress={() => router.push({ pathname: '/booking/[reference]', params: { reference: item.reference } })}
          />
        </View>
      )}
    />
  );
}

const styles = StyleSheet.create({
  center: { flex: 1, justifyContent: 'center', padding: spacing.xl },
  loader: { marginTop: spacing.xl },
  list: { padding: spacing.lg, gap: spacing.lg },
  item: { gap: spacing.xs },
  meta: { color: colors.muted, fontWeight: '600' },
  empty: { textAlign: 'center', color: colors.muted, marginTop: spacing.xl },
});

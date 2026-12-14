import { Pressable, StyleSheet, Text, View } from 'react-native';

import type { Trip } from '../api/types';
import { t } from '../i18n';
import { formatDuration, formatMoney, formatTime } from '../utils/format';
import { colors, radius, spacing } from './theme';

export function TripCard({ trip, onPress }: { trip: Trip; onPress?: () => void }) {
  const lowStock = trip.available_seats !== undefined && trip.available_seats <= 5;
  return (
    <Pressable onPress={onPress} style={styles.card} accessibilityRole="button" testID={`trip-${trip.id}`}>
      <View style={styles.row}>
        <View>
          <Text style={styles.time}>
            {formatTime(trip.departs_at, trip.origin.time_zone)} → {formatTime(trip.arrives_at, trip.destination.time_zone)}
          </Text>
          <Text style={styles.muted}>
            {trip.origin.name} → {trip.destination.name}
          </Text>
        </View>
        <Text style={styles.price}>{formatMoney(trip.price)}</Text>
      </View>
      <View style={styles.row}>
        <Text style={styles.muted}>
          {formatDuration(trip.duration_minutes)} · {trip.operator.name}
        </Text>
        {trip.available_seats !== undefined ? (
          <Text style={[styles.muted, lowStock && styles.low]}>
            {t('results.seatsLeft', { count: trip.available_seats })}
          </Text>
        ) : null}
      </View>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  card: {
    backgroundColor: colors.surface,
    borderRadius: radius.lg,
    padding: spacing.lg,
    gap: spacing.sm,
    borderWidth: 1,
    borderColor: colors.border,
  },
  row: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'flex-start' },
  time: { fontSize: 18, fontWeight: '700', color: colors.text },
  price: { fontSize: 18, fontWeight: '700', color: colors.primary },
  muted: { color: colors.muted, marginTop: 2 },
  low: { color: colors.danger, fontWeight: '600' },
});

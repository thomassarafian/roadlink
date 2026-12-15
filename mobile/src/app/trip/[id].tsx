import { router, Stack, useLocalSearchParams } from 'expo-router';
import { useRef, useState } from 'react';
import { ActivityIndicator, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';

import { ApiError, uuid } from '../../api/client';
import { useCreateBooking, useTrip } from '../../api/hooks';
import { useAuth } from '../../auth/AuthContext';
import { Button } from '../../components/Button';
import { ErrorBanner } from '../../components/ErrorBanner';
import { SeatMap } from '../../components/SeatMap';
import { colors, radius, spacing } from '../../components/theme';
import { TripCard } from '../../components/TripCard';
import { t } from '../../i18n';
import { formatDate } from '../../utils/format';

export default function TripScreen() {
  const { id, passengers: passengersParam } = useLocalSearchParams<{ id: string; passengers?: string }>();
  // Comes from the URL, so possibly from a deep link: never trust it as an array size.
  const passengerCount = Math.min(6, Math.max(1, Math.trunc(Number(passengersParam)) || 1));
  const { user } = useAuth();
  const trip = useTrip(Number(id));
  const createBooking = useCreateBooking();

  const [seats, setSeats] = useState<string[]>([]);
  const [names, setNames] = useState<string[]>(() => Array(passengerCount).fill(''));
  // One key per booking attempt: a retry after a timeout replays the same request server-side.
  const idempotencyKey = useRef(uuid());

  if (trip.isPending) return <ActivityIndicator style={{ marginTop: spacing.xl }} color={colors.primary} />;
  if (trip.isError) return <ErrorBanner error={trip.error} onRetry={() => trip.refetch()} />;

  const ready = seats.length === passengerCount && names.every((n) => n.trim().length > 1);

  const submit = () => {
    if (!user) {
      router.push('/login');
      return;
    }
    createBooking.mutate(
      {
        tripId: trip.data.id,
        idempotencyKey: idempotencyKey.current,
        passengers: seats.map((seat, i) => ({ seat_number: seat, full_name: names[i].trim() })),
      },
      {
        onSuccess: (booking) => router.replace({ pathname: '/booking/[reference]', params: { reference: booking.reference } }),
        onError: (error) => {
          if (error instanceof ApiError && error.code === 'seats_unavailable') {
            const taken = (error.details.seats as string[] | undefined) ?? [];
            setSeats((current) => current.filter((s) => !taken.includes(s)));
            idempotencyKey.current = uuid(); // a different selection is a new attempt
            trip.refetch();
          }
        },
      },
    );
  };

  return (
    <ScrollView contentContainerStyle={styles.container} keyboardShouldPersistTaps="handled">
      <Stack.Screen options={{ title: formatDate(trip.data.departs_at, trip.data.origin.time_zone) }} />
      <TripCard trip={trip.data} />

      <Text style={styles.section}>{t('trip.chooseSeats', { count: passengerCount })}</Text>
      <SeatMap seats={trip.data.seat_map} selected={seats} maxSelectable={passengerCount} onChange={setSeats} />

      {names.map((name, i) => (
        <View key={i} style={styles.field}>
          <Text style={styles.label}>
            {t('trip.passengerName', { index: i + 1 })} {seats[i] ? `· ${seats[i]}` : ''}
          </Text>
          <TextInput
            testID={`passenger-${i}`}
            style={styles.input}
            value={name}
            autoComplete="name"
            onChangeText={(v) => setNames((prev) => prev.map((p, j) => (j === i ? v : p)))}
          />
        </View>
      ))}

      {createBooking.isError ? <ErrorBanner error={createBooking.error} /> : null}
      <Button
        testID="hold-seats"
        title={user ? t('trip.continue') : t('trip.loginRequired')}
        onPress={submit}
        disabled={!!user && !ready}
        loading={createBooking.isPending}
      />
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { padding: spacing.lg, gap: spacing.md, paddingBottom: spacing.xl * 2 },
  section: { fontSize: 18, fontWeight: '700', color: colors.text, marginTop: spacing.sm },
  field: { gap: spacing.xs },
  label: { color: colors.muted, fontSize: 13, fontWeight: '600' },
  input: { backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, padding: spacing.md, fontSize: 16 },
});

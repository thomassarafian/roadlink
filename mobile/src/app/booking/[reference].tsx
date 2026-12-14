import { Stack, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { ActivityIndicator, Alert, ScrollView, StyleSheet, Text, View } from 'react-native';

import { useBooking, useCancelBooking, useConfirmBooking } from '../../api/hooks';
import { Button } from '../../components/Button';
import { Countdown } from '../../components/Countdown';
import { ErrorBanner } from '../../components/ErrorBanner';
import { colors, radius, spacing } from '../../components/theme';
import { TripCard } from '../../components/TripCard';
import { t } from '../../i18n';
import { formatMoney } from '../../utils/format';

export default function BookingScreen() {
  const { reference } = useLocalSearchParams<{ reference: string }>();
  const booking = useBooking(reference);
  const confirm = useConfirmBooking(reference);
  const cancel = useCancelBooking(reference);
  const [holdExpired, setHoldExpired] = useState(false);

  if (booking.isPending) return <ActivityIndicator style={{ marginTop: spacing.xl }} color={colors.primary} />;
  if (booking.isError) return <ErrorBanner error={booking.error} onRetry={() => booking.refetch()} />;

  const b = booking.data;

  const askCancel = () =>
    Alert.alert(t('booking.cancelConfirm'), b.refundable ? t('booking.refundable') : t('booking.notRefundable'), [
      { text: t('common.no'), style: 'cancel' },
      { text: t('common.yes'), style: 'destructive', onPress: () => cancel.mutate() },
    ]);

  return (
    <ScrollView contentContainerStyle={styles.container}>
      <Stack.Screen options={{ title: b.reference }} />
      <View style={[styles.status, styles[b.status]]}>
        <Text style={styles.statusText}>{t(`booking.status.${b.status}`)}</Text>
      </View>

      <TripCard trip={b.trip} />

      <View style={styles.card}>
        <Text style={styles.label}>{t('booking.reference')}</Text>
        <Text style={styles.reference} selectable>
          {b.reference}
        </Text>
        {b.passengers.map((p) => (
          <Text key={p.seat_number} style={styles.passenger}>
            {p.seat_number} · {p.full_name}
          </Text>
        ))}
        <Text style={styles.total}>{formatMoney(b.total)}</Text>
      </View>

      {b.status === 'pending' && b.expires_at ? (
        holdExpired ? (
          <Text style={styles.warning}>{t('booking.expired')}</Text>
        ) : (
          <>
            <Countdown until={b.expires_at} onExpire={() => setHoldExpired(true)} />
            {confirm.isError ? <ErrorBanner error={confirm.error} /> : null}
            {/* Demo payment tokens: "tok_visa" succeeds, "tok_declined" is refused by the fake PSP. */}
            <Button
              testID="pay"
              title={t('booking.pay', { amount: formatMoney(b.total) })}
              onPress={() => confirm.mutate('tok_visa')}
              loading={confirm.isPending}
            />
          </>
        )
      ) : null}

      {b.status === 'confirmed' ? (
        <>
          <Text style={styles.muted}>{b.refundable ? t('booking.refundable') : t('booking.notRefundable')}</Text>
          {cancel.isError ? <ErrorBanner error={cancel.error} /> : null}
          <Button title={t('booking.cancel')} variant="danger" onPress={askCancel} loading={cancel.isPending} />
        </>
      ) : null}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { padding: spacing.lg, gap: spacing.md },
  status: { alignSelf: 'flex-start', paddingHorizontal: spacing.md, paddingVertical: spacing.xs, borderRadius: radius.lg },
  pending: { backgroundColor: colors.seatHeld },
  confirmed: { backgroundColor: colors.seatFree },
  cancelled: { backgroundColor: colors.seatTaken },
  expired: { backgroundColor: colors.seatTaken },
  statusText: { fontWeight: '700', color: colors.text },
  card: { backgroundColor: colors.surface, borderRadius: radius.lg, padding: spacing.lg, gap: spacing.xs, borderWidth: 1, borderColor: colors.border },
  label: { color: colors.muted, fontSize: 12 },
  reference: { fontSize: 22, fontWeight: '800', letterSpacing: 1, color: colors.text },
  passenger: { color: colors.text },
  total: { fontSize: 18, fontWeight: '700', color: colors.primary, marginTop: spacing.sm },
  warning: { color: colors.danger, fontWeight: '600' },
  muted: { color: colors.muted },
});

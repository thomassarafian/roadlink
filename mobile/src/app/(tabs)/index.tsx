import { router } from 'expo-router';
import { useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';

import type { Station } from '../../api/types';
import { Button } from '../../components/Button';
import { StationField } from '../../components/StationField';
import { colors, radius, spacing } from '../../components/theme';
import { t } from '../../i18n';
import { isoDate } from '../../utils/format';

const DATE_CHOICES = Array.from({ length: 7 }, (_, i) => i);

export default function SearchScreen() {
  const [origin, setOrigin] = useState<Station | null>(null);
  const [destination, setDestination] = useState<Station | null>(null);
  const [dayOffset, setDayOffset] = useState(0);
  const [passengers, setPassengers] = useState(1);

  const submit = () => {
    if (!origin || !destination) return;
    router.push({
      pathname: '/results',
      params: { origin: origin.code, destination: destination.code, date: isoDate(dayOffset), passengers: String(passengers) },
    });
  };

  return (
    <ScrollView contentContainerStyle={styles.container} keyboardShouldPersistTaps="handled">
      <Text style={styles.title}>{t('search.title')}</Text>

      <StationField key={`o-${origin?.code}`} label={t('search.from')} value={origin} onSelect={setOrigin} testID="origin" />
      <Pressable
        style={styles.swap}
        onPress={() => {
          setOrigin(destination);
          setDestination(origin);
        }}
      >
        <Text style={styles.swapText}>⇅ {t('search.swap')}</Text>
      </Pressable>
      <StationField key={`d-${destination?.code}`} label={t('search.to')} value={destination} onSelect={setDestination} testID="destination" />

      <Text style={styles.label}>{t('search.date')}</Text>
      <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.chips}>
        {DATE_CHOICES.map((offset) => {
          const date = new Date();
          date.setDate(date.getDate() + offset);
          const label =
            offset === 0 ? t('search.today') : offset === 1 ? t('search.tomorrow') : date.toLocaleDateString(undefined, { weekday: 'short', day: 'numeric' });
          return (
            <Pressable
              key={offset}
              onPress={() => setDayOffset(offset)}
              style={[styles.chip, dayOffset === offset && styles.chipActive]}
            >
              <Text style={[styles.chipText, dayOffset === offset && styles.chipTextActive]}>{label}</Text>
            </Pressable>
          );
        })}
      </ScrollView>

      <Text style={styles.label}>{t('search.passengers')}</Text>
      <View style={styles.stepper}>
        <Pressable accessibilityLabel="-" style={styles.stepButton} onPress={() => setPassengers((p) => Math.max(1, p - 1))}>
          <Text style={styles.stepText}>−</Text>
        </Pressable>
        <Text style={styles.count}>{passengers}</Text>
        <Pressable accessibilityLabel="+" style={styles.stepButton} onPress={() => setPassengers((p) => Math.min(6, p + 1))}>
          <Text style={styles.stepText}>+</Text>
        </Pressable>
      </View>

      <Button title={t('search.submit')} onPress={submit} disabled={!origin || !destination} testID="search-submit" />
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { padding: spacing.lg, gap: spacing.md },
  title: { fontSize: 26, fontWeight: '800', color: colors.text, marginBottom: spacing.sm },
  label: { color: colors.muted, fontSize: 13, fontWeight: '600', marginTop: spacing.sm },
  swap: { alignSelf: 'flex-end' },
  swapText: { color: colors.primary, fontWeight: '600' },
  chips: { gap: spacing.sm },
  chip: { paddingHorizontal: spacing.md, paddingVertical: spacing.sm, borderRadius: radius.lg, backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border },
  chipActive: { backgroundColor: colors.primary, borderColor: colors.primary },
  chipText: { color: colors.text },
  chipTextActive: { color: '#fff', fontWeight: '600' },
  stepper: { flexDirection: 'row', alignItems: 'center', gap: spacing.lg, marginBottom: spacing.md },
  stepButton: { width: 40, height: 40, borderRadius: 20, backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border, alignItems: 'center', justifyContent: 'center' },
  stepText: { fontSize: 20, color: colors.primary },
  count: { fontSize: 18, fontWeight: '700', minWidth: 20, textAlign: 'center' },
});

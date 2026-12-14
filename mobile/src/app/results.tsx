import { router, Stack, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { ActivityIndicator, FlatList, Pressable, StyleSheet, Text, View } from 'react-native';

import { useTripSearch } from '../api/hooks';
import type { SearchParams } from '../api/types';
import { ErrorBanner } from '../components/ErrorBanner';
import { colors, radius, spacing } from '../components/theme';
import { TripCard } from '../components/TripCard';
import { t } from '../i18n';

const SORTS = ['departure', 'price', 'duration'] as const;

export default function ResultsScreen() {
  const params = useLocalSearchParams<{ origin: string; destination: string; date: string; passengers: string }>();
  const [sort, setSort] = useState<NonNullable<SearchParams['sort']>>('departure');
  const passengers = Number(params.passengers ?? 1);
  const search = useTripSearch({ origin: params.origin, destination: params.destination, date: params.date, passengers, sort });

  return (
    <View style={styles.container}>
      <Stack.Screen options={{ title: `${params.origin} → ${params.destination}` }} />
      <View style={styles.sorts}>
        {SORTS.map((key) => (
          <Pressable key={key} onPress={() => setSort(key)} style={[styles.sort, sort === key && styles.sortActive]}>
            <Text style={[styles.sortText, sort === key && styles.sortTextActive]}>{t(`results.sort.${key}`)}</Text>
          </Pressable>
        ))}
      </View>

      {search.isPending ? (
        <ActivityIndicator style={styles.loader} color={colors.primary} />
      ) : search.isError ? (
        <ErrorBanner error={search.error} onRetry={() => search.refetch()} />
      ) : (
        <FlatList
          data={search.data}
          keyExtractor={(trip) => String(trip.id)}
          contentContainerStyle={styles.list}
          refreshing={search.isRefetching}
          onRefresh={() => search.refetch()}
          ListEmptyComponent={<Text style={styles.empty}>{t('results.empty')}</Text>}
          renderItem={({ item }) => (
            <TripCard
              trip={item}
              onPress={() => router.push({ pathname: '/trip/[id]', params: { id: String(item.id), passengers: String(passengers) } })}
            />
          )}
        />
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  sorts: { flexDirection: 'row', gap: spacing.sm, padding: spacing.lg, paddingBottom: 0 },
  sort: { paddingHorizontal: spacing.md, paddingVertical: spacing.sm, borderRadius: radius.lg, borderWidth: 1, borderColor: colors.border, backgroundColor: colors.surface },
  sortActive: { backgroundColor: colors.primaryDark, borderColor: colors.primaryDark },
  sortText: { color: colors.text },
  sortTextActive: { color: '#fff', fontWeight: '600' },
  list: { padding: spacing.lg, gap: spacing.md },
  loader: { marginTop: spacing.xl },
  empty: { textAlign: 'center', color: colors.muted, marginTop: spacing.xl },
});

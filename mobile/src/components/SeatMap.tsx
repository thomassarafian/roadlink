import { Pressable, StyleSheet, Text, View } from 'react-native';

import type { SeatState } from '../api/types';
import { t } from '../i18n';
import { colors, radius, spacing } from './theme';

type Props = {
  seats: { seat: string; state: SeatState }[];
  selected: string[];
  maxSelectable: number;
  onChange: (selected: string[]) => void;
};

/** Groups "1A", "1B"… by row and renders a 2+2 bus layout with an aisle. */
export function SeatMap({ seats, selected, maxSelectable, onChange }: Props) {
  const rows = new Map<number, { seat: string; state: SeatState }[]>();
  for (const s of seats) {
    const row = parseInt(s.seat, 10);
    rows.set(row, [...(rows.get(row) ?? []), s]);
  }

  const toggle = (seat: string) => {
    if (selected.includes(seat)) onChange(selected.filter((s) => s !== seat));
    else if (selected.length < maxSelectable) onChange([...selected, seat]);
    else onChange([...selected.slice(1), seat]); // replace the oldest pick
  };

  return (
    <View style={styles.bus}>
      <Legend />
      {[...rows.entries()].map(([row, rowSeats]) => (
        <View key={row} style={styles.row}>
          {rowSeats.map((s, index) => {
            const isSelected = selected.includes(s.seat);
            const disabled = s.state !== 'available';
            return (
              <View key={s.seat} style={index === Math.ceil(rowSeats.length / 2) - 1 ? styles.beforeAisle : undefined}>
                <Pressable
                  testID={`seat-${s.seat}`}
                  accessibilityRole="checkbox"
                  accessibilityLabel={`Seat ${s.seat}, ${s.state}`}
                  accessibilityState={{ checked: isSelected, disabled }}
                  disabled={disabled}
                  onPress={() => toggle(s.seat)}
                  style={[styles.seat, styles[s.state], isSelected && styles.selected]}
                >
                  <Text style={[styles.seatLabel, isSelected && styles.selectedLabel]}>{s.seat}</Text>
                </Pressable>
              </View>
            );
          })}
        </View>
      ))}
    </View>
  );
}

function Legend() {
  const items: [keyof typeof legendStyles, string][] = [
    ['available', t('trip.legend.available')],
    ['held', t('trip.legend.held')],
    ['booked', t('trip.legend.booked')],
    ['selected', t('trip.legend.selected')],
  ];
  return (
    <View style={styles.legend}>
      {items.map(([key, label]) => (
        <View key={key} style={styles.legendItem}>
          <View style={[styles.swatch, legendStyles[key]]} />
          <Text style={styles.legendLabel}>{label}</Text>
        </View>
      ))}
    </View>
  );
}

const legendStyles = StyleSheet.create({
  available: { backgroundColor: colors.seatFree },
  held: { backgroundColor: colors.seatHeld },
  booked: { backgroundColor: colors.seatTaken },
  selected: { backgroundColor: colors.primary },
});

const styles = StyleSheet.create({
  bus: { backgroundColor: colors.surface, borderRadius: radius.lg, padding: spacing.lg, gap: spacing.sm, alignSelf: 'center' },
  row: { flexDirection: 'row', gap: spacing.sm, justifyContent: 'center' },
  beforeAisle: { marginRight: spacing.xl },
  seat: { width: 44, height: 44, borderRadius: radius.sm, alignItems: 'center', justifyContent: 'center' },
  available: legendStyles.available,
  held: legendStyles.held,
  booked: legendStyles.booked,
  selected: legendStyles.selected,
  seatLabel: { fontSize: 12, color: colors.text, fontWeight: '600' },
  selectedLabel: { color: '#fff' },
  legend: { flexDirection: 'row', flexWrap: 'wrap', gap: spacing.md, marginBottom: spacing.sm },
  legendItem: { flexDirection: 'row', alignItems: 'center', gap: spacing.xs },
  swatch: { width: 14, height: 14, borderRadius: 3 },
  legendLabel: { fontSize: 12, color: colors.muted },
});

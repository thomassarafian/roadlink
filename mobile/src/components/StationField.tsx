import { useEffect, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';

import { useStations } from '../api/hooks';
import type { Station } from '../api/types';
import { t } from '../i18n';
import { colors, radius, spacing } from './theme';

/**
 * Autocomplete input backed by GET /api/v1/stations?q= (debounced).
 * The parent remounts it with `key` when the value changes from outside (e.g. swap).
 */
export function StationField({
  label,
  value,
  onSelect,
  testID,
}: {
  label: string;
  value: Station | null;
  onSelect: (station: Station) => void;
  testID?: string;
}) {
  const [text, setText] = useState(value ? value.name : '');
  const [query, setQuery] = useState('');
  const [open, setOpen] = useState(false);
  const { data = [] } = useStations(query);

  useEffect(() => {
    const id = setTimeout(() => setQuery(text), 250);
    return () => clearTimeout(id);
  }, [text]);

  return (
    <View style={styles.wrapper}>
      <Text style={styles.label}>{label}</Text>
      <TextInput
        testID={testID}
        style={styles.input}
        value={text}
        placeholder={t('search.pickStation')}
        onFocus={() => setOpen(true)}
        onChangeText={(v) => {
          setText(v);
          setOpen(true);
        }}
      />
      {open && data.length > 0 ? (
        // At most 20 results: no need for a FlatList, which can't be nested in the screen's ScrollView.
        <ScrollView style={styles.list} keyboardShouldPersistTaps="handled" nestedScrollEnabled>
          {data.map((item) => (
            <Pressable
              key={item.code}
              style={styles.option}
              onPress={() => {
                onSelect(item);
                setOpen(false);
              }}
            >
              <Text style={styles.optionTitle}>{item.name}</Text>
              <Text style={styles.optionSub}>
                {item.city} · {item.country_code}
              </Text>
            </Pressable>
          ))}
        </ScrollView>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: { gap: spacing.xs },
  label: { color: colors.muted, fontSize: 13, fontWeight: '600' },
  input: {
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    padding: spacing.md,
    fontSize: 16,
  },
  list: { maxHeight: 200, backgroundColor: colors.surface, borderRadius: radius.md, borderWidth: 1, borderColor: colors.border },
  option: { padding: spacing.md, borderBottomWidth: StyleSheet.hairlineWidth, borderBottomColor: colors.border },
  optionTitle: { fontWeight: '600', color: colors.text },
  optionSub: { color: colors.muted, fontSize: 12 },
});

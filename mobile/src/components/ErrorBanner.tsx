import { StyleSheet, Text, View } from 'react-native';

import { ApiError } from '../api/client';
import { t } from '../i18n';
import { Button } from './Button';
import { colors, radius, spacing } from './theme';

export function ErrorBanner({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  const message =
    error instanceof ApiError ? (error.isNetworkError ? t('common.offline') : error.message) : String(error);
  return (
    <View style={styles.box} accessibilityRole="alert">
      <Text style={styles.text}>{message}</Text>
      {error instanceof ApiError && error.requestId ? <Text style={styles.ref}>ID: {error.requestId}</Text> : null}
      {onRetry ? <Button title={t('common.retry')} onPress={onRetry} variant="secondary" /> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  box: { backgroundColor: '#FDECEA', padding: spacing.md, borderRadius: radius.md, gap: spacing.sm, margin: spacing.lg },
  text: { color: colors.danger, fontWeight: '500' },
  ref: { color: colors.muted, fontSize: 11 },
});

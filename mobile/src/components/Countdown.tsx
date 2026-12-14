import { useEffect, useState } from 'react';
import { Text } from 'react-native';

import { t } from '../i18n';
import { formatCountdown } from '../utils/format';
import { colors } from './theme';

/** Shows the remaining seat-hold time and notifies when it reaches zero. */
export function Countdown({ until, onExpire }: { until: string; onExpire?: () => void }) {
  const [now, setNow] = useState(() => Date.now());
  const remaining = new Date(until).getTime() - now;

  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    if (remaining <= 0) onExpire?.();
  }, [remaining <= 0]); // eslint-disable-line react-hooks/exhaustive-deps

  return (
    <Text style={{ color: remaining < 120_000 ? colors.danger : colors.muted, fontWeight: '600' }}>
      {t('booking.holdExpiresIn', { time: formatCountdown(remaining) })}
    </Text>
  );
}

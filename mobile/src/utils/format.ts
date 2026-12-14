import { currentLanguage } from '../i18n';
import type { Money } from '../api/types';

const localeTag = () => (currentLanguage() === 'fr' ? 'fr-FR' : 'en-GB');

export function formatMoney({ cents, currency }: Money, locale = localeTag()): string {
  return new Intl.NumberFormat(locale, { style: 'currency', currency }).format(cents / 100);
}

/** Departure/arrival times are shown in the station's own time zone, not the phone's. */
export function formatTime(iso: string, timeZone: string, locale = localeTag()): string {
  return new Intl.DateTimeFormat(locale, { hour: '2-digit', minute: '2-digit', hour12: false, timeZone }).format(
    new Date(iso),
  );
}

export function formatDate(iso: string, timeZone: string, locale = localeTag()): string {
  return new Intl.DateTimeFormat(locale, { weekday: 'short', day: 'numeric', month: 'short', timeZone }).format(
    new Date(iso),
  );
}

export function formatDuration(minutes: number): string {
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  return m === 0 ? `${h}h` : `${h}h${String(m).padStart(2, '0')}`;
}

export function formatCountdown(ms: number): string {
  const total = Math.max(0, Math.floor(ms / 1000));
  return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, '0')}`;
}

/** Local calendar date as YYYY-MM-DD, offset by `days`. */
export function isoDate(days = 0, from = new Date()): string {
  const d = new Date(from.getFullYear(), from.getMonth(), from.getDate() + days);
  return [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-');
}

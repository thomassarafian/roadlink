import { formatCountdown, formatDuration, formatMoney, formatTime, isoDate } from '../utils/format';

describe('format utils', () => {
  it('formats money from cents in the trip currency', () => {
    expect(formatMoney({ cents: 2900, currency: 'EUR' }, 'en-GB')).toBe('€29.00');
    expect(formatMoney({ cents: 14900, currency: 'PLN' }, 'en-GB')).toContain('149.00');
  });

  it("shows times in the station's time zone, not the device's", () => {
    const iso = '2026-12-15T06:00:00Z';
    expect(formatTime(iso, 'Europe/Paris', 'en-GB')).toBe('07:00');
    expect(formatTime(iso, 'Europe/Warsaw', 'en-GB')).toBe('07:00');
    expect(formatTime(iso, 'Europe/London', 'en-GB')).toBe('06:00');
  });

  it('formats durations and countdowns', () => {
    expect(formatDuration(270)).toBe('4h30');
    expect(formatDuration(120)).toBe('2h');
    expect(formatCountdown(125_000)).toBe('2:05');
    expect(formatCountdown(-10)).toBe('0:00');
  });

  it('builds local ISO dates', () => {
    expect(isoDate(1, new Date(2026, 11, 31))).toBe('2027-01-01');
  });
});

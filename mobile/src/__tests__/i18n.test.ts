import { setLanguage, t } from '../i18n';

describe('i18n', () => {
  afterEach(() => setLanguage('en'));

  it('interpolates variables', () => {
    expect(t('results.seatsLeft', { count: 3 })).toBe('3 seats left');
  });

  it('switches language', () => {
    setLanguage('fr');
    expect(t('booking.pay', { amount: '29,00 €' })).toBe('Payer 29,00 €');
  });
});

import { getLocales } from 'expo-localization';

const en = {
  tabs: { search: 'Search', bookings: 'My trips', account: 'Account' },
  search: {
    title: 'Where to?',
    from: 'From',
    to: 'To',
    date: 'Date',
    passengers: 'Passengers',
    submit: 'Search buses',
    swap: 'Swap',
    today: 'Today',
    tomorrow: 'Tomorrow',
    pickStation: 'Search a city or station',
  },
  results: {
    title: 'Departures',
    empty: 'No bus matches this search. Try another date.',
    seatsLeft: '{count} seats left',
    sort: { departure: 'Earliest', price: 'Cheapest', duration: 'Fastest' },
  },
  trip: {
    chooseSeats: 'Choose {count} seat(s)',
    passengerName: 'Passenger {index} full name',
    continue: 'Hold seats & continue',
    legend: { available: 'Free', held: 'On hold', booked: 'Taken', selected: 'Yours' },
    loginRequired: 'Sign in to book',
  },
  booking: {
    pay: 'Pay {amount}',
    holdExpiresIn: 'Seats held for {time}',
    expired: 'Your hold expired. Please choose seats again.',
    confirmed: 'Booking confirmed',
    cancel: 'Cancel booking',
    cancelConfirm: 'Cancel this booking?',
    refundable: 'Free cancellation (full refund)',
    notRefundable: 'Less than 24h before departure: no refund',
    reference: 'Reference',
    status: { pending: 'Awaiting payment', confirmed: 'Confirmed', cancelled: 'Cancelled', expired: 'Expired' },
    none: 'No trips yet. Your bookings will appear here.',
  },
  auth: {
    login: 'Sign in',
    signup: 'Create account',
    logout: 'Sign out',
    email: 'Email',
    password: 'Password',
    fullName: 'Full name',
    switchToSignup: 'No account yet? Create one',
    switchToLogin: 'Already have an account? Sign in',
  },
  common: { retry: 'Retry', loading: 'Loading…', offline: 'You appear to be offline.', yes: 'Yes', no: 'No' },
};

type Dictionary = typeof en;

const fr: Dictionary = {
  tabs: { search: 'Rechercher', bookings: 'Mes voyages', account: 'Compte' },
  search: {
    title: 'Où allez-vous ?',
    from: 'Départ',
    to: 'Arrivée',
    date: 'Date',
    passengers: 'Passagers',
    submit: 'Rechercher un bus',
    swap: 'Inverser',
    today: "Aujourd'hui",
    tomorrow: 'Demain',
    pickStation: 'Rechercher une ville ou une gare',
  },
  results: {
    title: 'Départs',
    empty: 'Aucun bus ne correspond. Essayez une autre date.',
    seatsLeft: '{count} places restantes',
    sort: { departure: 'Plus tôt', price: 'Moins cher', duration: 'Plus rapide' },
  },
  trip: {
    chooseSeats: 'Choisissez {count} siège(s)',
    passengerName: 'Nom complet du passager {index}',
    continue: 'Bloquer les sièges et continuer',
    legend: { available: 'Libre', held: 'Bloqué', booked: 'Pris', selected: 'Le vôtre' },
    loginRequired: 'Connectez-vous pour réserver',
  },
  booking: {
    pay: 'Payer {amount}',
    holdExpiresIn: 'Sièges bloqués pendant {time}',
    expired: 'Le blocage a expiré. Merci de choisir à nouveau vos sièges.',
    confirmed: 'Réservation confirmée',
    cancel: 'Annuler la réservation',
    cancelConfirm: 'Annuler cette réservation ?',
    refundable: 'Annulation gratuite (remboursement intégral)',
    notRefundable: 'Moins de 24h avant le départ : pas de remboursement',
    reference: 'Référence',
    status: { pending: 'En attente de paiement', confirmed: 'Confirmée', cancelled: 'Annulée', expired: 'Expirée' },
    none: 'Aucun voyage pour le moment. Vos réservations apparaîtront ici.',
  },
  auth: {
    login: 'Se connecter',
    signup: 'Créer un compte',
    logout: 'Se déconnecter',
    email: 'Email',
    password: 'Mot de passe',
    fullName: 'Nom complet',
    switchToSignup: 'Pas encore de compte ? Créez-en un',
    switchToLogin: 'Déjà un compte ? Connectez-vous',
  },
  common: { retry: 'Réessayer', loading: 'Chargement…', offline: 'Vous semblez hors ligne.', yes: 'Oui', no: 'Non' },
};

const dictionaries = { en, fr } as const;
export type Language = keyof typeof dictionaries;

let language: Language = detect();

function detect(): Language {
  const code = getLocales()[0]?.languageCode;
  return code && code in dictionaries ? (code as Language) : 'en';
}

export const currentLanguage = () => language;
export const setLanguage = (l: Language) => {
  language = l;
};

type Leaves<T, P extends string = ''> = {
  [K in keyof T & string]: T[K] extends string ? `${P}${K}` : Leaves<T[K], `${P}${K}.`>;
}[keyof T & string];

export type TranslationKey = Leaves<Dictionary>;

/** Type-safe lookup: t('booking.pay', { amount: '€29.00' }) */
export function t(key: TranslationKey, vars: Record<string, string | number> = {}): string {
  const value = key
    .split('.')
    .reduce<unknown>((node, part) => (node as Record<string, unknown>)?.[part], dictionaries[language]);
  const template = typeof value === 'string' ? value : key;
  return template.replace(/\{(\w+)\}/g, (_, name) => String(vars[name] ?? `{${name}}`));
}

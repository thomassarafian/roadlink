export type Money = { cents: number; currency: string };

export type Station = {
  code: string;
  name: string;
  city: string;
  country_code: string;
  time_zone: string;
};

export type Trip = {
  id: number;
  operator: { code: string; name: string };
  origin: Station;
  destination: Station;
  departs_at: string;
  arrives_at: string;
  duration_minutes: number;
  price: Money;
  amenities: string[];
  capacity: number;
  available_seats?: number;
  status: 'scheduled' | 'cancelled' | 'departed';
};

export type SeatState = 'available' | 'held' | 'booked';
export type TripDetails = Trip & { seat_map: { seat: string; state: SeatState }[] };

export type BookingStatus = 'pending' | 'confirmed' | 'cancelled' | 'expired';

export type Booking = {
  reference: string;
  status: BookingStatus;
  total: Money;
  expires_at: string | null;
  confirmed_at: string | null;
  cancelled_at: string | null;
  refundable: boolean;
  trip: Trip;
  passengers: { full_name: string; seat_number: string }[];
};

export type User = { id: number; email: string; full_name: string; locale: string; role: string };
export type Session = { token: string; user: User };

export type SearchParams = {
  origin: string;
  destination: string;
  date: string; // YYYY-MM-DD
  passengers: number;
  sort?: 'departure' | 'price' | 'duration';
};

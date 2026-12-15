import { request } from './client';
import type { Booking, SearchParams, Session, Station, Trip, TripDetails, User } from './types';

export const api = {
  login: (email: string, password: string) =>
    request<Session>('/api/v1/auth/login', { method: 'POST', body: { email, password } }),
  signup: (user: { email: string; password: string; full_name: string; locale: string }) =>
    request<Session>('/api/v1/auth/signup', { method: 'POST', body: { user } }),
  logout: () => request<null>('/api/v1/auth/logout', { method: 'POST' }),
  me: () => request<User>('/api/v1/me'),

  stations: (q: string) => request<{ data: Station[] }>('/api/v1/stations', { query: { q } }).then((r) => r.data),
  searchTrips: (params: SearchParams) =>
    request<{ data: Trip[] }>('/api/v1/trips/search', { query: params }).then((r) => r.data),
  trip: (id: number) => request<TripDetails>(`/api/v1/trips/${id}`),

  bookings: () => request<{ data: Booking[] }>('/api/v1/bookings').then((r) => r.data),
  booking: (reference: string) => request<Booking>(`/api/v1/bookings/${encodeURIComponent(reference)}`),
  createBooking: (
    tripId: number,
    passengers: { full_name: string; seat_number: string }[],
    idempotencyKey: string,
  ) =>
    request<Booking>('/api/v1/bookings', {
      method: 'POST',
      body: { trip_id: tripId, passengers },
      idempotencyKey,
    }),
  confirmBooking: (reference: string, paymentToken: string) =>
    request<Booking>(`/api/v1/bookings/${encodeURIComponent(reference)}/confirm`, {
      method: 'POST',
      body: { payment_token: paymentToken },
    }),
  cancelBooking: (reference: string) =>
    request<Booking>(`/api/v1/bookings/${encodeURIComponent(reference)}/cancel`, { method: 'POST' }),
};

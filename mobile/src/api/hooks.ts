import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { api } from './endpoints';
import type { SearchParams } from './types';

export const queryKeys = {
  stations: (q: string) => ['stations', q] as const,
  search: (p: SearchParams) => ['trips', 'search', p] as const,
  trip: (id: number) => ['trips', id] as const,
  bookings: ['bookings'] as const,
  booking: (ref: string) => ['bookings', ref] as const,
};

export const useStations = (q: string) =>
  useQuery({ queryKey: queryKeys.stations(q), queryFn: () => api.stations(q), staleTime: 10 * 60_000 });

export const useTripSearch = (params: SearchParams | null) =>
  useQuery({
    queryKey: params ? queryKeys.search(params) : ['trips', 'search', 'idle'],
    queryFn: () => api.searchTrips(params!),
    enabled: !!params,
    staleTime: 30_000,
  });

// Seat maps change quickly while others are booking: refresh every 15s.
export const useTrip = (id: number) =>
  useQuery({ queryKey: queryKeys.trip(id), queryFn: () => api.trip(id), refetchInterval: 15_000 });

export const useBookings = (enabled: boolean) =>
  useQuery({ queryKey: queryKeys.bookings, queryFn: api.bookings, enabled });

export const useBooking = (reference: string) =>
  useQuery({ queryKey: queryKeys.booking(reference), queryFn: () => api.booking(reference) });

export function useCreateBooking() {
  const client = useQueryClient();
  return useMutation({
    mutationFn: (vars: {
      tripId: number;
      passengers: { full_name: string; seat_number: string }[];
      idempotencyKey: string;
    }) => api.createBooking(vars.tripId, vars.passengers, vars.idempotencyKey),
    onSuccess: (booking) => {
      client.setQueryData(queryKeys.booking(booking.reference), booking);
      client.invalidateQueries({ queryKey: queryKeys.trip(booking.trip.id) });
    },
  });
}

export function useConfirmBooking(reference: string) {
  const client = useQueryClient();
  return useMutation({
    mutationFn: (paymentToken: string) => api.confirmBooking(reference, paymentToken),
    onSuccess: (booking) => {
      client.setQueryData(queryKeys.booking(reference), booking);
      client.invalidateQueries({ queryKey: queryKeys.bookings });
    },
  });
}

export function useCancelBooking(reference: string) {
  const client = useQueryClient();
  return useMutation({
    mutationFn: () => api.cancelBooking(reference),
    onSuccess: (booking) => {
      client.setQueryData(queryKeys.booking(reference), booking);
      client.invalidateQueries({ queryKey: queryKeys.bookings });
    },
  });
}

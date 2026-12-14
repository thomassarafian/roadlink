import { ApiError, request, setAuthToken, uuid } from '../api/client';

const mockFetch = (status: number, body: unknown) =>
  (globalThis.fetch = jest.fn().mockResolvedValue({ ok: status < 400, status, json: async () => body }) as jest.Mock);

describe('api client', () => {
  afterEach(() => setAuthToken(null));

  it('sends auth, language and idempotency headers', async () => {
    const fetch = mockFetch(201, { reference: 'RL-1' });
    setAuthToken('jwt-123');

    await request('/api/v1/bookings', { method: 'POST', body: { trip_id: 1 }, idempotencyKey: 'key-1' });

    const [url, init] = fetch.mock.calls[0];
    expect(url).toBe('http://localhost:3000/api/v1/bookings');
    expect(init.headers).toMatchObject({
      Authorization: 'Bearer jwt-123',
      'Idempotency-Key': 'key-1',
      'Accept-Language': 'en',
      'Content-Type': 'application/json',
    });
  });

  it('encodes query params and skips empty ones', async () => {
    const fetch = mockFetch(200, { data: [] });
    await request('/api/v1/trips/search', { query: { origin: 'PAR BER', sort: undefined, passengers: 2 } });
    expect(fetch.mock.calls[0][0]).toBe('http://localhost:3000/api/v1/trips/search?origin=PAR%20BER&passengers=2');
  });

  it('turns the API error envelope into an ApiError', async () => {
    mockFetch(409, { error: { code: 'seats_unavailable', message: 'Taken', details: { seats: ['1A'] }, request_id: 'req-9' } });

    await expect(request('/api/v1/bookings', { method: 'POST' })).rejects.toMatchObject({
      status: 409,
      code: 'seats_unavailable',
      details: { seats: ['1A'] },
      requestId: 'req-9',
    });
  });

  it('flags network failures', async () => {
    globalThis.fetch = jest.fn().mockRejectedValue(new TypeError('Network request failed'));
    const error: ApiError = await request('/x').then(
      () => {
        throw new Error('expected a failure');
      },
      (e: ApiError) => e,
    );
    expect(error).toBeInstanceOf(ApiError);
    expect(error.isNetworkError).toBe(true);
  });

  it('generates v4 uuids', () => {
    expect(uuid()).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  });
});

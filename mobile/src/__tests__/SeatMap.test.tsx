import { fireEvent, render, screen } from '@testing-library/react-native';

import { SeatMap } from '../components/SeatMap';

const seats = [
  { seat: '1A', state: 'available' as const },
  { seat: '1B', state: 'booked' as const },
  { seat: '1C', state: 'held' as const },
  { seat: '1D', state: 'available' as const },
  { seat: '2A', state: 'available' as const },
];

describe('<SeatMap />', () => {
  it('selects available seats only', async () => {
    const onChange = jest.fn();
    await render(<SeatMap seats={seats} selected={[]} maxSelectable={2} onChange={onChange} />);

    await fireEvent.press(screen.getByTestId('seat-1B'));
    await fireEvent.press(screen.getByTestId('seat-1C'));
    expect(onChange).not.toHaveBeenCalled();

    await fireEvent.press(screen.getByTestId('seat-1A'));
    expect(onChange).toHaveBeenCalledWith(['1A']);
  });

  it('replaces the oldest pick once the party is full', async () => {
    const onChange = jest.fn();
    await render(<SeatMap seats={seats} selected={['1A', '1D']} maxSelectable={2} onChange={onChange} />);

    await fireEvent.press(screen.getByTestId('seat-2A'));
    expect(onChange).toHaveBeenCalledWith(['1D', '2A']);
  });

  it('deselects a selected seat', async () => {
    const onChange = jest.fn();
    await render(<SeatMap seats={seats} selected={['1A']} maxSelectable={1} onChange={onChange} />);

    await fireEvent.press(screen.getByTestId('seat-1A'));
    expect(onChange).toHaveBeenCalledWith([]);
  });
});

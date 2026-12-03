import 'package:flutter_test/flutter_test.dart';
import 'package:stadium_tickets_demo/seats.dart';

void main() {
  test('30 000 мест, 32 сектора', () {
    final s = buildStadium();
    expect(s.length, 32);
    expect(s.fold<int>(0, (a, x) => a + x.total), 30000);
  });
  test('автоподбор даёт соседние места', () {
    final seats = bestSeats(buildStadium().first, 3, (_) => false);
    expect(seats.length, 3);
    expect(seats.last.number - seats.first.number, 2);
  });
}

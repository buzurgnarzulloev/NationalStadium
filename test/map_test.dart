import 'package:flutter_test/flutter_test.dart';
import 'package:stadium_tickets_demo/seats.dart';
import 'package:stadium_tickets_demo/stadium_map.dart';

void main() {
  test('секторы на схеме не перекрываются', () {
    final r = [for (final s in buildStadium()) sectorRect(s.id).deflate(1)];
    for (var i = 0; i < r.length; i++) {
      for (var j = i + 1; j < r.length; j++) {
        expect(r[i].overlaps(r[j]), isFalse);
      }
    }
  });
}

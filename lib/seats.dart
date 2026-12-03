class Category {
  const Category(this.code, this.price, this.color);
  final String code;
  final int price; // сомони, условные цены
  final int color;
}

const vip = Category('VIP', 250, 0xFFC99A2E);
const c1 = Category('C1', 60, 0xFF0B7A52);
const c2 = Category('C2', 40, 0xFF2C7FB8);
const c3 = Category('C3', 30, 0xFF8A5BB5);
const c4 = Category('C4', 20, 0xFFCF6A3D);

class Sector {
  Sector(this.id, this.category, this.rows);
  final String id;
  final Category category;
  final List<int> rows; // число мест в каждом ряду
  int get total => rows.fold(0, (a, b) => a + b);
}

class Seat {
  const Seat(this.sector, this.row, this.number);
  final String sector;
  final int row, number;
  String get id =>
      '$sector-R${row.toString().padLeft(2, '0')}-S${number.toString().padLeft(3, '0')}';
  @override
  bool operator ==(Object other) => other is Seat && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

List<int> split(int total, int parts) =>
    List.generate(parts, (i) => total ~/ parts + (i < total % parts ? 1 : 0));

List<Sector> buildStadium() {
  const plan = [
    (vip, 'V', 2, 416),
    (c1, 'A', 8, 6000),
    (c2, 'B', 8, 8000),
    (c3, 'C', 6, 5584),
    (c4, 'D', 8, 10000),
  ];
  return [
    for (final (cat, prefix, count, seats) in plan)
      for (final (i, n) in split(seats, count).indexed)
        Sector('$prefix${i + 1}', cat, split(n, cat == vip ? 8 : (n / 30).ceil())),
  ];
}

/// Лучшие соседние места: ближе к полю и центру, без одиночных кресел.
List<Seat> bestSeats(Sector s, int qty, bool Function(Seat) busy) {
  var result = <Seat>[];
  double? bestScore;
  for (var r = 0; r < s.rows.length; r++) {
    final len = s.rows[r];
    bool free(int n) => n >= 1 && n <= len && !busy(Seat(s.id, r + 1, n));
    bool lone(int n, int dir) => free(n) && !free(n + dir);
    for (var a = 1; a + qty - 1 <= len; a++) {
      if (!List.generate(qty, (i) => a + i).every(free)) continue;
      var score = r * 3 + (a + (qty - 1) / 2 - (len + 1) / 2).abs();
      if (lone(a - 1, -1)) score += 20;
      if (lone(a + qty, 1)) score += 20;
      if (bestScore == null || score < bestScore) {
        bestScore = score;
        result = List.generate(qty, (i) => Seat(s.id, r + 1, a + i));
      }
    }
  }
  return result;
}

import 'package:flutter/material.dart';
import 'seats.dart';

/// Положение сектора на условной схеме 360 x 430.
Rect sectorRect(String id) {
  final g = id[0];
  final i = int.parse(id.substring(1)) - 1;
  switch (g) {
    case 'A':
      return Rect.fromLTWH(i < 4 ? 56 : 266, 115.0 + (i % 4) * 50, 38, 50);
    case 'B':
      return Rect.fromLTWH(i < 4 ? 14 : 306, 115.0 + (i % 4) * 50, 40, 50);
    case 'C':
      return Rect.fromLTWH(115 + (i % 3) * 43.3, i < 3 ? 72 : 320, 43.3, 38);
    case 'D':
      return Rect.fromLTWH(72.0 + (i % 4) * 54, i < 4 ? 28 : 362, 54, 40);
    default:
      return Rect.fromLTWH(i == 0 ? 97 : 247, 165, 16, 100);
  }
}

class StadiumMap extends StatelessWidget {
  const StadiumMap({super.key, required this.sectors, required this.onTap});
  final List<Sector> sectors;
  final ValueChanged<Sector> onTap;

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        maxScale: 4,
        child: Center(
          child: FittedBox(
            child: SizedBox(
              width: 360,
              height: 430,
              child: Stack(children: [
                Positioned.fromRect(
                  rect: const Rect.fromLTWH(115, 115, 130, 200),
                  child: const ColoredBox(color: Color(0xFF2F8F4E)),
                ),
                for (final s in sectors)
                  Positioned.fromRect(
                    rect: sectorRect(s.id).deflate(1),
                    child: Semantics(
                      button: true,
                      label: '${s.id}, ${s.category.code}, ${s.category.price}',
                      child: Material(
                        color: Color(s.category.color),
                        borderRadius: BorderRadius.circular(4),
                        child: InkWell(
                          onTap: () => onTap(s),
                          child: Center(
                            child: Text(s.id,
                                style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );
}

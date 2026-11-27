import 'package:flutter/material.dart';

class EstrellaElo extends StatelessWidget {
  const EstrellaElo({
    required this.elo,
    this.size = 72,
    this.decimales = 1,
    super.key,
  });

  final double elo;
  final double size;
  final int decimales;

  @override
  Widget build(BuildContext context) {
    final puntuacion = elo.toStringAsFixed(decimales);
    return Semantics(
      label: 'ELO $puntuacion',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.star_rounded,
              size: size,
              color: const Color(0xFF7135A6),
            ),
            SizedBox(
              width: size * 0.92,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      puntuacion,
                      style: TextStyle(
                        fontSize: size * 0.29,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 3
                          ..strokeJoin = StrokeJoin.round
                          ..color = Colors.black,
                      ),
                    ),
                    Text(
                      puntuacion,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size * 0.29,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

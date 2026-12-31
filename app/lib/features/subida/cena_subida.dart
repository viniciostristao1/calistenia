import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../util/subida.dart';

/// A escadaria com a pessoa no degrau em que ela está: 25 degraus até o alto.
/// A arte (céu, porta e escada) e o corredor são imagens; a luz dos degraus já subidos
/// é desenhada aqui. A geometria é a de `tools/fundos_telas/telas.js` (`SUB`): mudou lá,
/// mude aqui.
class CenaSubida extends StatelessWidget {
  const CenaSubida({super.key, required this.degrau, this.de});

  /// Degrau do trecho, de 0 a 25 ([Subida.noTrecho]).
  final int degrau;

  /// Se dado, a pessoa sobe de [de] até [degrau] quando a cena aparece.
  final int? de;

  static const _tam = Size(390, 776);
  static const _x0 = -8.0, _y0 = 780.0, _dx = 13.0, _dy = 8.6;

  @override
  Widget build(BuildContext context) {
    final claro = Theme.of(context).brightness == Brightness.light;
    final luz = context.accent;
    final modo = claro ? 'dia' : 'noite';
    final cena = FittedBox(
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.hardEdge,
      child: SizedBox.fromSize(
        size: _tam,
        child: TweenAnimationBuilder<double>(
          tween: Tween(
            begin: (de ?? degrau).toDouble(),
            end: degrau.toDouble(),
          ),
          duration: const Duration(milliseconds: 1100),
          curve: const Interval(.25, 1, curve: Curves.easeInOut),
          builder: (_, d, corredor) {
            // Um pulinho a cada degrau, para ler como passo e não como deslize.
            final pulo = 7 * sin(pi * (d - d.floorToDouble())).abs();
            return Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/telas/subida_$modo.webp',
                    fit: BoxFit.fill,
                    gaplessPlayback: true, // troca de tema sem piscar
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(painter: _Luzes(d, luz, claro)),
                ),
                Positioned(
                  left: max(-4, _x0 + (d - .5) * _dx - 6),
                  top: _y0 - d * _dy - 107 - pulo,
                  width: 80,
                  height: 120,
                  child: corredor!,
                ),
              ],
            );
          },
          child: Image.asset(
            'assets/telas/corredor_$modo.webp',
            gaplessPlayback: true,
          ),
        ),
      ),
    );
    return ExcludeSemantics(child: cena);
  }
}

/// Um traço de luz em cada degrau; os já subidos, acesos.
class _Luzes extends CustomPainter {
  const _Luzes(this.d, this.luz, this.claro);

  final double d;
  final Color luz;
  final bool claro;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 1; i <= kDegrausDaEscada; i++) {
      final aceso = (d - i + 1).clamp(0.0, 1.0);
      final apagado = claro
          ? Colors.white.withValues(alpha: .55)
          : luz.withValues(alpha: .16);
      canvas.drawRect(
        Rect.fromLTWH(
          CenaSubida._x0 + (i - 1) * CenaSubida._dx,
          CenaSubida._y0 - i * CenaSubida._dy,
          CenaSubida._dx,
          1.4 + .8 * aceso,
        ),
        Paint()..color = Color.lerp(apagado, luz, aceso)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Luzes old) =>
      old.d != d || old.luz != luz || old.claro != claro;
}

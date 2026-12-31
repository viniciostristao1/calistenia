import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'laco.dart';

/// Fundo liso das telas do modo Movimento: a cor do tema com uma luz atrás do desenho.
class FundoLiso extends StatelessWidget {
  const FundoLiso({
    super.key,
    this.centro = const Alignment(0, -.25),
    this.cor,
  });

  final Alignment centro;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final claro = Theme.of(context).brightness == Brightness.light;
    final luz =
        cor ?? (claro ? const Color(0xFFFFDFB8) : const Color(0xFF2B4070));
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: claro
              ? const [Color(0xFFFFF8F1), Color(0xFFFFF1E2)]
              : const [Color(0xFF0A0F1C), Color(0xFF101A30)],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: centro,
            radius: .75,
            colors: [
              luz.withValues(alpha: claro ? .7 : .5),
              luz.withValues(alpha: 0),
            ],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// A chama que respira.
class Chama extends StatelessWidget {
  const Chama({super.key, this.tamanho = 24, this.acesa = true});

  final double tamanho;
  final bool acesa;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: tamanho * .86,
      height: tamanho,
      child: Laco(
        periodo: const Duration(milliseconds: 1800),
        ligado: acesa,
        builder: (_, t) => CustomPaint(painter: _Fogo(t, acesa)),
      ),
    ),
  );
}

class _Fogo extends CustomPainter {
  _Fogo(this.t, this.acesa) : super(repaint: t);

  final Animation<double> t;
  final bool acesa;

  @override
  void paint(Canvas canvas, Size size) {
    final e = size.height / 142;
    canvas
      ..translate(size.width / 2, size.height)
      ..scale(e);
    final cores = acesa
        ? const [Color(0xFFF4691E), Color(0xFFF5A524), Color(0xFFFFE9B5)]
        : [AppColors.dim2, AppColors.dim2, AppColors.dim2];
    const partes = [(1.0, 132.0), (.7, 88.0), (.4, 50.0)];
    for (final (i, (k, alt)) in partes.indexed) {
      final w = 50 * k;
      final h = alt * (1 + .055 * seno(t.value, 2, i * .21));
      final d = 9 * k * seno(t.value, 1, i * .17);
      final e2 = 6 * k * seno(t.value, 2, .3 + i * .1);
      canvas.drawPath(
        Path()
          ..cubicTo(-w * 1.25, 0, -w * 1.18, -h * .36, -w * .72 + e2, -h * .58)
          ..cubicTo(
            -w * .62,
            -h * .44,
            -w * .34,
            -h * .42,
            -w * .3 + e2,
            -h * .6,
          )
          ..cubicTo(
            -w * .28 + d,
            -h * .8,
            -w * .05 + d,
            -h * .92,
            w * .12 + d,
            -h,
          )
          ..cubicTo(
            w * .06 + d,
            -h * .8,
            w * .62,
            -h * .7,
            w * .72 + e2,
            -h * .46,
          )
          ..cubicTo(w * 1.22, -h * .3, w * 1.12, 0, 0, 0)
          ..close(),
        Paint()..color = cores[i],
      );
    }
  }

  @override
  bool shouldRepaint(_Fogo old) => old.acesa != acesa || old.t != t;
}

/// A moeda: de vez em quando dá uma volta.
class Moeda extends StatelessWidget {
  const Moeda({super.key, this.tamanho = 18});

  final double tamanho;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: tamanho,
      child: Laco(
        periodo: const Duration(milliseconds: 4200),
        parado: 0,
        builder: (_, t) => CustomPaint(painter: _Ouro(t)),
      ),
    ),
  );
}

class _Ouro extends CustomPainter {
  _Ouro(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final volta = Curves.easeInOut.transform(trecho(t.value, 0, .3)) * 2 * pi;
    canvas
      ..translate(r, r)
      ..scale(max(.12, cos(volta).abs()), 1);
    void disco(double k, Color c) => canvas.drawCircle(
      Offset(0, k < 1 ? -r * .06 : 0),
      r * k,
      Paint()..color = c,
    );
    disco(1, const Color(0xFFC97A12));
    disco(.9, const Color(0xFFF7B733));
    disco(.66, const Color(0xFFFFD97F));
    canvas.drawPath(
      Path()..addPolygon([
        Offset(0, -r * .5),
        Offset(r * .36, r * .06),
        Offset(r * .12, r * .06),
        Offset(r * .12, r * .36),
        Offset(-r * .12, r * .36),
        Offset(-r * .12, r * .06),
        Offset(-r * .36, r * .06),
      ], true),
      Paint()..color = const Color(0xFFC97A12),
    );
  }

  @override
  bool shouldRepaint(_Ouro old) => old.t != t;
}

/// Faíscas que saem de [centro] até [raio] enquanto [t] vai de 0 a 1.
void faiscas(
  Canvas canvas,
  Offset centro,
  double t, {
  required int n,
  required double raio,
  required Color cor,
  int semente = 1,
}) {
  if (t <= 0 || t >= 1) return;
  final q = Random(semente);
  final k = 1 - pow(1 - t, 3).toDouble();
  for (var i = 0; i < n; i++) {
    final a = q.nextDouble() * 2 * pi;
    final v = .5 + q.nextDouble() * .5;
    final z = 1.6 + q.nextDouble() * 3;
    canvas.drawCircle(
      centro + Offset(cos(a), sin(a)) * (raio * v * k),
      z * (1 - t * .7),
      Paint()
        ..color = (i % 3 == 0 ? Colors.white : cor).withValues(
          alpha: 1 - t * t,
        ),
    );
  }
}

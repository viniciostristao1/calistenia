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

/// A moeda do app (a do banco), que dá uma volta de vez em quando.
class Moeda extends StatelessWidget {
  const Moeda({super.key, this.tamanho = 18});

  final double tamanho;

  static const imagem = 'assets/icon/moeda.png';

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Laco(
      periodo: const Duration(milliseconds: 4200),
      parado: 0,
      builder: (_, t) => AnimatedBuilder(
        animation: t,
        builder: (_, moeda) => Transform.scale(
          scaleX: max(
            .12,
            cos(
              Curves.easeInOut.transform(trecho(t.value, 0, .3)) * 2 * pi,
            ).abs(),
          ),
          child: moeda,
        ),
        child: Image.asset(
          imagem,
          width: tamanho,
          height: tamanho,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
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

/// Luz e raios que giram devagar atrás do que veio para perto.
class Raios extends CustomPainter {
  Raios(this.t, this.cor, this.centro) : super(repaint: t);

  final Animation<double> t;
  final Color cor;
  final Offset centro;

  @override
  void paint(Canvas canvas, Size size) {
    final alcance = size.longestSide;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawCircle(
        centro,
        size.width * .8,
        Paint()
          ..shader =
              RadialGradient(
                colors: [cor.withValues(alpha: .6), cor.withValues(alpha: 0)],
              ).createShader(
                Rect.fromCircle(center: centro, radius: size.width * .8),
              ),
      );
    final tinta = Paint()..color = cor.withValues(alpha: .26);
    final raios = Path();
    for (var i = 0; i < 12; i++) {
      final a = (i / 12 + t.value) * 2 * pi;
      raios.addPolygon([
        centro,
        centro + Offset(cos(a - .1), sin(a - .1)) * alcance,
        centro + Offset(cos(a + .1), sin(a + .1)) * alcance,
      ], true);
    }
    canvas.drawPath(raios, tinta);
  }

  @override
  bool shouldRepaint(Raios old) => old.cor != cor || old.centro != centro;
}

import 'dart:math';

import 'package:flutter/material.dart';

/// Movimento em laço (0 → 1, sem fim) para os desenhos vivos do modo Movimento. Para
/// sozinho na aba escondida (`TickerMode`) e quando o celular pede menos animações: aí
/// fica no instante [parado].
class Laco extends StatefulWidget {
  const Laco({
    super.key,
    required this.periodo,
    required this.builder,
    this.parado = .3,
    this.ligado = true,
  });

  final Duration periodo;
  final double parado;
  final bool ligado;
  final Widget Function(BuildContext context, Animation<double> t) builder;

  @override
  State<Laco> createState() => _LacoState();
}

class _LacoState extends State<Laco> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: widget.periodo,
    value: widget.parado,
  );

  void _acertar() {
    final roda = widget.ligado && !MediaQuery.disableAnimationsOf(context);
    if (roda && !_c.isAnimating) {
      _c.repeat();
    } else if (!roda && _c.isAnimating) {
      _c
        ..stop()
        ..value = widget.parado;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(Laco old) {
    super.didUpdateWidget(old);
    if (old.periodo != widget.periodo) {
      _c.duration = widget.periodo;
      if (_c.isAnimating) _c.repeat();
    }
    _acertar();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _c);
}

// As contas de tempo dos desenhos (as mesmas dos mockups aprovados).

/// Vai e volta suave: 0 → 1 → 0, [n] vezes por laço.
double onda(double t, [double n = 1, double q = 0]) =>
    .5 - .5 * cos(2 * pi * (t * n + q));

double seno(double t, [double n = 1, double q = 0]) =>
    sin(2 * pi * (t * n + q));

/// O pedaço [a]–[b] do tempo, esticado para 0–1.
double trecho(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

double mistura(double a, double b, double k) => a + (b - a) * k;

/// Entra passando um pouco do ponto e volta.
double pula(double x) => x <= 0
    ? 0
    : x >= 1
    ? 1
    : 1 + 3.2 * pow(x - 1, 3) + 2.2 * pow(x - 1, 2);

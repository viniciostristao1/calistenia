import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../util/musculos.dart';
import 'corpo_dados.dart';

/// Uma cor e a força dela (0 apagado, 1 cheio).
typedef Luz = (Color, double);

const _tela = Size(724, 1448);

/// As cores dos grupos no mapa do corpo; mais fechadas no tema claro.
Color corDoGrupo(Grupo g) {
  final claro = AppColors.brilho == Brightness.light;
  return Color(switch (g) {
    Grupo.peito => claro ? 0xFFD2527C : 0xFFF08BA9,
    Grupo.costas => claro ? 0xFF23935C : 0xFF5DE0A0,
    Grupo.ombro => claro ? 0xFFD97400 : 0xFFF5A524,
    Grupo.braco => claro ? 0xFF2F6FD0 : 0xFF6FA8FF,
    Grupo.perna => claro ? 0xFF7A55D0 : 0xFFB79CFF,
    Grupo.abdomen => claro ? 0xFF158F8B : 0xFF3DD6D0,
  });
}

/// Quanto mais treinado, mais forte a cor (níveis 1 a 5). No escuro ela clareia; no
/// claro, fecha.
Color corDoNivel(double nivel) {
  final claro = AppColors.brilho == Brightness.light;
  final rampa = claro
      ? const [0xFFF1CDA8, 0xFFE9A964, 0xFFDD8130, 0xFFC65A0A, 0xFF983E00]
      : const [0xFF6E4313, 0xFFA8640F, 0xFFE0901C, 0xFFF8B84A, 0xFFFFE2A6];
  final x = (nivel - 1).clamp(0.0, 4.0);
  final i = x.floor().clamp(0, 3);
  return Color.lerp(Color(rampa[i]), Color(rampa[i + 1]), x - i)!;
}

/// O corpo visto de frente ou de costas, com os músculos de [luzes] acesos. Com
/// [luzesEm], as luzes mudam a cada quadro de [t].
class Corpo extends StatelessWidget {
  const Corpo({
    super.key,
    this.costas = false,
    this.luzes = const {},
    this.luzesEm,
    this.t,
    this.halo = true,
  }) : assert(luzesEm == null || t != null);

  final bool costas;
  final Map<Musculo, Luz> luzes;
  final Map<Musculo, Luz> Function(double t)? luzesEm;
  final Animation<double>? t;

  /// A luz que vaza em volta do músculo.
  final bool halo;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: _tela.width / _tela.height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _Base(
              costas,
              Theme.of(context).brightness == Brightness.light,
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(painter: _Acesos(costas, luzes, luzesEm, t, halo)),
        ),
      ],
    ),
  );
}

/// O corpo de frente, de costas ou os dois lado a lado ([lados]), do maior tamanho que
/// couber: as mãos dos dois quase se tocam.
class Corpos extends StatelessWidget {
  const Corpos({super.key, required this.lados, required this.builder});

  /// `true` = de costas.
  final List<bool> lados;
  final Widget Function(bool costas) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      const passo = .88;
      final larg = min(
        c.maxHeight * _tela.width / _tela.height,
        c.maxWidth / (1 + passo * (lados.length - 1)),
      );
      return Center(
        child: SizedBox(
          width: larg * (1 + passo * (lados.length - 1)),
          height: larg * _tela.height / _tela.width,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, costas) in lados.indexed)
                Positioned(
                  left: larg * passo * i,
                  top: 0,
                  bottom: 0,
                  width: larg,
                  child: builder(costas),
                ),
            ],
          ),
        ),
      );
    },
  );
}

final _tracos = <(bool, String), Path>{};

/// O traço [nome], lido uma vez só.
Path? _traco(bool costas, String nome) {
  final d = (costas ? corpoCostas : corpoFrente)[nome];
  if (d == null) return null;
  return _tracos.putIfAbsent((costas, nome), () => _ler(d));
}

/// Onde o músculo [m] fica no desenho, em frações da largura e da altura: um ponto de
/// cada lado do corpo (vazio se ele não aparece desse lado).
List<Offset> centrosDe(Musculo m, {required bool costas}) {
  final r = _traco(costas, m.traco)?.getBounds();
  if (r == null) return const [];
  Offset f(double x) => Offset(x / _tela.width, r.center.dy / _tela.height);
  return [f(r.left + r.width * .2), f(r.right - r.width * .2)];
}

/// Junta as luzes de vários exercícios num corpo só: quem está mais forte manda na cor.
class MisturaDeLuzes {
  final _soma = <Musculo, (double, double, double, double, double)>{};

  void somar(Musculo m, Color c, double forca) {
    if (forca <= 0) return;
    final p = forca * forca * forca;
    final a = _soma[m] ?? (0.0, 0.0, 0.0, 0.0, 0.0);
    _soma[m] = (
      a.$1 + c.r * p,
      a.$2 + c.g * p,
      a.$3 + c.b * p,
      a.$4 + p,
      a.$5 > forca ? a.$5 : forca,
    );
  }

  Map<Musculo, Luz> get luzes => {
    for (final MapEntry(key: m, value: a) in _soma.entries)
      m: (
        Color.from(
          alpha: 1,
          red: a.$1 / a.$4,
          green: a.$2 / a.$4,
          blue: a.$3 / a.$4,
        ),
        a.$5,
      ),
  };
}

Path _ler(String d) {
  final p = Path();
  final k = d.split(' ');
  var i = 0;
  double n() => int.parse(k[i++]) / 10;
  while (i < k.length) {
    switch (k[i++]) {
      case 'M':
        p.moveTo(n(), n());
      case 'L':
        p.lineTo(n(), n());
      case 'Q':
        p.quadraticBezierTo(n(), n(), n(), n());
      case 'C':
        p.cubicTo(n(), n(), n(), n(), n(), n());
      case 'Z':
        p.close();
    }
  }
  return p;
}

class _Base extends CustomPainter {
  const _Base(this.costas, this.claro);

  final bool costas, claro;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _tela.width, size.height / _tela.height);
    final corpo = Paint()
      ..color = claro ? const Color(0xFFE6D3BD) : const Color(0xFF283758);
    final cabelo = Paint()
      ..color = claro ? const Color(0xFFB89A7C) : const Color(0xFF1B2646);
    for (final nome in (costas ? corpoCostas : corpoFrente).keys) {
      canvas.drawPath(_traco(costas, nome)!, nome == 'hair' ? cabelo : corpo);
    }
  }

  @override
  bool shouldRepaint(_Base old) => old.costas != costas || old.claro != claro;
}

class _Acesos extends CustomPainter {
  _Acesos(this.costas, this.luzes, this.luzesEm, this.t, this.halo)
    : super(repaint: t);

  final bool costas, halo;
  final Map<Musculo, Luz> luzes;
  final Map<Musculo, Luz> Function(double t)? luzesEm;
  final Animation<double>? t;

  @override
  void paint(Canvas canvas, Size size) {
    final acesas = luzesEm?.call(t!.value) ?? luzes;
    if (acesas.isEmpty) return;
    canvas.scale(size.width / _tela.width, size.height / _tela.height);
    if (halo) {
      const vaza = MaskFilter.blur(BlurStyle.normal, 26);
      acesas.forEach((m, luz) {
        final p = _traco(costas, m.traco);
        if (p == null || luz.$2 < .05) return;
        canvas.drawPath(
          p,
          Paint()
            ..color = luz.$1.withValues(alpha: .6 * luz.$2.clamp(0.0, 1.0))
            ..maskFilter = vaza,
        );
      });
    }
    acesas.forEach((m, luz) {
      final p = _traco(costas, m.traco);
      if (p == null || luz.$2 < .01) return;
      canvas.drawPath(
        p,
        Paint()..color = luz.$1.withValues(alpha: luz.$2.clamp(0.0, 1.0)),
      );
    });
  }

  @override
  bool shouldRepaint(_Acesos old) =>
      old.costas != costas ||
      old.luzes != luzes ||
      old.luzesEm != luzesEm ||
      old.t != t;
}

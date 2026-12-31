import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../util/musculos.dart';
import 'laco.dart';

/// O boneco que mostra o exercício: faz o movimento sem parar, com o músculo que
/// trabalha na cor dele.
class Boneco extends StatelessWidget {
  const Boneco({
    super.key,
    required this.trabalho,
    required this.cor,
    this.vivo = true,
    this.figura,
    this.periodo = const Duration(milliseconds: 2400),
  });

  final Trabalho trabalho;
  final Color cor;
  final bool vivo;

  /// Cor do corpo (padrão: a do texto, suavizada no tema claro).
  final Color? figura;
  final Duration periodo;

  @override
  Widget build(BuildContext context) {
    final claro = Theme.of(context).brightness == Brightness.light;
    final fig =
        figura ?? (claro ? const Color(0xFF5B463A) : const Color(0xFFEAF0FB));
    return ExcludeSemantics(
      child: Laco(
        periodo: periodo,
        parado: .22,
        ligado: vivo,
        builder: (_, t) => RepaintBoundary(
          child: CustomPaint(
            painter: _Tinta(trabalho, cor, fig, AppColors.dim, t),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

typedef _P = Offset;

/// Uma pose de frente, por juntas (pares esquerda, direita).
class _Pose {
  const _Pose(
    this.cab,
    this.om,
    this.cot,
    this.mao,
    this.quad,
    this.joe,
    this.pe,
  );

  final _P cab;
  final (_P, _P) om, cot, mao, quad, joe, pe;

  static _Pose entre(_Pose a, _Pose b, double k) {
    (_P, _P) m((_P, _P) p, (_P, _P) q) =>
        (_P.lerp(p.$1, q.$1, k)!, _P.lerp(p.$2, q.$2, k)!);
    return _Pose(
      _P.lerp(a.cab, b.cab, k)!,
      m(a.om, b.om),
      m(a.cot, b.cot),
      m(a.mao, b.mao),
      m(a.quad, b.quad),
      m(a.joe, b.joe),
      m(a.pe, b.pe),
    );
  }
}

/// Pose simétrica: basta o lado direito.
_Pose _sim(_P cab, _P om, _P cot, _P mao, _P quad, _P joe, _P pe) {
  (_P, _P) e(_P p) => (_P(-p.dx, p.dy), p);
  return _Pose(cab, e(om), e(cot), e(mao), e(quad), e(joe), e(pe));
}

const _om = _P(27, -58),
    _quad = _P(12, 28),
    _joe = _P(15, 84),
    _pe = _P(16, 138);
const _cab = _P(0, -92);

final _dePe = _sim(
  _cab,
  _om,
  const _P(39, -20),
  const _P(42, 18),
  _quad,
  _joe,
  _pe,
);
final _rosca = _sim(
  _cab,
  _om,
  const _P(39, -20),
  const _P(34, -58),
  _quad,
  _joe,
  _pe,
);
final _lateral = _sim(
  _cab,
  _om,
  const _P(66, -62),
  const _P(104, -62),
  _quad,
  _joe,
  _pe,
);
final _noOmbro = _sim(
  _cab,
  _om,
  const _P(50, -36),
  const _P(46, -78),
  _quad,
  _joe,
  _pe,
);
final _noAlto = _sim(
  _cab,
  _om,
  const _P(40, -100),
  const _P(30, -142),
  _quad,
  _joe,
  _pe,
);
final _atras = _sim(
  _cab,
  _om,
  const _P(32, -104),
  const _P(16, -74),
  _quad,
  _joe,
  _pe,
);
final _emPe = _sim(
  _cab,
  _om,
  const _P(36, -22),
  const _P(10, -34),
  const _P(13, 28),
  const _P(22, 84),
  const _P(28, 138),
);
final _agacha = _sim(
  const _P(0, -40),
  const _P(27, -8),
  const _P(34, 26),
  const _P(10, 10),
  const _P(15, 72),
  const _P(46, 92),
  const _P(28, 138),
);
final _pendura = _sim(
  const _P(0, -60),
  const _P(28, -34),
  const _P(48, -74),
  const _P(54, -118),
  const _P(12, 54),
  const _P(13, 104),
  const _P(10, 152),
);
final _puxa = _sim(
  const _P(0, -116),
  const _P(28, -84),
  const _P(60, -60),
  const _P(54, -118),
  const _P(12, 4),
  const _P(13, 56),
  const _P(10, 104),
);
final _festa = _sim(
  _cab,
  _om,
  const _P(58, -88),
  const _P(74, -130),
  const _P(12, 28),
  const _P(26, 84),
  const _P(40, 138),
);

/// Desenha em coordenadas do boneco: de pé, ele vai de -110 a 145.
class _Tinta extends CustomPainter {
  _Tinta(this.trabalho, this.cor, this.fig, this.apoio, this.t)
    : super(repaint: t);

  final Trabalho trabalho;
  final Color cor, fig, apoio;
  final Animation<double> t;

  late Canvas _c;

  /// Os exercícios de lado são mais largos que altos.
  static const _deLado = {
    Movimento.flexao,
    Movimento.prancha,
    Movimento.abdominal,
    Movimento.ponte,
  };

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    final m = trabalho.movimento;
    final p = onda(t.value);
    final lado = _deLado.contains(m);
    // Caixa do desenho: (centro x, centro y, largura, altura).
    final (cx, cy, w, h) = lado
        ? (-14.0, -52.0, 262.0, 190.0)
        : m == Movimento.bike
        ? (0.0, -10.0, 220.0, 220.0)
        : m == Movimento.barra
        ? (0.0, 14.0, 176.0, 292.0)
        : (0.0, 4.0, m == Movimento.lateral ? 248.0 : 190.0, 296.0);
    final e = min(size.width / w, size.height / h);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(e)
      ..translate(-cx, -cy);
    switch (m) {
      case Movimento.flexao:
        _flexao(p);
      case Movimento.prancha:
        _prancha(p);
      case Movimento.abdominal:
        _abdominal(p);
      case Movimento.ponte:
        _ponte(p);
      case Movimento.bike:
        _bike(t.value);
      case Movimento.corrida:
        _corrida(t.value);
      case Movimento.barra:
        _barra(p);
      case Movimento.paralela:
        _paralela(p);
      case Movimento.rosca:
        final j = _Pose.entre(_dePe, _rosca, p);
        _corpo(j);
        _membro(j.om.$1, 8.6, j.cot.$1, 7, cor);
        _membro(j.om.$2, 8.6, j.cot.$2, 7, cor);
        _halteres(j);
      case Movimento.triceps:
        final j = _Pose.entre(_atras, _noAlto, p);
        _corpo(j);
        _membro(j.om.$1, 8.6, j.cot.$1, 7, cor);
        _membro(j.om.$2, 8.6, j.cot.$2, 7, cor);
        _halteres(j);
      case Movimento.lateral:
        final j = _Pose.entre(_dePe, _lateral, p);
        _corpo(j);
        _ombros(j);
        _halteres(j, 7);
      case Movimento.desenvolve:
        final j = _Pose.entre(_noOmbro, _noAlto, p);
        _corpo(j);
        _ombros(j);
        _halteres(j);
      case Movimento.agacha:
        final j = _Pose.entre(_emPe, _agacha, p);
        _corpo(j);
        _membro(j.quad.$1, 12.4, j.joe.$1, 8, cor);
        _membro(j.quad.$2, 12.4, j.joe.$2, 8, cor);
      case Movimento.panturrilha:
        canvas.translate(0, -14 * p);
        _corpo(_dePe);
        for (final s in const [-1.0, 1.0]) {
          _membro(_P(15 * s, 90), 8.6, _P(16 * s, 118), 5.6, cor);
          _membro(_P(16 * s, 138), 4.5, _P(20 * s, 141 + 14 * p), 4, fig);
        }
      case Movimento.livre:
        _corpo(_Pose.entre(_dePe, _festa, p));
    }
    canvas.restore();
  }

  Paint _p(Color c) => Paint()..color = c;

  void _bola(_P o, double r, Color c) => _c.drawCircle(o, r, _p(c));

  /// Membro que afina de [r1] para [r2] (casco de dois círculos).
  void _membro(_P a, double r1, _P b, double r2, Color c) {
    final d = b - a;
    final n = d.distance;
    _bola(a, r1, c);
    _bola(b, r2, c);
    if (n < 1e-3) return;
    final ang = d.direction;
    final be = acos(((r1 - r2) / n).clamp(-1.0, 1.0));
    _P q(_P o, double r, double x) => o + _P(r * cos(x), r * sin(x));
    _c.drawPath(
      Path()..addPolygon([
        q(a, r1, ang + be),
        q(b, r2, ang + be),
        q(b, r2, ang - be),
        q(a, r1, ang - be),
      ], true),
      _p(c),
    );
  }

  void _corpo(_Pose j) {
    const k = 1.32;
    for (final d in const [false, true]) {
      _P l((_P, _P) p) => d ? p.$2 : p.$1;
      final (o, c, m) = (l(j.om), l(j.cot), l(j.mao));
      final (q, g, p) = (l(j.quad), l(j.joe), l(j.pe));
      _membro(o, 8 * k, c, 5 * k, fig);
      _membro(c, 5.6 * k, m, 3.2 * k, fig);
      _bola(m, 4.1 * k, fig);
      _membro(q, 8.8 * k, g, 5.6 * k, fig);
      final bat = _P.lerp(g, p, .35)!;
      _membro(g, 5.9 * k, bat, 6.4 * k, fig);
      _membro(bat, 6.4 * k, p, 3.3 * k, fig);
      _c.drawOval(
        Rect.fromCenter(
          center: p + const _P(0, 2.5 * k),
          width: 9.2 * k,
          height: 7.2 * k,
        ),
        _p(fig),
      );
    }
    final (a, b) = j.om;
    final (q, w) = j.quad;
    final cx = (q.dx + w.dx) / 2, cy = (q.dy + w.dy) / 2;
    _c.drawPath(
      Path()
        ..moveTo(a.dx - 7 * k, a.dy - 3 * k)
        ..quadraticBezierTo(
          (a.dx + b.dx) / 2,
          min(a.dy, b.dy) - 13 * k,
          b.dx + 7 * k,
          b.dy - 3 * k,
        )
        ..quadraticBezierTo(
          b.dx + 9 * k,
          b.dy + 24 * k,
          w.dx + 5.5 * k,
          w.dy - 14 * k,
        )
        ..lineTo(w.dx + 8.6 * k, w.dy + k)
        ..quadraticBezierTo(cx, cy + 15 * k, q.dx - 8.6 * k, q.dy + k)
        ..lineTo(q.dx - 5.5 * k, q.dy - 14 * k)
        ..quadraticBezierTo(
          a.dx - 9 * k,
          a.dy + 24 * k,
          a.dx - 7 * k,
          a.dy - 3 * k,
        )
        ..close(),
      _p(fig),
    );
    _membro((a + b) / 2, 7.5 * k, j.cab + const _P(0, 2 * k), 4.8 * k, fig);
    _c.drawOval(
      Rect.fromCenter(
        center: j.cab - const _P(0, 3 * k),
        width: 14.8 * k,
        height: 18.8 * k,
      ),
      _p(fig),
    );
  }

  void _ombros(_Pose j) {
    _bola(j.om.$1 - const _P(2, 0), 12, cor);
    _bola(j.om.$2 + const _P(2, 0), 12, cor);
  }

  void _halteres(_Pose j, [double r = 9]) {
    void ret(double x, double y, double w, double h) => _c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        const Radius.circular(3),
      ),
      _p(Color.lerp(cor, Colors.black, .18)!),
    );
    for (final m in [j.mao.$1, j.mao.$2]) {
      ret(m.dx - 17, m.dy - 3, 34, 6);
      ret(m.dx - 21, m.dy - r, 9, 2 * r);
      ret(m.dx + 12, m.dy - r, 9, 2 * r);
    }
  }

  void _costas(_Pose j) => _c.drawPath(
    Path()
      ..moveTo(j.om.$1.dx - 6, j.om.$1.dy + 8)
      ..quadraticBezierTo(0, j.om.$1.dy + 26, j.om.$2.dx + 6, j.om.$2.dy + 8)
      ..lineTo(j.quad.$2.dx + 4, j.quad.$2.dy - 22)
      ..lineTo(j.quad.$1.dx - 4, j.quad.$1.dy - 22)
      ..close(),
    _p(cor),
  );

  void _barra(double p) {
    final j = _Pose.entre(_pendura, _puxa, p);
    final ferro = Paint()
      ..color = apoio
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    if (trabalho.argola) {
      for (final x in [j.mao.$1.dx, j.mao.$2.dx]) {
        _c
          ..drawLine(_P(x, -133), _P(x, -126), ferro)
          ..drawCircle(_P(x, -113), 13, ferro);
      }
    }
    _corpo(j);
    if (!trabalho.argola) {
      _c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-84, -124, 168, 7),
          const Radius.circular(3.5),
        ),
        _p(apoio),
      );
    }
    _costas(j);
  }

  /// O cotovelo (ou joelho) entre [a] e [b], com ossos de tamanho [l].
  _P _dobra(_P a, _P b, double l, {bool outro = false}) {
    final d = b - a;
    final n = min(d.distance, l * 2 - .5);
    if (n < 1e-3) return a;
    final h = sqrt(l * l - n * n / 4) * (outro ? 1 : -1);
    final u = d / d.distance;
    return a + u * (n / 2) + _P(-u.dy, u.dx) * h;
  }

  void _paralela(double p) {
    final y = 34 * p;
    final om = _P(27, -58 + y), mao = const _P(56, 8);
    final cot = _dobra(om, mao, 41);
    final j = _sim(
      _P(0, -92 + y),
      om,
      cot,
      mao,
      _P(12, 28 + y),
      _P(16, 76 + y),
      _P(12, 112 + y),
    );
    final ferro = _p(apoio);
    for (final s in const [-1.0, 1.0]) {
      _c
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: _P(58 * s, 14), width: 40, height: 7),
            const Radius.circular(3.5),
          ),
          ferro,
        )
        ..drawRect(
          Rect.fromCenter(center: _P(66 * s, 80), width: 6, height: 130),
          ferro,
        );
    }
    _corpo(j);
    _c.drawPath(
      Path()
        ..moveTo(-26, om.dy + 2)
        ..quadraticBezierTo(0, om.dy - 8, 26, om.dy + 2)
        ..quadraticBezierTo(24, om.dy + 34, 0, om.dy + 30)
        ..quadraticBezierTo(-24, om.dy + 34, -26, om.dy + 2)
        ..close(),
      _p(cor),
    );
  }

  void _chao(double x0, double x1) => _c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(x0, 3, x1, 6),
      const Radius.circular(2),
    ),
    _p(apoio.withValues(alpha: .45)),
  );

  /// Flexão de lado: mão e pé fixos, cotovelo calculado.
  void _flexao(double p) {
    final alto = trabalho.elevado ? 44.0 : 0.0;
    final pe = _P(-128, -8 - alto), mao = const _P(72, 0);
    final om = _P(
      mistura(66, 80, p),
      mistura(-97 - alto * .1, -34 - alto * .1, p),
    );
    final cot = _dobra(om, mao, 50, outro: true);
    _P v(double k) => _P.lerp(pe, om, k)! - _P(0, sin(k * pi) * 3);
    final q = v(.52), j = v(.25);
    final u = (om - pe) / (om - pe).distance;
    final cab = om + u * 30 + const _P(0, 2);
    final f = Color.lerp(fig, cor, .4 + .6 * p)!;
    _chao(-142, 112);
    if (alto > 0) {
      _c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-146, -alto, -106, 4),
          const Radius.circular(4),
        ),
        _p(apoio),
      );
    }
    _membro(q, 11.5, j, 8.5, fig);
    _membro(j, 8.5, pe - const _P(0, 3), 5, fig);
    _membro(pe - const _P(0, 4), 5, pe + const _P(-5, 6), 4, fig);
    _membro(om, 15, q, 11.5, fig);
    _membro(om, 9, cab - u * 8, 7, fig);
    _bola(cab, 13, fig);
    _membro(
      om + const _P(-5, 7),
      9,
      _P.lerp(om, q, .42)! + const _P(0, 5),
      5,
      f,
    );
    _membro(om, 10, cot, 7, fig);
    _membro(_P.lerp(om, cot, .12)!, 8.6, cot, 6.6, f);
    _membro(cot, 7, mao, 5, fig);
    _membro(mao + const _P(-1, 1), 4.6, mao + const _P(9, 3), 3.6, fig);
  }

  void _prancha(double p) {
    const pe = _P(-128, -8), cot = _P(62, -6), om = _P(62, -52);
    final q = _P(-30, -36 - 3 * p);
    _chao(-142, 112);
    _membro(q, 11.5, const _P(-80, -22), 8.5, fig);
    _membro(const _P(-80, -22), 8.5, pe - const _P(0, 3), 5, fig);
    _membro(pe - const _P(0, 4), 5, pe + const _P(-5, 6), 4, fig);
    _membro(om, 15, q, 11.5, fig);
    _membro(om, 9, const _P(82, -58), 7, fig);
    _bola(const _P(92, -61), 13, fig);
    _membro(
      const _P(30, -39),
      8,
      q + const _P(6, 5),
      7,
      Color.lerp(fig, cor, .5 + .5 * p)!,
    );
    _membro(om, 10, cot, 7, fig);
    _membro(cot, 7, const _P(100, -4), 5, fig);
  }

  void _abdominal(double p) {
    const quad = _P(10, -14), joe = _P(52, -58), pe = _P(88, -6);
    final ang = mistura(.12, .95, p);
    final u = _P(-cos(ang), -sin(ang));
    final om = quad + u * 70;
    final cab = om + u * 26 + _P(6 * p, 0);
    _chao(-142, 112);
    _membro(quad, 12, joe, 8.5, fig);
    _membro(joe, 8.5, pe, 5, fig);
    _membro(pe, 5, pe + const _P(12, 3), 4, fig);
    _membro(om, 14, quad, 12, fig);
    _membro(om, 9, cab, 7, fig);
    _bola(cab, 13, fig);
    // A frente da barriga fica do lado de cima.
    final n = _P(-u.dy, u.dx);
    final s = n.dy < 0 ? n : -n;
    _membro(
      _P.lerp(quad, om, .25)! + s * 5,
      7,
      _P.lerp(quad, om, .72)! + s * 5,
      7,
      Color.lerp(fig, cor, .4 + .6 * p)!,
    );
    final mao = om + s * 14 + const _P(20, 2);
    final cot = om + s * 20 + const _P(2, -4);
    _membro(om, 8, cot, 6, fig);
    _membro(cot, 6, mao, 4.6, fig);
  }

  void _ponte(double p) {
    const om = _P(-70, -12), pe = _P(74, -6);
    final quad = _P(4 - 2 * p, -14 - 40 * p);
    final joe = _dobra(quad, pe, 56);
    final f = Color.lerp(fig, cor, .4 + .6 * p)!;
    _chao(-142, 112);
    _membro(om, 14, quad, 12.5, fig);
    _membro(om, 9, const _P(-94, -12), 8, fig);
    _bola(const _P(-104, -14), 13, fig);
    _membro(quad, 12.5, joe, 8.5, fig);
    _membro(quad + const _P(-4, 2), 10, _P.lerp(quad, joe, .5)!, 8, f);
    _membro(joe, 8.5, pe, 5, fig);
    _membro(pe, 5, pe + const _P(12, 3), 4, fig);
    _membro(om + const _P(6, 4), 7, const _P(-20, -4), 4.6, fig);
  }

  void _bike(double t) {
    const eixo = _P(6, 44), re = _P(-58, 52), rd = _P(66, 52);
    const quad = _P(-24, -34), om = _P(20, -84), mao = _P(58, -38);
    final traco = Paint()
      ..color = apoio
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    for (final r in const [re, rd]) {
      _c.drawCircle(r, 34, traco);
      for (var i = 0; i < 3; i++) {
        final a = 2 * pi * t + i * 2 * pi / 3;
        _c.drawLine(
          r,
          r + _P(cos(a), sin(a)) * 30,
          Paint()
            ..color = apoio.withValues(alpha: .5)
            ..strokeWidth = 2.5,
        );
      }
    }
    _c.drawPath(
      Path()
        ..addPolygon(const [re, _P(-20, -14), eixo, re], false)
        ..addPolygon(const [_P(-20, -14), _P(48, -18), eixo], false)
        ..addPolygon(const [rd, _P(48, -18), _P(52, -36), _P(66, -38)], false)
        ..addPolygon(const [_P(-20, -14), _P(-24, -26)], false),
      traco,
    );
    void perna(double q, bool frente) {
      final a = 2 * pi * t + q;
      final pe = eixo + _P(cos(a), sin(a)) * 17;
      final joe = _dobra(quad, pe, 50);
      final c = frente ? fig : Color.lerp(fig, Colors.black, .35)!;
      _membro(quad, 11, joe, 8, c);
      if (frente) _membro(_P.lerp(quad, joe, .1)!, 9.6, joe, 7, cor);
      _membro(joe, 8, pe, 5, c);
      _membro(pe - const _P(4, 0), 4.6, pe + const _P(10, 1), 3.8, c);
    }

    perna(pi, false);
    _membro(om, 12, quad, 11, fig);
    _membro(om, 8, const _P(34, -102), 6, fig);
    _bola(const _P(38, -110), 13, fig);
    final cot = const _P(44, -54);
    _membro(om, 8, cot, 6, fig);
    _membro(cot, 6, mao, 4.6, fig);
    perna(0, true);
  }

  void _corrida(double t) {
    final salto = 5 * onda(t, 2, .25);
    const quad = _P(0, 24);
    _c.translate(0, -salto);
    void perna(double q, bool frente) {
      final a = seno(t, 1, q);
      final joe = quad + _P(30 * a + 6, 50 - 10 * a.abs());
      final pe = joe + _P(-34 + 26 * a, 46 - 22 * max(0.0, -a));
      final c = frente ? fig : Color.lerp(fig, Colors.black, .35)!;
      _membro(quad, 11.5, joe, 8, c);
      _membro(joe, 8, pe, 4.8, c);
      if (frente) {
        _membro(_P.lerp(joe, pe, .2)!, 7.4, _P.lerp(joe, pe, .6)!, 6, cor);
      }
      _membro(pe, 4.6, pe + const _P(13, 3), 3.8, c);
    }

    void braco(double q, bool frente) {
      final a = seno(t, 1, q);
      const om = _P(12, -52);
      final cot = om + _P(-26 * a - 4, 34);
      final mao = cot + _P(26 + 6 * a, -14 - 8 * a);
      final c = frente ? fig : Color.lerp(fig, Colors.black, .35)!;
      _membro(om, 8.5, cot, 6.4, c);
      _membro(cot, 6.4, mao, 4.6, c);
    }

    braco(.5, false);
    perna(.5, false);
    _membro(const _P(10, -52), 14, quad, 11.5, fig);
    _membro(const _P(10, -56), 8, const _P(18, -78), 6.4, fig);
    _bola(const _P(20, -88), 13.5, fig);
    perna(0, true);
    braco(0, true);
  }

  @override
  bool shouldRepaint(_Tinta old) =>
      old.trabalho != trabalho ||
      old.cor != cor ||
      old.fig != fig ||
      old.t != t;
}

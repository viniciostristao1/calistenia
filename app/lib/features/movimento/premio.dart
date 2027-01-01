import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/conquista.dart';
import '../../theme/app_colors.dart';
import 'laco.dart';

/// As cores de uma peça de metal, da borda escura ao fio de luz.
class _Metal {
  const _Metal(this.escuro, this.meio, this.brilho, this.claro, this.sombra)
    : fio = claro;
  const _Metal.vidro(this.escuro, this.meio, this.brilho, this.sombra, this.fio)
    : claro = meio;

  final Color escuro, meio, brilho, claro, sombra, fio;

  static const ouro = _Metal(
    Color(0xFF7A4A06),
    Color(0xFFE8981A),
    Color(0xFFFFF0B8),
    Color(0xFFF7B733),
    Color(0xFF9C5E0A),
  );
  static const prata = _Metal(
    Color(0xFF4C566C),
    Color(0xFFA4B0C6),
    Color(0xFFFFFFFF),
    Color(0xFFB4C0D4),
    Color(0xFF5A657C),
  );

  /// O que ainda não foi ganho.
  static const noite = _Metal.vidro(
    Color(0xFF1B2745),
    Color(0xFF2A395F),
    Color(0xFF3C4E7C),
    Color(0xFF18233F),
    Color(0xFF6478AB),
  );
  static const dia = _Metal.vidro(
    Color(0xFFC6AE92),
    Color(0xFFE2D0B9),
    Color(0xFFF7EDE0),
    Color(0xFFCAB499),
    Color(0xFFAF9372),
  );
}

/// A cor da luz de cada prêmio.
Color luzPremio(TipoConquista t) => switch (t) {
  TipoConquista.medalhaPrata ||
  TipoConquista.trofeuPrata => const Color(0xFFDCE6FF),
  TipoConquista.medalhaOuro ||
  TipoConquista.trofeuOuro => const Color(0xFFFFCF6B),
};

bool ehMedalha(TipoConquista t) =>
    t == TipoConquista.medalhaPrata || t == TipoConquista.medalhaOuro;

/// Um prêmio desenhado: a medalha com a fita ou a taça. [giro] roda a peça (em radianos)
/// e [cheio] diz quanto do metal já subiu por ela (1 = ganho; menos = o resto é vidro).
class Premio extends StatelessWidget {
  const Premio({
    super.key,
    required this.tipo,
    required this.altura,
    this.giro = 0,
    this.cheio = 1,
    this.onda = 0,
  });

  final TipoConquista tipo;
  final double altura, giro, cheio;

  /// 0 a 1, em laço: balança a superfície do metal.
  final double onda;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(altura * (ehMedalha(tipo) ? .6 : .96), altura),
    painter: _Peca(
      tipo,
      giro,
      cheio,
      onda,
      Theme.of(context).brightness == Brightness.light,
    ),
  );
}

class _Peca extends CustomPainter {
  const _Peca(this.tipo, this.giro, this.cheio, this.onda, this.claro);

  final TipoConquista tipo;
  final double giro, cheio, onda;
  final bool claro;

  // A taça tem a origem no centro da base; a medalha, no centro do disco.
  static final _copo = Path()
    ..moveTo(-40, -146)
    ..lineTo(40, -146)
    ..cubicTo(40, -104, 27, -76, 8, -68)
    ..cubicTo(6, -56, 7, -48, 11, -38)
    ..lineTo(-11, -38)
    ..cubicTo(-7, -48, -6, -56, -8, -68)
    ..cubicTo(-27, -76, -40, -104, -40, -146)
    ..close();
  static final _pe = Path()
    ..addRRect(
      RRect.fromLTRBAndCorners(
        -26,
        -38,
        26,
        -22,
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      ),
    )
    ..addRRect(RRect.fromLTRBR(-35, -22, 35, 0, const Radius.circular(3)));

  @override
  void paint(Canvas canvas, Size size) {
    final medalha = ehMedalha(tipo);
    final (topo, base) = medalha ? (-104.0, 42.0) : (-153.0, 1.0);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.height / (base - topo))
      ..translate(0, -(topo + base) / 2);
    final metal =
        tipo == TipoConquista.medalhaOuro || tipo == TipoConquista.trofeuOuro
        ? _Metal.ouro
        : _Metal.prata;
    final fita = tipo == TipoConquista.medalhaOuro
        ? const Color(0xFFE8505B)
        : const Color(0xFF6FA8FF);
    void peca(_Metal m, Color f) =>
        medalha ? _medalha(canvas, m, f) : _taca(canvas, m);
    if (cheio >= 1) return peca(metal, fita);

    final vidro = claro ? _Metal.dia : _Metal.noite;
    peca(vidro, vidro.meio);
    final fio = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = vidro.fio.withValues(alpha: .6);
    if (!medalha) canvas.drawPath(_copo, fio);
    if (cheio <= 0) return;
    final y = mistura(base, topo, cheio);
    final nivel = Path()..moveTo(-90, base + 4);
    for (var x = -90.0; x <= 90; x += 8) {
      nivel.lineTo(x, y + 2.6 * sin(x * .11 + onda * 2 * pi));
    }
    nivel
      ..lineTo(90, base + 4)
      ..close();
    canvas
      ..save()
      ..clipPath(nivel);
    peca(metal, fita);
    canvas.restore();
  }

  /// O degradê do metal; com o giro, o reflexo anda.
  Paint _tinta(_Metal m, double raio) {
    final d = .5 + .26 * sin(giro);
    return Paint()
      ..shader = LinearGradient(
        colors: [m.escuro, m.meio, m.brilho, m.claro, m.sombra],
        stops: [0, d * .55, d, d + (1 - d) * .4, 1],
      ).createShader(Rect.fromLTRB(-raio, -1, raio, 1));
  }

  void _estrela(Canvas canvas, Offset o, double r, Color cor, double sx) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final k = i.isOdd ? r * .44 : r;
      final q = o + Offset(cos(a) * k * sx, sin(a) * k);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    p.close();
    canvas
      ..drawPath(p, Paint()..color = cor)
      ..drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .16
          ..strokeJoin = StrokeJoin.round
          ..color = cor,
      );
  }

  void _medalha(Canvas canvas, _Metal m, Color fita) {
    void tira(List<Offset> pts, Color cor) =>
        canvas.drawPath(Path()..addPolygon(pts, true), Paint()..color = cor);
    tira(const [
      Offset(-34, -104),
      Offset(-8, -104),
      Offset(10, -44),
      Offset(-12, -44),
    ], Color.lerp(fita, Colors.black, claro && cheio < 1 ? .12 : .35)!);
    tira(const [
      Offset(34, -104),
      Offset(8, -104),
      Offset(-10, -44),
      Offset(12, -44),
    ], fita);
    tira(const [
      Offset(26, -104),
      Offset(18, -104),
      Offset(0, -44),
      Offset(7, -44),
    ], Colors.white.withValues(alpha: .35));
    canvas.drawRRect(
      RRect.fromLTRBR(-9, -50, 9, -38, const Radius.circular(4)),
      Paint()..color = m.meio,
    );
    // O disco: a face de trás aparece na borda enquanto ele vira.
    final largura = max(.07, cos(giro).abs());
    final grossura = 3 * sin(giro);
    canvas
      ..save()
      ..translate(-grossura, 0)
      ..scale(largura, 1)
      ..drawCircle(Offset.zero, 40, Paint()..color = m.escuro)
      ..restore()
      ..save()
      ..translate(grossura, 0)
      ..scale(largura, 1)
      ..drawCircle(Offset.zero, 40, _tinta(m, 40))
      ..drawCircle(Offset.zero, 32, Paint()..color = m.meio)
      ..drawCircle(
        Offset.zero,
        32,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = m.sombra,
      );
    _estrela(canvas, const Offset(0, 1.5), 19, m.sombra, 1);
    _estrela(canvas, Offset.zero, 19, m.brilho, 1);
    canvas.restore();
  }

  void _taca(Canvas canvas, _Metal m) {
    // O copo é redondo: só as alças e as estrelas mostram o giro.
    void alca(double a) {
      final c = cos(a);
      canvas.drawPath(
        Path()
          ..moveTo(36 * c, -134)
          ..cubicTo(74 * c, -140, 70 * c, -92, 24 * c, -88),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.5 + 1.5 * sin(a)
          ..strokeCap = StrokeCap.round
          ..color = sin(a) > 0 ? m.meio : m.escuro,
      );
    }

    final alcas = [giro, giro + pi];
    alcas.where((a) => sin(a) <= 0).forEach(alca);
    canvas
      ..drawPath(_pe, _tinta(m, 35))
      ..drawLine(
        const Offset(-26, -22),
        const Offset(26, -22),
        Paint()
          ..strokeWidth = 1.5
          ..color = m.sombra,
      )
      ..drawPath(_copo, _tinta(m, 40));
    const boca = Offset(0, -146);
    canvas
      ..drawOval(
        Rect.fromCenter(center: boca, width: 80, height: 13),
        Paint()..color = m.sombra,
      )
      ..drawOval(
        Rect.fromCenter(center: boca, width: 70, height: 9.2),
        Paint()..color = m.escuro,
      )
      ..drawOval(
        Rect.fromCenter(center: boca, width: 80, height: 13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = m.fio,
      );
    for (final a in [-giro, pi - giro]) {
      if (cos(a) < .08) continue;
      _estrela(
        canvas,
        Offset(31 * sin(a), -112),
        15,
        m.sombra.withValues(alpha: .6),
        cos(a),
      );
    }
    alcas.where((a) => sin(a) > 0).forEach(alca);
  }

  @override
  bool shouldRepaint(_Peca old) =>
      old.tipo != tipo ||
      old.giro != giro ||
      old.cheio != cheio ||
      old.onda != onda ||
      old.claro != claro;
}

/// A mancha de luz atrás de um prêmio aceso.
class Halo extends StatelessWidget {
  const Halo({super.key, required this.cor, this.forca = .6});

  final Color cor;
  final double forca;

  @override
  Widget build(BuildContext context) {
    // No fundo creme a luz clara some: ela escurece um pouco.
    final c = AppColors.brilho == Brightness.light
        ? Color.lerp(cor, const Color(0xFFE08A2C), .55)!
        : cor;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            c.withValues(alpha: forca),
            c.withValues(alpha: forca * .32),
            c.withValues(alpha: 0),
          ],
          stops: const [0, .5, 1],
        ),
      ),
    );
  }
}

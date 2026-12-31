import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';
import '../../util/musculos.dart';
import 'boneco.dart';

/// Onde um widget está na tela (de onde a transição nasce).
Rect retanguloDe(BuildContext context) {
  final b = context.findRenderObject()! as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}

/// **O cartão cresce**: a tela nova nasce do cartão tocado e, ao voltar, cabe nele de
/// novo.
class CrescerRota<T> extends PageRouteBuilder<T> {
  CrescerRota({required this.origem, required Widget tela})
    : super(
        transitionDuration: const Duration(milliseconds: 430),
        reverseTransitionDuration: const Duration(milliseconds: 330),
        pageBuilder: (_, _, _) => tela,
        transitionsBuilder: (context, anim, _, child) => _Crescer(
          origem: origem,
          t: CurvedAnimation(
            parent: anim,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          ),
          child: child,
        ),
      );

  final Rect origem;
}

class _Crescer extends AnimatedWidget {
  const _Crescer({
    required this.origem,
    required Animation<double> t,
    required this.child,
  }) : super(listenable: t);

  final Rect origem;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final k = (listenable as Animation<double>).value;
    final tela = Offset.zero & MediaQuery.sizeOf(context);
    final r = Rect.lerp(origem, tela, k)!;
    return Stack(
      children: [
        IgnorePointer(
          child: ColoredBox(
            color: Colors.black.withValues(alpha: .45 * k),
            child: const SizedBox.expand(),
          ),
        ),
        Positioned.fromRect(
          rect: r,
          child: ClipRRect(
            clipBehavior: k == 1 ? Clip.none : Clip.antiAlias,
            borderRadius: BorderRadius.circular(lerpDouble(22, 0, k)!),
            child: ColoredBox(
              color: AppColors.surface,
              // A tela nova já vem inteira, em miniatura, e cresce com o cartão.
              child: FittedBox(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                clipBehavior: k == 1 ? Clip.none : Clip.hardEdge,
                child: SizedBox.fromSize(
                  size: tela.size,
                  child: Opacity(
                    opacity: ((k - .1) / .4).clamp(0.0, 1.0),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// **A cor toma a tela**: um círculo cresce a partir do botão, conta 3, 2, 1 e se abre
/// no cronômetro ([player], que só é montado na hora de começar).
class AberturaRota<T> extends PageRouteBuilder<T> {
  AberturaRota({
    required Offset centro,
    required Color cor,
    required Color letra,
    required String titulo,
    required Trabalho trabalho,
    String? card,
    required WidgetBuilder player,
  }) : super(
         transitionDuration: const Duration(milliseconds: 460),
         reverseTransitionDuration: const Duration(milliseconds: 300),
         pageBuilder: (_, anim, _) => Abertura(
           cor: cor,
           letra: letra,
           titulo: titulo,
           trabalho: trabalho,
           card: card,
           entrada: anim,
           player: player,
         ),
         transitionsBuilder: (_, anim, _, child) => AnimatedBuilder(
           animation: anim,
           child: child,
           builder: (_, filho) => ClipPath(
             // Tela cheia: não recorta mais (o treino inteiro roda aqui dentro).
             clipBehavior: anim.isCompleted ? Clip.none : Clip.antiAlias,
             clipper: _Bola(centro, Curves.easeInCubic.transform(anim.value)),
             child: filho,
           ),
         ),
       );
}

/// Um círculo que cresce até cobrir a tela; com [furo], ele é o buraco.
class _Bola extends CustomClipper<Path> {
  const _Bola(this.centro, this.k, {this.furo = false});

  final Offset? centro;
  final double k;
  final bool furo;

  @override
  Path getClip(Size s) {
    final c = centro ?? s.center(Offset.zero);
    final alcance = [
      for (final p in [
        Offset.zero,
        Offset(s.width, 0),
        Offset(0, s.height),
        Offset(s.width, s.height),
      ])
        (p - c).distance,
    ].reduce(max);
    final p = Path();
    if (furo) {
      p
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & s);
    }
    return p..addOval(Rect.fromCircle(center: c, radius: alcance * k));
  }

  @override
  bool shouldReclip(_Bola old) => old.k != k || old.centro != centro;
}

class Abertura extends StatefulWidget {
  const Abertura({
    super.key,
    required this.cor,
    required this.letra,
    required this.titulo,
    required this.trabalho,
    required this.entrada,
    required this.player,
    this.card,
  });

  final Color cor, letra;
  final String titulo;
  final Trabalho trabalho;

  /// Card motivacional para mostrar durante a contagem, no lugar do boneco.
  final String? card;
  final Animation<double> entrada;
  final WidgetBuilder player;

  /// Quanto dura cada número. Com card, há o que ler: um segundo inteiro.
  Duration get passo => Duration(milliseconds: card == null ? 650 : 1000);

  @override
  State<Abertura> createState() => _AberturaState();
}

class _AberturaState extends State<Abertura> with TickerProviderStateMixin {
  late final _conta = AnimationController(
    vsync: this,
    duration: widget.passo * 3,
  );
  late final _furo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  int _n = 3;
  Widget? _player;

  @override
  void initState() {
    super.initState();
    _conta.addListener(() {
      final n = 3 - (_conta.value * 3).floor().clamp(0, 2);
      if (n != _n) {
        HapticFeedback.selectionClick();
        setState(() => _n = n);
      }
    });
    _conta.addStatusListener((s) {
      if (s == AnimationStatus.completed) _abrir();
    });
    _furo.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() {});
    });
    if (widget.entrada.isCompleted) {
      _conta.forward();
    } else {
      widget.entrada.addStatusListener(_entrou);
    }
  }

  void _entrou(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted || _conta.value > 0) return;
    widget.entrada.removeStatusListener(_entrou);
    _conta.forward();
  }

  void _abrir() {
    if (_player != null || !mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _player = widget.player(context));
    _furo.forward();
  }

  @override
  void dispose() {
    widget.entrada.removeStatusListener(_entrou);
    _conta.dispose();
    _furo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (_player != null) Positioned.fill(child: _player!),
      if (!_furo.isCompleted)
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _furo,
            builder: (_, filho) => ClipPath(
              clipper: _Bola(
                null,
                Curves.easeInCubic.transform(_furo.value),
                furo: true,
              ),
              child: filho,
            ),
            child: _contagem(),
          ),
        ),
    ],
  );

  Widget _contagem() {
    final card = widget.card == null ? null : cardPorId(widget.card!);
    return GestureDetector(
      // Um toque pula a contagem.
      onTap: _abrir,
      child: Material(
        color: widget.cor,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                Text(
                  widget.titulo,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppColors.fonteTitulo,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: widget.letra,
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: AnimatedBuilder(
                    animation: _conta,
                    builder: (_, _) {
                      final q = (_conta.value * 3) % 1;
                      final fim = _conta.isCompleted;
                      return Transform.scale(
                        scale:
                            1.16 - .3 * (fim ? 1 : Curves.easeOut.transform(q)),
                        child: FittedBox(
                          child: Text(
                            '$_n',
                            style: TextStyle(
                              fontSize: 220,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              color: widget.letra,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  flex: card == null ? 4 : 6,
                  child: card == null
                      ? Boneco(
                          trabalho: widget.trabalho,
                          cor: Color.lerp(widget.cor, Colors.white, .55)!,
                          figura: widget.letra,
                          periodo: const Duration(milliseconds: 1500),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            card.asset,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

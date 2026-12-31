import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../models/exercicio.dart';
import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';
import '../../util/exercicio_texto.dart';
import '../../util/format.dart';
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

/// **A cor toma a tela**: [tela] (o cronômetro) aparece por um círculo que cresce a
/// partir do botão. Por cima da primeira preparação fica a [CapaPreparacao], cheia de cor.
class AberturaRota<T> extends PageRouteBuilder<T> {
  AberturaRota({required Offset centro, required WidgetBuilder tela})
    : super(
        transitionDuration: const Duration(milliseconds: 460),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, _, _) => tela(context),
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

/// Cobre o cronômetro com [capa] enquanto [cobre]; depois a cor se abre num furo.
class CobreEAbre extends StatefulWidget {
  const CobreEAbre({
    super.key,
    required this.cobre,
    required this.capa,
    required this.child,
  });

  final bool cobre;
  final Widget capa, child;

  @override
  State<CobreEAbre> createState() => _CobreEAbreState();
}

class _CobreEAbreState extends State<CobreEAbre>
    with SingleTickerProviderStateMixin {
  late final _furo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: widget.cobre ? 0 : 1,
  );

  /// A última capa: segue na tela, parada, enquanto o furo abre.
  late Widget _capa = widget.capa;

  @override
  void didUpdateWidget(CobreEAbre old) {
    super.didUpdateWidget(old);
    if (widget.cobre) {
      _capa = widget.capa;
      _furo.value = 0;
    } else if (old.cobre) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _furo.value = 1;
      } else {
        _furo.forward();
      }
    }
  }

  @override
  void dispose() {
    _furo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      AnimatedBuilder(
        animation: _furo,
        builder: (_, _) => _furo.isCompleted
            ? const SizedBox.shrink()
            : IgnorePointer(
                ignoring: !widget.cobre,
                child: ClipPath(
                  clipper: _Bola(
                    null,
                    Curves.easeInCubic.transform(_furo.value),
                    furo: true,
                  ),
                  child: _capa,
                ),
              ),
      ),
    ],
  );
}

/// **A preparação no modo Movimento**: a tela toda na cor do botão, com o tempo que falta
/// para o primeiro exercício e o card do dia (ou o boneco). O tempo é o do próprio
/// cronômetro; um toque começa já.
class CapaPreparacao extends StatelessWidget {
  const CapaPreparacao({
    super.key,
    required this.segundos,
    required this.onComecar,
    required this.cor,
    required this.letra,
    required this.exercicio,
    required this.trabalho,
    this.card,
  });

  final int segundos;
  final VoidCallback onComecar;
  final Color cor, letra;
  final Exercicio exercicio;
  final Trabalho trabalho;

  /// Card motivacional, no lugar do boneco.
  final String? card;

  @override
  Widget build(BuildContext context) {
    final c = card == null ? null : cardPorId(card!);
    final e = exercicio;
    return Semantics(
      button: true,
      label: 'Preparação, $segundos. ${e.nome}. Toque para começar já',
      excludeSemantics: true,
      onTap: onComecar,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onComecar,
        child: Material(
          color: cor,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                children: [
                  Text(
                    e.nome.isEmpty ? 'Prepare-se' : e.nome,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppColors.fonteTitulo,
                      fontSize: 27,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: letra,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      placarExercicio(e),
                      if (e.pesoKg > 0) fmtPeso(e.pesoKg),
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: letra.withValues(alpha: .72),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    // A chave refaz o salto a cada segundo.
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(segundos),
                      tween: Tween(begin: 1.14, end: .9),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (_, k, numero) =>
                          Transform.scale(scale: k, child: numero),
                      child: FittedBox(
                        child: Text(
                          '$segundos',
                          style: TextStyle(
                            fontSize: 220,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            color: letra,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    flex: c == null ? 4 : 6,
                    child: c == null
                        ? Boneco(
                            trabalho: trabalho,
                            cor: Color.lerp(cor, Colors.white, .55)!,
                            figura: letra,
                            periodo: const Duration(milliseconds: 1500),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              c.asset,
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
      ),
    );
  }
}

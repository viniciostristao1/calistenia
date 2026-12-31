import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/cards_repository.dart';
import '../../services/moedas_repository.dart';
import '../../services/tema_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';
import '../../widgets/moedas_badge.dart';
import 'botoes.dart';
import 'card_arte.dart';
import 'efeitos.dart';
import 'laco.dart';

/// **A parede de cards** (modo Movimento): os 16 numa tela só, os que faltam em sombra.
/// Na compra, uma luz corre pelos que faltam, para em um deles, e ele vira. Tocar num
/// card que já é seu o traz para perto.
class ParedeCards extends ConsumerStatefulWidget {
  const ParedeCards({super.key});

  @override
  ConsumerState<ParedeCards> createState() => _ParedeCardsState();
}

class _ParedeCardsState extends ConsumerState<ParedeCards>
    with TickerProviderStateMixin {
  static const _colunas = 4;
  static const _vao = 10.0;

  late final AnimationController _luz, _perto;

  List<int> _pulos = const []; // por onde a luz passa; o último é o sorteado
  int _passada = -1; // em qual pulo a luz está
  int? _aberto; // o card que veio para perto
  bool _novo = false; // acabou de ser sorteado: vira antes de crescer
  bool _comprando = false;
  String? _dica;
  Timer? _tempoDica;

  // Criados aqui, e não no 1º uso: quem sai sem comprar os criaria dentro do dispose.
  @override
  void initState() {
    super.initState();
    _luz = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..addListener(_aoCorrer);
    _perto = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _tempoDica?.cancel();
    _luz.dispose();
    _perto.dispose();
    super.dispose();
  }

  /// A luz começa correndo e vai parando.
  void _aoCorrer() {
    final n = _pulos.length;
    if (n == 0) return;
    final i = min(n - 1, (pow(_luz.value, 1 / 1.8) * n).floor());
    if (i == _passada) return;
    setState(() => _passada = i);
    HapticFeedback.selectionClick();
  }

  void _avisar(String texto) {
    _tempoDica?.cancel();
    HapticFeedback.lightImpact();
    setState(() => _dica = texto);
    _tempoDica = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _dica = null);
    });
  }

  Future<void> _comprar(List<String> possuidos) async {
    if (_comprando || _aberto != null) return;
    if (colecaoCompleta(possuidos)) return _avisar('Os 16 são seus!');
    final saldo = await ref.read(moedasProvider.future);
    if (!mounted) return;
    if (saldo < kCustoCard) return _avisar('Faltam \$${kCustoCard - saldo}');
    setState(() => _comprando = true);
    if (!await ref.read(moedasProvider.notifier).gastar(kCustoCard)) {
      if (mounted) setState(() => _comprando = false);
      return;
    }
    // Já é seu antes da festa: fechar o app no meio não perde nada.
    final id = await ref.read(cardsProvider.notifier).comprar();
    if (!mounted) return;
    if (id == null) return setState(() => _comprando = false);
    final faltavam = [
      for (final (i, c) in todosCards.indexed)
        if (!possuidos.contains(c.id)) i,
    ];
    final alvo = todosCards.indexWhere((c) => c.id == id);
    final q = Random();
    final outros = faltavam.where((i) => i != alvo).toList();
    final pulos = <int>[];
    while (outros.isNotEmpty && pulos.length < 14) {
      final i = outros[q.nextInt(outros.length)];
      if (outros.length > 1 && pulos.lastOrNull == i) continue;
      pulos.add(i);
      if (outros.length == 1 && pulos.length > 1) break;
    }
    setState(() {
      _pulos = [...pulos, alvo];
      _passada = -1;
    });
    if (!MediaQuery.disableAnimationsOf(context) && pulos.isNotEmpty) {
      await _luz.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
    }
    HapticFeedback.heavyImpact();
    await _trazer(alvo, novo: true);
  }

  Future<void> _trazer(int i, {bool novo = false}) async {
    setState(() {
      _aberto = i;
      _novo = novo;
    });
    _perto.duration = Duration(milliseconds: novo ? 1250 : 340);
    if (MediaQuery.disableAnimationsOf(context)) {
      _perto.value = 1;
    } else {
      await _perto.forward(from: 0).orCancel.catchError((_) {});
    }
  }

  Future<void> _guardar() async {
    if (_aberto == null || _perto.isAnimating) return;
    _perto.reverseDuration = const Duration(milliseconds: 300);
    setState(() => _novo = false);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _perto.reverse().orCancel.catchError((_) {});
    }
    if (!mounted) return;
    setState(() {
      _aberto = null;
      _pulos = const [];
      _passada = -1;
      _comprando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final possuidos = ref.watch(cardsProvider).value ?? const <String>[];
    final moedas = ref.watch(moedasProvider).value ?? 0;
    final completa = colecaoCompleta(possuidos);
    return PopScope(
      canPop: _aberto == null || !TickerMode.valuesOf(context).enabled,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) unawaited(_guardar());
      },
      child: LayoutBuilder(
        builder: (context, c) {
          final linhas = (todosCards.length / _colunas).ceil();
          final alto = c.maxHeight - 8 - 96;
          final w = max(
            30.0,
            min(
              (c.maxWidth - 32 - _vao * (_colunas - 1)) / _colunas,
              (alto - _vao * (linhas - 1)) / linhas / kCardAltura,
            ),
          );
          final h = w * kCardAltura;
          final x0 = (c.maxWidth - w * _colunas - _vao * (_colunas - 1)) / 2;
          final sobra = alto - h * linhas - _vao * (linhas - 1);
          final y0 = 8 + max(0.0, sobra / 2);
          Rect lugar(int i) => Rect.fromLTWH(
            x0 + (i % _colunas) * (w + _vao),
            y0 + (i ~/ _colunas) * (h + _vao),
            w,
            h,
          );
          final aceso = _passada >= 0 && _aberto == null
              ? _pulos[_passada]
              : null;
          // O recém-sorteado segue em sombra até virar.
          final alvo = _pulos.lastOrNull;
          bool meu(int i) => possuidos.contains(todosCards[i].id) && i != alvo;
          return Stack(
            children: [
              for (final (i, card) in todosCards.indexed)
                Positioned.fromRect(
                  rect: lugar(i),
                  child: i == _aberto
                      ? const SizedBox.shrink()
                      : _Peca(
                          card: card,
                          meu: meu(i),
                          aceso: aceso == i,
                          onTap: _comprando
                              ? null
                              : meu(i)
                              ? () => _trazer(i)
                              : () => _avisar('Surpresa'),
                        ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Laco(
                    periodo: const Duration(milliseconds: 5200),
                    parado: 0,
                    builder: (_, t) => CustomPaint(
                      painter: _Reflexo(t, [
                        for (var i = 0; i < todosCards.length; i++)
                          if (meu(i) && i != _aberto)
                            (lugar(i), (i % _colunas + i ~/ _colunas) * .05),
                      ]),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 14,
                child: Center(
                  child: SizedBox(
                    width: min(270, c.maxWidth - 40),
                    child: BotaoVivo(
                      apagado: completa || moedas < kCustoCard,
                      onTap: () => _comprar(possuidos),
                      child: completa
                          ? const Text('Coleção completa')
                          : const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Novo card'),
                                SizedBox(width: 12),
                                IconeMoeda(tamanho: 21),
                                SizedBox(width: 6),
                                Text('$kCustoCard'),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 86,
                child: Center(child: Dica(_dica)),
              ),
              if (_aberto case final i?)
                Positioned.fill(
                  child: _DePerto(
                    card: todosCards[i],
                    de: lugar(i),
                    t: _perto,
                    novo: _novo,
                    onFechar: _guardar,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Um lugar na parede.
class _Peca extends StatelessWidget {
  const _Peca({
    required this.card,
    required this.meu,
    required this.aceso,
    required this.onTap,
  });

  final CardMotivacao card;
  final bool meu, aceso;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: meu ? 'Card ${card.titulo}' : 'Card surpresa',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: RepaintBoundary(
        child: meu
            ? CardArte(card: card)
            : CustomPaint(
                foregroundPainter: _Borda(
                  aceso ? const Color(0xFFFFD58A) : card.cor,
                  aceso,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CardArte(card: card, sombra: true),
                    Center(
                      child: FractionallySizedBox(
                        heightFactor: .26,
                        child: FittedBox(
                          child: Text(
                            '?',
                            style: TextStyle(
                              height: 1,
                              fontWeight: FontWeight.w900,
                              color: Colors.white.withValues(
                                alpha: aceso ? 1 : .62,
                              ),
                            ),
                          ),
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

class _Borda extends CustomPainter {
  const _Borda(this.cor, this.acesa);

  final Color cor;
  final bool acesa;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    if (acesa) {
      canvas.drawPath(
        contornoCard(r.inflate(1)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..color = cor.withValues(alpha: .9),
      );
    }
    canvas.drawPath(
      contornoCard(r.deflate(1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = acesa ? 3 : 1.6
        ..color = cor.withValues(alpha: acesa ? 1 : .42),
    );
  }

  @override
  bool shouldRepaint(_Borda old) => old.acesa != acesa || old.cor != cor;
}

/// O brilho que passa pelos cards que já são seus.
class _Reflexo extends CustomPainter {
  _Reflexo(this.t, this.cards) : super(repaint: t);

  final Animation<double> t;

  /// (onde está, quanto demora a chegar a vez dele).
  final List<(Rect, double)> cards;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (r, atraso) in cards) {
      final k = trecho(t.value, .08 + atraso, .3 + atraso);
      if (k <= 0 || k >= 1) continue;
      final x = r.left - r.width * .8 + k * r.width * 2.6;
      canvas
        ..save()
        ..clipPath(contornoCard(r))
        ..drawPath(
          Path()..addPolygon([
            Offset(x, r.top),
            Offset(x + r.width * .34, r.top),
            Offset(x - r.width * .3, r.bottom),
            Offset(x - r.width * .64, r.bottom),
          ], true),
          Paint()..color = Colors.white.withValues(alpha: .3),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Reflexo old) => true;
}

/// O card que veio para perto, com a luz dele atrás. Novo, ele antes vira no lugar.
class _DePerto extends StatelessWidget {
  const _DePerto({
    required this.card,
    required this.de,
    required this.t,
    required this.novo,
    required this.onFechar,
  });

  final CardMotivacao card;
  final Rect de;
  final Animation<double> t;
  final bool novo;
  final VoidCallback onFechar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = min(c.maxWidth * .66, (c.maxHeight - 40) / kCardAltura);
      final ate = Rect.fromCenter(
        center: Offset(c.maxWidth / 2, c.maxHeight / 2 - 4),
        width: w,
        height: w * kCardAltura,
      );
      final frente = CardArte(card: card);
      final tras = CustomPaint(
        foregroundPainter: const _Borda(Color(0xFFFFD58A), true),
        child: CardArte(card: card, sombra: true),
      );
      return Semantics(
        button: true,
        label: '${card.titulo}. ${card.selo}. Toque para fechar',
        excludeSemantics: true,
        onTap: onFechar,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onFechar,
          child: AnimatedBuilder(
            animation: t,
            builder: (_, _) {
              final gira = novo ? trecho(t.value, 0, .4) : 1.0;
              final k = novo
                  ? pula(trecho(t.value, .36, .82))
                  : Curves.easeOutCubic.transform(t.value);
              final luz = k.clamp(0.0, 1.0);
              final angulo = pi * (1 - Curves.easeInOut.transform(gira));
              final r = Rect.lerp(de, ate, k)!;
              return Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: AppColors.bg.withValues(alpha: .72 * luz),
                    ),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: luz,
                      child: Laco(
                        periodo: const Duration(seconds: 14),
                        builder: (_, giro) => CustomPaint(
                          painter: _Raios(giro, card.cor, ate.center),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: r,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, .0012)
                        ..rotateY(angulo),
                      child: angulo > pi / 2 ? tras : frente,
                    ),
                  ),
                  if (novo)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _Festa(t, ate.center, card.cor, w),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

class _Raios extends CustomPainter {
  _Raios(this.t, this.cor, this.centro) : super(repaint: t);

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
  bool shouldRepaint(_Raios old) => old.cor != cor || old.centro != centro;
}

class _Festa extends CustomPainter {
  _Festa(this.t, this.centro, this.cor, this.raio) : super(repaint: t);

  final Animation<double> t;
  final Offset centro;
  final Color cor;
  final double raio;

  @override
  void paint(Canvas canvas, Size size) => faiscas(
    canvas,
    centro,
    trecho(t.value, .5, 1),
    n: 46,
    raio: raio * 1.25,
    cor: Color.lerp(cor, Colors.white, .4)!,
    semente: 7,
  );

  @override
  bool shouldRepaint(_Festa old) => old.t != t;
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/conquista.dart';
import '../../services/conclusao_repository.dart';
import '../../services/conquistas_repository.dart';
import '../../services/idioma_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/gamificacao.dart';
import 'botoes.dart';
import 'efeitos.dart';
import 'laco.dart';
import 'premio.dart';

String _faltam(int n) => n == 1 ? 'Falta 1' : 'Faltam $n';
String _faltamTreinos(int n) => '${_faltam(n)} treino${n == 1 ? '' : 's'}';

/// **A Galeria do modo Movimento: a roda de luz.** São 21 pedaços, um por dia de nível
/// (`nivelInfo`), com os quatro prêmios nos seus lugares (4, 8, 15 e 21). Ao abrir, a luz
/// corre até o nível de hoje e acende os prêmios por onde passa. As regras são as mesmas
/// da Galeria do Carrossel.
class RodaPremios extends ConsumerStatefulWidget {
  const RodaPremios({super.key});

  @override
  ConsumerState<RodaPremios> createState() => _RodaPremiosState();
}

class _RodaPremiosState extends ConsumerState<RodaPremios>
    with SingleTickerProviderStateMixin {
  late final AnimationController _perto;
  TipoConquista? _aberto;
  String? _dica;
  Timer? _tempoDica;

  @override
  void initState() {
    super.initState();
    _perto = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 260),
    );
  }

  @override
  void dispose() {
    _tempoDica?.cancel();
    _perto.dispose();
    super.dispose();
  }

  void _explicar() {
    _tempoDica?.cancel();
    HapticFeedback.selectionClick();
    setState(() => _dica = 'Cada treino completo soma 1');
    _tempoDica = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _dica = null);
    });
  }

  void _trazer(TipoConquista t) {
    HapticFeedback.selectionClick();
    setState(() => _aberto = t);
    if (MediaQuery.disableAnimationsOf(context)) {
      _perto.value = 1;
    } else {
      unawaited(_perto.forward(from: 0).orCancel.catchError((_) {}));
    }
  }

  Future<void> _guardar() async {
    if (_aberto == null) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _perto.reverse().orCancel.catchError((_) {});
    }
    if (mounted) setState(() => _aberto = null);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final concs = ref.watch(conclusaoProvider).value ?? const [];
    final treinos = ref.watch(treinosProvider).value ?? const [];
    final prog = ref.watch(progressaoProvider).value ?? const [];
    final dias = ref.watch(diasCheckinProvider);
    final hoje = ref.watch(hojeProvider);
    final nivel = nivelInfo(
      concs,
      treinos,
      hoje: hoje,
      diasValidos: dias,
    ).atual;
    final ganhos = conquistasAtuais(
      concs,
      treinos,
      prog,
      hoje: hoje,
      diasValidos: dias,
    );
    // O Troféu de Ouro pede também recordes recentes.
    final recordes = max(
      0,
      exigenciaRecordeOuro(treinos) -
          recordesRecentes(treinos, prog, hoje: hoje),
    );
    final proximo = TipoConquista.values
        .where((t) => !ganhos.contains(t))
        .firstOrNull;
    final parado = MediaQuery.disableAnimationsOf(context);

    return PopScope(
      canPop: _aberto == null || !TickerMode.valuesOf(context).enabled,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) unawaited(_guardar());
      },
      child: LayoutBuilder(
        builder: (context, c) {
          const rodape = 92.0;
          // Da roda para fora sobra o raio de um prêmio (.28).
          final raio = min(
            (c.maxWidth - 36) / 2.56,
            (c.maxHeight - rodape - 28) / 2.56,
          ).clamp(60.0, 190.0);
          final peca = raio * .28;
          final centro = Offset(c.maxWidth / 2, (c.maxHeight - rodape) / 2 + 6);
          Offset lugar(int n) =>
              centro + Offset.fromDirection(-pi / 2 + n / 21 * 2 * pi, raio);
          return Stack(
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: nivel.toDouble()),
                  duration: parado
                      ? Duration.zero
                      : Duration(milliseconds: 900 + 90 * min(nivel, 21)),
                  curve: Curves.easeInOutCubic,
                  builder: (_, v, _) => Stack(
                    children: [
                      Positioned.fill(
                        child: Laco(
                          periodo: const Duration(milliseconds: 1500),
                          parado: .5,
                          builder: (_, t) => CustomPaint(
                            painter: _Roda(
                              t,
                              v,
                              nivel,
                              centro,
                              raio,
                              context.accent,
                              AppColors.brilho == Brightness.light,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fromRect(
                        rect: Rect.fromCenter(
                          center: centro,
                          width: raio * 1.1,
                          height: raio * 1.1,
                        ),
                        child: _Centro(nivel: nivel, v: v, onTap: _explicar),
                      ),
                      for (final t in TipoConquista.values)
                        Positioned.fromRect(
                          rect: Rect.fromCircle(
                            center: lugar(limiarSequencia(t)),
                            radius: peca,
                          ),
                          child: _Lugar(
                            tipo: t,
                            aceso:
                                ganhos.contains(t) && v >= limiarSequencia(t),
                            cheio: _cheio(t, v),
                            rotulo: ganhos.contains(t)
                                ? '${t.titulo}, é sua conquista'
                                : '${t.titulo}. ${_oQueFalta(t, nivel, recordes)}',
                            onTap: () => _trazer(t),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 22,
                child: Center(
                  child: _Proximo(
                    tipo: proximo,
                    cheio: proximo == null
                        ? 1
                        : _cheio(proximo, nivel.toDouble()),
                    texto: proximo == null
                        ? 'Os 4 são seus'
                        : _oQueFalta(proximo, nivel, recordes),
                    onTap: proximo == null ? null : () => _trazer(proximo),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 88,
                child: Center(child: Dica(_dica)),
              ),
              if (_aberto case final t?)
                Positioned.fill(
                  child: _DePerto(
                    tipo: t,
                    de: lugar(limiarSequencia(t)),
                    tamanhoDe: peca * 1.3,
                    t: _perto,
                    ganho: ganhos.contains(t),
                    cheio: ganhos.contains(t) ? 1 : _cheio(t, nivel.toDouble()),
                    quando: quandoConquistou(
                      ref.watch(conquistasProvider).value ?? const [],
                      t,
                    ),
                    falta: nivel < limiarSequencia(t)
                        ? _faltamTreinos(limiarSequencia(t) - nivel)
                        : null,
                    recordes: t == TipoConquista.trofeuOuro ? recordes : 0,
                    onFechar: _guardar,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Quanto do metal já subiu. Só chega a 1 quem foi ganho (o Ouro com os dias prontos e
  /// sem os recordes fica quase cheio).
  static double _cheio(TipoConquista t, double v) =>
      min(.93, v / limiarSequencia(t));

  static String _oQueFalta(TipoConquista t, int nivel, int recordes) {
    final n = limiarSequencia(t) - nivel;
    return n > 0 ? _faltam(n) : _faltaRecorde(recordes);
  }
}

String _faltaRecorde(int n) =>
    n == 1 ? 'Recorde em 1 exercício' : 'Recorde em $n exercícios';

/// Os 21 pedaços da roda, a luz que corre por eles e o de amanhã piscando.
class _Roda extends CustomPainter {
  _Roda(
    this.t,
    this.v,
    this.nivel,
    this.centro,
    this.raio,
    this.cor,
    this.claro,
  ) : super(repaint: t);

  final Animation<double> t;
  final double v;
  final int nivel;
  final Offset centro;
  final double raio;
  final Color cor;
  final bool claro;

  @override
  void paint(Canvas canvas, Size size) {
    final grosso = raio * .125;
    final r = Rect.fromCircle(center: centro, radius: raio);
    final inicio = claro ? cor : const Color(0xFFFF8A3D);
    final fim = claro ? const Color(0xFFF2A33C) : const Color(0xFFFFD25E);
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosso;
    final luz = raio * (1.1 + .5 * min(1, v / 21));
    canvas.drawCircle(
      centro,
      luz,
      Paint()
        ..shader = RadialGradient(
          colors: [
            cor.withValues(alpha: claro ? .16 : .24),
            cor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centro, radius: luz)),
    );
    const passo = 2 * pi / 21;
    void pedaco(int i, Color c) => canvas.drawArc(
      r,
      -pi / 2 + (i + .1) * passo,
      passo * .8,
      false,
      tinta..color = c,
    );
    final ultimo = max(1, min(nivel, 21) - 1);
    for (var i = 0; i < 21; i++) {
      pedaco(i, claro ? const Color(0xFFF0DFCB) : const Color(0xFF25345C));
      final k = (v - i).clamp(0.0, 1.0);
      if (k > 0) {
        pedaco(
          i,
          Color.lerp(inicio, fim, min(1, i / ultimo))!.withValues(alpha: k),
        );
      } else if (i == nivel && v >= nivel) {
        pedaco(i, cor.withValues(alpha: .22 + .6 * onda(t.value)));
      }
    }
    // A ponta de luz, só enquanto corre.
    if (v > .02 && v < nivel - .02 && v < 21) {
      final ponta = centro + Offset.fromDirection(-pi / 2 + v * passo, raio);
      canvas
        ..drawCircle(
          ponta,
          grosso * 1.7,
          Paint()
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, grosso * .7)
            ..color = const Color(0xFFFFF1C2),
        )
        ..drawCircle(ponta, grosso * .45, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_Roda old) =>
      old.v != v ||
      old.nivel != nivel ||
      old.centro != centro ||
      old.raio != raio ||
      old.cor != cor ||
      old.claro != claro;
}

/// A chama no meio, que cresce com a luz, e o nível dentro dela.
class _Centro extends StatelessWidget {
  const _Centro({required this.nivel, required this.v, required this.onTap});

  final int nivel;
  final double v;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Nível $nivel. Cada treino completo soma 1',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (_, c) {
          final h = c.maxHeight;
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Transform.scale(
                scale: .55 + .45 * (nivel == 0 ? 0 : v / nivel),
                alignment: Alignment.bottomCenter,
                child: Chama(tamanho: h * .94, acesa: nivel > 0),
              ),
              Positioned(
                bottom: h * .05,
                child: Text(
                  '${v.round()}',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: h * .33,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: nivel > 0 ? const Color(0xFF231402) : AppColors.text,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Um prêmio no seu lugar da roda. Quando a luz chega ([aceso] vira verdade), ele gira,
/// salta e solta faíscas.
class _Lugar extends StatefulWidget {
  const _Lugar({
    required this.tipo,
    required this.aceso,
    required this.cheio,
    required this.rotulo,
    required this.onTap,
  });

  final TipoConquista tipo;
  final bool aceso;
  final double cheio;
  final String rotulo;
  final VoidCallback onTap;

  @override
  State<_Lugar> createState() => _LugarState();
}

class _LugarState extends State<_Lugar> with SingleTickerProviderStateMixin {
  late final AnimationController _salto;

  @override
  void initState() {
    super.initState();
    _salto = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: widget.aceso ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(_Lugar old) {
    super.didUpdateWidget(old);
    if (widget.aceso == old.aceso) return;
    if (!widget.aceso) {
      _salto.value = 0;
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _salto.value = 1;
    } else {
      HapticFeedback.lightImpact();
      _salto.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _salto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final luz = luzPremio(widget.tipo);
    final claro = AppColors.brilho == Brightness.light;
    final borda = claro && widget.aceso
        ? Color.lerp(luz, const Color(0xFF9A7A4A), .45)!
        : luz;
    return Semantics(
      button: true,
      label: widget.rotulo,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: LayoutBuilder(
          builder: (_, c) {
            final d = c.maxWidth;
            return AnimatedBuilder(
              animation: _salto,
              builder: (_, _) {
                final t = _salto.value;
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (widget.aceso)
                      Positioned.fill(
                        left: -d * .5,
                        right: -d * .5,
                        top: -d * .5,
                        bottom: -d * .5,
                        child: Opacity(
                          opacity: trecho(t, 0, .4),
                          child: Halo(cor: luz, forca: claro ? .45 : .6),
                        ),
                      ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: claro ? Colors.white : const Color(0xFF0E1730),
                          border: Border.all(
                            width: 3,
                            color: widget.aceso ? borda : AppColors.lineStrong,
                          ),
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: 1 + .24 * sin(pi * trecho(t, 0, .7)),
                      child: widget.aceso
                          ? Premio(
                              tipo: widget.tipo,
                              altura: d * .74,
                              giro:
                                  2 *
                                  pi *
                                  Curves.easeInOut.transform(trecho(t, 0, .85)),
                            )
                          : Laco(
                              periodo: const Duration(milliseconds: 3200),
                              parado: 0,
                              builder: (_, l) => AnimatedBuilder(
                                animation: l,
                                builder: (_, _) => Premio(
                                  tipo: widget.tipo,
                                  altura: d * .7,
                                  cheio: widget.cheio,
                                  giro: .4 * seno(l.value),
                                  onda: (l.value * 2) % 1,
                                ),
                              ),
                            ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _Estouro(
                            t,
                            claro ? const Color(0xFFE59A2F) : luz,
                            d,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Estouro extends CustomPainter {
  const _Estouro(this.t, this.cor, this.raio);

  final double t;
  final Color cor;
  final double raio;

  @override
  void paint(Canvas canvas, Size size) => faiscas(
    canvas,
    size.center(Offset.zero),
    t,
    n: 22,
    raio: raio,
    cor: cor,
    semente: 3,
  );

  @override
  bool shouldRepaint(_Estouro old) => old.t != t || old.cor != cor;
}

/// O que vem agora: a peça enchendo e quanto falta.
class _Proximo extends StatelessWidget {
  const _Proximo({
    required this.tipo,
    required this.cheio,
    required this.texto,
    required this.onTap,
  });

  final TipoConquista? tipo;
  final double cheio;
  final String texto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: StadiumBorder(
      side: BorderSide(width: 2, color: context.accent.withValues(alpha: .45)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 58,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tipo case final t?)
                Premio(tipo: t, altura: 40, cheio: cheio)
              else
                Icon(
                  Icons.check_circle_rounded,
                  size: 30,
                  color: AppColors.legivel(AppColors.prep),
                ),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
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

/// O prêmio que veio para perto: grande, girando, com o dia em que foi ganho ou o que
/// falta para ele.
class _DePerto extends StatelessWidget {
  const _DePerto({
    required this.tipo,
    required this.de,
    required this.tamanhoDe,
    required this.t,
    required this.ganho,
    required this.cheio,
    required this.quando,
    required this.falta,
    required this.recordes,
    required this.onFechar,
  });

  final TipoConquista tipo;
  final Offset de;
  final double tamanhoDe, cheio;
  final Animation<double> t;
  final bool ganho;
  final DateTime? quando;
  final String? falta;
  final int recordes;
  final VoidCallback onFechar;

  @override
  Widget build(BuildContext context) {
    final claro = AppColors.brilho == Brightness.light;
    final luz = claro && !ganho
        ? const Color(0xFFE8C9A4)
        : claro
        ? Color.lerp(luzPremio(tipo), const Color(0xFFE59A2F), .5)!
        : luzPremio(tipo);
    final d = quando;
    Widget linha(IconData icone, Color cor, String texto) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 22, color: AppColors.legivel(cor)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              texto,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: 'Fechar',
      onTap: onFechar,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onFechar,
        child: LayoutBuilder(
          builder: (context, c) {
            final alto = min(c.maxHeight * .52, 290.0);
            final ate = Offset(c.maxWidth / 2, 20 + alto / 2);
            return AnimatedBuilder(
              animation: t,
              builder: (_, peca) {
                final k = Curves.easeOutCubic.transform(t.value);
                final h = mistura(tamanhoDe, alto, k);
                final o = Offset.lerp(de, ate, k)!;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: AppColors.bg.withValues(alpha: .97 * k),
                      ),
                    ),
                    Positioned.fill(
                      child: Opacity(
                        opacity: k * (ganho ? .9 : .5),
                        child: Laco(
                          periodo: const Duration(seconds: 16),
                          builder: (_, giro) =>
                              CustomPaint(painter: Raios(giro, luz, ate)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: o.dx - h / 2,
                      top: o.dy - h / 2,
                      width: h,
                      height: h,
                      child: FittedBox(child: peca),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      top: 20 + alto + 18,
                      child: Opacity(
                        opacity: trecho(t.value, .4, 1),
                        child: Column(
                          children: [
                            Text(
                              tipo.titulo,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppColors.fonteTitulo,
                                fontSize: 25,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (ganho && d != null)
                              linha(
                                Icons.check_circle_rounded,
                                AppColors.prep,
                                '${const Strings(Idioma.pt).diaMes(d)} de ${d.year}',
                              ),
                            if (!ganho && falta != null)
                              linha(
                                Icons.local_fire_department_rounded,
                                context.accent,
                                falta!,
                              ),
                            if (!ganho && recordes > 0)
                              linha(
                                Icons.trending_up_rounded,
                                AppColors.prep,
                                _faltaRecorde(recordes),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
              child: Laco(
                periodo: const Duration(milliseconds: 5200),
                parado: 0,
                builder: (_, l) => AnimatedBuilder(
                  animation: l,
                  builder: (_, _) => Premio(
                    tipo: tipo,
                    altura: 290,
                    cheio: cheio,
                    // A medalha dá a volta; a taça, que enche, só balança.
                    giro: ganho ? 2 * pi * l.value : .55 * seno(l.value),
                    onda: (l.value * 3) % 1,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

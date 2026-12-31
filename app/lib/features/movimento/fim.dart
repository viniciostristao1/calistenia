import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/checkin.dart';
import '../../models/conquista.dart';
import '../../models/exercicio.dart';
import '../../services/checkin_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/musculos_repository.dart';
import '../../services/subida_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/conquista_badge.dart';
import '../../util/exercicio_texto.dart';
import '../../util/musculos.dart';
import '../../util/subida.dart';
import '../subida/cartao_bau.dart';
import 'boneco.dart';
import 'botoes.dart';
import 'corpo.dart';
import 'efeitos.dart';
import 'laco.dart';

/// **Fim do treino no modo Movimento**: o corpo carrega de luz, um exercício de cada
/// vez, e a barra de cada um sobe mais um dia.
class FimCorpo extends ConsumerStatefulWidget {
  const FimCorpo({
    super.key,
    required this.exercicios,
    required this.onContinuar,
    required this.onRepetir,
    this.subida,
    this.degrauVisto = false,
    this.moedas = 0,
    this.recordes = const [],
    this.conquistas = const [],
  });

  /// Os que foram feitos nesta sessão.
  final List<Exercicio> exercicios;
  final VoidCallback onContinuar, onRepetir;

  /// Antes e depois de hoje (null enquanto o dia ainda está fechando).
  final (Subida, Subida)? subida;

  /// O dia já tinha contado (2º treino): sem "+1" de novo.
  final bool degrauVisto;
  final int moedas;
  final List<String> recordes;
  final List<TipoConquista> conquistas;

  @override
  ConsumerState<FimCorpo> createState() => _FimCorpoState();
}

class _FimCorpoState extends ConsumerState<FimCorpo>
    with SingleTickerProviderStateMixin {
  late final List<Exercicio> _exs = _semRepetir(widget.exercicios);
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 1100 + 520 * _exs.length),
  );
  int _acesos = 0;

  static List<Exercicio> _semRepetir(List<Exercicio> l) {
    final vistos = <String>{};
    return [
      for (final e in l)
        if (vistos.add(chaveNome(e.nome))) e,
    ];
  }

  /// O pedaço do tempo em que o exercício [i] acende.
  double _de(int i) => .06 + .62 * i / max(1, _exs.length);
  double _fase(int i, double t) =>
      Curves.easeOutCubic.transform(trecho(t, _de(i), _de(i) + .26));

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      // Uma batidinha a cada músculo que acende.
      if (_acesos < _exs.length && _c.value >= _de(_acesos) + .1) {
        _acesos++;
        HapticFeedback.lightImpact();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final escolhas = ref.watch(musculosProvider).value ?? const {};
    final trabalhos = [
      for (final e in _exs)
        trabalhoDe(e.nome, escolhido: escolhas[chaveNome(e.nome)]),
    ];
    final vezes = vezesPorExercicio(
      ref.watch(checkinProvider).value ?? const <CheckIn>[],
    );
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FundoLiso()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          height: (c.maxHeight - 400).clamp(230.0, 470.0),
                          child: _corpo(trabalhos),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 128,
                          child: _cartoes(trabalhos, vezes),
                        ),
                        const SizedBox(height: 12),
                        _ganhos(),
                        if (widget.subida case (_, final agora)?) ...[
                          const SizedBox(height: 12),
                          CartaoBau(subida: agora),
                        ],
                        const SizedBox(height: 14),
                        BotaoVivo(
                          rotulo: 'Continuar',
                          onTap: widget.onContinuar,
                          child: const Icon(Icons.check_rounded, size: 34),
                        ),
                        TextButton.icon(
                          onPressed: widget.onRepetir,
                          icon: Icon(
                            Icons.replay_rounded,
                            size: 18,
                            color: AppColors.dim,
                          ),
                          label: Text(
                            'Repetir',
                            style: TextStyle(color: AppColors.dim),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _corpo(List<Trabalho> trabalhos) {
    bool algum(bool Function(Musculo) q) => trabalhos.any(
      (t) => t.musculos.entries.any((m) => m.value >= .8 && q(m.key)),
    );
    final costas = algum((m) => m.soDeCostas);
    final frente = !costas || algum((m) => !m.soDeCostas);
    Map<Musculo, Luz> luzes(double t) {
      final soma = MisturaDeLuzes();
      for (final (i, trab) in trabalhos.indexed) {
        final cor = AppColors.corExercicio(_exs[i].corIndex);
        final f = _fase(i, t);
        trab.musculos.forEach(
          (m, peso) => soma.somar(m, cor, (.15 + .85 * peso) * f),
        );
      }
      return soma.luzes;
    }

    final ganho = switch (widget.subida) {
      (final antes, final agora) when !widget.degrauVisto =>
        agora.degraus - antes.degraus,
      _ => 0,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Corpos(
            lados: [if (frente) false, if (costas) true],
            builder: (deCostas) => CustomPaint(
              foregroundPainter: _Faiscas(_c, [
                for (final (i, trab) in trabalhos.indexed)
                  (
                    _de(i),
                    AppColors.corExercicio(_exs[i].corIndex),
                    [
                      for (final m in trab.musculos.entries)
                        if (m.value >= .8)
                          ...centrosDe(m.key, costas: deCostas),
                    ],
                  ),
              ]),
              child: Corpo(costas: deCostas, luzesEm: luzes, t: _c),
            ),
          ),
        ),
        if (ganho > 0)
          Positioned(right: 0, top: 6, child: _MaisUm(ganho: ganho)),
      ],
    );
  }

  Widget _cartoes(List<Trabalho> trabalhos, Map<String, int> vezes) {
    Widget um(int i) => _CartaoFeito(
      exercicio: _exs[i],
      trabalho: trabalhos[i],
      vezes: vezes[chaveNome(_exs[i].nome)] ?? 1,
      fase: (t) => _fase(i, t),
      t: _c,
    );
    final n = _exs.length;
    if (n > 3) {
      return ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: n,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(width: 104, child: um(i)),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < n; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: um(i),
            ),
          ),
        ],
      ],
    );
  }

  /// O que mais se ganhou, em ícone e número.
  Widget _ganhos() {
    final gami = ref.watch(gamificacaoProvider).value ?? true;
    final s = widget.subida?.$2;
    final chama = ref.watch(correnteProvider).atual;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        if (gami && chama > 0)
          _Ganho(
            icone: const Chama(tamanho: 21),
            texto: '$chama',
            explica: 'Chama acesa há ${diasTxt(chama)}',
          ),
        if (s != null)
          _Ganho(
            icone: Icon(Icons.stairs_rounded, size: 21, color: context.accent),
            texto: '${s.degraus}',
            explica: '${s.degraus} degraus, e nenhum se perde',
          ),
        if (widget.moedas > 0)
          _Ganho(
            icone: const Moeda(tamanho: 21),
            texto: '+${widget.moedas}',
            explica: 'Moedas para trocar por cards',
          ),
        for (final r in widget.recordes)
          _Ganho(
            icone: Icon(
              Icons.emoji_events_rounded,
              size: 21,
              color: AppColors.legivel(AppColors.estrela),
            ),
            texto: r,
            explica: 'Novo recorde!',
          ),
        for (final t in widget.conquistas)
          _Ganho(
            icone: ConquistaBadge(tipo: t, size: 21),
            texto: t.titulo,
            explica: 'Nova conquista!',
          ),
      ],
    );
  }
}

class _Faiscas extends CustomPainter {
  _Faiscas(this.t, this.fontes) : super(repaint: t);

  final Animation<double> t;

  /// (quando acende, cor, pontos do corpo).
  final List<(double, Color, List<Offset>)> fontes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, (de, cor, pontos)) in fontes.indexed) {
      final k = trecho(t.value, de + .06, de + .34);
      for (final (j, p) in pontos.indexed) {
        faiscas(
          canvas,
          Offset(p.dx * size.width, p.dy * size.height),
          k,
          n: 11,
          raio: size.height * .16,
          cor: cor,
          semente: i * 10 + j + 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Faiscas old) => old.fontes != fontes || old.t != t;
}

/// O "+1" do dia, que salta quando o dia entra na conta.
class _MaisUm extends StatelessWidget {
  const _MaisUm({required this.ganho});

  final int ganho;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1500),
    // Espera o primeiro músculo acender.
    curve: const Interval(.5, 1),
    builder: (_, t, filho) => Transform.scale(scale: pula(t), child: filho),
    child: Container(
      width: 78,
      height: 78,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.accent, shape: BoxShape.circle),
      child: Text(
        '+$ganho',
        style: TextStyle(
          fontSize: 34,
          height: 1,
          fontWeight: FontWeight.w900,
          color: context.onAccent,
        ),
      ),
    ),
  );
}

class _CartaoFeito extends StatelessWidget {
  const _CartaoFeito({
    required this.exercicio,
    required this.trabalho,
    required this.vezes,
    required this.fase,
    required this.t,
  });

  final Exercicio exercicio;
  final Trabalho trabalho;

  /// Em quantos dias já foi feito, contando hoje.
  final int vezes;
  final double Function(double t) fase;
  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final e = exercicio;
    final cor = AppColors.corExercicio(e.corIndex);
    // De ontem para hoje, dentro do mesmo marco.
    final (de, ate, hoje) = marcoVezes(vezes);
    final ontem = (vezes - 1 - de) / (ate - de);
    return Semantics(
      label:
          '${e.nome}, ${placarExercicio(e)}, '
          'feito em ${diasTxt(vezes)}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 9, 10, 7),
        decoration: BoxDecoration(
          color: AppColors.cartao,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Boneco(trabalho: trabalho, cor: cor),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 22,
                    child: CustomPaint(
                      painter: _Coluna(
                        t,
                        fase,
                        ontem,
                        hoje,
                        cor,
                        AppColors.surface2,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                placarExercicio(e),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A coluna que sobe um dia, com a seta.
class _Coluna extends CustomPainter {
  _Coluna(this.t, this.fase, this.ontem, this.hoje, this.cor, this.vazio)
    : super(repaint: t);

  final Animation<double> t;
  final double Function(double) fase;
  final double ontem, hoje;
  final Color cor, vazio;

  @override
  void paint(Canvas canvas, Size size) {
    const topo = 18.0, larg = 12.0;
    final k = fase(t.value);
    final h = size.height - topo;
    final x = (size.width - larg) / 2;
    RRect r(double y0, double y1) =>
        RRect.fromLTRBR(x, y0, x + larg, y1, const Radius.circular(larg / 2));
    canvas
      ..drawRRect(r(topo, size.height), Paint()..color = vazio)
      ..drawRRect(
        r(size.height - max(larg, h * mistura(ontem, hoje, k)), size.height),
        Paint()..color = cor,
      );
    final s = pula(trecho(k, .5, 1));
    if (s <= 0) return;
    canvas
      ..save()
      ..translate(size.width / 2, 8)
      ..scale(s)
      ..drawPath(
        Path()..addPolygon(const [
          Offset(0, -6),
          Offset(8, 3),
          Offset(3, 3),
          Offset(3, 8),
          Offset(-3, 8),
          Offset(-3, 3),
          Offset(-8, 3),
        ], true),
        Paint()..color = cor,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Coluna old) =>
      old.t != t || old.ontem != ontem || old.hoje != hoje || old.cor != cor;
}

/// Um ícone e um número; tocar explica.
class _Ganho extends StatelessWidget {
  const _Ganho({
    required this.icone,
    required this.texto,
    required this.explica,
  });

  final Widget icone;
  final String texto, explica;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: explica,
    triggerMode: TooltipTriggerMode.tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icone,
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}

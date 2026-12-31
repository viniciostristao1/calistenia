import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/checkin.dart';
import '../../models/treino.dart';
import '../../services/checkin_repository.dart';
import '../../services/musculos_repository.dart';
import '../../services/passo_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/relogio.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/dias.dart';
import '../../util/musculos.dart';
import '../../util/passo.dart';
import 'boneco.dart';
import 'botoes.dart';
import 'efeitos.dart';
import 'laco.dart';

/// **O Coach do modo Movimento: um degrau por vez.** Um exercício, a escada do que já se
/// fez e o próximo degrau, com as saídas para chegar nele. "Tentar hoje" põe o passo no
/// treino do dia; conseguindo, o boneco sobe.
class CoachPasso extends ConsumerStatefulWidget {
  const CoachPasso({super.key});

  @override
  ConsumerState<CoachPasso> createState() => _CoachPassoState();
}

class _CoachPassoState extends ConsumerState<CoachPasso>
    with SingleTickerProviderStateMixin {
  String? _nome; // null = o primeiro da fila
  Saida? _saida; // null = a combinada ou a sugerida

  /// A subida do passo que foi vencido no último treino.
  late final AnimationController _salto;
  Passo? _subindo;

  @override
  void initState() {
    super.initState();
    _salto = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
  }

  @override
  void dispose() {
    _salto.dispose();
    super.dispose();
  }

  Future<void> _subir(Passo p) async {
    if (_subindo != null || !mounted) return;
    setState(() {
      _subindo = p;
      _nome = chaveNome(p.nome);
      _saida = p.saida;
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      // Um instante para a pessoa ver onde estava.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      await _salto.forward(from: 0).orCancel.catchError((_) {});
    }
    if (!mounted) return;
    await ref.read(passoProvider.notifier).visto();
    if (!mounted) return;
    _salto.value = 0;
    setState(() => _subindo = null);
  }

  void _ir(List<Candidato> lista, int i, int d) => setState(() {
    _nome = chaveNome(lista[(i + d) % lista.length].exercicio.nome);
    _saida = null;
  });

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(temaProvider)
      ..watch(relogioProvider); // virou o dia: "hoje" é outro
    final treinos = ref.watch(treinosProvider).value ?? const <Treino>[];
    final registros = ref.watch(progressaoProvider).value ?? const [];
    final estado = ref.watch(passoProvider).value ?? const EstadoPasso();
    final feitos = {
      for (final c in ref.watch(checkinProvider).value ?? const <CheckIn>[])
        if (mesmoDia(c.data, DateTime.now())) chaveNome(c.exercicio),
    };
    if (estado.vencido case final p?
        when _subindo == null && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_subir(p)));
    }

    final lista = candidatos(
      treinos,
      registros,
      hoje: diaDeHoje,
      feitosHoje: feitos,
    );
    if (lista.isEmpty) return const _Vazio();
    final combinado = estado.combinado;
    // Abre direto no degrau vencido, sem mostrar outro exercício antes.
    final subindo = _subindo ?? estado.vencido;
    // Sem escolha da pessoa, abre no que está combinado.
    final procura = subindo != null
        ? chaveNome(subindo.nome)
        : _nome ?? chaveNome(combinado?.nome ?? '');
    final i = max(
      0,
      lista.indexWhere((c) => chaveNome(c.exercicio.nome) == procura),
    );
    final c = lista[i];
    final e = c.exercicio;
    final daqui = combinado != null && combinado.serve(e) ? combinado : null;
    final saidas = saidasDe(e);
    final saida = saidas.contains(_saida)
        ? _saida!
        : daqui?.saida ?? saidaSugerida(e);
    final passo = subindo ?? Passo.de(e, saida);
    final valendo = daqui == passo;
    final trabalho = trabalhoDe(
      e.nome,
      escolhido: ref.watch(musculosProvider).value?[chaveNome(e.nome)],
    );

    return LayoutBuilder(
      builder: (context, caixa) {
        final corpo = Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalho(lista, i, c, passo, valendo, subindo != null),
              const SizedBox(height: 6),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (lista.length < 2 || v.abs() < 250) return;
                    _ir(lista, i, v < 0 ? 1 : -1);
                  },
                  child: Semantics(
                    label:
                        '${e.nome}: hoje ${passo.numero(passo.atual)}, '
                        'próximo degrau ${passo.numero(passo.proximo)}',
                    excludeSemantics: true,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      child: _Escada(
                        key: ValueKey((passo, subindo != null)),
                        passo: passo,
                        antes: degrausAntes(passo, registros),
                        trabalho: trabalho,
                        valendo: valendo,
                        salto: _salto,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final (j, s) in saidas.indexed) ...[
                    if (j > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Opcao(
                        texto: s.rotulo,
                        marcada: s == passo.saida,
                        onTap: () => setState(() => _saida = s),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              BotaoVivo(
                cor: valendo ? AppColors.prep : null,
                letra: valendo ? AppColors.onFase : null,
                onTap: subindo != null
                    ? null
                    : () => _combinar(valendo ? null : passo),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      valendo ? Icons.check_rounded : Icons.stairs_rounded,
                      size: 25,
                    ),
                    const SizedBox(width: 9),
                    Text(valendo ? 'Combinado' : 'Tentar ${_quando(c.em)}'),
                  ],
                ),
              ),
            ],
          ),
        );
        if (caixa.maxHeight >= 440) return corpo;
        return SingleChildScrollView(
          child: SizedBox(height: 440, child: corpo),
        );
      },
    );
  }

  Future<void> _combinar(Passo? p) async {
    HapticFeedback.mediumImpact();
    setState(() {
      if (p == null) return;
      _nome = chaveNome(p.nome);
      _saida = p.saida;
    });
    await ref.read(passoProvider.notifier).combinar(p);
  }

  /// "hoje", "amanhã", "na sexta", "no sábado" ou, sem dia marcado, "no próximo".
  static String _quando(int? em) {
    if (em == null) return 'no próximo';
    if (em == 0) return 'hoje';
    if (em == 1) return 'amanhã';
    final d = (diaDeHoje + em) % 7;
    return '${d >= 5 ? 'no' : 'na'} ${nomesDiasLongos[d].toLowerCase()}';
  }

  Widget _cabecalho(
    List<Candidato> lista,
    int i,
    Candidato c,
    Passo passo,
    bool valendo,
    bool subiu,
  ) {
    Widget seta(IconData icone, String nome, int d) => IconButton(
      tooltip: nome,
      visualDensity: VisualDensity.compact,
      onPressed: lista.length < 2 || subiu ? null : () => _ir(lista, i, d),
      icon: Icon(icone, size: 28),
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.exercicio.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppColors.fonteTitulo,
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subiu
                    ? 'Você subiu!'
                    : valendo
                    ? switch (c.em) {
                        0 => 'Já está no treino de hoje',
                        final n? => 'Vale ${_quando(n)}',
                        _ => 'Vale no próximo treino',
                      }
                    : passo.explica,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: valendo || subiu
                      ? AppColors.legivel(AppColors.prep)
                      : AppColors.legivel(context.accent),
                ),
              ),
            ],
          ),
        ),
        seta(Icons.chevron_left_rounded, 'Exercício anterior', -1),
        seta(Icons.chevron_right_rounded, 'Próximo exercício', 1),
      ],
    );
  }
}

/// Os degraus: os que já ficaram para trás, o de hoje, com o boneco em cima, e o próximo.
class _Escada extends StatelessWidget {
  const _Escada({
    super.key,
    required this.passo,
    required this.antes,
    required this.trabalho,
    required this.valendo,
    required this.salto,
  });

  final Passo passo;
  final List<num> antes;
  final Trabalho trabalho;

  /// Está combinado: o próximo degrau fica aceso.
  final bool valendo;
  final Animation<double> salto;

  static const _n = 5; // 3 antes, o de hoje e o próximo

  @override
  Widget build(BuildContext context) {
    final claro = AppColors.brilho == Brightness.light;
    final baixo = claro ? const Color(0xFFF1DCC6) : const Color(0xFF1D2A4A);
    final alto = claro ? const Color(0xFFD9A071) : const Color(0xFF48609C);
    final cor = context.accent;
    return LayoutBuilder(
      builder: (context, c) {
        const vao = 7.0;
        final w = (c.maxWidth - vao * (_n - 1)) / _n;
        double altura(int i) => c.maxHeight * (.15 + .083 * i);
        double x(num i) => (w + vao) * i;
        final hBoneco = min(c.maxHeight * .44, 210.0);
        Widget numero(num v, {required Color cor, double corpo = 23}) =>
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  passo.numero(v),
                  style: TextStyle(
                    fontSize: corpo,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: cor,
                  ),
                ),
              ),
            );

        return AnimatedBuilder(
          animation: salto,
          builder: (_, boneco) {
            final t = salto.value;
            final enche = Curves.easeOutCubic.transform(trecho(t, .02, .26));
            final pulo = Curves.easeInOut.transform(trecho(t, .2, .46));
            final arco = sin(pulo * pi) * c.maxHeight * .1;
            final chao = mistura(altura(3), altura(4), pulo) + arco;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < _n - 1; i++)
                  Positioned(
                    left: x(i),
                    bottom: 0,
                    width: w,
                    height: altura(i),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        // Sem registro: o degrau existe, mas sem número.
                        color: Color.lerp(
                          baixo,
                          alto,
                          i / 3,
                        )!.withValues(alpha: i >= 3 - antes.length ? 1 : .45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: i == 3
                            ? numero(
                                passo.atual,
                                cor: claro ? AppColors.text : Colors.white,
                              )
                            : i >= 3 - antes.length
                            ? numero(
                                antes[i - 3 + antes.length],
                                cor: claro
                                    ? AppColors.text
                                    : const Color(0xFFDCE6FF),
                                corpo: 20,
                              )
                            : null,
                      ),
                    ),
                  ),
                Positioned(
                  left: x(4),
                  bottom: 0,
                  width: w,
                  height: altura(4),
                  child: Laco(
                    periodo: const Duration(milliseconds: 1700),
                    builder: (_, l) => CustomPaint(
                      painter: _Proximo(l, cor, valendo, enche),
                      child: Center(
                        child: numero(
                          passo.proximo,
                          cor: enche > .6
                              ? context.onAccent
                              : AppColors.legivel(cor),
                          corpo: 27,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: x(3 + pulo) + w / 2 - hBoneco * .45,
                  width: hBoneco * .9,
                  height: hBoneco,
                  bottom: chao - hBoneco * .015,
                  child: boneco!,
                ),
                // A moeda espera em cima do próximo degrau e sobe com quem chega.
                Positioned(
                  left: x(4),
                  width: w,
                  bottom:
                      altura(4) +
                      14 +
                      c.maxHeight *
                          .42 *
                          Curves.easeOut.transform(trecho(t, .4, .72)),
                  child: Opacity(
                    opacity: 1 - trecho(t, .56, .74),
                    child: Laco(
                      periodo: const Duration(milliseconds: 1500),
                      builder: (_, l) => AnimatedBuilder(
                        animation: l,
                        builder: (_, moeda) => Transform.translate(
                          offset: Offset(0, -6 * onda(l.value)),
                          child: moeda,
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '+$kMoedasPasso',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Moeda(tamanho: 27),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (t > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _Chegada(
                          t,
                          Offset(
                            x(4) + w / 2,
                            c.maxHeight - altura(4) - hBoneco * .5,
                          ),
                          cor,
                          hBoneco,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
          child: Boneco(trabalho: trabalho, cor: cor),
        );
      },
    );
  }
}

/// O próximo degrau: tracejado e piscando de leve; combinado, aceso; na subida, cheio.
class _Proximo extends CustomPainter {
  _Proximo(this.t, this.cor, this.aceso, this.cheio) : super(repaint: t);

  final Animation<double> t;
  final Color cor;
  final bool aceso;
  final double cheio;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1.5),
      const Radius.circular(12),
    );
    final pisca = onda(t.value);
    canvas
      ..drawRRect(
        r,
        Paint()
          ..color = cor.withValues(
            alpha: aceso ? .3 + .16 * pisca : .06 + .14 * pisca,
          ),
      )
      ..save()
      ..clipRect(
        Rect.fromLTRB(0, size.height * (1 - cheio), size.width, size.height),
      )
      ..drawRRect(r.inflate(1.5), Paint()..color = cor)
      ..restore();
    final linha = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = cor;
    if (aceso || cheio > 0) {
      canvas.drawRRect(r, linha);
      return;
    }
    for (final m in (Path()..addRRect(r)).computeMetrics()) {
      final traco = m.length / (m.length / 13).round();
      for (var d = 0.0; d < m.length - 1; d += traco) {
        canvas.drawPath(m.extractPath(d, d + traco * .52), linha);
      }
    }
  }

  @override
  bool shouldRepaint(_Proximo old) =>
      old.cor != cor || old.aceso != aceso || old.cheio != cheio;
}

class _Chegada extends CustomPainter {
  const _Chegada(this.t, this.centro, this.cor, this.raio);

  final double t;
  final Offset centro;
  final Color cor;
  final double raio;

  @override
  void paint(Canvas canvas, Size size) => faiscas(
    canvas,
    centro,
    trecho(t, .44, .86),
    n: 34,
    raio: raio * .8,
    cor: cor,
    semente: 5,
  );

  @override
  bool shouldRepaint(_Chegada old) => old.t != t;
}

/// Uma das saídas.
class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.texto,
    required this.marcada,
    required this.onTap,
  });

  final String texto;
  final bool marcada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = context.accent;
    return Semantics(
      button: true,
      selected: marcada,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 46,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: marcada
                ? Color.lerp(AppColors.surface, cor, .16)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(width: 2, color: marcada ? cor : AppColors.line),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: marcada ? AppColors.text : AppColors.dim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.stairs_rounded, size: 72, color: context.accent),
          const SizedBox(height: 14),
          const Text(
            'Monte um treino e o primeiro degrau aparece aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

/// Na pergunta do fim do treino: o passo saiu? Começa marcado; um toque diz que não, e o
/// plano fica como era.
class MarcaPasso extends StatelessWidget {
  const MarcaPasso({
    super.key,
    required this.passo,
    required this.feito,
    required this.onTap,
  });

  final Passo passo;
  final bool feito;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = AppColors.legivel(AppColors.prep);
    return Semantics(
      button: true,
      checked: feito,
      child: Material(
        color: AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(width: 2, color: feito ? cor : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  feito
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: feito ? cor : AppColors.dim2,
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    '${passo.nome}: '
                    '${passo.numero(feito ? passo.proximo : passo.atual)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Opacity(
                  opacity: feito ? 1 : .3,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+$kMoedasPasso',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      SizedBox(width: 4),
                      Moeda(tamanho: 20),
                    ],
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

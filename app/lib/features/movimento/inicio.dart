import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/checkin.dart';
import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/checkin_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/musculos_repository.dart';
import '../../services/navegacao.dart';
import '../../services/relogio.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/dias.dart';
import '../../util/exercicio_texto.dart';
import '../../util/format.dart';
import '../../util/musculos.dart';
import '../../util/treino_leve.dart';
import '../../widgets/botao_tracejado.dart';
import '../cards/card_pretreino.dart';
import '../treino/treino_editor_screen.dart';
import 'boneco.dart';
import 'botoes.dart';
import 'corpo.dart';
import 'efeitos.dart';
import 'exercicio_tela.dart';
import 'laco.dart';

/// **Início do modo Movimento**: o corpo com os músculos do dia acesos, um exercício de
/// cada vez, na cor dele. Quase sem texto. Tocar num exercício abre a tela dele; segurar
/// o ▶ começa o treino.
class InicioMovimento extends ConsumerStatefulWidget {
  const InicioMovimento({
    super.key,
    required this.treinos,
    required this.dia,
    required this.onDia,
    required this.seletor,
    required this.menu,
    required this.onNovo,
    required this.rotuloNovo,
  });

  final List<Treino> treinos;
  final int dia;
  final ValueChanged<int> onDia;

  /// A semana (a mesma dos outros layouts) e o menu ☰.
  final Widget seletor, menu;
  final VoidCallback onNovo;
  final String rotuloNovo;

  @override
  ConsumerState<InicioMovimento> createState() => _InicioMovimentoState();
}

class _InicioMovimentoState extends ConsumerState<InicioMovimento> {
  int _qual = 0; // treino aberto, quando o dia tem mais de um
  bool _dica = false;
  Timer? _tempoDica;

  @override
  void didUpdateWidget(InicioMovimento old) {
    super.didUpdateWidget(old);
    if (old.dia != widget.dia) _qual = 0;
  }

  @override
  void dispose() {
    _tempoDica?.cancel();
    super.dispose();
  }

  void _mostrarDica() {
    _tempoDica?.cancel();
    setState(() => _dica = true);
    _tempoDica = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _dica = false);
    });
  }

  void _editar(Treino t) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => TreinoEditorScreen(treinoId: t.id)),
  );

  Future<void> _comecar(Treino t, Offset? de, {bool leve = false}) =>
      iniciarTreinoComCard(
        context,
        ref,
        titulo: t.nome,
        exercicios: t.exercicios,
        treino: t,
        leve: leve,
        origem: de,
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final doDia = widget.treinos
        .where((t) => t.dias.contains(widget.dia))
        .toList();
    final t = doDia.isEmpty ? null : doDia[min(_qual, doDia.length - 1)];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 20,
        title: t == null ? const SizedBox.shrink() : _titulo(t),
        actions: [
          const _ChipChama(),
          Padding(
            padding: const EdgeInsets.only(left: 10, right: 20),
            child: widget.menu,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final corpo = _corpo(t, doDia);
          // Tela baixa (ou letra enorme): rola, com o corpo num tamanho fixo.
          if (c.maxHeight < 520) {
            return SingleChildScrollView(
              child: SizedBox(height: 560, child: corpo),
            );
          }
          return corpo;
        },
      ),
    );
  }

  Widget _titulo(Treino t) => InkWell(
    borderRadius: BorderRadius.circular(10),
    onTap: () => _editar(t),
    child: Row(
      children: [
        Flexible(
          child: Text(
            t.nome.isEmpty ? 'Novo treino' : t.nome,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 22, height: 1.12),
          ),
        ),
        const SizedBox(width: 7),
        Icon(Icons.edit_outlined, size: 16, color: AppColors.dim2),
      ],
    ),
  );

  Widget _corpo(Treino? t, List<Treino> doDia) {
    final exs = t?.exercicios ?? const <Exercicio>[];
    final hoje = widget.dia == diaDeHoje;
    final feitos = {
      if (hoje)
        for (final c in ref.watch(checkinProvider).value ?? const <CheckIn>[])
          if (mesmoDia(c.data, DateTime.now())) chaveNome(c.exercicio),
    };
    final escolhas = ref.watch(musculosProvider).value ?? const {};
    final trabalhos = [
      for (final e in exs)
        trabalhoDe(e.nome, escolhido: escolhas[chaveNome(e.nome)]),
    ];
    return Column(
      children: [
        widget.seletor,
        if (doDia.length > 1)
          _Escolha(
            nomes: [
              for (final t in doDia) t.nome.isEmpty ? 'Novo treino' : t.nome,
            ],
            qual: min(_qual, doDia.length - 1),
            onQual: (i) => setState(() => _qual = i),
          ),
        Expanded(
          child: Laco(
            key: ValueKey('${t?.id}-${exs.length}'),
            periodo: Duration(milliseconds: 1900 * max(1, exs.length)),
            parado: .5 / max(1, exs.length),
            ligado: exs.isNotEmpty,
            builder: (context, tempo) => Column(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v.abs() < 250) return;
                      widget.onDia((widget.dia + (v < 0 ? 1 : 6)) % 7);
                    },
                    child: _OsDois(
                      exercicios: exs,
                      trabalhos: trabalhos,
                      tempo: tempo,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (exs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                    child: BotaoTracejado(
                      rotulo: t == null
                          ? widget.rotuloNovo
                          : 'Adicionar exercício',
                      onTap: t == null ? widget.onNovo : () => _editar(t),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 134,
                    child: _Cartoes(
                      exercicios: exs,
                      trabalhos: trabalhos,
                      feitos: feitos,
                      tempo: tempo,
                    ),
                  ),
                  _acoes(t!, hoje),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _acoes(Treino t, bool hoje) => SizedBox(
    height: 126,
    child: Row(
      children: [
        Expanded(
          child: hoje
              ? Center(
                  child: _Leve(
                    tempo: fmtMinutos(treinoLeve(t).duracaoTotalSeg),
                    onTap: (de) => _comecar(t, de, leve: true),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            BotaoSegurar(
              onPronto: (de) => _comecar(t, de),
              onCurto: _mostrarDica,
            ),
            Positioned(
              top: -14,
              child: IgnorePointer(
                child: AnimatedScale(
                  scale: _dica ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  curve: _dica ? Curves.easeOutBack : Curves.easeIn,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.text,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      child: Text(
                        'Segure',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.bg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _Tempo(duracaoSeg: t.duracaoTotalSeg, hoje: hoje),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Quanto dura e, no dia de hoje, a que horas termina começando agora.
class _Tempo extends ConsumerWidget {
  const _Tempo({required this.duracaoSeg, required this.hoje});

  final int duracaoSeg;
  final bool hoje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    final agora = ref.watch(relogioProvider).value ?? DateTime.now();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 18, color: AppColors.dim),
            const SizedBox(width: 5),
            Text(
              fmtMinutos(duracaoSeg),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.dim,
              ),
            ),
          ],
        ),
        if (hoje) ...[
          const SizedBox(height: 7),
          Text('termina', style: TextStyle(fontSize: 13, color: AppColors.dim)),
          Text(
            fmtHora(agora.add(Duration(seconds: duracaoSeg))),
            style: const TextStyle(
              fontSize: 19,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}

/// Quanto o exercício [i] de [n] está em cena no instante [t] (0 a 1).
double _emCena(int i, int n, double t) {
  if (n <= 1) return .35 + .65 * onda(t);
  final x = t * n - i;
  return x < 0 || x > 1 ? 0 : pow(sin(pi * x), .7).toDouble();
}

/// O corpo de frente e de costas, acendendo um exercício de cada vez.
class _OsDois extends StatelessWidget {
  const _OsDois({
    required this.exercicios,
    required this.trabalhos,
    required this.tempo,
  });

  final List<Exercicio> exercicios;
  final List<Trabalho> trabalhos;
  final Animation<double> tempo;

  Map<Musculo, Luz> _luzes(double t) {
    final soma = MisturaDeLuzes();
    for (final (i, trab) in trabalhos.indexed) {
      final cor = AppColors.corExercicio(exercicios[i].corIndex);
      final cena = _emCena(i, trabalhos.length, t);
      trab.musculos.forEach(
        (m, peso) => soma.somar(m, cor, (.2 + .8 * peso) * (.34 + .66 * cena)),
      );
    }
    return soma.luzes;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Corpos(
      lados: const [false, true],
      builder: (costas) => Corpo(costas: costas, luzesEm: _luzes, t: tempo),
    ),
  );
}

class _Cartoes extends StatelessWidget {
  const _Cartoes({
    required this.exercicios,
    required this.trabalhos,
    required this.feitos,
    required this.tempo,
  });

  final List<Exercicio> exercicios;
  final List<Trabalho> trabalhos;
  final Set<String> feitos;
  final Animation<double> tempo;

  @override
  Widget build(BuildContext context) {
    final n = exercicios.length;
    Widget um(int i) => _Cartao(
      exercicio: exercicios[i],
      trabalho: trabalhos[i],
      feito: feitos.contains(chaveNome(exercicios[i].nome)),
      indice: i,
      total: n,
      tempo: tempo,
    );
    if (n <= 3) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: um(i),
                ),
              ),
            ],
          ],
        ),
      );
    }
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: n,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (_, i) => SizedBox(width: 106, child: um(i)),
    );
  }
}

/// Um exercício: o boneco, quanto se faz e o ✓ de hoje. A borda acende junto com o
/// músculo.
class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.exercicio,
    required this.trabalho,
    required this.feito,
    required this.indice,
    required this.total,
    required this.tempo,
  });

  final Exercicio exercicio;
  final Trabalho trabalho;
  final bool feito;
  final int indice, total;
  final Animation<double> tempo;

  @override
  Widget build(BuildContext context) {
    final e = exercicio;
    final cor = AppColors.corExercicio(e.corIndex);
    return Semantics(
      button: true,
      label: '${e.nome}, ${placarExercicio(e)}${feito ? ', feito hoje' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => abrirExercicio(context, e.nome),
        child: AnimatedBuilder(
          animation: tempo,
          builder: (_, filho) {
            final k = _emCena(indice, total, tempo.value);
            return Container(
              decoration: BoxDecoration(
                color: Color.lerp(AppColors.surface, cor, .10 * k),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  width: 2,
                  color: Color.lerp(
                    AppColors.line,
                    cor.withValues(alpha: .9),
                    k,
                  )!,
                ),
              ),
              child: filho,
            );
          },
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 9, 8, 8),
                child: Column(
                  children: [
                    Expanded(
                      child: Boneco(
                        trabalho: trabalho,
                        cor: AppColors.brilho == Brightness.light
                            ? Color.lerp(cor, Colors.black, .12)!
                            : cor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    FittedBox(
                      child: Text.rich(
                        TextSpan(
                          text: placarExercicio(e),
                          children: [
                            if (e.pesoKg > 0)
                              TextSpan(
                                text: '  ${fmtPeso(e.pesoKg)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.dim,
                                ),
                              ),
                          ],
                        ),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (feito)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 21,
                    color: context.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A folha do treino leve: um toque já começa (é a saída do dia de pouca energia).
class _Leve extends StatelessWidget {
  const _Leve({required this.tempo, required this.onTap});

  final String tempo;
  final void Function(Offset centro) onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Hoje vou de leve, $tempo',
    excludeSemantics: true,
    child: Tooltip(
      message: 'Hoje vou de leve',
      excludeFromSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          final b = context.findRenderObject()! as RenderBox;
          onTap(b.localToGlobal(b.size.center(const Offset(0, -10))));
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.eco_rounded,
                  size: 25,
                  color: AppColors.legivel(AppColors.prep),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tempo,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dim,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Qual treino do dia, quando há mais de um.
class _Escolha extends StatelessWidget {
  const _Escolha({
    required this.nomes,
    required this.qual,
    required this.onQual,
  });

  final List<String> nomes;
  final int qual;
  final ValueChanged<int> onQual;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      itemCount: nomes.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => Material(
        color: i == qual ? context.accent : AppColors.surface2,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => onQual(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Text(
                nomes[i],
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: i == qual ? context.onAccent : AppColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A chama do dia; tocar leva ao Check-in.
class _ChipChama extends ConsumerWidget {
  const _ChipChama();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider); // usado como const: sem isto fica na cor antiga
    if (!(ref.watch(gamificacaoProvider).value ?? true)) {
      return const SizedBox.shrink();
    }
    final n = ref.watch(correnteProvider).atual;
    return Center(
      child: Semantics(
        button: true,
        label: n == 1 ? 'Chama de 1 dia' : 'Chama de $n dias',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => abaSolicitada.value = 1,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: AppColors.cartao,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Chama(tamanho: 23, acesa: n > 0),
                const SizedBox(width: 6),
                Text(
                  '$n',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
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

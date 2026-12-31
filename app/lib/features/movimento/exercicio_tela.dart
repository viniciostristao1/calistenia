import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/checkin.dart';
import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/arquivados_repository.dart';
import '../../services/checkin_repository.dart';
import '../../services/musculos_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/arquivamento.dart';
import '../../util/format.dart';
import '../../util/musculos.dart';
import '../cards/card_pretreino.dart';
import '../progressao/exercicio_progresso_card.dart';
import '../treino/treino_editor_screen.dart';
import 'boneco.dart';
import 'botoes.dart';
import 'corpo.dart';
import 'efeitos.dart';
import 'transicoes.dart';

/// O exercício [nome] nos treinos: (treino, exercício), ou null se está fora deles.
(Treino, Exercicio)? planoDe(String nome, List<Treino> treinos) {
  final k = chaveNome(nome);
  for (final t in treinos) {
    for (final e in t.exercicios) {
      if (chaveNome(e.nome) == k) return (t, e);
    }
  }
  return null;
}

/// Abre a tela do exercício crescendo do cartão tocado.
Future<void> abrirExercicio(BuildContext cartao, String nome) =>
    Navigator.of(cartao).push(
      CrescerRota<void>(
        origem: retanguloDe(cartao),
        tela: ExercicioTela(nome: nome),
      ),
    );

/// Um exercício de perto: o boneco fazendo, o que ele move, quanto se faz e como
/// evoluiu.
class ExercicioTela extends ConsumerWidget {
  const ExercicioTela({super.key, required this.nome});

  final String nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    final treinos = ref.watch(treinosProvider).value ?? const <Treino>[];
    final escolhas = ref.watch(musculosProvider).value ?? const {};
    final plano = planoDe(nome, treinos);
    final e = plano?.$2;
    final trab = trabalhoDe(nome, escolhido: escolhas[chaveNome(nome)]);
    final cor = trab.grupo == null ? context.accent : corDoGrupo(trab.grupo!);
    final vezes =
        vezesPorExercicio(
          ref.watch(checkinProvider).value ?? const <CheckIn>[],
        )[chaveNome(nome)] ??
        0;
    final grupo = agruparPorExercicio(
      ref.watch(progressaoProvider).value ?? const [],
    ).where((g) => chaveNome(g.exercicio) == chaveNome(nome)).firstOrNull;
    final arquivado = grupo == null
        ? null
        : arquivadosVisiveis(
            ref.watch(arquivadosProvider).value,
            treinos,
          )[grupo.exercicio];
    final costas = trab.musculos.entries.any(
      (m) => m.key.soDeCostas && m.value >= .8,
    );
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FundoLiso(
              centro: const Alignment(0, -.55),
              cor: Color.lerp(cor, AppColors.bg, .45),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: Row(
                    children: [
                      const BackButton(),
                      Expanded(
                        child: Text(
                          nome,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppColors.fonteTitulo,
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: plano == null
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      TreinoEditorScreen(treinoId: plano.$1.id),
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      SizedBox(
                        height: 220,
                        child: Row(
                          children: [
                            Expanded(
                              child: Boneco(trabalho: trab, cor: cor),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 206,
                              child: Corpo(
                                costas: costas,
                                luzes: {
                                  for (final m in trab.musculos.entries)
                                    m.key: (cor, .25 + .75 * m.value),
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Grupos(
                        trabalho: trab,
                        onTocar: () => _escolherGrupo(context, ref, trab.grupo),
                      ),
                      if (e != null) ...[
                        const SizedBox(height: 16),
                        _Numeros(exercicio: e),
                      ],
                      const SizedBox(height: 12),
                      _Vezes(vezes: vezes, cor: cor),
                      if (grupo != null) ...[
                        const SizedBox(height: 12),
                        ExercicioProgressoCard(
                          grupo: grupo,
                          arquivado: arquivado,
                        ),
                      ],
                    ],
                  ),
                ),
                if (e != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: BotaoVivo(
                      onTap: () => iniciarTreinoComCard(
                        context,
                        ref,
                        titulo: e.nome,
                        exercicios: [e],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow_rounded),
                          SizedBox(width: 6),
                          Text('Só este'),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _escolherGrupo(
    BuildContext context,
    WidgetRef ref,
    Grupo? atual,
  ) async {
    final g = await showModalBottomSheet<Grupo>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'O que ele trabalha?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              for (final linha in const [
                [Grupo.peito, Grupo.costas, Grupo.ombro],
                [Grupo.braco, Grupo.perna, Grupo.abdomen],
              ])
                Row(
                  children: [
                    for (final g in linha)
                      Expanded(
                        child: _OpcaoGrupo(
                          grupo: g,
                          atual: g == atual,
                          onTap: () => Navigator.pop(ctx, g),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    if (g != null) await ref.read(musculosProvider.notifier).marcar(nome, g);
  }
}

class _OpcaoGrupo extends StatelessWidget {
  const _OpcaoGrupo({
    required this.grupo,
    required this.atual,
    required this.onTap,
  });

  final Grupo grupo;
  final bool atual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = corDoGrupo(grupo);
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Material(
        color: AppColors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: atual ? cor : Colors.transparent, width: 2.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Column(
              children: [
                SizedBox(
                  height: 120,
                  child: Corpo(
                    costas: grupo == Grupo.costas,
                    luzes: {
                      for (final m in Musculo.values)
                        if (m.grupo == grupo) m: (cor, 1),
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  grupo.rotulo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Os grupos que o exercício trabalha, do principal ao que só ajuda.
class _Grupos extends StatelessWidget {
  const _Grupos({required this.trabalho, required this.onTocar});

  final Trabalho trabalho;
  final VoidCallback onTocar;

  @override
  Widget build(BuildContext context) {
    final peso = <Grupo, double>{};
    trabalho.musculos.forEach((m, v) {
      if (v > (peso[m.grupo] ?? 0)) peso[m.grupo] = v;
    });
    final g = trabalho.grupo;
    final ordem = peso.keys.toList()
      ..sort(
        (a, b) => a == g
            ? -1
            : b == g
            ? 1
            : peso[b]!.compareTo(peso[a]!),
      );
    return Semantics(
      button: true,
      hint: 'Trocar o músculo',
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTocar,
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            if (ordem.isEmpty)
              Text(
                'Qual músculo?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.accent,
                ),
              ),
            for (final (i, x) in ordem.take(3).indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: i == 0 ? 13 : 9,
                    height: i == 0 ? 13 : 9,
                    decoration: BoxDecoration(
                      color: corDoGrupo(x),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    x.rotulo,
                    style: TextStyle(
                      fontSize: i == 0 ? 16 : 14,
                      fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w600,
                      color: i == 0 ? AppColors.text : AppColors.dim,
                    ),
                  ),
                ],
              ),
            Icon(Icons.expand_more_rounded, size: 20, color: AppColors.dim),
          ],
        ),
      ),
    );
  }
}

/// Quanto se faz: séries, repetições (ou tempo) e carga.
class _Numeros extends StatelessWidget {
  const _Numeros({required this.exercicio});

  final Exercicio exercicio;

  @override
  Widget build(BuildContext context) {
    final e = exercicio;
    final porTempo = e.repeticoes <= 1 && e.execucaoSeg > 0;
    return Row(
      children: [
        for (final (i, (valor, nome)) in [
          ('${e.series}', e.series == 1 ? 'série' : 'séries'),
          porTempo
              ? (fmtSeg(e.execucaoSeg), 'cada')
              : ('${e.repeticoes}', 'reps'),
          if (e.pesoKg > 0) (fmtPeso(e.pesoKg), 'carga'),
        ].indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.cartao,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  FittedBox(
                    child: Text(
                      valor,
                      style: const TextStyle(
                        fontSize: 27,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    nome,
                    style: TextStyle(fontSize: 13, color: AppColors.dim),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Em quantos dias já fez, e a barra até o próximo marco.
class _Vezes extends StatelessWidget {
  const _Vezes({required this.vezes, required this.cor});

  final int vezes;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final (_, ate, k) = marcoVezes(vezes);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                vezes == 1 ? '1 dia' : '$vezes dias',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Icon(Icons.flag_rounded, size: 18, color: AppColors.dim),
              const SizedBox(width: 3),
              Text(
                '$ate',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.dim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: k),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 11,
                color: cor,
                backgroundColor: AppColors.surface2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/escudo.dart';
import '../../models/registro_progressao.dart';
import '../../models/treino.dart';
import '../../services/arquivados_repository.dart';
import '../../services/cards_repository.dart';
import '../../services/checkin_repository.dart';
import '../../services/conclusao_repository.dart';
import '../../services/escudo_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/insignias_repository.dart';
import '../../services/moedas_repository.dart';
import '../../services/navegacao.dart';
import '../../services/progressao_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/arquivamento.dart';
import '../../util/cards_catalog.dart';
import '../../util/extrato_rating.dart';
import '../../util/format.dart';
import '../../util/gamificacao.dart';
import '../../util/treinador.dart';
import '../../widgets/arquivar_dialog.dart';
import '../../widgets/fundo_tela.dart';
import '../../widgets/moedas_badge.dart';
import '../../widgets/sub_abas.dart';

/// Aba "Progressão" com duas sub-abas: **Desenvolvimento** (barras de reps por
/// exercício) e **Rating** (nível de forma + gráfico de tendência).
class ProgressaoScreen extends ConsumerStatefulWidget {
  const ProgressaoScreen({super.key, this.onIrParaAba});

  /// Troca a aba da barra inferior (0=Treinos, 1=Check-in, 2=Progressão) — usado
  /// pelos botões de ação das dicas do Resumo.
  final void Function(int aba)? onIrParaAba;

  @override
  ConsumerState<ProgressaoScreen> createState() => _ProgressaoScreenState();
}

class _ProgressaoScreenState extends ConsumerState<ProgressaoScreen> {
  int _vista = 0; // 0 = Desenvolvimento, 1 = Rating
  int _animKey = 0;
  bool _semeado = false; // baselines dos exercícios já existentes semeadas?

  @override
  void initState() {
    super.initState();
    progressaoVistaInicial.addListener(_irParaVista);
    _irParaVista();
  }

  @override
  void dispose() {
    progressaoVistaInicial.removeListener(_irParaVista);
    super.dispose();
  }

  /// Deep-link (ex.: tocar na moeda → abre os Cards). Troca o segmento.
  void _irParaVista() {
    final v = progressaoVistaInicial.value;
    if (v == null || !mounted) return;
    setState(() {
      _vista = v;
      _animKey++;
    });
    progressaoVistaInicial.value = null;
  }

  void restartAnimation() {
    if (mounted) setState(() => _animKey++);
  }

  void restartRatingAnimation() => restartAnimation();

  /// Semeia (uma vez) a linha de base dos exercícios já salvos que ainda não
  /// têm registro — migração para quem criou treinos antes desta versão.
  void _talvezSemearBaselines() {
    if (_semeado) return;
    final treinosA = ref.read(treinosProvider);
    final progA = ref.read(progressaoProvider);
    if (!treinosA.hasValue || !progA.hasValue) return;
    _semeado = true;
    final treinos = treinosA.value!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(progressaoProvider.notifier).garantirBaselines(treinos);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Observa o tema p/ repintar cartões de cor estática na troca; ver
    // test/tema_troca_repinta_test.dart.
    ref.watch(temaProvider);
    final gamiOn = ref.watch(gamificacaoProvider).value ?? true;
    // Observa os dois para reconstruir quando carregarem (dispara a semeadura).
    ref.watch(treinosProvider);
    ref.watch(progressaoProvider);
    _talvezSemearBaselines();
    final vista = gamiOn ? _vista : 0;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Text('Progressão', style: estiloTituloAba),
        actions: const [MoedasBadge(), SizedBox(width: 8)],
      ),
      body: Column(
        children: [
          if (gamiOn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
              child: SubAbas(
                abas: const ['Evolução', 'Rating', 'Cards', 'Coach'],
                selecionado: vista,
                onSelect: (i) => setState(() {
                  _vista = i;
                  _animKey++;
                }),
              ),
            ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('$_animKey-$_vista'),
              child: switch (vista) {
                1 => _rating(),
                2 => const _Colecao(),
                3 => _ResumoView(
                  onVerEvolucao: () => setState(() {
                    _vista = 0;
                    _animKey++;
                  }),
                  onIrAba: widget.onIrParaAba,
                ),
                _ => _desenvolvimento(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _desenvolvimento() {
    final async = ref.watch(progressaoProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar: $e')),
      data: (registros) {
        if (registros.isEmpty) return const _Vazio();
        // Arquivado = arquivado E fora de todos os treinos (um nome que está num
        // treino é exercício ativo — ver `arquivadosVisiveis`).
        final arquivados = arquivadosVisiveis(
          ref.watch(arquivadosProvider).value,
          ref.watch(treinosProvider).value,
        );
        final todos = agruparPorExercicio(registros);
        // Arquivados vão para o FIM da lista (ordem relativa preservada).
        final grupos = [
          ...todos.where((g) => !arquivados.containsKey(g.exercicio)),
          ...todos.where((g) => arquivados.containsKey(g.exercicio)),
        ];
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: grupos.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _ExercicioProgressoCard(
            grupo: grupos[i],
            arquivado: arquivados[grupos[i].exercicio],
          ),
        );
      },
    );
  }

  Widget _rating() {
    final concs = ref.watch(conclusaoProvider).value ?? const [];
    final treinos = ref.watch(treinosProvider).value ?? const [];
    final prog = ref.watch(progressaoProvider).value ?? const [];
    final insignias = ref.watch(insigniasProvider).value ?? const [];
    final diasIns = diasComInsignia(insignias);
    final diasEsc = diasEscudoGanho(
      ref.watch(escudoProvider).value ?? const <Escudo>[],
    );
    final rating = ratingForma(
      concs,
      treinos,
      prog,
      diasInsignia: diasIns,
      diasEscudoGanho: diasEsc,
    );
    final series = seriesRating(
      concs,
      treinos,
      prog,
      diasInsignia: diasIns,
      diasEscudoGanho: diasEsc,
    );
    final extrato = extratoRating(
      concs,
      treinos,
      prog,
      diasInsignia: diasIns,
      diasEscudo: diasEsc,
    );
    final ganhoHoje = ganhoSeTreinarHoje(concs, treinos, prog);
    return KeyedSubtree(
      key: ValueKey(_animKey),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _RatingCard(rating: rating, pontos: series.total),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _CategoriaRating(
                    titulo: 'Consistência',
                    explica:
                        'Quantos dos dias agendados você cumpriu nos últimos '
                        '28 dias (hoje é neutro).',
                    atual: rating.consistencia,
                    max: 400,
                    cor: AppColors.prep,
                    pontos: series.consistencia,
                  ),
                  _CategoriaRating(
                    titulo: 'Frequência',
                    explica: 'Seu volume de treino.',
                    atual: rating.frequencia,
                    max: 200,
                    cor: AppColors.rest,
                    pontos: series.frequencia,
                  ),
                  _CategoriaRating(
                    titulo: 'Progressão',
                    explica:
                        'O quanto seus recordes, de repetições ou de peso, '
                        'melhoraram nos últimos 42 dias. É ela que tira você '
                        'do platô.',
                    atual: rating.progressao,
                    max: 400,
                    cor: AppColors.exec,
                    pontos: series.progressao,
                  ),
                ],
              ),
            ),
          ),
          if (ganhoHoje > 0) ...[
            const SizedBox(height: 12),
            _GanhoHoje(pontos: ganhoHoje),
          ],
          const SizedBox(height: 22),
          _ExtratoRating(itens: extrato),
        ],
      ),
    );
  }
}

/// O que dá para ganhar hoje.
class _GanhoHoje extends StatelessWidget {
  const _GanhoHoje({required this.pontos});

  final int pontos;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.flag_rounded, color: context.accent),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Concluir o treino de hoje',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '+$pontos',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: context.accent,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Extrato do Rating: as últimas pontuações (eventos que somaram). Derivado dos
/// dados — nada é guardado.
class _ExtratoRating extends StatelessWidget {
  const _ExtratoRating({required this.itens});

  final List<PontuacaoExtrato> itens;

  String _dm(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SobreDesenho(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Últimas pontuações',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 2),
              Text(
                itens.isEmpty
                    ? 'Conclua treinos para ver suas pontuações aqui.'
                    : 'De onde vieram seus últimos pontos (calculado dos seus dados; nada é guardado).',
                style: TextStyle(color: AppColors.dim, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (itens.isEmpty)
          const SizedBox.shrink()
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.cartao,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < itens.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: AppColors.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            _dm(itens[i].data),
                            style: TextStyle(
                              color: AppColors.dim,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          itens[i].emoji,
                          style: const TextStyle(fontSize: 15),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            itens[i].motivo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '+${itens[i].pontos}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.legivel(AppColors.prep),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Uma categoria do Rating: nome, valor e barra. Tocar abre a tendência dela e
/// a explicação de onde vêm os pontos.
class _CategoriaRating extends StatefulWidget {
  const _CategoriaRating({
    required this.titulo,
    required this.explica,
    required this.atual,
    required this.max,
    required this.cor,
    required this.pontos,
  });

  final String titulo;
  final String explica;
  final int atual;
  final int max;
  final Color cor;
  final List<PontoRating> pontos;

  @override
  State<_CategoriaRating> createState() => _CategoriaRatingState();
}

class _CategoriaRatingState extends State<_CategoriaRating> {
  bool _aberta = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return InkWell(
      onTap: () => setState(() => _aberta = !_aberta),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    w.titulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '${w.atual}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  ' de ${w.max}',
                  style: TextStyle(color: AppColors.dim, fontSize: 14.5),
                ),
                const SizedBox(width: 4),
                Icon(
                  _aberta ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: AppColors.dim2,
                ),
              ],
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (w.atual / w.max).clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 9,
                  backgroundColor: AppColors.surface2,
                  valueColor: AlwaysStoppedAnimation(w.cor),
                ),
              ),
            ),
            if (_aberta) ...[
              const SizedBox(height: 14),
              _GraficoLinha(pontos: w.pontos, altura: 86, cor: w.cor),
              const SizedBox(height: 8),
              Text(
                w.explica,
                style: TextStyle(color: AppColors.dim, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pergunta para qual treino vai um exercício desarquivado quando nenhum treino
/// de origem existe mais. Devolve o id do treino, '' para "só desarquivar" ou
/// null se cancelou (aí ele continua arquivado).
Future<String?> _escolherTreino(BuildContext context, List<Treino> treinos) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Voltar para qual treino?'),
      children: [
        for (final t in treinos)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, t.id),
            child: Text(t.nome.isEmpty ? 'Sem nome' : t.nome),
          ),
        const Divider(height: 16),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, ''),
          child: Text(
            'Só desarquivar, sem pôr em treino',
            style: TextStyle(color: AppColors.dim),
          ),
        ),
      ],
    ),
  );
}

/// “A”, “A” e “B”, “A”, “B” e “C”.
String _nomesDeTreinos(List<Treino> ts) {
  final n = [for (final t in ts) '“${t.nome.isEmpty ? 'Sem nome' : t.nome}”'];
  if (n.length <= 1) return n.join();
  return '${n.sublist(0, n.length - 1).join(', ')} e ${n.last}';
}

class _ExercicioProgressoCard extends ConsumerWidget {
  const _ExercicioProgressoCard({required this.grupo, this.arquivado});

  final GrupoProgressao grupo;

  /// O registro do arquivo quando o exercício está arquivado (fora dos treinos).
  final ArquivadoRec? arquivado;

  Future<void> _arquivar(BuildContext context, WidgetRef ref) async {
    final nome = grupo.exercicio;
    final motivo = await confirmarArquivamento(context, nome);
    if (motivo == null || !context.mounted) return;
    final treinosN = ref.read(treinosProvider.notifier);
    final arquivadosN = ref.read(arquivadosProvider.notifier);
    final treinos = await ref.read(treinosProvider.future);
    // Guarda ANTES de onde ele sai (posição + definição em cada treino): se o
    // app morrer no meio, fica arquivado e ainda no treino — nunca perdido.
    final origens = origensDe(nome, treinos);
    await arquivadosN.arquivar(nome, origens: origens, motivo: motivo);
    final saiuDe =
        origens.isEmpty ? 0 : await treinosN.removerExercicioPorNome(nome);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(saiuDe == 0
              ? 'Arquivado.'
              : 'Arquivado (saiu de $saiuDe treino${saiuDe == 1 ? '' : 's'}).'),
        ),
      );
    }
  }

  /// Desarquiva e DEVOLVE o exercício para onde estava: os treinos de origem que
  /// ainda existem, na mesma posição e com a mesma configuração. Sem treino de
  /// origem, pergunta para qual treino vai (ou só desarquiva). Só sai do arquivo
  /// depois de salvo no treino; sem nenhum treino, continua arquivado.
  Future<void> _desarquivar(BuildContext context, WidgetRef ref) async {
    final nome = grupo.exercicio;
    final treinosN = ref.read(treinosProvider.notifier);
    final arquivadosN = ref.read(arquivadosProvider.notifier);
    final rec = arquivadosN.pegar(nome);
    if (rec == null) return;
    final treinos = await ref.read(treinosProvider.future);
    final String msg;
    switch (decidirRestauro(rec, treinos)) {
      case Restauro.jaNosTreinos:
        await arquivadosN.desarquivar(nome);
        msg = 'Desarquivado. “$nome” já está em um dos seus treinos.';
      case Restauro.origem:
        final voltas = devolverAsOrigens(rec, treinos);
        for (final t in voltas) {
          await treinosN.salvar(t);
        }
        await arquivadosN.desarquivar(nome);
        msg = 'Desarquivado: voltou para ${_nomesDeTreinos(voltas)}.';
      case Restauro.semTreino:
        if (rec.temConfiguracao) {
          msg = 'Crie um treino primeiro: “$nome” continua arquivado, '
              'com a configuração guardada.';
        } else {
          await arquivadosN.desarquivar(nome);
          msg = 'Desarquivado. Crie um treino e adicione-o a ele.';
        }
      case Restauro.escolher:
        if (!context.mounted) return;
        final escolha = await _escolherTreino(context, treinos);
        // Cancelou: continua arquivado, nada muda.
        if (escolha == null || !context.mounted) return;
        if (escolha.isEmpty) {
          await arquivadosN.desarquivar(nome);
          msg = 'Desarquivado, fora dos treinos.';
        } else {
          // Relê: os treinos podem ter mudado com o diálogo aberto (sync).
          final atuais = await ref.read(treinosProvider.future);
          final alvo = atuais.where((t) => t.id == escolha).firstOrNull;
          if (alvo == null) return;
          await treinosN.salvar(colocarNoFim(rec, alvo));
          await arquivadosN.desarquivar(nome);
          final t = alvo.nome.isEmpty ? 'Sem nome' : alvo.nome;
          msg = rec.temConfiguracao
              ? 'Desarquivado e adicionado a “$t”.'
              : 'Desarquivado e adicionado a “$t” com valores padrão. '
                  'Ajuste séries e tempos.';
        }
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _confirmarRemoverRegistro(
    BuildContext context,
    WidgetRef ref,
    RegistroProgressao r,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Remover este registro?'),
        content: Text(
          '${fmtDataAno(r.data)} · ${r.valor} reps'
          '${r.peso > 0 ? ' · ${fmtPeso(r.peso)}' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Remover',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(progressaoProvider.notifier).remover(r.id);
  }

  Future<void> _confirmarLimpar(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Limpar progressão?'),
        content: Text('Remove todos os registros de “${grupo.exercicio}”.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Limpar',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(progressaoProvider.notifier).removerExercicio(grupo.exercicio);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final delta = grupo.ultimo - grupo.primeiro;
    final rec = arquivado;
    final detalhe = rec == null ? '' : detalheArquivado(rec);
    return Opacity(
      opacity: rec != null ? 0.6 : 1.0,
      child: Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          grupo.exercicio.isEmpty
                              ? 'Sem nome'
                              : grupo.exercicio,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (delta != 0) ...[
                        const SizedBox(width: 8),
                        _DeltaChip(delta: delta),
                      ],
                      if (rec != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.dim2.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Arquivado',
                            style: TextStyle(
                              color: AppColors.dim,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_vert, size: 20, color: AppColors.dim2),
                  onSelected: (v) {
                    if (v == 'arquivar') {
                      _arquivar(context, ref);
                    } else if (v == 'desarquivar') {
                      _desarquivar(context, ref);
                    } else if (v == 'limpar') {
                      _confirmarLimpar(context, ref);
                    }
                  },
                  itemBuilder: (_) => [
                    if (rec == null)
                      const PopupMenuItem(
                        value: 'arquivar',
                        child: Text('Arquivar exercício'),
                      )
                    else
                      const PopupMenuItem(
                        value: 'desarquivar',
                        child: Text('Desarquivar'),
                      ),
                    const PopupMenuItem(
                      value: 'limpar',
                      child: Text('Limpar progressão'),
                    ),
                  ],
                ),
              ],
            ),
            // Arquivado: motivo e data (ex.: "Lesão ou dor · desde 09/12/26").
            if (detalhe.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  detalhe,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.dim, fontSize: 12),
                ),
              ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _GraficoBarras(
                registros: grupo.registros,
                onTapBarra: (r) => _confirmarRemoverRegistro(context, ref, r),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.delta});

  final int delta;

  @override
  Widget build(BuildContext context) {
    final sobe = delta > 0;
    final cor = sobe
        ? context.accent
        : AppColors.legivel(AppColors.danger);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '${sobe ? '+' : ''}$delta',
        style: TextStyle(
          color: cor,
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Barras de um exercício (uma por registro), largas e com as bases alinhadas.
/// Até 5 dividem a largura do cartão; com mais, rola na horizontal e abre nas
/// mais recentes. Tocar numa barra chama [onTapBarra].
class _GraficoBarras extends StatelessWidget {
  const _GraficoBarras({required this.registros, required this.onTapBarra});

  final List<RegistroProgressao> registros;
  final ValueChanged<RegistroProgressao> onTapBarra;

  @override
  Widget build(BuildContext context) {
    final maxV = registros.fold<int>(1, (a, r) => max(a, r.valor));
    // Recorde = última barra com o maior valor (só destaca se houver ≥2 registros).
    final recordeIdx = registros.length < 2
        ? -1
        : registros.lastIndexWhere((r) => r.valor == maxV);
    return LayoutBuilder(
      builder: (context, c) {
        final muitas = registros.length > 5;
        // Com mais de 5, meia barra aparece cortada: pista de que rola.
        final casa = c.maxWidth / (muitas ? 5.5 : 5);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: muitas,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < registros.length; i++)
                SizedBox(
                  width: casa,
                  child: _Barra(
                    idx: i,
                    registro: registros[i],
                    fracao: registros[i].valor / maxV,
                    destaque: i == registros.length - 1,
                    ehRecorde: i == recordeIdx,
                    onTap: () => onTapBarra(registros[i]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra({
    required this.idx,
    required this.registro,
    required this.fracao,
    required this.destaque,
    required this.ehRecorde,
    required this.onTap,
  });

  // Ouro do selo de recorde (escurecido no tema claro, onde o ouro some).
  static Color get _corRecorde => AppColors.brilho == Brightness.light
      ? const Color(0xFF8A5A00)
      : const Color(0xFFF4C542);

  static const _alturaMax = 58.0;

  final int idx;
  final RegistroProgressao registro;
  final double fracao;
  final bool destaque; // último registro
  final bool ehRecorde; // maior valor de todos (selo)
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final h = (_alturaMax * fracao).clamp(6.0, _alturaMax);
    // Cor do número: recorde (ouro) > último (accent) > normal.
    final corValor = ehRecorde
        ? _corRecorde
        : (destaque ? context.accent : AppColors.text);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Column(
          children: [
            // A folga em cima da barra menor alinha todas as bases.
            SizedBox(height: _alturaMax - h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  if (ehRecorde)
                    Icon(Icons.workspace_premium, size: 15, color: _corRecorde),
                  Text(
                    '${registro.valor}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: corValor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: h,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: h),
                  duration: Duration(milliseconds: 700 + min(idx, 8) * 85),
                  curve: Curves.easeOutCubic,
                  builder: (context, ch, _) => Container(
                    height: ch,
                    decoration: BoxDecoration(
                      color: destaque ? context.accent : AppColors.surface2,
                      borderRadius: BorderRadius.circular(min(8, h / 2)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              fmtDataCurta(registro.data),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(color: AppColors.dim, fontSize: 12.5),
            ),
            // Peso do registro (só quando há carga) — a segunda dimensão.
            if (registro.peso > 0)
              Text(
                fmtPeso(registro.peso),
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: context.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cartão do Rating: número grande, variação na semana, bônus e a tendência.
/// O número conta de 0 até o valor.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.rating, required this.pontos});

  final RatingForma rating;

  /// Rating total por semana (o último é hoje; o anterior, 7 dias atrás).
  final List<PontoRating> pontos;

  @override
  Widget build(BuildContext context) {
    final n = pontos.length;
    final delta = n < 2 ? 0 : pontos[n - 1].valor - pontos[n - 2].valor;
    final corDelta = AppColors.legivel(
      delta > 0 ? AppColors.prep : AppColors.danger,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Seu rating',
                    style: TextStyle(color: AppColors.dim, fontSize: 15),
                  ),
                ),
                if (delta != 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: corDelta.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${delta > 0 ? '+' : '−'}${delta.abs()} na semana',
                      style: TextStyle(
                        color: corDelta,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: rating.total),
                    duration: const Duration(milliseconds: 850),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '$v',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 62,
                        height: 1.1,
                        letterSpacing: -2,
                      ),
                    ),
                  ),
                  Text(
                    '  de ${RatingForma.maximo}',
                    style: TextStyle(color: AppColors.dim, fontSize: 16),
                  ),
                  if (rating.bonusEstrelas > 0)
                    _bonus(
                      rating.bonusEstrelas,
                      Icons.star_rounded,
                      AppColors.estrela,
                    ),
                  if (rating.bonusEscudos > 0)
                    _bonus(
                      rating.bonusEscudos,
                      Icons.shield_rounded,
                      AppColors.escudo,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _GraficoLinha(pontos: pontos, altura: 96, moldura: false),
          ],
        ),
      ),
    );
  }

  Widget _bonus(int v, IconData icone, Color cor) => Padding(
    padding: const EdgeInsets.only(left: 14),
    child: Row(
      children: [
        Text(
          '+$v',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
            color: cor,
          ),
        ),
        const SizedBox(width: 2),
        Icon(icone, size: 19, color: cor),
      ],
    ),
  );
}

/// Gráfico de linha (tendência do Rating): traços ligando os pontos, com a área
/// sob a curva. Desenha da esquerda para a direita em 850ms.
class _GraficoLinha extends StatelessWidget {
  const _GraficoLinha({
    required this.pontos,
    this.altura = 160,
    this.cor,
    this.moldura = true,
  });

  final List<PontoRating> pontos;
  final double altura;
  final Color? cor;
  final bool moldura; // false = já está dentro de um cartão

  @override
  Widget build(BuildContext context) {
    final c = cor ?? context.accent;
    return Container(
      padding: moldura
          ? const EdgeInsets.fromLTRB(6, 12, 10, 6)
          : EdgeInsets.zero,
      decoration: moldura
          ? BoxDecoration(
              color: AppColors.cartao,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            )
          : null,
      child: Column(
        children: [
          SizedBox(
            height: altura,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (context, prog, _) => CustomPaint(
                size: Size.infinite,
                painter: _LinhaPainter(
                  pontos: pontos,
                  cor: c,
                  corGrade: AppColors.line,
                  corTexto: AppColors.dim2,
                  progresso: prog,
                ),
              ),
            ),
          ),
          if (pontos.length >= 2) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  fmtDataCurta(pontos.first.data),
                  style: TextStyle(color: AppColors.dim, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  fmtDataCurta(pontos.last.data),
                  style: TextStyle(color: AppColors.dim, fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LinhaPainter extends CustomPainter {
  _LinhaPainter({
    required this.pontos,
    required this.cor,
    required this.corGrade,
    required this.corTexto,
    this.progresso = 1.0,
  });

  final List<PontoRating> pontos;
  final Color cor;
  final Color corGrade;
  final Color corTexto;
  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    // Topo dinâmico (com folga) p/ a curva preencher a área e a tendência ficar
    // legível mesmo com valores baixos.
    var maxObs = 1;
    for (final p in pontos) {
      if (p.valor > maxObs) maxObs = p.valor;
    }
    final topo = (maxObs * 1.15).ceilToDouble();

    final grade = Paint()
      ..color = corGrade
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = size.height * (1 - f);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grade);
    }

    if (pontos.isEmpty) return;
    final n = pontos.length;
    Offset pos(int i) {
      final x = n == 1 ? size.width / 2 : i / (n - 1) * size.width;
      final y = size.height * (1 - (pontos[i].valor / topo).clamp(0.0, 1.0));
      return Offset(x, y);
    }

    if (n >= 2) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progresso, size.height));
      final fill = Path()..moveTo(pos(0).dx, size.height);
      for (var i = 0; i < n; i++) {
        fill.lineTo(pos(i).dx, pos(i).dy);
      }
      fill
        ..lineTo(pos(n - 1).dx, size.height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..color = cor.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      final linha = Path()..moveTo(pos(0).dx, pos(0).dy);
      for (var i = 1; i < n; i++) {
        linha.lineTo(pos(i).dx, pos(i).dy);
      }
      canvas.drawPath(
        linha,
        Paint()
          ..color = cor
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final ponto = Paint()..color = cor;
      for (var i = 0; i < n; i++) {
        if (pos(i).dx <= size.width * progresso + 1) {
          canvas.drawCircle(pos(i), i == n - 1 ? 4.0 : 2.5, ponto);
        }
      }
      canvas.restore();
    } else {
      final ponto = Paint()..color = cor;
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(pos(i), 4.0, ponto);
      }
    }

    // Rótulo do topo do eixo Y (o maior valor do desenho).
    final tp = TextPainter(
      text: TextSpan(
        text: '${topo.toInt()}',
        style: TextStyle(color: corTexto, fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(2, 0));
  }

  @override
  bool shouldRepaint(_LinhaPainter old) =>
      old.progresso != progresso || old.pontos != pontos;
}

class _Vazio extends StatelessWidget {
  const _Vazio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.trending_up, size: 56, color: AppColors.dim2),
            const SizedBox(height: 16),
            const Text(
              'Nenhuma progressão ainda',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Todo exercício salvo num treino entra aqui sozinho. '
              'A evolução aparece em barras.',
              style: TextStyle(color: AppColors.dim),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── COLEÇÃO DE CARDS ─────────────────────────────

/// Sub-aba **Cards**: carteira ($) + grade da coleção (16 cards). Os que você tem
/// aparecem de frente (tocar amplia); os que faltam ficam DE COSTAS. Comprar
/// gasta [kCustoCard] e revela um card surpresa (vira a carta).
class _Colecao extends ConsumerWidget {
  const _Colecao();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final possuidos = ref.watch(cardsProvider).value ?? const <String>[];
    final moedas = ref.watch(moedasProvider).value ?? 0;
    final tidos = possuidos.toSet();
    final completa = colecaoCompleta(possuidos);
    final podeComprar = !completa && moedas >= kCustoCard;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cartao,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\$$moedas',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                    Text(
                      '${tidos.length}/$totalCardsCatalogo cards',
                      style: TextStyle(color: AppColors.dim, fontSize: 12),
                    ),
                  ],
                ),
                const Spacer(),
                if (completa)
                  Text(
                    'Completa ✨',
                    style: TextStyle(
                      color: AppColors.legivel(AppColors.estrela),
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: context.accent,
                      foregroundColor: context.onAccent,
                    ),
                    onPressed: podeComprar
                        ? () => _comprar(context, ref)
                        : null,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: Text('Comprar \$$kCustoCard'),
                  ),
              ],
            ),
          ),
        ),
        if (!completa && !podeComprar)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              'Complete $kMarcoDias dias seguidos para ganhar \$$kMoedasPorMarco '
              'e trocar por um card surpresa.',
              style: TextStyle(color: AppColors.dim, fontSize: 12),
            ),
          ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.60,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: todosCards.length,
            itemBuilder: (_, i) {
              final c = todosCards[i];
              return tidos.contains(c.id)
                  ? _SlotFrente(card: c)
                  : const _CardBack();
            },
          ),
        ),
      ],
    );
  }

  Future<void> _comprar(BuildContext context, WidgetRef ref) async {
    final possuidos = ref.read(cardsProvider).value ?? const <String>[];
    if (colecaoCompleta(possuidos)) return;
    final ok = await ref.read(moedasProvider.notifier).gastar(kCustoCard);
    if (!ok) return;
    final id = await ref.read(cardsProvider.notifier).comprar();
    if (id == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _RevelarCardDialog(id: id),
    );
  }
}

/// Card POSSUÍDO na grade: a arte (tocar amplia).
class _SlotFrente extends StatelessWidget {
  const _SlotFrente({required this.card});

  final CardMotivacao card;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _VerCardDialog(card: card),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: Colors.black,
          child: Image.asset(card.asset, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Card ainda NÃO possuído: de costas (surpresa).
class _CardBack extends StatelessWidget {
  const _CardBack();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface2, AppColors.bg],
        ),
        border: Border.all(color: context.accent.withValues(alpha: 0.5)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.help_outline_rounded,
              size: 34,
              color: context.accent.withValues(alpha: 0.9),
            ),
            const SizedBox(height: 6),
            Text(
              'surpresa',
              style: TextStyle(
                color: AppColors.dim,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ampliação de um card possuído (toque fora/fecha).
class _VerCardDialog extends StatelessWidget {
  const _VerCardDialog({required this.card});

  final CardMotivacao card;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
      child: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(card.asset, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Revelação do card comprado: ele vem DE COSTAS e VIRA (flip em Y).
class _RevelarCardDialog extends StatefulWidget {
  const _RevelarCardDialog({required this.id});

  final String id;

  @override
  State<_RevelarCardDialog> createState() => _RevelarCardDialogState();
}

class _RevelarCardDialogState extends State<_RevelarCardDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  )..forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = cardPorId(widget.id)!;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 36),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_ctrl.value);
          final angle =
              (1 - t) * pi; // começa de costas (pi) e vira p/ frente (0)
          final frente = angle <= pi / 2;
          final revelado = _ctrl.isCompleted;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: const Text(
                  'Novo card!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: SizedBox(
                  width: 230,
                  height: 400,
                  child: frente
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: ColoredBox(
                            color: Colors.black,
                            child: Image.asset(card.asset, fit: BoxFit.contain),
                          ),
                        )
                      : const _CardBack(),
                ),
              ),
              const SizedBox(height: 18),
              Opacity(
                opacity: revelado ? 1.0 : 0.0,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.accent,
                    foregroundColor: context.onAccent,
                    minimumSize: const Size(180, 48),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('${card.titulo} · ${card.selo}'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ───────────────────────────── RESUMO (TREINADOR) ─────────────────────────────

/// Sub-aba **Resumo**: o Treinador on-device — placar da semana + dicas
/// inteligentes (até 3), cada uma com ação de 1 toque quando faz sentido.
class _ResumoView extends ConsumerWidget {
  const _ResumoView({required this.onVerEvolucao, this.onIrAba});

  final VoidCallback onVerEvolucao;
  final void Function(int aba)? onIrAba;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final concs = ref.watch(conclusaoProvider).value ?? const [];
    final treinos = ref.watch(treinosProvider).value ?? const [];
    final prog = ref.watch(progressaoProvider).value ?? const [];
    final checkins = ref.watch(checkinProvider).value ?? const [];
    final escudos = ref.watch(escudoProvider).value ?? const <Escudo>[];
    final cobertos = diasCobertosPorEscudo(escudos);
    final r = montarResumo(
      concs,
      treinos,
      prog,
      checkins.map((c) => c.data).toList(),
      diasEscudo: cobertos,
      temEscudoReserva: temEscudoDisponivel(escudos),
    );

    void agir(InsightAcao a) {
      switch (a) {
        case InsightAcao.progressao:
          onVerEvolucao();
        case InsightAcao.conquistas:
          // Deep-link direto na Galeria (sub-aba 1) do Check-in.
          checkinVistaInicial.value = 1;
          onIrAba?.call(1);
        case InsightAcao.treinos:
          onIrAba?.call(0); // Treinos
        case InsightAcao.nenhuma:
          break;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        SobreDesenho(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Resumo da semana',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                'Calculado no seu aparelho, a partir dos seus treinos.',
                style: TextStyle(color: AppColors.dim, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (r.frase.isNotEmpty) ...[
          _FraseTreinador(frase: r.frase),
          const SizedBox(height: 14),
        ],
        _PlacarCompacto(r: r),
        const SizedBox(height: 14),
        _Sparkline8(valores: r.completosPorSemana),
        // "Seu momento (14 dias)": combina CONSISTÊNCIA + PROGRESSÃO recentes =
        // desempenho atual (janela rolante, evita "poucos dias" no começo do mês).
        if (r.temConsistencia || r.temAlta) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SobreDesenho(
              child: Text(
                'Seu momento (14 dias)',
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (r.temConsistencia)
            _MiniResumoCard(
              emoji: '📅',
              titulo: 'Consistência (14 dias)',
              texto:
                  '${r.consistenciaPct}% · ${r.consistenciaFeitos} de ${r.consistenciaTotal} treinos',
              cor: r.consistenciaPct >= 80
                  ? AppColors.legivel(AppColors.prep)
                  : (r.consistenciaPct >= 50
                        ? AppColors.legivel(AppColors.estrela)
                        : null),
            ),
          if (r.temAlta)
            _MiniResumoCard(
              emoji: '🔼',
              titulo: 'Em alta (14 dias)',
              texto:
                  '${r.altaNome} · ${r.altaDe} → ${r.altaPara} reps (+${r.altaPct}%)',
              cor: AppColors.legivel(AppColors.prep),
            ),
        ],
        if (r.temProjecao) ...[
          const SizedBox(height: 12),
          _MiniResumoCard(
            emoji: '🎯',
            titulo: 'No seu ritmo',
            texto:
                '${r.projRotulo} em ~${r.projDias} ${r.projDias == 1 ? 'dia' : 'dias'}',
          ),
        ],
        if (r.recordesRecentes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SobreDesenho(
              child: Text(
                'Recordes dos últimos 14 dias',
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final rec in r.recordesRecentes)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cartao,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.estrela),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 6),
                      Text(
                        rec,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        const Align(
          alignment: Alignment.centerLeft,
          child: SobreDesenho(
            child: Text(
              'Dicas pra você',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final ins in r.insights)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _InsightCard(insight: ins, onAgir: () => agir(ins.acao)),
          ),
      ],
    );
  }
}

/// Placar da semana numa LINHA só (4 células): Completos · Sequência · Dias ·
/// Rating. Compacto p/ a caixinha ficar baixa.
class _PlacarCompacto extends StatelessWidget {
  const _PlacarCompacto({required this.r});

  final ResumoSemana r;

  @override
  Widget build(BuildContext context) {
    String? deltaTxt(int d) => d == 0 ? null : (d > 0 ? '+$d' : '−${-d}');
    Color deltaCor(int d) =>
        AppColors.legivel(d >= 0 ? AppColors.prep : AppColors.danger);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          _cel(
            '${r.completos}',
            deltaTxt(r.deltaCompletos),
            deltaCor(r.deltaCompletos),
            'completos',
          ),
          _divisor(),
          _cel(
            '${r.sequencia}',
            'rec ${r.recorde}',
            AppColors.dim,
            'sequência',
          ),
          _divisor(),
          _cel('${r.diasTreinados}', null, null, 'dias'),
          _divisor(),
          _cel(
            '${r.rating}',
            deltaTxt(r.deltaRating),
            deltaCor(r.deltaRating),
            'rating',
          ),
        ],
      ),
    );
  }

  Widget _divisor() => Container(width: 1, height: 30, color: AppColors.line);

  Widget _cel(String valor, String? extra, Color? extraCor, String rotulo) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (extra != null) ...[
                const SizedBox(width: 3),
                Text(
                  extra,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: extraCor ?? AppColors.dim,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 1),
          Text(
            rotulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.dim, fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

/// Frase-resumo do Treinador (voz "inteligente"): ícone de IA + texto natural.
class _FraseTreinador extends StatelessWidget {
  const _FraseTreinador({required this.frase});

  final String frase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.auto_awesome, size: 18, color: context.accent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Treinador',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: context.accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'resumo inteligente',
                      style: TextStyle(fontSize: 10.5, color: AppColors.dim),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  frase,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Micro-gráfico: treinos concluídos por semana nas últimas 8 semanas.
class _Sparkline8 extends StatelessWidget {
  const _Sparkline8({required this.valores});

  final List<int> valores; // 8 inteiros, antiga→recente

  @override
  Widget build(BuildContext context) {
    final maxV = valores.fold<int>(1, (a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Treinos por semana (8 sem.)',
            style: TextStyle(
              color: AppColors.dim,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: .3,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < valores.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${valores[i]}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: i == valores.length - 1
                                  ? context.accent
                                  : AppColors.dim,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            height: (valores[i] / maxV * 26).clamp(3.0, 26.0),
                            decoration: BoxDecoration(
                              color: i == valores.length - 1
                                  ? context.accent
                                  : AppColors.dim2,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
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
}

/// Cartão compacto de 1 linha (emoji + rótulo + valor) dos destaques do Resumo
/// (em alta / projeção / ranking).
class _MiniResumoCard extends StatelessWidget {
  const _MiniResumoCard({
    required this.emoji,
    required this.titulo,
    required this.texto,
    this.cor,
  });

  final String emoji;
  final String titulo;
  final String texto;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.dim,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: cor ?? AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight, required this.onAgir});

  final Insight insight;
  final VoidCallback onAgir;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(insight.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  insight.texto,
                  style: TextStyle(
                    color: AppColors.dim,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                if (insight.acao != InsightAcao.nenhuma &&
                    insight.acaoLabel != null) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: context.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: context.accent.withValues(alpha: 0.12),
                      ),
                      onPressed: onAgir,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            insight.acaoLabel!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_rounded, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

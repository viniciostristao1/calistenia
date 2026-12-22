import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/arquivados_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/arquivamento.dart';
import '../../util/dias.dart';
import '../../util/exercicio_texto.dart';
import '../../util/format.dart';
import '../../util/messenger.dart';
import '../../widgets/arquivar_dialog.dart';
import '../cards/card_pretreino.dart';
import 'exercicio_editor_sheet.dart';

/// Edição de um treino. Salva ao vivo (cada mudança persiste), então nada
/// se perde ao voltar.
class TreinoEditorScreen extends ConsumerStatefulWidget {
  const TreinoEditorScreen({super.key, required this.treinoId});

  final String treinoId;

  @override
  ConsumerState<TreinoEditorScreen> createState() => _TreinoEditorScreenState();
}

class _TreinoEditorScreenState extends ConsumerState<TreinoEditorScreen> {
  late Treino _t;
  late final TextEditingController _nomeCtrl;
  bool _carregado = false;

  @override
  void initState() {
    super.initState();
    _nomeCtrl = TextEditingController();
  }

  void _carregar() {
    final lista = ref.read(treinosProvider).value ?? const <Treino>[];
    final achado = lista.where((t) => t.id == widget.treinoId).firstOrNull;
    _t = (achado ?? Treino(nome: 'Novo treino')).copy();
    _nomeCtrl.text = _t.nome;
    _carregado = true;
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    await ref.read(treinosProvider.notifier).salvar(_t);
    if (mounted) setState(() {});
  }

  Future<void> _editarExercicio([Exercicio? existente]) async {
    final resultado = await showExercicioEditor(context, existente);
    if (resultado == null) return;
    final i = _t.exercicios.indexWhere((e) => e.id == resultado.id);
    if (i >= 0) {
      _t.exercicios[i] = resultado;
    } else {
      _t.exercicios.add(resultado);
    }
    await _salvar();
  }

  Future<void> _excluirExercicio(Exercicio e) async {
    final idx = _t.exercicios.indexWhere((x) => x.id == e.id);
    if (idx < 0) return;
    _t.exercicios.removeAt(idx);
    await _salvar();
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Exercício excluído'),
          duration: const Duration(seconds: 3),
          // ⚠️ No Flutter atual, SnackBar COM ação persiste por padrão (não some
          // sozinha). `persist: false` devolve o fechamento automático pelo tempo.
          persist: false,
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () {
              _t.exercicios.insert(idx.clamp(0, _t.exercicios.length), e);
              _salvar();
            },
          ),
        ),
      );
  }

  /// Arquiva o exercício (por nome): guarda ANTES de onde ele sai (todos os
  /// treinos, a posição e a definição de cada um) e o motivo; depois o tira dos
  /// treinos (fora do cronômetro e do check-in). Desarquivar o devolve como estava.
  Future<void> _arquivarExercicio(Exercicio e) async {
    final nome = e.nome;
    // Sem nome não há histórico para guardar, e "por nome" pegaria TODOS os
    // exercícios sem nome de todos os treinos. O menu nem oferece; isto é a trava.
    if (nome.trim().isEmpty) return;
    final motivo = await confirmarArquivamento(context, nome);
    if (motivo == null || !mounted) return;
    final treinosN = ref.read(treinosProvider.notifier);
    final arquivadosN = ref.read(arquivadosProvider.notifier);
    // O store passa a ter exatamente o que o editor mostra (posição incluída).
    await treinosN.salvar(_t);
    if (!mounted) return;
    final treinos = ref.read(treinosProvider).value ?? [_t];
    await arquivadosN.arquivar(
      nome,
      origens: origensDe(nome, treinos),
      motivo: motivo,
    );
    await treinosN.removerExercicioPorNome(nome);
    if (!mounted) return;
    setState(() => _t.exercicios.removeWhere((x) => x.nome == nome));
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Exercício arquivado (veja no fim da Progressão).'),
        ),
      );
  }

  /// Traz [nome] de volta para ESTE treino: na posição em que estava aqui (se
  /// saiu daqui) ou no fim, com a configuração guardada. Sem configuração
  /// guardada, entra com os valores padrão e o MESMO nome (que liga o histórico).
  /// Só sai do arquivo depois de salvo no treino.
  Future<void> _desarquivarDoEditor(String nome) async {
    final arquivadosN = ref.read(arquivadosProvider.notifier);
    final rec = arquivadosN.pegar(nome);
    if (rec == null) return;
    final daqui =
        rec.origensEfetivas.where((o) => o.treinoId == _t.id).toList();
    setState(() {
      if (daqui.isEmpty) {
        _t.exercicios.add(rec.defParaRecolocar);
      } else {
        final volta = devolverAsOrigens(
          ArquivadoRec(nome: nome, origens: daqui),
          [_t],
        ).single;
        _t.exercicios
          ..clear()
          ..addAll(volta.exercicios);
      }
    });
    await ref.read(treinosProvider.notifier).salvar(_t);
    await arquivadosN.desarquivar(nome);
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(rec.temConfiguracao
              ? '“$nome” voltou para este treino.'
              : '“$nome” voltou para este treino com valores padrão. '
                  'Ajuste séries e tempos.'),
        ),
      );
  }

  /// Adiciona uma cópia de um exercício já salvo em outro treino.
  Future<void> _adicionarExistente() async {
    final treinos = ref.read(treinosProvider).value ?? const <Treino>[];
    final mapa = <String, Exercicio>{};
    for (final t in treinos) {
      for (final e in t.exercicios) {
        final nome = e.nome.trim();
        if (nome.isNotEmpty) mapa.putIfAbsent(nome.toLowerCase(), () => e);
      }
    }
    final disponiveis = mapa.values.toList();
    if (disponiveis.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum exercício salvo ainda.')),
      );
      return;
    }
    final escolhido = await showModalBottomSheet<Exercicio>(
      context: context,
      backgroundColor: AppColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Exercícios já salvos',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            for (final e in disponiveis)
              ListTile(
                leading: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.corExercicio(e.corIndex),
                    shape: BoxShape.circle,
                  ),
                ),
                title: Text(e.nome),
                subtitle: Text(
                  e.resumoCurto,
                  style: TextStyle(color: AppColors.dim, fontSize: 12.5),
                ),
                onTap: () => Navigator.pop(context, e),
              ),
          ],
        ),
      ),
    );
    if (escolhido != null) {
      _t.exercicios.add(escolhido.duplicar());
      await _salvar();
    }
  }

  Future<void> _excluirTreino() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Excluir treino?'),
        content: Text('“${_t.nome}” será removido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Excluir',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final removido = _t.copy();
    final notifier = ref.read(treinosProvider.notifier);
    final navigator = Navigator.of(context);
    await notifier.remover(_t.id);
    navigator.pop();
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Treino excluído'),
          duration: const Duration(seconds: 3),
          persist: false, // idem: com ação o padrão é não fechar sozinha
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () => notifier.salvar(removido),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (!_carregado) _carregar();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar treino'),
        actions: [
          IconButton(
            tooltip: 'Excluir treino',
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: _excluirTreino,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: context.accent,
            foregroundColor: context.onAccent,
            minimumSize: const Size.fromHeight(56),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: _t.exercicios.isEmpty
              ? null
              : () => iniciarTreinoComCard(
                  context,
                  ref,
                  titulo: _t.nome,
                  exercicios: _t.exercicios,
                  treino: _t,
                ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Iniciar treino'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'Ex.: Peitoral, Pernas…',
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.fromLTRB(16, 18, 0, 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              suffixIcon: Icon(Icons.edit_outlined, color: AppColors.dim),
            ),
            onChanged: (v) {
              _t.nome = v;
              ref.read(treinosProvider.notifier).salvar(_t);
            },
          ),
          const SizedBox(height: 12),
          // Os 7 dias numa linha só (antes quebravam em duas).
          Row(
            children: [
              for (var d = 0; d < 7; d++) ...[
                if (d > 0) const SizedBox(width: 5),
                Expanded(
                  child: _DiaBotao(
                    rotulo: nomesDiasCurtos[d],
                    marcado: _t.dias.contains(d),
                    onTap: () {
                      setState(() {
                        if (!_t.dias.remove(d)) _t.dias.add(d);
                      });
                      ref.read(treinosProvider.notifier).salvar(_t);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Text(
                  'Exercícios',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  fmtMinutos(_t.duracaoTotalSeg),
                  style: TextStyle(color: AppColors.dim, fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_t.exercicios.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Nenhum exercício ainda. Adicione o primeiro abaixo.',
                style: TextStyle(color: AppColors.dim),
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _t.exercicios.length,
              onReorderItem: (oldI, newI) {
                setState(() {
                  final item = _t.exercicios.removeAt(oldI);
                  _t.exercicios.insert(newI, item);
                });
                ref.read(treinosProvider.notifier).salvar(_t);
              },
              itemBuilder: (context, i) {
                final e = _t.exercicios[i];
                return _ExercicioRow(
                  key: ValueKey(e.id),
                  index: i,
                  exercicio: e,
                  onTap: () => _editarExercicio(e),
                  onDelete: () => _excluirExercicio(e),
                  onArquivar: () => _arquivarExercicio(e),
                );
              },
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.accent,
                    side: BorderSide(color: context.accent, width: 1.5),
                    minimumSize: const Size.fromHeight(50),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _editarExercicio(),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Novo exercício'),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Adicionar de exercícios já salvos',
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.text,
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _adicionarExistente,
                  child: const Text('Já salvos'),
                ),
              ),
            ],
          ),
          Builder(
            builder: (_) {
              // Só os que estão fora de TODOS os treinos (um nome recriado num
              // treino é exercício ativo, não arquivado).
              final visiveis = arquivadosVisiveis(
                ref.watch(arquivadosProvider).value,
                ref.watch(treinosProvider).value,
              );
              if (visiveis.isEmpty) return const SizedBox.shrink();
              final nomes = visiveis.keys.toList()..sort();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.dim2),
                    const SizedBox(width: 8),
                    Text(
                      '${nomes.length} arquivado${nomes.length == 1 ? '' : 's'}',
                      style: TextStyle(color: AppColors.dim, fontSize: 13),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      tooltip: 'Desarquivar',
                      icon: Icon(Icons.more_vert, size: 20, color: AppColors.dim2),
                      onSelected: _desarquivarDoEditor,
                      itemBuilder: (_) => [
                        for (final n in nomes)
                          PopupMenuItem(
                            value: n,
                            child: Row(
                              children: [
                                const Icon(Icons.unarchive_outlined, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Desarquivar “${n.isEmpty ? 'Sem nome' : n}”',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        [
                                          'volta para este treino',
                                          detalheArquivado(visiveis[n]!),
                                        ].where((s) => s.isNotEmpty).join(' · '),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.dim,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Um dia da semana no editor: toque liga/desliga.
class _DiaBotao extends StatelessWidget {
  const _DiaBotao({
    required this.rotulo,
    required this.marcado,
    required this.onTap,
  });

  final String rotulo;
  final bool marcado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: marcado,
      child: Material(
        color: marcado ? context.accent : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Text(
              rotulo,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: marcado ? context.onAccent : AppColors.dim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExercicioRow extends StatelessWidget {
  const _ExercicioRow({
    super.key,
    required this.index,
    required this.exercicio,
    required this.onTap,
    required this.onDelete,
    required this.onArquivar,
  });

  final int index;
  final Exercicio exercicio;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onArquivar;

  @override
  Widget build(BuildContext context) {
    final e = exercicio;
    return Material(
      key: key,
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: index == 0
              ? null
              : Border(top: BorderSide(color: AppColors.line)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 4),
          horizontalTitleGap: 10,
          minLeadingWidth: 24,
          onTap: onTap,
          leading: ReorderableDragStartListener(
            index: index,
            child: Icon(Icons.drag_indicator, color: AppColors.dim2),
          ),
          title: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppColors.corExercicio(e.corIndex),
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  e.nome.isEmpty ? 'Sem nome' : e.nome,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Text(
            '${placarExercicio(e)} · ${detalheExercicio(e)}',
            style: TextStyle(color: AppColors.dim, fontSize: 13),
          ),
          trailing: PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: AppColors.dim2, size: 20),
            onSelected: (v) {
              if (v == 'arquivar') {
                onArquivar();
              } else if (v == 'excluir') {
                onDelete();
              }
            },
            itemBuilder: (_) => [
              // Sem nome não arquiva: não há histórico, e o arquivamento é por
              // nome (levaria junto todos os "sem nome").
              if (e.nome.trim().isNotEmpty)
                const PopupMenuItem(
                  value: 'arquivar',
                  child: Text('Arquivar exercício'),
                ),
              const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
            ],
          ),
        ),
      ),
    );
  }
}

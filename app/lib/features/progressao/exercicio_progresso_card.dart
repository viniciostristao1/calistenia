import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/registro_progressao.dart';
import '../../models/treino.dart';
import '../../services/arquivados_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/arquivamento.dart';
import '../../util/format.dart';
import '../../widgets/arquivar_dialog.dart';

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

/// O histórico de um exercício: barras por registro e o menu (arquivar, limpar). Usado
/// na Evolução e na tela do exercício do modo Movimento.
class ExercicioProgressoCard extends ConsumerWidget {
  const ExercicioProgressoCard({
    super.key,
    required this.grupo,
    this.arquivado,
  });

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

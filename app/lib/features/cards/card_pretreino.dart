import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/cards_repository.dart';
import '../../services/home_layout_pref.dart';
import '../../services/musculos_repository.dart';
import '../../services/passo_repository.dart';
import '../../services/relogio.dart';
import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';
import '../../util/musculos.dart';
import '../../util/treino_leve.dart';
import '../../widgets/escala_texto.dart';
import '../movimento/transicoes.dart';
import '../player/player_screen.dart';

String? _ultimoCard; // evita repetir o mesmo card 2× seguidas na sessão

/// Sorteia um card POSSUÍDO p/ o pré-treino, evitando repetir o último.
String? _sortearCard(List<String> possuidos) {
  final cands = possuidos.where((id) => cardPorId(id) != null).toList();
  if (cands.isEmpty) return null;
  var pool = cands.length > 1
      ? cands.where((id) => id != _ultimoCard).toList()
      : cands;
  if (pool.isEmpty) pool = cands;
  final id = pool[Random().nextInt(pool.length)];
  _ultimoCard = id;
  return id;
}

/// Inicia um treino, mostrando ANTES um card motivacional (se for treino inteiro,
/// o toggle estiver ligado e o usuário possuir cards). Depois abre o player e,
/// ao voltar, reemite o relógio da home. Com [leve], roda [treinoLeve] do [treino].
/// No modo Movimento, a cor sai de [origem] (o botão) e toma a tela durante a preparação
/// do primeiro exercício, com o card dentro dela.
Future<void> iniciarTreinoComCard(
  BuildContext context,
  WidgetRef ref, {
  required String titulo,
  required List<Exercicio> exercicios,
  Treino? treino,
  bool leve = false,
  Offset? origem,
}) async {
  final movimento = ref.read(movimentoProvider);
  String? card;
  if (treino != null) {
    // IMPORTANTE: await no `.future` (não `.value`). O `cardsProvider` é um
    // AsyncNotifier que carrega do SharedPreferences e NÃO é observado na home,
    // então no 1º treino após abrir o app ele ainda está em loading — ler
    // `.value` devolvia `null` → lista vazia → o card simplesmente não aparecia
    // (aparecia só nos treinos seguintes). Awaitar garante a lista carregada.
    // try/catch: uma falha ao carregar NUNCA deve travar o início do treino.
    try {
      final ligado = await ref.read(cardsPreTreinoProvider.future);
      final possuidos = await ref.read(cardsProvider.future);
      if (ligado && possuidos.isNotEmpty) {
        final id = _sortearCard(possuidos);
        // Sem preparação não há tela de cor: o card aparece como no Carrossel.
        if (movimento &&
            (treino.exercicios.firstOrNull?.preparacaoSeg ?? 0) > 0) {
          card = id;
        } else if (id != null && context.mounted) {
          await showDialog<void>(
            context: context,
            builder: (_) => _CardPreTreinoDialog(id: id),
          );
        }
      }
    } catch (_) {
      // segue direto para o player
    }
  }
  if (!context.mounted) return;
  // O passo combinado no Coach entra aqui, e só no treino inteiro (no leve, não).
  final combinado = ref.read(passoCombinadoProvider);
  final passo = !leve && treino != null && (combinado?.cabeEm(treino) ?? false)
      ? combinado
      : null;
  final rodar = treino == null
      ? null
      : leve
      ? treinoLeve(treino)
      : passo?.aplicar(treino) ?? treino;
  final exs = rodar?.exercicios ?? exercicios;
  final primeiro = movimento ? exs.firstOrNull : null;
  final cor = leve ? AppColors.prep : context.accent;
  final letra = leve ? AppColors.onFase : context.onAccent;
  final trabalho = primeiro == null
      ? null
      : trabalhoDe(
          primeiro.nome,
          escolhido: ref
              .read(musculosProvider)
              .value?[chaveNome(primeiro.nome)],
        );
  // O cronômetro é lido de longe: letra no tamanho cheio.
  Widget player(BuildContext _) => TamanhoCheio(
    child: PlayerScreen(
      titulo: leve ? '$titulo · leve' : titulo,
      exercicios: exs,
      treino: rodar,
      leve: leve,
      passo: passo,
      capa: primeiro == null
          ? null
          : (segundos, comecar) => CapaPreparacao(
              segundos: segundos,
              onComecar: comecar,
              cor: cor,
              letra: letra,
              exercicio: primeiro,
              trabalho: trabalho!,
              card: card,
            ),
    ),
  );
  await Navigator.of(context).push(
    movimento
        ? AberturaRota<void>(
            centro: origem ?? MediaQuery.sizeOf(context).center(Offset.zero),
            tela: player,
          )
        : MaterialPageRoute<void>(builder: player),
  );
  if (context.mounted) ref.invalidate(relogioProvider);
}

/// Mostra um card motivacional (a arte já traz a mensagem) + botão "Começar".
class _CardPreTreinoDialog extends StatelessWidget {
  const _CardPreTreinoDialog({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final card = cardPorId(id)!;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (context, t, child) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: (0.8 + 0.2 * t).clamp(0.0, 1.0),
            child: child,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // A arte tem ~310×540 px: limitar perto disso evita ampliar (que
            // deixava o card grande e borrado). filterQuality medium suaviza.
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 170,
                  maxHeight: 300,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    card.asset,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: context.accent,
                foregroundColor: context.onAccent,
                minimumSize: const Size(220, 52),
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Começar treino'),
            ),
          ],
        ),
      ),
    );
  }
}

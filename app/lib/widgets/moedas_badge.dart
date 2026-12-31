import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/movimento/efeitos.dart';
import '../services/gamificacao_pref.dart';
import '../services/home_layout_pref.dart';
import '../services/moedas_repository.dart';
import '../services/navegacao.dart';
import '../services/tema_repository.dart';
import '../theme/app_colors.dart';

/// O desenho da moeda, o mesmo em todas as telas do modo: a moeda do app, que gira, no
/// Movimento; o emoji no Carrossel. [tamanho] é o da letra ao lado.
class IconeMoeda extends ConsumerWidget {
  const IconeMoeda({super.key, required this.tamanho});

  final double tamanho;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(movimentoProvider)
      ? Moeda(tamanho: tamanho * 1.3)
      : Text('🪙', style: TextStyle(fontSize: tamanho));
}

/// Pílula "🪙 \$N" com o saldo de moedas — mostrada no topo (Home, Check-in,
/// Progressão). Some com a gamificação desligada.
class MoedasBadge extends ConsumerWidget {
  const MoedasBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Esta pílula usa cores ESTÁTICAS (AppColors.surface2/line). Como fica fixa
    // em barras `const [...]`, o Flutter pula seu rebuild na troca de tema;
    // observar o tema força o repintar com a paleta nova (senão fica "do tema
    // anterior"). Ver test/tema_troca_repinta_test.dart.
    ref.watch(temaProvider);
    final gamiOn = ref.watch(gamificacaoProvider).value ?? true;
    if (!gamiOn) return const SizedBox.shrink();
    final moedas = ref.watch(moedasProvider).value ?? 0;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(right: 8, left: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          // Tocar leva à coleção de Cards (Progressão › Cards).
          onTap: () {
            progressaoVistaInicial.value = VistaProgressao.cards;
            abaSolicitada.value = 2;
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IconeMoeda(tamanho: 13),
                const SizedBox(width: 5),
                Text(
                  '\$$moedas',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/treino.dart';
import '../../services/tema_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/format.dart';
import '../../util/subida.dart';
import '../../util/treino_leve.dart';
import 'tela_subida.dart';

/// Como a pessoa escolheu voltar (null = agora não).
enum EscolhaVolta { leve, completo }

/// "Que bom te ver de volta": aparece uma vez no dia para quem ficou 2 dias ou mais
/// parado. Mostra que nada se perdeu e põe o treino leve na frente.
class VoltaScreen extends ConsumerWidget {
  const VoltaScreen({super.key, required this.subida, this.treino});

  final Subida subida;

  /// O treino de hoje; null quando não há nenhum marcado para hoje.
  final Treino? treino;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider); // cores estáticas: repinta na troca de tema
    final t = treino;
    final abreBau = subida.faltamBau <= subida.valeHoje;
    void sair([EscolhaVolta? e]) => Navigator.of(context).pop(e);
    return TelaSubida(
      degrau: subida.noTrecho,
      centralizar: false,
      topo: [
        Text(
          'Que bom te ver de volta',
          style: TextStyle(
            fontFamily: AppColors.fonteTitulo,
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: subida.degraus == 1 ? 'Seu ' : 'Seus '),
              TextSpan(
                text: '${subida.degraus}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              TextSpan(
                text: subida.degraus == 1
                    ? ' degrau está aqui, do jeito que você deixou.'
                    : ' degraus estão aqui, do jeito que você deixou.',
              ),
            ],
          ),
          style: TextStyle(fontSize: 17, height: 1.35, color: AppColors.dim),
        ),
      ],
      painel: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.accent.withValues(alpha: .6)),
          ),
          child: Row(
            children: [
              Text(
                '+2',
                style: TextStyle(
                  fontSize: 38,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: context.accent,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hoje vale dois degraus',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      abreBau
                          ? 'E com eles o seu próximo baú abre.'
                          : 'Voltar é a parte mais difícil. Por isso conta mais.',
                      style: TextStyle(fontSize: 14, color: AppColors.dim),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: context.accent,
            foregroundColor: context.onAccent,
            minimumSize: const Size(0, 56),
          ),
          onPressed: () => sair(t == null ? null : EscolhaVolta.leve),
          icon: Icon(t == null ? Icons.fitness_center : Icons.eco_rounded),
          label: Text(
            t == null
                ? 'Escolher um treino'
                : 'Voltar de leve · ${fmtMinutos(treinoLeve(t).duracaoTotalSeg)}',
          ),
        ),
        if (t != null) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text,
              side: BorderSide(color: AppColors.lineStrong),
              minimumSize: const Size(0, 54),
            ),
            onPressed: () => sair(EscolhaVolta.completo),
            child: const Text('Fazer o treino completo'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: sair,
            child: Text('Agora não', style: TextStyle(color: AppColors.dim)),
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../util/arquivamento.dart';

/// Confirma o arquivamento de [nome] e pergunta o motivo (opcional). Usado pelo
/// editor do treino e pela aba Progressão (mesmo texto nos dois lugares).
///
/// Devolve null se o usuário cancelou; senão, o motivo escolhido ('' = nenhum).
Future<String?> confirmarArquivamento(BuildContext context, String nome) {
  String? motivo;
  final exibido = nome.trim().isEmpty ? 'Sem nome' : nome;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Arquivar exercício?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '“$exibido” sai dos treinos: não entra no cronômetro nem no '
                'check-in. O histórico fica guardado e, ao desarquivar, ele volta '
                'para o mesmo lugar, com a mesma configuração.',
              ),
              const SizedBox(height: 14),
              Text(
                'Motivo (opcional)',
                style: TextStyle(color: AppColors.dim, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final m in motivosArquivo)
                    ChoiceChip(
                      label: Text(m),
                      selected: motivo == m,
                      onSelected: (sel) => setLocal(() => motivo = sel ? m : null),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, motivo ?? ''),
            child: const Text('Arquivar'),
          ),
        ],
      ),
    ),
  );
}

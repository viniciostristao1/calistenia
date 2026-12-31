import 'package:flutter/material.dart';

import '../../services/home_layout_pref.dart';
import '../../theme/app_colors.dart';
import '../../util/musculos.dart';
import 'corpo.dart';
import 'laco.dart';

/// Folha com os dois modos do app, cada um pelo desenho. [atual] entra na lista também
/// quando é um dos layouts antigos.
Future<HomeLayout?> escolherModo(
  BuildContext context, {
  required String titulo,
  required HomeLayout atual,
}) {
  const modos = [HomeLayout.carrossel, HomeLayout.movimento];
  return showModalBottomSheet<HomeLayout>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final (i, m) in modos.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _Modo(
                      modo: m,
                      marcado: m == atual,
                      onTap: () => Navigator.pop(ctx, m),
                    ),
                  ),
                ],
              ],
            ),
            if (!modos.contains(atual)) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, atual),
                child: Text(
                  'Ficar no layout ${atual.label}',
                  style: TextStyle(color: AppColors.dim),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Modo extends StatelessWidget {
  const _Modo({required this.modo, required this.marcado, required this.onTap});

  final HomeLayout modo;
  final bool marcado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: marcado,
    child: Material(
      color: AppColors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: marcado ? context.accent : Colors.transparent,
          width: 3,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
          child: Column(
            children: [
              SizedBox(
                height: 190,
                child: modo == HomeLayout.movimento
                    ? const _MiniCorpo()
                    : const _MiniCarrossel(),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (marcado) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 19,
                      color: context.accent,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      modo.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MiniCorpo extends StatelessWidget {
  const _MiniCorpo();

  @override
  Widget build(BuildContext context) => Laco(
    periodo: const Duration(seconds: 5),
    builder: (_, t) => Corpo(
      t: t,
      luzesEm: (t) => {
        for (final (i, m) in const [
          [Musculo.peitoral, Musculo.triceps],
          [Musculo.ombros, Musculo.biceps],
          [Musculo.quadriceps, Musculo.tibial],
        ].indexed)
          for (final x in m)
            x: (AppColors.corExercicio(i), .25 + .75 * onda(t, 1, i / 3)),
      },
    ),
  );
}

/// Os cartões que deslizam de lado, em miniatura.
class _MiniCarrossel extends StatelessWidget {
  const _MiniCarrossel();

  @override
  Widget build(BuildContext context) {
    Widget cartao(double alt, {bool centro = false}) => Container(
      height: alt,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lineStrong),
      ),
      child: centro
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.corExercicio(i),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: AppColors.lineStrong,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                Container(
                  height: 22,
                  decoration: BoxDecoration(
                    color: context.accent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ],
            )
          : null,
    );
    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(child: cartao(118)),
          const SizedBox(width: 6),
          Expanded(flex: 5, child: cartao(168, centro: true)),
          const SizedBox(width: 6),
          Expanded(child: cartao(118)),
        ],
      ),
    );
  }
}

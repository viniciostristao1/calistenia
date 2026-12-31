import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';

/// Card ainda NÃO possuído: de costas (surpresa).
class CardDeCostas extends StatelessWidget {
  const CardDeCostas({super.key});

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
class VerCardDialog extends StatelessWidget {
  const VerCardDialog({super.key, required this.card});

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

/// Revelação do card novo (comprado, ou de uma porta da Subida): ele vem DE COSTAS e VIRA (flip em Y).
class RevelarCardDialog extends StatefulWidget {
  const RevelarCardDialog({
    super.key,
    required this.id,
    this.titulo = 'Novo card!',
  });

  final String id;
  final String titulo;

  @override
  State<RevelarCardDialog> createState() => _RevelarState();
}

class _RevelarState extends State<RevelarCardDialog>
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
                child: Text(
                  widget.titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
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
                      : const CardDeCostas(),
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

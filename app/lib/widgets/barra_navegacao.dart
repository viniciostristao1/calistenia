import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Item da barra de baixo (ícone + rótulo).
class DestinoNavegacao {
  const DestinoNavegacao({
    required this.rotulo,
    required this.icone,
    required this.iconeSelecionado,
  });

  final String rotulo;
  final IconData icone;
  final IconData iconeSelecionado;
}

/// Barra de baixo (v0.125.0, escolha do dono entre os 7 layouts): só o item
/// aberto mostra o nome, dentro de uma pílula cheia na cor de destaque; os
/// outros ficam só com o ícone. Cores sempre da paleta atual ([AppColors]).
class BarraNavegacao extends StatelessWidget {
  const BarraNavegacao({
    super.key,
    required this.destinos,
    required this.selecionado,
    required this.onSelect,
  }) : assert(destinos.length > 0);

  final List<DestinoNavegacao> destinos;
  final int selecionado;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(
            children: [
              for (var i = 0; i < destinos.length; i++)
                // O aberto ocupa o que o texto pede; os outros dividem o resto
                // (área de toque larga, não só o ícone).
                if (i == selecionado)
                  _ItemNavegacao(
                    destino: destinos[i],
                    selecionado: true,
                    onTap: () => onSelect(i),
                  )
                else
                  Expanded(
                    child: _ItemNavegacao(
                      destino: destinos[i],
                      selecionado: false,
                      onTap: () => onSelect(i),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemNavegacao extends StatelessWidget {
  const _ItemNavegacao({
    required this.destino,
    required this.selecionado,
    required this.onTap,
  });

  final DestinoNavegacao destino;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Sem texto na tela, o nome continua no leitor de tela e no toque longo.
    return Semantics(
      button: true,
      selected: selecionado,
      label: selecionado ? null : destino.rotulo,
      child: Tooltip(
        message: destino.rotulo,
        excludeFromSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 47),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: selecionado ? context.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: selecionado ? MainAxisSize.min : MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selecionado ? destino.iconeSelecionado : destino.icone,
                  size: 22.5,
                  color: selecionado ? context.onAccent : AppColors.dim,
                ),
                if (selecionado) ...[
                  const SizedBox(width: 8),
                  Text(
                    destino.rotulo,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: context.onAccent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

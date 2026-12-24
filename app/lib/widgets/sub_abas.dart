import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Título grande das abas de baixo (Check-in, Progressão).
TextStyle get estiloTituloAba => TextStyle(
  fontFamily: AppColors.fonteTitulo,
  fontSize: 27,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.5,
);

/// Seletor de sub-abas (v0.125.0): trilho arredondado com a aba aberta cheia na
/// cor de destaque. Usado na Progressão, no Check-in e na folha de Medidas.
class SubAbas extends StatelessWidget {
  const SubAbas({
    super.key,
    required this.abas,
    required this.selecionado,
    required this.onSelect,
  });

  final List<String> abas;
  final int selecionado;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cartao,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (var i = 0; i < abas.length; i++)
              Expanded(
                child: _Aba(
                  label: abas[i],
                  ativo: i == selecionado,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Aba extends StatelessWidget {
  const _Aba({required this.label, required this.ativo, required this.onTap});

  final String label;
  final bool ativo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: ativo,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: ativo
                ? context.accent
                : context.accent.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(12),
          ),
          // Com letra grande, encolhe em vez de cortar ("Evoluç…").
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ativo ? context.onAccent : AppColors.dim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

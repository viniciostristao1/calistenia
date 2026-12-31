import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../util/subida.dart';

String diasTxt(int n) => n == 1 ? '1 dia' : '$n dias';

/// Quanto falta para o próximo baú: cinco degrauzinhos que vão acendendo.
class CartaoBau extends StatelessWidget {
  const CartaoBau({super.key, required this.subida, this.portas = 0});

  final Subida subida;

  /// Portas já alcançadas que esperam para abrir (aviso na última linha).
  final int portas;

  @override
  Widget build(BuildContext context) {
    final s = subida;
    final dias = s.diasParaBau;
    // No dia em que o baú abre, a barra fica cheia até o próximo degrau.
    final abriu = s.noBau == kDegrausPorBau && s.praticouHoje;
    final cheios = abriu ? kDegrausPorBau : s.noBau % kDegrausPorBau;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const CustomPaint(size: Size(46, 40), painter: _Bau()),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  abriu
                      ? 'Baú aberto! Mais um em ${diasTxt(dias)}'
                      : '${dias == 1 ? 'Falta' : 'Faltam'} ${diasTxt(dias)} '
                            'para o baú',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < kDegrausPorBau; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 9 + i * 3.5,
                          decoration: BoxDecoration(
                            color: i < cheios
                                ? context.accent
                                : AppColors.surface2,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (portas > 0) ...[
                  const SizedBox(height: 10),
                  Text(
                    portas == 1
                        ? 'Você tem 1 porta para abrir ›'
                        : 'Você tem $portas portas para abrir ›',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bau extends CustomPainter {
  const _Bau();

  @override
  void paint(Canvas canvas, Size size) {
    final e = size.width / 46;
    canvas.scale(e, size.height / 40);
    void ret(double x, double y, double w, double h, Color c, [double r = 0]) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          Paint()..color = c,
        );
    const madeira = Color(0xFFA85A1C), escura = Color(0xFF8A4614);
    const ouro = Color(0xFFF2B63A);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, 1, 46, 17),
        topLeft: const Radius.circular(9),
        topRight: const Radius.circular(9),
      ),
      Paint()..color = madeira,
    );
    ret(0, 18, 46, 21, escura, 3);
    ret(8, 1, 6, 38, ouro, 1);
    ret(32, 1, 6, 38, ouro, 1);
    ret(0, 16, 46, 4, ouro);
    ret(17.5, 12, 11, 13, const Color(0xFFFFD877), 2.5);
    ret(21.5, 16, 3, 5.5, escura, 1.5);
  }

  @override
  bool shouldRepaint(_Bau old) => false;
}

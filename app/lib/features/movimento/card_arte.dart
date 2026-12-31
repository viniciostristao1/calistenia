import 'package:flutter/material.dart';

import '../../util/cards_catalog.dart';

/// Onde fica a moldura dentro de cada imagem de `assets/cards/` (em frações): por fora
/// dela há um resto preto. Medido por programa (pixels vivos da borda).
const _molduras = <String, Rect>{
  'meta': Rect.fromLTRB(0.0217, 0.0145, 0.9721, 0.9873),
  'cuidado': Rect.fromLTRB(0.0127, 0.0145, 0.9777, 0.9891),
  'saude': Rect.fromLTRB(0.0158, 0.0145, 0.9779, 0.9873),
  'bem-estar': Rect.fromLTRB(0.0219, 0.0145, 0.9750, 0.9873),
  'vontade': Rect.fromLTRB(0.0158, 0.0111, 0.9779, 0.9944),
  'disciplina': Rect.fromLTRB(0.0159, 0.0128, 0.9746, 0.9872),
  'conquista': Rect.fromLTRB(0.0190, 0.0129, 0.9747, 0.9871),
  'beneficio': Rect.fromLTRB(0.0221, 0.0128, 0.9779, 0.9853),
  'equilibrio': Rect.fromLTRB(0.0222, 0.0095, 0.9746, 0.9905),
  'liberdade': Rect.fromLTRB(0.0129, 0.0057, 0.9773, 0.9943),
  'forca': Rect.fromLTRB(0.0192, 0.0076, 0.9744, 0.9905),
  'consistencia': Rect.fromLTRB(0.0163, 0.0076, 0.9805, 0.9943),
  'constancia': Rect.fromLTRB(0.0192, 0.0093, 0.9808, 0.9907),
  'evolucao': Rect.fromLTRB(0.0098, 0.0075, 0.9772, 0.9925),
  'progresso': Rect.fromLTRB(0.0192, 0.0074, 0.9776, 0.9907),
  'plano': Rect.fromLTRB(0.0130, 0.0075, 0.9739, 0.9925),
};

/// Altura do card para cada unidade de largura.
const double kCardAltura = 1.72;

/// O contorno do card: retângulo de cantos cortados, como a moldura da arte.
Path contornoCard(Rect r) {
  final q = r.width * .115;
  return Path()..addPolygon([
    Offset(r.left + q, r.top),
    Offset(r.right - q, r.top),
    Offset(r.right, r.top + q),
    Offset(r.right, r.bottom - q),
    Offset(r.right - q, r.bottom),
    Offset(r.left + q, r.bottom),
    Offset(r.left, r.bottom - q),
    Offset(r.left, r.top + q),
  ], true);
}

class _Contorno extends CustomClipper<Path> {
  const _Contorno();

  @override
  Path getClip(Size size) => contornoCard(Offset.zero & size);

  @override
  bool shouldReclip(_Contorno old) => false;
}

/// A arte de um card recortada na própria moldura. Com [sombra], só o vulto dele.
class CardArte extends StatelessWidget {
  const CardArte({super.key, required this.card, this.sombra = false});

  final CardMotivacao card;
  final bool sombra;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1 / kCardAltura,
    child: ClipPath(
      clipper: const _Contorno(),
      child: sombra
          ? Image.asset(
              'assets/cards/sombra/${card.id}.webp',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            )
          : LayoutBuilder(
              builder: (_, c) {
                final m = _molduras[card.id] ?? const Rect.fromLTWH(0, 0, 1, 1);
                final w = c.maxWidth / m.width, h = c.maxHeight / m.height;
                return Stack(
                  children: [
                    Positioned(
                      left: -m.left * w,
                      top: -m.top * h,
                      width: w,
                      height: h,
                      child: Image.asset(
                        card.asset,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ],
                );
              },
            ),
    ),
  );
}

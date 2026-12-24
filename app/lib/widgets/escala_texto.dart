import 'package:flutter/material.dart';

/// Letra de todo o app 5% menor (pedido do dono, 23/12/2026: a v0.125.0 tinha
/// subido quase tudo em 1 ponto). Fica num lugar só, em cima da letra que a
/// pessoa escolheu no celular; o cronômetro volta ao tamanho cheio com
/// [TamanhoCheio], porque é lido de longe.
const kEscalaTexto = 0.95;

@immutable
class _Reduzido extends TextScaler {
  const _Reduzido(this.original);

  /// A escala do sistema (nem sempre linear: no Android, letra grande cresce menos).
  final TextScaler original;

  @override
  double scale(double fontSize) => original.scale(fontSize) * kEscalaTexto;

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => original.textScaleFactor * kEscalaTexto;

  @override
  bool operator ==(Object other) =>
      other is _Reduzido && other.original == original;

  @override
  int get hashCode => Object.hash(_Reduzido, original);
}

/// Aplica [kEscalaTexto]; vai no `builder` do `MaterialApp`, para valer também
/// nas telas abertas por cima, folhas e diálogos.
class TextoReduzido extends StatelessWidget {
  const TextoReduzido({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: _Reduzido(MediaQuery.textScalerOf(context))),
    child: child,
  );
}

/// Desfaz o [TextoReduzido] dali para dentro.
class TamanhoCheio extends StatelessWidget {
  const TamanhoCheio({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context);
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: escala is _Reduzido ? escala.original : escala),
      child: child,
    );
  }
}

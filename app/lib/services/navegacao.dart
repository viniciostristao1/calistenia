import 'package:flutter/foundation.dart';

/// Deep-links de navegação (ValueNotifier simples, sem depender da versão do
/// Riverpod para StateProvider).

/// Qual aba da barra inferior abrir (0=Treinos, 1=Check-in, 2=Progressão).
/// O `RootScreen` escuta e troca a aba; depois volta a null.
final abaSolicitada = ValueNotifier<int?>(null);

/// Sub-abas da Progressão, na ordem da tela.
enum VistaProgressao {
  subida('Subida'),
  evolucao('Evolução'),
  rating('Rating'),
  cards('Cards'),
  coach('Coach');

  const VistaProgressao(this.rotulo);
  final String rotulo;
}

/// Qual sub-aba da Progressão abrir. A `ProgressaoScreen` escuta e troca; depois
/// volta a null.
final progressaoVistaInicial = ValueNotifier<VistaProgressao?>(null);

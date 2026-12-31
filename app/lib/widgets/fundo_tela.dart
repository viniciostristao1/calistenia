import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Desenho motivacional de cada aba (escolha do dono, 24/12/2026): a estrada em
/// Treinos, o farol no Check-in e a escadaria na Progressão. O cronômetro não usa:
/// lá valem as fotos do exercício.
enum CenaTela { treinos, checkin, progressao }

/// Põe a cena atrás de [child]: escura no Âmbar, clara no Colheita. A cena fica
/// presa embaixo (o céu de cima é liso, atrás do título) e, só daqui para dentro,
/// o fundo da tela e do topo some e os cartões deixam passar um pouco do desenho.
class FundoTela extends StatelessWidget {
  const FundoTela({
    super.key,
    required this.cena,
    required this.child,
    this.fundo,
  });

  final CenaTela cena;
  final Widget child;

  /// Desenho vivo no lugar da imagem da [cena] (a escadaria da Subida).
  final Widget? fundo;

  static String asset(CenaTela cena, Brightness brilho) =>
      'assets/telas/${cena.name}_${brilho == Brightness.light ? 'dia' : 'noite'}.webp';

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child:
              fundo ??
              ExcludeSemantics(
                child: Image.asset(
                  asset(cena, tema.brightness),
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                  gaplessPlayback: true, // troca de tema sem piscar
                ),
              ),
        ),
        Theme(
          data: tema.copyWith(
            scaffoldBackgroundColor: Colors.transparent,
            appBarTheme: tema.appBarTheme.copyWith(
              backgroundColor: Colors.transparent,
            ),
            cardTheme: tema.cardTheme.copyWith(color: AppColors.cartao),
          ),
          child: child,
        ),
      ],
    );
  }
}

/// Texto solto (fora de cartão) em tela com desenho: um respiro na cor do fundo
/// para continuar legível quando a cena passa por trás.
class SobreDesenho extends StatelessWidget {
  const SobreDesenho({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      // Pelo Theme (e não por AppColors.bg) para repintar na troca de tema mesmo
      // dentro de um widget const.
      color: Theme.of(context).brightness == Brightness.light
          ? AppColors.fundoDoTema(TemaApp.colheita).withValues(alpha: .82)
          : AppColors.fundoDoTema(TemaApp.ambar).withValues(alpha: .82),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: child,
    ),
  );
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'cena_subida.dart';

/// Tela cheia com a escadaria: [topo] no céu, a pessoa na escada e o [painel] (cartões
/// e botões) embaixo. Usada no fim do treino e na volta. Em tela baixa, rola.
class TelaSubida extends StatelessWidget {
  const TelaSubida({
    super.key,
    required this.degrau,
    this.de,
    required this.topo,
    required this.painel,
    this.centralizar = true,
  });

  final int degrau;
  final int? de;
  final List<Widget> topo;
  final List<Widget> painel;
  final bool centralizar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CenaSubida(degrau: degrau, de: de),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 40,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.bg.withValues(alpha: 0),
                                  AppColors.bg,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          // Embaixo sobra o lugar da escada e da porta.
                          padding: EdgeInsets.fromLTRB(
                            24,
                            MediaQuery.paddingOf(context).top + 28,
                            24,
                            290,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: centralizar
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.start,
                              children: topo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: painel,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:calistenia/widgets/escala_texto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Letra do app 5% menor, por cima da escolhida no celular; cronômetro cheio.
  for (final celular in [1.0, 1.3]) {
    testWidgets('app reduzido e cronômetro cheio (letra $celular)', (t) async {
      late double tela, folha, cronometro;
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(celular)),
          child: MaterialApp(
            builder: (_, filho) => TextoReduzido(child: filho!),
            home: Builder(
              builder: (c) {
                tela = MediaQuery.textScalerOf(c).scale(20);
                return TamanhoCheio(
                  child: Builder(
                    builder: (d) {
                      cronometro = MediaQuery.textScalerOf(d).scale(20);
                      return TextButton(
                        onPressed: () => showDialog<void>(
                          context: c,
                          builder: (e) {
                            folha = MediaQuery.textScalerOf(e).scale(20);
                            return const SizedBox();
                          },
                        ),
                        child: const Text('abrir'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
      await t.tap(find.text('abrir'));
      await t.pump();
      expect(tela, closeTo(20 * celular * kEscalaTexto, .001));
      expect(folha, closeTo(20 * celular * kEscalaTexto, .001));
      expect(cronometro, closeTo(20 * celular, .001));
    });
  }
}

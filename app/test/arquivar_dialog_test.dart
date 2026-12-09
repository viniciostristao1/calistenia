import 'package:calistenia/util/arquivamento.dart';
import 'package:calistenia/widgets/arquivar_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Diálogo de arquivar (editor do treino e Progressão): confirma, oferece o motivo
/// opcional e cabe numa tela pequena (360×640 dp) — overflow derruba o teste.
void main() {
  const naoRespondeu = '<não respondeu>';
  // Toque que não acerta o alvo vira FALHA (senão passa em silêncio — foi assim
  // que a 1ª versão deste teste "tocava" num chip fora da área visível).
  WidgetController.hitTestWarningShouldBeFatal = true;

  /// Na fonte de teste (cada letra = um quadrado) o diálogo fica mais alto que a
  /// tela: o conteúdo ROLA (como num celular com fonte grande). Rola até o alvo.
  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(texto));
    await tester.pumpAndSettle();
  }

  Future<String? Function()> abrir(WidgetTester tester, String nome) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    String? resultado = naoRespondeu;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => Center(
              child: ElevatedButton(
                onPressed: () async =>
                    resultado = await confirmarArquivamento(c, nome),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Arquivar exercício?'), findsOneWidget);
    return () => resultado;
  }

  testWidgets('escolher um motivo e arquivar devolve o motivo', (tester) async {
    final resultado = await abrir(tester, 'Flexão diamante com pausa');
    for (final m in motivosArquivo) {
      expect(find.text(m), findsOneWidget);
    }
    await tocar(tester, 'Lesão ou dor');
    await tocar(tester, 'Arquivar');
    expect(resultado(), 'Lesão ou dor');
  });

  testWidgets('trocar de motivo fica com o último', (tester) async {
    final resultado = await abrir(tester, 'Flexão');
    await tocar(tester, 'Lesão ou dor');
    await tocar(tester, 'Sem equipamento');
    await tocar(tester, 'Arquivar');
    expect(resultado(), 'Sem equipamento');
  });

  testWidgets('sem motivo (ou desmarcado) arquiva com motivo vazio', (tester) async {
    final resultado = await abrir(tester, 'Flexão');
    await tocar(tester, 'Outro');
    await tocar(tester, 'Outro'); // desmarca
    await tocar(tester, 'Arquivar');
    expect(resultado(), '');
  });

  testWidgets('cancelar não arquiva', (tester) async {
    final resultado = await abrir(tester, 'Flexão');
    await tocar(tester, 'Lesão ou dor');
    await tocar(tester, 'Cancelar');
    expect(resultado(), isNull);
    expect(find.text('Arquivar exercício?'), findsNothing);
  });
}

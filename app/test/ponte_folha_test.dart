import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:calistenia/services/drive_resumo_service.dart';
import 'package:calistenia/services/medidas_repository.dart';
import 'package:calistenia/util/versao.dart';
import 'package:calistenia/widgets/medidas_bloco.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ponte de ponta a ponta na folha de Medidas, com um servidor falso: o ⟳ aplica
/// o pedido do chat e deixa o `treinos.md` marcado para ser refeito.
class _Cabecalhos extends Fake implements HttpHeaders {
  final Map<String, Object> m;
  _Cabecalhos(this.m);
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) => m[name] = value;
  @override
  set contentType(ContentType? c) {}
}

class _Resposta extends Stream<List<int>> implements HttpClientResponse {
  final String txt;
  _Resposta(this.txt);
  @override
  int get statusCode => 200;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(utf8.encode(txt)).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Pedido extends Fake implements HttpClientRequest {
  final String resposta;
  @override
  final HttpHeaders headers;
  _Pedido(this.resposta, Map<String, Object> cab) : headers = _Cabecalhos(cab);
  @override
  void add(List<int> data) {}
  @override
  Future<HttpClientResponse> close() async => _Resposta(resposta);
}

class _Cliente extends Fake implements HttpClient {
  final String pendentes;
  final Map<String, Object> cab;
  _Cliente(this.pendentes, this.cab);
  @override
  set connectionTimeout(Duration? d) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Pedido(pendentes, cab);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _Pedido('{"ok":true}', cab);
  @override
  void close({bool force = false}) {}
}

class _Rede extends HttpOverrides {
  final HttpClient cliente;
  _Rede(this.cliente);
  @override
  HttpClient createHttpClient(SecurityContext? context) => cliente;
}

Future<({SharedPreferences p, Map<String, Object> cab})> _tocarAtualizar(WidgetTester t, Object pendentes) async {
  SharedPreferences.setMockInitialValues({
    'idioma_v1': jsonEncode({'codigo': 'pt'}),
    'ponte_codigo_v1': 'https://exemplo.test/calis|chave',
  });
  final cab = <String, Object>{};
  final antes = HttpOverrides.current;
  HttpOverrides.global = _Rede(_Cliente(jsonEncode(pendentes), cab));
  addTearDown(() => HttpOverrides.global = antes);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: Builder(builder: (c) => ElevatedButton(onPressed: () => abrirMedidas(c), child: const Text('abrir'))),
      ),
    ),
  ));
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Atualizar com o chat'));
  await t.pumpAndSettle();
  return (p: await SharedPreferences.getInstance(), cab: cab);
}

void main() {
  testWidgets('medida do chat é gravada e marca o treinos.md para refazer', (t) async {
    final r = await _tocarAtualizar(t, {
      'cmds': [
        {'id': 'abc123', 'op': 'med_add', 'data': '2026-12-01', 'peso': 80}
      ]
    });
    expect(r.p.getString(chaveMedidas), contains('ponte-abc123'));
    expect(r.p.getBool(chaveDriveResumoMedidasPendente), isTrue);
    expect(r.cab['X-App-Versao'], kVersao);
    expect(find.textContaining('1 alteração'), findsOneWidget);
  });

  testWidgets('sem mudança não mexe no treinos.md; pedido retido avisa', (t) async {
    final r = await _tocarAtualizar(t, {'cmds': [], 'retidos': 1, 'precisa': '9.0.0'});
    expect(r.p.getBool(chaveDriveResumoMedidasPendente), isNull);
    expect(find.textContaining('espera a versão 9.0.0'), findsOneWidget);
  });
}

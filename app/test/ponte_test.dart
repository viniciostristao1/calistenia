import 'package:calistenia/models/medida.dart';
import 'package:calistenia/services/ponte.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hoje = DateTime(2026, 12, 21);
  Map<String, dynamic> add(Map<String, dynamic> extra, {String id = 'a1b2c3d4e5f6'}) =>
      {'op': 'med_add', 'id': id, 'data': '2026-12-20', ...extra};

  test('add: lança peso e medidas; repetir o mesmo comando não duplica', () {
    final l = <Medida>[];
    final r = aplicarComandoCalis(l, add({'peso': 80.5, 'cintura': '90,5'}), hoje: hoje);
    expect(r.ok, isTrue, reason: r.msg);
    expect(l.single.peso, 80.5);
    expect(l.single.cintura, 90.5);
    expect(l.single.data, DateTime(2026, 12, 20));
    final r2 = aplicarComandoCalis(l, add({'peso': 80.5}), hoje: hoje);
    expect(r2.ok, isTrue);
    expect(l.length, 1);
  });

  test('add: recusa vazio, data futura, número inválido e valor absurdo', () {
    final l = <Medida>[];
    expect(aplicarComandoCalis(l, add({}), hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, {...add({'peso': 80}), 'data': '2027-03-01'}, hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, add({'peso': 'abc'}), hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, add({'peso': 8}), hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, add({'coxa': 900}), hoje: hoje).ok, isFalse);
    expect(l, isEmpty);
  });

  test('edit: muda um campo, apaga outro com vazio, mantém o resto; por ref', () {
    final l = <Medida>[Medida(id: 'x-abcdef', data: DateTime(2026, 12, 1), peso: 80, cintura: 90, coxa: 55)];
    final r = aplicarComandoCalis(l, {
      'op': 'med_edit', 'id': 'e1', 'alvo': 'abcdef',
      'novo': {'peso': 79.2, 'cintura': ''},
    }, hoje: hoje);
    expect(r.ok, isTrue, reason: r.msg);
    expect(l.single.peso, 79.2);
    expect(l.single.cintura, isNull);
    expect(l.single.coxa, 55);
    expect(l.single.id, 'x-abcdef');
  });

  test('edit: não deixa a medição vazia; campo e ref inválidos falham sem mexer', () {
    final l = <Medida>[Medida(id: 'x-abcdef', data: DateTime(2026, 12, 1), peso: 80)];
    expect(aplicarComandoCalis(l, {'op': 'med_edit', 'alvo': 'abcdef', 'novo': {'peso': ''}}, hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, {'op': 'med_edit', 'alvo': 'abcdef', 'novo': {'gordura': 10}}, hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, {'op': 'med_edit', 'alvo': 'zzzzzz', 'novo': {'peso': 70}}, hoje: hoje).ok, isFalse);
    expect(l.single.peso, 80);
  });

  test('del: apaga por ref; ref ambígua ou ausente falha', () {
    final l = <Medida>[
      Medida(id: 'a-111111', data: DateTime(2026, 12, 1), peso: 80),
      Medida(id: 'b-222222', data: DateTime(2026, 12, 2), peso: 79),
    ];
    expect(aplicarComandoCalis(l, {'op': 'med_del', 'alvo': '999999'}, hoje: hoje).ok, isFalse);
    expect(aplicarComandoCalis(l, {'op': 'med_del', 'alvo': '111111'}, hoje: hoje).ok, isTrue);
    expect(l.single.id, 'b-222222');
  });

  test('comando desconhecido e código de conexão', () {
    expect(aplicarComandoCalis([], {'op': 'xx'}, hoje: hoje).ok, isFalse);
    expect(lerCodigo('https://exemplo.test/calis|chave')?.token, 'chave');
    expect(lerCodigo('http://exemplo.test|chave'), isNull);
    expect(lerCodigo('sem-barra'), isNull);
    expect(lerCodigo(null), isNull);
  });

  test('foto para o chat traz ref e data em AAAA-MM-DD', () {
    final f = fotoParaChat([Medida(id: 'a-111111', data: DateTime(2026, 3, 5), peso: 70)]);
    final m = (f['medidas'] as List).single as Map;
    expect(m['ref'], '111111');
    expect(m['data'], '2026-03-05');
    expect(m['peso'], 70);
  });

  test('aviso de pedidos retidos por versão', () {
    expect(avisoRetidos({'cmds': []}), isNull); // servidor antigo
    expect(avisoRetidos({'retidos': 0, 'precisa': ''}), isNull);
    expect(avisoRetidos({'retidos': 2, 'precisa': '0.130.0'}), startsWith('2 pedidos do chat esperam a versão 0.130.0'));
  });
}

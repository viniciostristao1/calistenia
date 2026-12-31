import 'dart:convert';

import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/registro_progressao.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/moedas_repository.dart';
import 'package:calistenia/services/passo_repository.dart';
import 'package:calistenia/services/treinos_repository.dart';
import 'package:calistenia/util/passo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Exercicio _ex(String nome, {int reps = 12, int seg = 3, double kg = 0}) =>
    Exercicio(nome: nome, repeticoes: reps, execucaoSeg: seg, pesoKg: kg);

RegistroProgressao _reg(String nome, int reps, double kg, int dia) =>
    RegistroProgressao(
      exercicio: nome,
      valor: reps,
      peso: kg,
      data: DateTime(2026, 12, dia),
    );

void main() {
  test('as saídas seguem o tipo do exercício', () {
    expect(saidasDe(_ex('Rosca')), [Saida.rep, Saida.lento, Saida.carga]);
    expect(saidasDe(_ex('Prancha', reps: 1, seg: 45)), [
      Saida.tempo,
      Saida.carga,
    ]);
    expect(saidasDe(_ex('Livre', seg: 0)), [Saida.carga]);
  });

  test('com muitas repetições, a sugestão deixa de ser mais uma', () {
    expect(saidaSugerida(_ex('Rosca', kg: 10)), Saida.rep);
    expect(saidaSugerida(_ex('Rosca', reps: 23, kg: 10)), Saida.carga);
    expect(saidaSugerida(_ex('Agachamento', reps: 25)), Saida.lento);
    expect(saidaSugerida(_ex('Prancha', reps: 1, seg: 45)), Saida.tempo);
  });

  test('cada saída muda uma coisa só, e volta', () {
    final e = _ex('Rosca', kg: 10);
    final t = Treino(nome: 'Braço', exercicios: [e, _ex('Flexão')]);
    for (final s in saidasDe(e)) {
      final p = Passo.de(e, s);
      final novo = p.aplicar(t);
      final n = novo.exercicios.first;
      expect(
        (n.repeticoes, n.execucaoSeg, n.pesoKg),
        switch (s) {
          Saida.rep => (13, 3, 10.0),
          Saida.lento => (12, 4, 10.0),
          _ => (12, 3, 11.0),
        },
      );
      expect(novo.exercicios.last.repeticoes, 12);
      expect(e.repeticoes, 12, reason: 'o treino original não muda');
      expect(p.dado(n), isTrue);
      expect(p.serve(n), isFalse, reason: 'não aplica duas vezes');
      final volta = p.voltar(novo).exercicios.first;
      expect((volta.repeticoes, volta.execucaoSeg, volta.pesoKg), (12, 3, 10));
    }
    expect(Passo.de(_ex('Bike', reps: 1, seg: 600), Saida.tempo).proximo, 660);
  });

  test('os degraus de antes: só o registrado, com a mesma carga', () {
    final regs = [
      _reg('Rosca', 27, 0, 1), // sem carga: outra escada
      _reg('Rosca', 7, 10, 2),
      _reg('rosca ', 8, 10, 3),
      _reg('Rosca', 9, 10, 4),
      _reg('Rosca', 9, 10, 5),
      _reg('Rosca', 11, 10, 6),
      _reg('Rosca', 12, 10, 7),
    ];
    final e = _ex('Rosca', kg: 10);
    expect(degrausAntes(Passo.de(e, Saida.rep), regs), [8, 9, 11]);
    expect(degrausAntes(Passo.de(e, Saida.carga), regs), isEmpty);
    expect(degrausAntes(Passo.de(e, Saida.lento), regs), isEmpty);
  });

  test('a fila: hoje primeiro e, no mesmo dia, o mais parado', () {
    final treinos = [
      Treino(nome: 'A', dias: [2], exercicios: [_ex('Rosca', reps: 8)]),
      Treino(nome: 'B', dias: [3], exercicios: [_ex('Flexão'), _ex('Rosca')]),
      Treino(nome: 'C', exercicios: [_ex('Barra')]),
    ];
    final regs = [_reg('Flexão', 12, 0, 20), _reg('Rosca', 12, 0, 5)];
    List<(String, int?)> fila(Set<String> feitos) => [
      for (final c in candidatos(treinos, regs, hoje: 3, feitosHoje: feitos))
        (c.exercicio.nome, c.em),
    ];
    expect(fila({}), [('Rosca', 0), ('Flexão', 0), ('Barra', null)]);
    // Feito hoje: volta a contar no próximo dia dele.
    expect(fila({'rosca'}), [('Flexão', 0), ('Rosca', 6), ('Barra', null)]);
  });

  test('vencer paga uma vez, muda o plano e fica para mostrar', () async {
    final e = _ex('Rosca', kg: 10);
    SharedPreferences.setMockInitialValues({
      'moedas_v1': 20,
      chaveTreinos: jsonEncode([
        Treino(id: 'a', nome: 'A', exercicios: [e]).toJson(),
        Treino(
          id: 'b',
          nome: 'B',
          exercicios: [_ex('Rosca', reps: 8, kg: 10)],
        ).toJson(),
      ]),
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final p = Passo.de(e, Saida.rep);
    final passos = c.read(passoProvider.notifier);
    expect(await passos.vencer(p), 0, reason: 'não estava combinado');
    await passos.combinar(p);
    // Fechou e abriu o app: continua combinado.
    c.invalidate(passoProvider);
    expect((await c.read(passoProvider.future)).combinado, p);
    expect(await c.read(passoProvider.notifier).vencer(p), kMoedasPasso);
    expect(await c.read(passoProvider.notifier).vencer(p), 0);
    expect(await c.read(moedasProvider.future), 20 + kMoedasPasso);
    final treinos = await c.read(treinosProvider.future);
    expect([for (final t in treinos) t.exercicios.first.repeticoes], [13, 8]);
    final estado = await c.read(passoProvider.future);
    expect((estado.combinado, estado.vencido), (null, p));
    await c.read(passoProvider.notifier).visto();
    expect((await c.read(passoProvider.future)).vencido, isNull);
  });
}

import 'dart:convert';

import 'package:calistenia/models/checkin.dart';
import 'package:calistenia/models/conclusao.dart';
import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/cards_repository.dart';
import 'package:calistenia/services/checkin_repository.dart';
import 'package:calistenia/services/conclusao_repository.dart';
import 'package:calistenia/services/moedas_repository.dart';
import 'package:calistenia/services/subida_repository.dart';
import 'package:calistenia/util/gamificacao.dart';
import 'package:calistenia/util/subida.dart';
import 'package:calistenia/util/treino_leve.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Conclusao _c(DateTime d, {bool completo = true}) =>
    Conclusao(data: d, treinoId: 't', treino: 't', completo: completo);

Treino _todoDia() => Treino(
  nome: 't',
  dias: const [0, 1, 2, 3, 4, 5, 6],
  exercicios: [Exercicio(nome: 'A')],
);

void main() {
  // Depois do começo da volta em dobro.
  final hoje = DateTime(2027, 3, 18, 7, 30); // quinta
  DateTime d(int atras) => DateTime(2027, 3, 18 - atras, 19);

  group('degraus', () {
    test('um por dia praticado: completo, tentativa ou só check-in', () {
      final s = calcularSubida(
        [_c(d(0)), _c(d(0)), _c(d(1), completo: false)],
        [d(0), d(2)],
        hoje: hoje,
      );
      expect(s.degraus, 3);
      expect(s.praticouHoje, isTrue);
      expect(s.valeHoje, 0);
      expect(s.desde, DateTime.utc(2027, 3, 16));
    });

    test('a volta depois de 2 dias parado vale 2; de 1 dia, vale 1', () {
      final volta = calcularSubida([_c(d(3))], const [], hoje: hoje);
      expect(volta.volta, isTrue);
      expect(volta.valeHoje, 2);
      expect(
        calcularSubida([_c(d(3)), _c(d(0))], const [], hoje: hoje).degraus,
        3,
      );
      final umDia = calcularSubida([_c(d(2))], const [], hoje: hoje);
      expect(umDia.volta, isFalse);
      expect(umDia.valeHoje, 1);
    });

    test('parar de propósito nunca rende mais do que praticar', () {
      int total(bool Function(int) treina) => calcularSubida(
        [
          for (var k = 0; k < 60; k++)
            if (treina(k)) _c(d(k)),
        ],
        const [],
        hoje: hoje,
      ).degraus;
      final todoDia = total((_) => true);
      for (var intervalo = 2; intervalo <= 10; intervalo++) {
        expect(total((k) => k % intervalo == 0), lessThan(todoDia));
      }
    });

    test('preencher um dia no meio nunca diminui', () {
      final base = [_c(d(9)), _c(d(4)), _c(d(0))];
      final antes = calcularSubida(base, const [], hoje: hoje).degraus;
      for (var k = 1; k < 9; k++) {
        expect(
          calcularSubida([...base, _c(d(k))], const [], hoje: hoje).degraus,
          greaterThanOrEqualTo(antes),
        );
      }
    });

    test('histórico anterior à regra conta 1 por dia, sem dobrar', () {
      final s = calcularSubida(
        [_c(DateTime(2026, 7, 4)), _c(DateTime(2026, 8, 20))],
        const [],
        hoje: DateTime(2026, 8, 20),
      );
      expect(s.degraus, 2);
    });

    test('dia no futuro não conta; sem nada, começa do zero', () {
      expect(calcularSubida([_c(d(-1))], const [], hoje: hoje).degraus, 0);
      final zero = calcularSubida(const [], const [], hoje: hoje);
      expect((zero.noTrecho, zero.noBau, zero.faltamBau), (0, 0, 5));
      expect(zero.volta, isFalse);
    });
  });

  test('baú a cada 5; a escada recomeça a cada 25', () {
    Subida s(int n, {bool volta = false}) =>
        Subida(degraus: n, desde: null, praticouHoje: false, volta: volta);
    expect((s(4).bausAbertos, s(4).faltamBau), (0, 1));
    expect((s(5).bausAbertos, s(5).noBau, s(5).faltamBau), (1, 5, 5));
    expect((s(25).noTrecho, s(26).noTrecho, s(143).noTrecho), (25, 1, 18));
    // Na volta, o primeiro dia vale 2: chega um dia antes.
    expect(s(3, volta: true).diasParaBau, 1);
    expect(s(4, volta: true).diasParaBau, 1);
    expect(s(1, volta: true).diasParaBau, 3);
  });

  group('folgas da chama', () {
    Corrente corrente(Set<int> faltas, {int n = 14, List<Conclusao>? extra}) {
      final concs = [
        for (var k = 0; k < n; k++)
          if (!faltas.contains(k)) _c(d(k)),
        ...?extra,
      ];
      return calcularCorrente(concs, [_todoDia()], hoje: hoje);
    }

    test('2 faltas na semana não apagam; a 3ª apaga', () {
      // Semana de 8 a 14/03: d(4) = domingo … d(10) = segunda.
      final duas = corrente({5, 7});
      expect(duas.atual, 12);
      expect(duas.folgas, hasLength(2));
      expect(duas.quebra, isNull);
      final tres = corrente({5, 7, 9});
      expect(tres.atual, 5); // d(4) a d(0)
      expect(tres.quebra, DateTime(2027, 3, 13)); // d(5): a 3ª da semana
      expect(tres.recorde, 6);
    });

    test('a segunda-feira renova as folgas', () {
      // Domingo e sábado; segunda e terça: duas em cada semana.
      final c = corrente({4, 5, 2, 3});
      expect(c.atual, 10);
      expect(folgasLivres(c, hoje: hoje), 0);
      expect(folgasLivres(corrente({4, 5}), hoje: hoje), 2);
    });

    test('tentativa não soma, não apaga e não gasta folga', () {
      final c = corrente({1}, extra: [_c(d(1), completo: false)]);
      expect(c.atual, 13);
      expect(c.folgas, isEmpty);
    });

    test('hoje ainda pendente não gasta folga', () {
      expect(corrente({0}).folgas, isEmpty);
    });
  });

  group('a luz da foto do mês', () {
    test('o mês inteiro acende com 2 folgas por semana', () {
      final todos = {0, 1, 2, 3, 4, 5, 6};
      expect(metaDoMes(DateTime(2026, 12), todos), 22);
      expect(metaDoMes(DateTime(2027, 2), todos), 20);
      // Sem plano, vale a mesma conta.
      expect(metaDoMes(DateTime(2026, 12), const {}), 22);
    });

    test('quem treina 3 vezes por semana também acende tudo', () {
      // Dezembro de 2026: 4 segundas, 5 quartas e 4 sextas.
      expect(metaDoMes(DateTime(2026, 12), {0, 2, 4}), 13);
    });

    test('dia completo é o que soma na chama', () {
      Conclusao c(int d, bool completo) => Conclusao(
        treinoId: 't',
        treino: 'T',
        data: DateTime(2026, 12, d, 9),
        completo: completo,
      );
      final dias = {for (var d = 1; d <= 3; d++) DateTime(2026, 12, d)};
      expect(
        diasCompletos([c(1, true), c(2, false), c(4, true)], dias),
        {DateTime(2026, 12, 1)},
      );
    });
  });

  group('treino leve', () {
    Treino leve(Exercicio e) =>
        treinoLeve(Treino(id: 'x', nome: 'T', dias: [0], exercicios: [e]));

    test('1 série, com o descanso da última, e o original intacto', () {
      final e = Exercicio(
        nome: 'A',
        series: 3,
        repeticoes: 12,
        descansos: [60, 60, 120],
      );
      final t = Treino(id: 'x', nome: 'T', dias: [0], exercicios: [e]);
      final l = treinoLeve(t);
      expect((l.id, l.nome), ('x', 'T'));
      expect(l.exercicios.single.series, 1);
      expect(l.exercicios.single.repeticoes, 12);
      expect(l.exercicios.single.descansoAposSerie(1), 120);
      expect(l.duracaoTotalSeg, lessThan(t.duracaoTotalSeg));
      expect(e.series, 3);
      expect(e.descansos, [60, 60, 120]);
    });

    test('o que já é 1 série cai pela metade', () {
      expect(
        leve(
          Exercicio(nome: 'A', series: 1, repeticoes: 9),
        ).exercicios.single.repeticoes,
        5,
      );
      expect(
        leve(
          Exercicio(nome: 'P', series: 1, repeticoes: 1, execucaoSeg: 45),
        ).exercicios.single.execucaoSeg,
        23,
      );
    });
  });

  group('prêmios', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final agora = DateTime.now();
    DateTime a(int k) => DateTime(agora.year, agora.month, agora.day - k, 12);

    Future<ProviderContainer> caixa(
      int dias, {
      Map<String, Object> extra = const {},
    }) async {
      SharedPreferences.setMockInitialValues({
        chaveConclusao: jsonEncode([
          for (var k = 1; k <= dias; k++) _c(a(k)).toJson(),
        ]),
        ...extra,
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      return c;
    }

    Subida s(int degraus) =>
        Subida(degraus: degraus, desde: null, praticouHoje: true, volta: false);

    test('1º uso: os baús antigos não pagam', () async {
      final c = await caixa(60);
      expect(await c.read(bausProvider.future), 12);
      expect(await c.read(bausProvider.notifier).receber(s(61)), 0);
    });

    test('o baú paga uma vez só, e não sai mais card de graça', () async {
      final c = await caixa(24);
      final cards = await c.read(cardsProvider.future);
      final n = c.read(bausProvider.notifier);
      expect(await n.receber(s(25)), kMoedasPorBau);
      expect(await n.receber(s(25)), 0);
      expect(await c.read(moedasProvider.future), kMoedasPorBau);
      expect(c.read(cardsProvider).value, cards);
    });

    test('quem já abriu portas não perde o registro nem os cards', () async {
      final c = await caixa(
        30,
        extra: {
          chaveSubidaPremios: jsonEncode({
            'baus': 5,
            'portas': ['meta'],
          }),
          'cards_v1': jsonEncode(['meta']),
        },
      );
      expect(await c.read(bausProvider.notifier).receber(s(30)), kMoedasPorBau);
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(chaveSubidaPremios)!), {
        'baus': 6,
        'portas': ['meta'],
      });
      expect(await c.read(cardsProvider.future), ['meta']);
    });

    test('a festa do dia acontece uma vez', () async {
      await caixa(0);
      expect(await primeiraVezNoDia(chaveDegrauVisto), isTrue);
      expect(await primeiraVezNoDia(chaveDegrauVisto), isFalse);
      expect(await primeiraVezNoDia(chaveVoltaVista), isTrue);
    });

    test('check-in avulso também vira degrau', () async {
      final c = await caixa(
        1,
        extra: {
          chaveCheckin: jsonEncode([
            CheckIn(data: a(0), exercicio: 'A', corIndex: 0).toJson(),
          ]),
        },
      );
      await c.read(conclusaoProvider.future);
      await c.read(checkinProvider.future);
      expect(c.read(subidaProvider)!.degraus, 2);
    });
  });
}

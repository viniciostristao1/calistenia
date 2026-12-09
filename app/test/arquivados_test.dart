import 'dart:convert';

import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/arquivados_repository.dart';
import 'package:calistenia/services/treinos_repository.dart';
import 'package:calistenia/util/arquivamento.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Arquivar / desarquivar. Promessa ao usuário: o arquivado sai dos treinos (fora
/// do cronômetro e do check-in), o histórico fica, e desarquivar devolve o
/// exercício EXATAMENTE como estava — mesmos treinos, mesma posição, mesma
/// configuração. Nada do que já está gravado (4 formatos) pode se perder.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Exercicio flexao({String id = 'e1', int series = 4}) => Exercicio(
    id: id,
    nome: 'Flexão',
    series: series,
    repeticoes: 12,
    preparacaoSeg: 5,
    execucaoSeg: 2,
    descansoSeg: 90,
    pesoKg: 5,
  );

  List<String> nomes(Treino t) => [for (final e in t.exercicios) e.nome];

  group('ArquivadoRec.fromJson — os 4 formatos já gravados', () {
    test('1) só o nome (v0.108.1) → sem configuração e sem origem', () {
      final r = ArquivadoRec.fromJson('Burpee');
      expect(r.nome, 'Burpee');
      expect(r.temConfiguracao, isFalse);
      expect(r.origensEfetivas, isEmpty);
    });

    test('2) definição solta (até v0.121.1) → configuração preservada', () {
      final r = ArquivadoRec.fromJson(flexao().toJson());
      expect(r.nome, 'Flexão');
      expect(r.def?.series, 4);
      expect(r.def?.pesoKg, 5);
      expect(r.origensEfetivas, isEmpty, reason: 'não sabia de que treino veio');
    });

    test('3) {nome, def, treinoId} (v0.121.2/3) → 1 origem, sem posição', () {
      final r = ArquivadoRec.fromJson({
        'nome': 'Flexão',
        'def': flexao().toJson(),
        'treinoId': 't1',
      });
      expect(r.origensEfetivas.single.treinoId, 't1');
      expect(r.origensEfetivas.single.indice, isNull);
      expect(r.origensEfetivas.single.def.descansoSeg, 90);
    });

    test('4) formato atual: ida e volta preserva origens, motivo e data', () {
      final desde = DateTime(2026, 12, 9, 10, 30);
      final original = ArquivadoRec.novo(
        'Flexão',
        [
          OrigemArquivo(treinoId: 't1', indice: 1, def: flexao()),
          OrigemArquivo(treinoId: 't2', indice: 0, def: flexao(id: 'e2', series: 2)),
        ],
        motivo: 'Lesão ou dor',
        desde: desde,
      );
      final volta = ArquivadoRec.fromJson(jsonDecode(jsonEncode(original.toJson())));
      expect(volta.nome, 'Flexão');
      expect(volta.motivo, 'Lesão ou dor');
      expect(volta.desde, desde);
      expect([for (final o in volta.origens) '${o.treinoId}@${o.indice}'], [
        't1@1',
        't2@0',
      ]);
      expect(volta.origens[1].def.series, 2);
      // Compatível com quem só conhece o formato 3 (v0.121.3 em outro aparelho).
      expect(volta.def?.id, 'e1');
      expect(volta.treinoId, 't1');
    });

    test('4) sem configuração: recoloca com valores padrão e o MESMO nome', () {
      final r = ArquivadoRec.fromJson(
        jsonDecode(jsonEncode(ArquivadoRec.novo('Prancha', const []).toJson())),
      );
      expect(r.temConfiguracao, isFalse);
      final d = r.defParaRecolocar;
      expect(d.nome, 'Prancha', reason: 'o nome liga o histórico de progressão');
      expect(d.series, Exercicio(nome: 'x').series);
    });

    test('motivo vazio ou só espaços vira "sem motivo"', () {
      final r = ArquivadoRec.fromJson({'nome': 'A', 'def': null, 'motivo': '  '});
      expect(r.motivo, isNull);
    });
  });

  group('lerArquivados', () {
    test('uma entrada ruim não derruba a lista inteira', () {
      final json = jsonEncode([
        ArquivadoRec.novo('Flexão', [
          OrigemArquivo(treinoId: 't1', indice: 0, def: flexao()),
        ]).toJson(),
        3,
        {'def': null},
        'Burpee',
      ]);
      expect([for (final r in lerArquivados(json)) r.nome], ['Flexão', 'Burpee']);
    });

    test('JSON inválido ou vazio → lista vazia', () {
      expect(lerArquivados('não é json'), isEmpty);
      expect(lerArquivados(''), isEmpty);
      expect(lerArquivados(null), isEmpty);
      expect(lerArquivados('{"a":1}'), isEmpty);
    });
  });

  group('origensDe', () {
    test('pega todos os treinos e posições, com cópia independente', () {
      final a = Treino(id: 'A', nome: 'A', exercicios: [
        Exercicio(nome: 'Barra'),
        flexao(),
      ]);
      final b = Treino(id: 'B', nome: 'B', exercicios: [flexao(id: 'e2', series: 2)]);
      final c = Treino(id: 'C', nome: 'C', exercicios: [Exercicio(nome: 'Prancha')]);
      final os = origensDe('Flexão', [a, b, c]);
      expect([for (final o in os) '${o.treinoId}@${o.indice}'], ['A@1', 'B@0']);
      a.exercicios[1].series = 99;
      expect(os.first.def.series, 4, reason: 'guardou uma cópia');
    });
  });

  group('decidirRestauro', () {
    final origemT1 = ArquivadoRec.novo('Flexão', [
      OrigemArquivo(treinoId: 't1', indice: 0, def: flexao()),
    ]);
    final t1 = Treino(id: 't1', nome: 'Manhã', exercicios: [Exercicio(nome: 'Barra')]);
    final t2 = Treino(id: 't2', nome: 'Noite');

    test('nome já está num treino → jaNosTreinos (não duplica)', () {
      final t3 = Treino(id: 't3', nome: 'X', exercicios: [Exercicio(nome: 'Flexão')]);
      expect(decidirRestauro(origemT1, [t1, t3]), Restauro.jaNosTreinos);
      expect(
        decidirRestauro(const ArquivadoRec(nome: 'Flexão'), [t3]),
        Restauro.jaNosTreinos,
      );
    });

    test('treino de origem existe → origem (formato atual e formato 3)', () {
      expect(decidirRestauro(origemT1, [t1, t2]), Restauro.origem);
      final f3 = ArquivadoRec(nome: 'Flexão', def: flexao(), treinoId: 't1');
      expect(decidirRestauro(f3, [t1]), Restauro.origem);
    });

    test('origem apagada, ou sem configuração → escolher', () {
      expect(decidirRestauro(origemT1, [t2]), Restauro.escolher);
      expect(decidirRestauro(const ArquivadoRec(nome: 'Flexão'), [t1]), Restauro.escolher);
    });

    test('nenhum treino cadastrado → semTreino', () {
      expect(decidirRestauro(origemT1, const []), Restauro.semTreino);
    });
  });

  group('devolverAsOrigens', () {
    test('volta na MESMA posição em cada treino de origem; treino apagado é ignorado', () {
      final rec = ArquivadoRec.novo('Flexão', [
        OrigemArquivo(treinoId: 'A', indice: 1, def: flexao()),
        OrigemArquivo(treinoId: 'B', indice: 0, def: flexao(id: 'e2', series: 2)),
        OrigemArquivo(treinoId: 'apagado', indice: 0, def: flexao(id: 'e3')),
      ]);
      final a = Treino(id: 'A', nome: 'A', exercicios: [
        Exercicio(nome: 'Barra'),
        Exercicio(nome: 'Prancha'),
      ]);
      final b = Treino(id: 'B', nome: 'B', exercicios: [Exercicio(nome: 'Remada')]);
      final voltas = devolverAsOrigens(rec, [a, b]);
      expect(voltas.map(nomes), [
        ['Barra', 'Flexão', 'Prancha'],
        ['Flexão', 'Remada'],
      ]);
      expect(voltas[1].exercicios.first.series, 2, reason: 'a config de CADA treino');
      expect(nomes(a), ['Barra', 'Prancha'], reason: 'não altera a entrada');
    });

    test('formato 3 (sem posição) volta no fim', () {
      final rec = ArquivadoRec(nome: 'Flexão', def: flexao(), treinoId: 'A');
      final a = Treino(id: 'A', nome: 'A', exercicios: [Exercicio(nome: 'Barra')]);
      expect(nomes(devolverAsOrigens(rec, [a]).single), ['Barra', 'Flexão']);
    });

    test('duas ocorrências no mesmo treino voltam na ordem original', () {
      final original = Treino(id: 'A', nome: 'A', exercicios: [
        flexao(id: 'x1', series: 1),
        Exercicio(nome: 'Barra'),
        flexao(id: 'x2', series: 2),
      ]);
      final rec = ArquivadoRec.novo('Flexão', origensDe('Flexão', [original]));
      final semFlexao = original.copy()..exercicios.removeWhere((e) => e.nome == 'Flexão');
      final volta = devolverAsOrigens(rec, [semFlexao]).single;
      expect([for (final e in volta.exercicios) e.id], ['x1', original.exercicios[1].id, 'x2']);
    });

    test('posição além do fim (treino encolheu) → fim', () {
      final rec = ArquivadoRec.novo('Flexão', [
        OrigemArquivo(treinoId: 'A', indice: 7, def: flexao()),
      ]);
      final a = Treino(id: 'A', nome: 'A', exercicios: [Exercicio(nome: 'Barra')]);
      expect(nomes(devolverAsOrigens(rec, [a]).single), ['Barra', 'Flexão']);
    });

    test('ciclo completo: arquivar e desarquivar devolve tudo como estava', () {
      final a = Treino(id: 'A', nome: 'A', exercicios: [
        Exercicio(nome: 'Barra'),
        flexao(),
        Exercicio(nome: 'Prancha'),
      ]);
      final b = Treino(id: 'B', nome: 'B', exercicios: [flexao(id: 'e2', series: 2)]);
      final antes = [for (final t in [a, b]) jsonEncode(t.toJson())];

      final rec = ArquivadoRec.novo('Flexão', origensDe('Flexão', [a, b]));
      final semFlexao = [
        for (final t in [a, b]) t.copy()..exercicios.removeWhere((e) => e.nome == 'Flexão'),
      ];
      final depois = devolverAsOrigens(
        ArquivadoRec.fromJson(jsonDecode(jsonEncode(rec.toJson()))),
        semFlexao,
      );
      expect([for (final t in depois) jsonEncode(t.toJson())], antes);
    });
  });

  group('colocarNoFim', () {
    test('com configuração usa a guardada; sem ela, padrão com o mesmo nome', () {
      final t = Treino(id: 'T', nome: 'T', exercicios: [Exercicio(nome: 'Barra')]);
      final com = colocarNoFim(ArquivadoRec(nome: 'Flexão', def: flexao()), t);
      expect(nomes(com), ['Barra', 'Flexão']);
      expect(com.exercicios.last.pesoKg, 5);
      final sem = colocarNoFim(const ArquivadoRec(nome: 'Burpee'), t);
      expect(sem.exercicios.last.nome, 'Burpee');
      expect(nomes(t), ['Barra'], reason: 'não altera a entrada');
    });
  });

  group('arquivadosVisiveis', () {
    test('nome que está num treino é exercício ativo, não arquivado', () {
      final arq = [const ArquivadoRec(nome: 'Flexão'), const ArquivadoRec(nome: 'Burpee')];
      final t = Treino(id: 'T', nome: 'T', exercicios: [Exercicio(nome: 'Flexão')]);
      expect(arquivadosVisiveis(arq, [t]).keys, ['Burpee']);
      expect(arquivadosVisiveis(arq, null).keys, ['Flexão', 'Burpee']);
      expect(arquivadosVisiveis(null, [t]), isEmpty);
    });
  });

  group('detalheArquivado', () {
    test('motivo e data, só o que houver', () {
      final d = DateTime(2026, 12, 9);
      expect(
        detalheArquivado(ArquivadoRec(nome: 'A', motivo: 'Lesão ou dor', desde: d)),
        'Lesão ou dor · desde 09/12/26',
      );
      expect(detalheArquivado(ArquivadoRec(nome: 'A', desde: d)), 'desde 09/12/26');
      expect(detalheArquivado(const ArquivadoRec(nome: 'A')), '');
    });
  });

  group('mesclarArquivados (sincronização com a conta)', () {
    String um(String nome, {int series = 3, String? motivo}) => jsonEncode(
      ArquivadoRec.novo(
        nome,
        [OrigemArquivo(treinoId: 't1', indice: 0, def: Exercicio(id: 'x$nome', nome: nome, series: series))],
        motivo: motivo,
      ).toJson(),
    );

    List<ArquivadoRec> ler(String json) => lerArquivados(json);

    test('o que só existe no aparelho é preservado', () {
      expect(ler(mesclarArquivados('[${um('Flexão')}]', null)).map((r) => r.nome), ['Flexão']);
    });

    test('o que só existe na nuvem entra no aparelho', () {
      expect(ler(mesclarArquivados(null, '[${um('Prancha')}]')).map((r) => r.nome), ['Prancha']);
    });

    test('em conflito (mesmo nome) a nuvem vence', () {
      final r = ler(mesclarArquivados(
        '[${um('Flexão', series: 2)}]',
        '[${um('Flexão', series: 5, motivo: 'Outro')}]',
      )).single;
      expect(r.origens.single.def.series, 5);
      expect(r.motivo, 'Outro');
    });

    test('une os dois lados sem perder nenhum', () {
      final r = ler(mesclarArquivados('[${um('Flexão')}]', '[${um('Prancha')}]'));
      expect(r.map((e) => e.nome).toSet(), {'Flexão', 'Prancha'});
    });

    test('documento antigo, sem o campo (remoto nulo), não quebra', () {
      expect(mesclarArquivados(null, null), '[]');
    });

    test('REGRESSÃO v0.121.3: formato só-nome e definição solta NÃO somem na união', () {
      final local = jsonEncode(['Burpee', flexao().toJson()]);
      final r = ler(mesclarArquivados(local, null));
      expect(r.map((e) => e.nome), ['Burpee', 'Flexão']);
      expect(r[1].def?.series, 4);
    });

    test('lixo e entradas sem nome são ignorados, o resto fica', () {
      final r = ler(mesclarArquivados('não é json', '[{"def":null}, 3, ${um('Burpee')}]'));
      expect(r.map((e) => e.nome), ['Burpee']);
    });
  });

  group('ArquivadosNotifier', () {
    test('arquivar guarda origens, motivo e data, e sobrevive a reabrir o app', () async {
      SharedPreferences.setMockInitialValues({});
      final c1 = ProviderContainer();
      addTearDown(c1.dispose);
      await c1.read(arquivadosProvider.future);
      await c1.read(arquivadosProvider.notifier).arquivar(
        'Flexão',
        origens: [OrigemArquivo(treinoId: 't1', indice: 2, def: flexao())],
        motivo: 'Lesão ou dor',
        agora: DateTime(2026, 12, 9),
      );

      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      final r = (await c2.read(arquivadosProvider.future)).single;
      expect(r.nome, 'Flexão');
      expect(r.origens.single.indice, 2);
      expect(r.origens.single.def.series, 4);
      expect(r.motivo, 'Lesão ou dor');
      expect(r.desde, DateTime(2026, 12, 9));
    });

    test('motivo vazio (nenhum escolhido) vira "sem motivo"', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(arquivadosProvider.future);
      await c.read(arquivadosProvider.notifier).arquivar('Burpee', motivo: '');
      expect(c.read(arquivadosProvider.notifier).pegar('Burpee')?.motivo, isNull);
    });

    test('desarquivar devolve o registro guardado e tira do arquivo', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(arquivadosProvider.notifier);
      await c.read(arquivadosProvider.future);
      await n.arquivar('Flexão', origens: [
        OrigemArquivo(treinoId: 't1', indice: 0, def: flexao()),
      ]);
      final devolvido = await n.desarquivar('Flexão');
      expect(devolvido?.origens.single.def.pesoKg, 5);
      expect(c.read(arquivadosProvider).value, isEmpty);
    });

    test('lê o formato antigo gravado e uma entrada ruim não apaga as outras', () async {
      SharedPreferences.setMockInitialValues({
        chaveArquivados: jsonEncode(['Burpee', 7, flexao().toJson()]),
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final l = await c.read(arquivadosProvider.future);
      expect(l.map((r) => r.nome), ['Burpee', 'Flexão']);
    });
  });

  group('TreinosNotifier.removerExercicioPorNome', () {
    test('tira de todos os treinos e diz quantos mudaram', () async {
      final semeados = [
        Treino(id: 't1', nome: 'A', exercicios: [flexao()]),
        Treino(id: 't2', nome: 'B', exercicios: [
          flexao(id: 'e2', series: 2),
          Exercicio(nome: 'Prancha'),
        ]),
        Treino(id: 't3', nome: 'C', exercicios: [Exercicio(nome: 'Barra')]),
      ];
      SharedPreferences.setMockInitialValues({
        chaveTreinos: jsonEncode(semeados.map((t) => t.toJson()).toList()),
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(treinosProvider.future);

      expect(await c.read(treinosProvider.notifier).removerExercicioPorNome('Flexão'), 2);
      final depois = c.read(treinosProvider).value!;
      expect(depois.expand((t) => t.exercicios).map((e) => e.nome), ['Prancha', 'Barra']);
    });

    test('nome que não existe → 0 e nada muda', () async {
      SharedPreferences.setMockInitialValues({
        chaveTreinos: jsonEncode([
          Treino(id: 't1', nome: 'A', exercicios: [Exercicio(nome: 'Prancha')]).toJson(),
        ]),
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(treinosProvider.future);
      expect(await c.read(treinosProvider.notifier).removerExercicioPorNome('Flexão'), 0);
      expect(c.read(treinosProvider).value!.single.exercicios.single.nome, 'Prancha');
    });
  });
}

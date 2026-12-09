import 'dart:convert';

import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/arquivados_repository.dart';
import 'package:calistenia/services/treinos_repository.dart';
import 'package:calistenia/util/arquivamento.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Arquivar / desarquivar: a definição (tempos, séries, peso) NÃO pode sumir
/// ao desarquivar pela Progressão, e tem que voltar ao treino de origem.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Exercicio flexao() => Exercicio(
    id: 'e1',
    nome: 'Flexão',
    series: 4,
    repeticoes: 12,
    preparacaoSeg: 5,
    execucaoSeg: 2,
    descansoSeg: 90,
    pesoKg: 5,
  );

  group('ArquivadoRec.fromJson (compatibilidade com o que já está salvo)', () {
    test('formato antigo só com o nome (String) → sem definição', () {
      final r = ArquivadoRec.fromJson('Burpee');
      expect(r.nome, 'Burpee');
      expect(r.def, isNull);
      expect(r.treinoId, isNull);
    });

    test('formato antigo com a definição solta → definição preservada', () {
      final r = ArquivadoRec.fromJson(flexao().toJson());
      expect(r.nome, 'Flexão');
      expect(r.def?.series, 4);
      expect(r.def?.pesoKg, 5);
      expect(r.treinoId, isNull);
    });

    test('formato novo: ida e volta preserva definição e treino de origem', () {
      final original = ArquivadoRec(nome: 'Flexão', def: flexao(), treinoId: 't1');
      final volta = ArquivadoRec.fromJson(
        jsonDecode(jsonEncode(original.toJson())),
      );
      expect(volta.nome, 'Flexão');
      expect(volta.def?.id, 'e1');
      expect(volta.def?.descansoSeg, 90);
      expect(volta.treinoId, 't1');
    });

    test('formato novo sem definição continua sem definição', () {
      final volta = ArquivadoRec.fromJson(
        jsonDecode(jsonEncode(const ArquivadoRec(nome: 'Prancha').toJson())),
      );
      expect(volta.nome, 'Prancha');
      expect(volta.def, isNull);
    });
  });

  group('decidirRestauro', () {
    final t1 = Treino(id: 't1', nome: 'Manhã', exercicios: [Exercicio(nome: 'Barra')]);
    final t2 = Treino(id: 't2', nome: 'Noite');
    final rec = ArquivadoRec(nome: 'Flexão', def: flexao(), treinoId: 't1');

    test('sem definição guardada → semDefinicao', () {
      expect(
        decidirRestauro(const ArquivadoRec(nome: 'Flexão'), [t1]),
        Restauro.semDefinicao,
      );
    });

    test('já existe exercício com o mesmo nome num treino → jaNosTreinos (não duplica)', () {
      final t3 = Treino(id: 't3', nome: 'X', exercicios: [Exercicio(nome: 'Flexão')]);
      expect(decidirRestauro(rec, [t1, t3]), Restauro.jaNosTreinos);
    });

    test('treino de origem ainda existe → origem', () {
      expect(decidirRestauro(rec, [t1, t2]), Restauro.origem);
    });

    test('treino de origem foi apagado → escolher', () {
      expect(decidirRestauro(rec, [t2]), Restauro.escolher);
    });

    test('nenhum treino cadastrado → semTreino', () {
      expect(decidirRestauro(rec, const []), Restauro.semTreino);
    });
  });

  group('ArquivadosNotifier', () {
    test('a definição sobrevive a reabrir o app', () async {
      SharedPreferences.setMockInitialValues({});
      final c1 = ProviderContainer();
      addTearDown(c1.dispose);
      await c1.read(arquivadosProvider.future);
      await c1
          .read(arquivadosProvider.notifier)
          .arquivar('Flexão', def: flexao(), treinoId: 't1');

      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      final lista = await c2.read(arquivadosProvider.future);
      expect(lista.single.nome, 'Flexão');
      expect(lista.single.def?.series, 4);
      expect(lista.single.treinoId, 't1');
    });

    test('desarquivar devolve o registro guardado e tira do arquivo', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(arquivadosProvider.notifier);
      await c.read(arquivadosProvider.future);
      await n.arquivar('Flexão', def: flexao(), treinoId: 't1');

      final devolvido = await n.desarquivar('Flexão');
      expect(devolvido?.def?.pesoKg, 5);
      expect(devolvido?.treinoId, 't1');
      expect(c.read(arquivadosProvider).value, isEmpty);
    });

    test('arquivar sem definição (pela Progressão) não inventa uma', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(arquivadosProvider.future);
      await c.read(arquivadosProvider.notifier).arquivar('Burpee');
      expect(c.read(arquivadosProvider.notifier).pegar('Burpee')?.def, isNull);
    });
  });

  group('mesclarArquivados (sincronização com a conta)', () {
    String arq(String nome, {int series = 3}) => jsonEncode({
      'nome': nome,
      'def': Exercicio(id: 'x$nome', nome: nome, series: series).toJson(),
      'treinoId': 't1',
    });

    List<dynamic> lista(String json) => jsonDecode(json) as List;

    test('o que só existe no aparelho é preservado', () {
      final r = lista(mesclarArquivados('[${arq('Flexão')}]', null));
      expect(r.map((e) => e['nome']), ['Flexão']);
    });

    test('o que só existe na nuvem entra no aparelho', () {
      final r = lista(mesclarArquivados(null, '[${arq('Prancha')}]'));
      expect(r.map((e) => e['nome']), ['Prancha']);
    });

    test('em conflito (mesmo nome) a nuvem vence', () {
      final r = lista(mesclarArquivados(
        '[${arq('Flexão', series: 2)}]',
        '[${arq('Flexão', series: 5)}]',
      ));
      expect(r.length, 1);
      expect((r.single['def'] as Map)['series'], 5);
    });

    test('une os dois lados sem perder nenhum', () {
      final r = lista(mesclarArquivados(
        '[${arq('Flexão')}]',
        '[${arq('Prancha')}]',
      ));
      expect(r.map((e) => e['nome']).toSet(), {'Flexão', 'Prancha'});
    });

    test('documento antigo sem o campo (remoto nulo) não quebra', () {
      expect(mesclarArquivados(null, null), '[]');
    });

    test('lixo e entradas sem nome são ignoradas', () {
      final r = lista(mesclarArquivados('não é json', '[{"sem":"nome"}, 3, ${arq('Burpee')}]'));
      expect(r.map((e) => e['nome']), ['Burpee']);
    });
  });

  group('TreinosNotifier.removerExercicioPorNome', () {
    test('tira de todos os treinos e devolve a definição + o treino de origem', () async {
      final semeados = [
        Treino(id: 't1', nome: 'A', exercicios: [
          Exercicio(id: 'e1', nome: 'Flexão', series: 4),
        ]),
        Treino(id: 't2', nome: 'B', exercicios: [
          Exercicio(id: 'e2', nome: 'Flexão', series: 2),
          Exercicio(nome: 'Prancha'),
        ]),
      ];
      SharedPreferences.setMockInitialValues({
        chaveTreinos: jsonEncode(semeados.map((t) => t.toJson()).toList()),
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(treinosProvider.future);

      final r = await c
          .read(treinosProvider.notifier)
          .removerExercicioPorNome('Flexão');
      expect(r, isNotNull);
      expect(r!.treinoId, 't1');
      expect(r.def.series, 4);

      final depois = c.read(treinosProvider).value!;
      expect(depois.expand((t) => t.exercicios).map((e) => e.nome), ['Prancha']);
    });

    test('nome que não existe em nenhum treino → null e nada muda', () async {
      SharedPreferences.setMockInitialValues({
        chaveTreinos: jsonEncode([
          Treino(id: 't1', nome: 'A', exercicios: [Exercicio(nome: 'Prancha')]).toJson(),
        ]),
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(treinosProvider.future);

      final r = await c
          .read(treinosProvider.notifier)
          .removerExercicioPorNome('Flexão');
      expect(r, isNull);
      expect(c.read(treinosProvider).value!.single.exercicios.single.nome, 'Prancha');
    });
  });
}

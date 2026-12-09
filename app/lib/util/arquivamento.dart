import 'dart:convert';

import '../models/exercicio.dart';
import '../models/treino.dart';
import 'format.dart';

/// Motivos sugeridos ao arquivar (escolha opcional). Só o texto é guardado; não
/// vai para a Muse (o campo `arquivados` não é lido por ela — ver CONTRATO_MUSE).
const motivosArquivo = <String>[
  'Lesão ou dor',
  'Sem equipamento',
  'Não quero fazer',
  'Outro',
];

/// Um lugar de onde o exercício saiu ao ser arquivado: o treino, a posição na
/// lista e a definição (tempos/séries/peso) que ele tinha ALI.
class OrigemArquivo {
  const OrigemArquivo({required this.treinoId, required this.def, this.indice});

  final String treinoId;

  /// Posição na lista do treino. null = formato antigo (sem posição): volta no fim.
  final int? indice;
  final Exercicio def;

  Map<String, dynamic> toJson() => {
    'treinoId': treinoId,
    'indice': indice,
    'def': def.toJson(),
  };

  /// null quando a entrada não tem o mínimo (treino + definição).
  static OrigemArquivo? fromJson(Object? e) {
    if (e is! Map) return null;
    final m = Map<String, dynamic>.from(e);
    final t = m['treinoId'];
    final d = m['def'];
    if (t is! String || d is! Map) return null;
    final i = m['indice'];
    return OrigemArquivo(
      treinoId: t,
      indice: i is int ? i : null,
      def: Exercicio.fromJson(Map<String, dynamic>.from(d)),
    );
  }
}

/// Um exercício ARQUIVADO (fora dos treinos, histórico preservado).
///
/// Formatos já gravados no aparelho/na nuvem, todos lidos por [fromJson]:
/// 1. só o nome (String) — v0.108.1 até a troca para definição;
/// 2. `Exercicio.toJson` solto (sem a chave `def`) — até v0.121.1;
/// 3. `{nome, def, treinoId}` — v0.121.2 e v0.121.3;
/// 4. o atual: (3) + `origens` (todos os treinos, com posição), `motivo`, `desde`.
class ArquivadoRec {
  const ArquivadoRec({
    required this.nome,
    this.def,
    this.treinoId,
    this.origens = const [],
    this.motivo,
    this.desde,
  });

  /// Registro novo: [def]/[treinoId] espelham a 1ª origem (compatível com quem
  /// só conhece o formato 3).
  factory ArquivadoRec.novo(
    String nome,
    List<OrigemArquivo> origens, {
    String? motivo,
    DateTime? desde,
  }) => ArquivadoRec(
    nome: nome,
    def: origens.isEmpty ? null : origens.first.def,
    treinoId: origens.isEmpty ? null : origens.first.treinoId,
    origens: origens,
    motivo: motivo,
    desde: desde,
  );

  final String nome;

  /// Definição principal (a da 1ª origem). null = arquivado pela Progressão sem
  /// estar em nenhum treino, ou formato 1: não há configuração guardada.
  final Exercicio? def;
  final String? treinoId;

  /// Todos os lugares de onde saiu. Vazio nos formatos 1–3.
  final List<OrigemArquivo> origens;
  final String? motivo;
  final DateTime? desde;

  /// As origens gravadas; nos formatos antigos, a única que dá para deduzir.
  List<OrigemArquivo> get origensEfetivas {
    if (origens.isNotEmpty) return origens;
    final d = def;
    final t = treinoId;
    if (d != null && t != null) return [OrigemArquivo(treinoId: t, def: d)];
    return const [];
  }

  /// Há configuração guardada para devolver?
  bool get temConfiguracao => def != null || origens.isNotEmpty;

  /// Definição para pôr num treino escolhido na hora. Sem configuração guardada,
  /// usa os valores padrão — mas com o MESMO nome, que é o que liga o histórico.
  Exercicio get defParaRecolocar {
    final d = def ?? (origens.isEmpty ? null : origens.first.def);
    return d?.copy() ?? Exercicio(nome: nome);
  }

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'def': def?.toJson(),
    'treinoId': treinoId,
    if (origens.isNotEmpty) 'origens': [for (final o in origens) o.toJson()],
    if (motivo != null) 'motivo': motivo,
    if (desde != null) 'desde': desde!.millisecondsSinceEpoch,
  };

  /// Lê os 4 formatos (ver a classe). Lança se a entrada for lixo — quem lê uma
  /// LISTA deve usar [lerArquivados], que pula só a entrada ruim.
  factory ArquivadoRec.fromJson(Object? e) {
    if (e is String) return ArquivadoRec(nome: e);
    final m = Map<String, dynamic>.from(e as Map);
    if (!m.containsKey('def')) {
      final d = Exercicio.fromJson(m);
      return ArquivadoRec(nome: d.nome, def: d);
    }
    final d = m['def'];
    final brutas = m['origens'];
    final motivo = m['motivo'];
    final desde = m['desde'];
    return ArquivadoRec(
      nome: m['nome'] as String,
      def: d is Map ? Exercicio.fromJson(Map<String, dynamic>.from(d)) : null,
      treinoId: m['treinoId'] as String?,
      origens: [
        if (brutas is List)
          for (final b in brutas) ?OrigemArquivo.fromJson(b),
      ],
      motivo: motivo is String && motivo.trim().isNotEmpty ? motivo : null,
      desde: desde is int ? DateTime.fromMillisecondsSinceEpoch(desde) : null,
    );
  }
}

/// Lê a lista gravada (prefs ou nuvem) tolerando entradas ruins: pula só a
/// entrada quebrada, nunca descarta a lista inteira.
List<ArquivadoRec> lerArquivados(String? json) {
  if (json == null || json.isEmpty) return [];
  final Object? bruto;
  try {
    bruto = jsonDecode(json);
  } catch (_) {
    return [];
  }
  if (bruto is! List) return [];
  final out = <ArquivadoRec>[];
  for (final e in bruto) {
    try {
      out.add(ArquivadoRec.fromJson(e));
    } catch (_) {
      // entrada ilegível: ignora só ela
    }
  }
  return out;
}

/// União (sincronização) dos arquivados POR NOME: a nuvem vence em conflito e
/// o que só existe no aparelho é preservado. Não dá para usar o `_mergeChave`
/// do sync (ele une por `id` e DESCARTA o que não tem `id`). Lê todos os
/// formatos — inclusive o antigo só com o nome — e grava no formato atual.
String mesclarArquivados(String? local, Object? remoto) {
  final porNome = <String, ArquivadoRec>{};
  for (final r in lerArquivados(remoto is String ? remoto : null)) {
    porNome[r.nome] = r;
  }
  for (final r in lerArquivados(local)) {
    porNome.putIfAbsent(r.nome, () => r);
  }
  return jsonEncode([for (final r in porNome.values) r.toJson()]);
}

/// Nomes de exercício presentes em algum treino.
Set<String> nomesNosTreinos(Iterable<Treino> treinos) => {
  for (final t in treinos)
    for (final e in t.exercicios) e.nome,
};

/// Arquivados que contam como arquivados na tela: só os que estão FORA de todos
/// os treinos. Um nome que está num treino (recriado à mão, ou união do sync
/// entre aparelhos) é exercício ativo — nunca aparece como "Arquivado".
Map<String, ArquivadoRec> arquivadosVisiveis(
  List<ArquivadoRec>? arquivados,
  List<Treino>? treinos,
) {
  final ativos = nomesNosTreinos(treinos ?? const <Treino>[]);
  return {
    for (final r in arquivados ?? const <ArquivadoRec>[])
      if (!ativos.contains(r.nome)) r.nome: r,
  };
}

/// Onde [nome] está agora (para guardar ao arquivar): cada treino, a posição e
/// uma cópia da definição.
List<OrigemArquivo> origensDe(String nome, List<Treino> treinos) => [
  for (final t in treinos)
    for (var i = 0; i < t.exercicios.length; i++)
      if (t.exercicios[i].nome == nome)
        OrigemArquivo(
          treinoId: t.id,
          indice: i,
          def: t.exercicios[i].copy(),
        ),
];

/// Para onde vai o exercício ao desarquivar pela Progressão.
enum Restauro {
  /// Já existe exercício com esse nome num treino: só sai do arquivo.
  jaNosTreinos,

  /// Volta para os treinos de onde saiu (os que ainda existem).
  origem,

  /// Nenhum treino de origem existe (ou nunca houve): o usuário escolhe.
  escolher,

  /// Não há nenhum treino para receber o exercício.
  semTreino,
}

Restauro decidirRestauro(ArquivadoRec rec, List<Treino> treinos) {
  if (nomesNosTreinos(treinos).contains(rec.nome)) return Restauro.jaNosTreinos;
  if (treinos.isEmpty) return Restauro.semTreino;
  final ids = {for (final t in treinos) t.id};
  if (rec.origensEfetivas.any((o) => ids.contains(o.treinoId))) {
    return Restauro.origem;
  }
  return Restauro.escolher;
}

/// Cópias dos treinos de origem que ainda existem, com o exercício de volta na
/// posição em que estava (formato antigo, sem posição: no fim). Treino apagado
/// é ignorado. Não altera [treinos].
List<Treino> devolverAsOrigens(ArquivadoRec rec, List<Treino> treinos) {
  final porTreino = <String, List<OrigemArquivo>>{};
  for (final o in rec.origensEfetivas) {
    porTreino.putIfAbsent(o.treinoId, () => []).add(o);
  }
  final out = <Treino>[];
  for (final t in treinos) {
    final os = porTreino[t.id];
    if (os == null) continue;
    final novo = t.copy();
    // Em ordem crescente de posição: cada inserção recoloca o item onde ele
    // estava em relação aos anteriores.
    os.sort((a, b) {
      final ia = a.indice;
      final ib = b.indice;
      if (ia == null) return ib == null ? 0 : 1;
      if (ib == null) return -1;
      return ia.compareTo(ib);
    });
    for (final o in os) {
      final n = novo.exercicios.length;
      final i = o.indice;
      novo.exercicios.insert(i == null || i > n ? n : (i < 0 ? 0 : i), o.def.copy());
    }
    out.add(novo);
  }
  return out;
}

/// "Lesão ou dor · desde 09/12/26" (só o que houver); '' se não há motivo nem data.
String detalheArquivado(ArquivadoRec r) => [
  ?r.motivo,
  if (r.desde case final d?) 'desde ${fmtDataAno(d)}',
].join(' · ');

/// Põe o exercício no FIM de [t] (treino escolhido pelo usuário na hora).
Treino colocarNoFim(ArquivadoRec rec, Treino t) =>
    t.copy()..exercicios.add(rec.defParaRecolocar);

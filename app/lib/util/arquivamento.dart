import 'dart:convert';

import '../models/exercicio.dart';
import '../models/treino.dart';

/// União (sincronização) dos arquivados POR NOME: a nuvem vence em conflito e
/// quem só existe no aparelho é preservado. Não usa `id` (o arquivado não tem),
/// então o `_mergeChave` por id não serve aqui. Entradas inválidas são ignoradas.
String mesclarArquivados(String? local, Object? remoto) {
  final porNome = <String, Map<String, dynamic>>{};
  void juntar(String? json, {required bool prioritario}) {
    if (json == null || json.isEmpty) return;
    final List lista;
    try {
      lista = jsonDecode(json) as List;
    } catch (_) {
      return;
    }
    for (final e in lista) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      final nome = m['nome'];
      if (nome is! String) continue;
      if (prioritario || !porNome.containsKey(nome)) porNome[nome] = m;
    }
  }

  juntar(remoto is String ? remoto : null, prioritario: true);
  juntar(local, prioritario: false);
  return jsonEncode(porNome.values.toList());
}

/// Um exercício ARQUIVADO: a definição que ele tinha num treino (para o
/// desarquivar devolver com os mesmos tempos/séries/peso) e o treino de origem.
///
/// [def] é null quando o exercício foi arquivado pela aba Progressão sem estar
/// em nenhum treino — aí não existe configuração para devolver.
class ArquivadoRec {
  const ArquivadoRec({required this.nome, this.def, this.treinoId});

  final String nome;
  final Exercicio? def;
  final String? treinoId;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'def': def?.toJson(),
    'treinoId': treinoId,
  };

  /// Lê o formato atual e os dois antigos: só o nome (String) e a definição
  /// solta (`Exercicio.toJson`, sem a chave `def`). Formato antigo não tem
  /// treino de origem.
  factory ArquivadoRec.fromJson(Object? e) {
    if (e is String) return ArquivadoRec(nome: e);
    final m = Map<String, dynamic>.from(e as Map);
    if (!m.containsKey('def')) {
      final d = Exercicio.fromJson(m);
      return ArquivadoRec(nome: d.nome, def: d);
    }
    final d = m['def'];
    return ArquivadoRec(
      nome: (m['nome'] ?? '') as String,
      def: d == null
          ? null
          : Exercicio.fromJson(Map<String, dynamic>.from(d as Map)),
      treinoId: m['treinoId'] as String?,
    );
  }
}

/// Para onde vai a definição ao desarquivar.
enum Restauro {
  /// Não há definição guardada: só sai do arquivo.
  semDefinicao,

  /// Já existe um exercício com esse nome num treino: não duplica.
  jaNosTreinos,

  /// Volta para o treino de onde saiu.
  origem,

  /// O treino de origem não existe mais: o usuário escolhe um.
  escolher,

  /// Não há nenhum treino para receber o exercício.
  semTreino,
}

/// Decide o destino da definição de [rec] com base nos [treinos] atuais.
Restauro decidirRestauro(ArquivadoRec rec, List<Treino> treinos) {
  if (rec.def == null) return Restauro.semDefinicao;
  for (final t in treinos) {
    for (final e in t.exercicios) {
      if (e.nome == rec.nome) return Restauro.jaNosTreinos;
    }
  }
  if (treinos.isEmpty) return Restauro.semTreino;
  final origemId = rec.treinoId;
  if (origemId != null && treinos.any((t) => t.id == origemId)) {
    return Restauro.origem;
  }
  return Restauro.escolher;
}

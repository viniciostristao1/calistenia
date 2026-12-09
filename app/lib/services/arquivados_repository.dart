import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/exercicio.dart';
import '../util/arquivamento.dart';

const chaveArquivados = 'prog_arquivados_v1';

/// Exercícios ARQUIVADOS (aposentados). Guarda a DEFINIÇÃO inteira do exercício
/// e o treino de origem, para que desarquivar devolva o exercício ao mesmo
/// treino com os mesmos tempos/séries. Na aba Progressão eles vão para o FIM
/// (com aviso) e no editor do treino aparecem num resumo "N arquivado". O
/// histórico de progressão (por nome) é preservado. Local + backup (não
/// sincroniza com a conta).
final arquivadosProvider =
    AsyncNotifierProvider<ArquivadosNotifier, List<ArquivadoRec>>(
  ArquivadosNotifier.new,
);

class ArquivadosNotifier extends AsyncNotifier<List<ArquivadoRec>> {
  @override
  Future<List<ArquivadoRec>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveArquivados);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List).map(ArquivadoRec.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _persist(List<ArquivadoRec> l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      chaveArquivados,
      jsonEncode(l.map((r) => r.toJson()).toList()),
    );
    state = AsyncData(l);
  }

  List<ArquivadoRec> get _atual => List<ArquivadoRec>.of(state.value ?? const []);

  /// O registro arquivado de [nome] (ou null).
  ArquivadoRec? pegar(String nome) {
    for (final r in state.value ?? const <ArquivadoRec>[]) {
      if (r.nome == nome) return r;
    }
    return null;
  }

  /// Arquiva [nome] guardando a definição ([def]) e o treino de origem. Se já
  /// existir pelo nome, substitui.
  Future<void> arquivar(
    String nome, {
    Exercicio? def,
    String? treinoId,
  }) async {
    final l = _atual
      ..removeWhere((r) => r.nome == nome)
      ..add(ArquivadoRec(
        nome: nome,
        def: def?.copy(),
        treinoId: treinoId,
      ));
    await _persist(l);
  }

  /// Tira [nome] do arquivo e devolve o registro que estava guardado (ou null).
  Future<ArquivadoRec?> desarquivar(String nome) async {
    final achado = pegar(nome);
    final l = _atual..removeWhere((r) => r.nome == nome);
    await _persist(l);
    return achado;
  }
}

/// Conjunto de nomes arquivados a partir da lista (helper p/ a UI).
Set<String> nomesArquivados(List<ArquivadoRec>? lista) =>
    {for (final r in (lista ?? const <ArquivadoRec>[])) r.nome};

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/arquivamento.dart';

const chaveArquivados = 'prog_arquivados_v1';

/// Exercícios ARQUIVADOS (fora dos treinos, histórico preservado). Cada registro
/// guarda de ONDE o exercício saiu (todos os treinos, com a posição e a
/// definição de cada um), o motivo opcional e a data — para que desarquivar o
/// devolva exatamente como estava. Na aba Progressão eles vão para o FIM (com
/// aviso) e no editor do treino aparecem num resumo "N arquivado". O histórico
/// de progressão (por nome) é preservado. Local + backup + sincroniza com a
/// conta (campo `arquivados`, que a Muse não lê). Formatos: ver [ArquivadoRec].
final arquivadosProvider =
    AsyncNotifierProvider<ArquivadosNotifier, List<ArquivadoRec>>(
  ArquivadosNotifier.new,
);

class ArquivadosNotifier extends AsyncNotifier<List<ArquivadoRec>> {
  @override
  Future<List<ArquivadoRec>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return lerArquivados(prefs.getString(chaveArquivados));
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

  /// Arquiva [nome] guardando de onde ele sai ([origens]), o [motivo] opcional
  /// e a data. Se já existir pelo nome, substitui.
  Future<void> arquivar(
    String nome, {
    List<OrigemArquivo> origens = const [],
    String? motivo,
    DateTime? agora,
  }) async {
    final l = _atual
      ..removeWhere((r) => r.nome == nome)
      ..add(ArquivadoRec.novo(
        nome,
        origens,
        motivo: (motivo == null || motivo.trim().isEmpty) ? null : motivo,
        desde: agora ?? DateTime.now(),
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

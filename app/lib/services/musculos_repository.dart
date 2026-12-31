import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/musculos.dart';

const chaveMusculos = 'musculos_exercicio_v1';

/// O grupo que a pessoa marcou à mão para um exercício cujo nome não diz o músculo
/// (nome em minúsculas → grupo). Fica só no aparelho.
final musculosProvider =
    AsyncNotifierProvider<MusculosNotifier, Map<String, Grupo>>(
      MusculosNotifier.new,
    );

class MusculosNotifier extends AsyncNotifier<Map<String, Grupo>> {
  @override
  Future<Map<String, Grupo>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveMusculos);
    if (raw == null) return const {};
    return {
      for (final MapEntry(:key, :value)
          in (jsonDecode(raw) as Map<String, dynamic>).entries)
        key: ?Grupo.values.asNameMap()[value],
    };
  }

  Future<void> marcar(String exercicio, Grupo g) async {
    final novo = {...await future, chaveNome(exercicio): g};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      chaveMusculos,
      jsonEncode({for (final e in novo.entries) e.key: e.value.name}),
    );
    state = AsyncData(novo);
  }
}

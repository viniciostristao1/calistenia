import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';

const _chave = 'tema_v1';

/// Preferência de tema (âmbar/colheita), persistida localmente.
final temaProvider = AsyncNotifierProvider<TemaNotifier, TemaApp>(
  TemaNotifier.new,
);

class TemaNotifier extends AsyncNotifier<TemaApp> {
  @override
  Future<TemaApp> build() async {
    // Padrão = âmbar (cor oficial). Guardado pelo nome do enum. Quem estava num
    // tema que saiu em 24/12/2026 cai no parecido: madeira (claro) → colheita;
    // azul e espresso (escuros) → âmbar.
    final prefs = await SharedPreferences.getInstance();
    var s = prefs.getString(_chave);
    if (s == 'madeira') s = TemaApp.colheita.name;
    return TemaApp.values.firstWhere(
      (t) => t.name == s,
      orElse: () => TemaApp.ambar,
    );
  }

  Future<void> definir(TemaApp t) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chave, t.name);
    state = AsyncData(t);
  }
}

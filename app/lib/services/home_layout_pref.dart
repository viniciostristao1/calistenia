import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chave = 'home_layout_v1';

/// **Modo do app.** Desde a v0.128.0 são dois, escolhidos no menu do início: o
/// [carrossel] (o app de sempre) e o [movimento] (o corpo que acende; muda também o fim
/// do treino, o Check-in e a Progressão). Os três primeiros são layouts antigos da
/// página Treinos: saíram da escolha, mas seguem valendo para quem já estava num deles.
/// É preferência local (não sincroniza, como som/tema).
enum HomeLayout {
  atual('Atual'),
  desempenho('Desempenho'),
  abas('Hoje/Semana'),
  carrossel('Carrossel'),
  movimento('Movimento');

  final String label;
  const HomeLayout(this.label);
}

final homeLayoutProvider =
    AsyncNotifierProvider<HomeLayoutNotifier, HomeLayout>(
      HomeLayoutNotifier.new,
    );

/// O modo Movimento está ligado?
final movimentoProvider = Provider<bool>(
  (ref) => ref.watch(homeLayoutProvider).value == HomeLayout.movimento,
);

class HomeLayoutNotifier extends AsyncNotifier<HomeLayout> {
  @override
  Future<HomeLayout> build() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_chave);
    return HomeLayout.values.firstWhere(
      (m) => m.name == s,
      orElse: () => HomeLayout.atual,
    );
  }

  Future<void> definir(HomeLayout m) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chave, m.name);
    state = AsyncData(m);
  }
}

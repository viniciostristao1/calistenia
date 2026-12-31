import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/passo.dart';
import 'gamificacao_pref.dart';
import 'home_layout_pref.dart';
import 'moedas_repository.dart';
import 'treinos_repository.dart';

const chavePasso = 'passo_v1';

/// O passo combinado (um por vez) e o que foi vencido e ainda não apareceu no Coach.
class EstadoPasso {
  const EstadoPasso({this.combinado, this.vencido});

  final Passo? combinado, vencido;
}

/// O passo do Coach no modo Movimento. Fica só no aparelho, como as moedas.
final passoProvider = AsyncNotifierProvider<PassoNotifier, EstadoPasso>(
  PassoNotifier.new,
);

/// O passo que vale agora: só no modo Movimento e com a gamificação ligada (é a pergunta
/// do fim do treino que diz se deu).
final passoCombinadoProvider = Provider<Passo?>((ref) {
  if (!ref.watch(movimentoProvider)) return null;
  if (!(ref.watch(gamificacaoProvider).value ?? true)) return null;
  return ref.watch(passoProvider).value?.combinado;
});

class PassoNotifier extends AsyncNotifier<EstadoPasso> {
  @override
  Future<EstadoPasso> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chavePasso);
    if (raw == null || raw.isEmpty) return const EstadoPasso();
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return EstadoPasso(
      combinado: Passo.fromJson(j['combinado']),
      vencido: Passo.fromJson(j['vencido']),
    );
  }

  Future<void> _gravar(EstadoPasso e) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      chavePasso,
      jsonEncode({
        'combinado': e.combinado?.toJson(),
        'vencido': e.vencido?.toJson(),
      }),
    );
    state = AsyncData(e);
  }

  /// Combina [p] (no lugar do que estivesse combinado) ou, com null, desfaz.
  Future<void> combinar(Passo? p) async =>
      _gravar(EstadoPasso(combinado: p, vencido: (await future).vencido));

  /// Conseguiu: o passo vira o plano, em todo treino que tinha o mesmo plano, e paga as
  /// moedas. Devolve quantas (0 se [p] já não era o combinado: não paga duas vezes).
  Future<int> vencer(Passo p) async {
    if ((await future).combinado != p) return 0;
    await _gravar(EstadoPasso(vencido: p));
    final treinos = await ref.read(treinosProvider.future);
    for (final t in treinos.where(p.cabeEm).toList()) {
      await ref.read(treinosProvider.notifier).salvar(p.aplicar(t));
    }
    await ref.read(moedasProvider.notifier).ganhar(kMoedasPasso);
    return kMoedasPasso;
  }

  /// O Coach já mostrou a subida.
  Future<void> visto() async =>
      _gravar(EstadoPasso(combinado: (await future).combinado));
}

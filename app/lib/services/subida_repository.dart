import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/gamificacao.dart';
import '../util/subida.dart';
import 'checkin_repository.dart';
import 'conclusao_repository.dart';
import 'escudo_repository.dart';
import 'moedas_repository.dart';
import 'relogio.dart';
import 'treinos_repository.dart';

const chaveSubidaPremios = 'subida_premios_v1';
const chaveVoltaVista = 'volta_vista_v1';
const chaveDegrauVisto = 'degrau_visto_v1';

/// Marca [chave] com o dia de hoje. Devolve `false` se já estava marcada: é o que faz
/// a festa do degrau e a tela de volta aparecerem uma vez por dia.
Future<bool> primeiraVezNoDia(String chave) async {
  final prefs = await SharedPreferences.getInstance();
  final a = DateTime.now();
  final dia = '${a.year}-${a.month}-${a.day}';
  if (prefs.getString(chave) == dia) return false;
  await prefs.setString(chave, dia);
  return true;
}

/// O dia de hoje. Só muda (e só repinta quem usa) na virada do dia.
final hojeProvider = Provider<DateTime>(
  (ref) => ref.watch(
    relogioProvider.select((v) {
      final a = v.value ?? DateTime.now();
      return DateTime(a.year, a.month, a.day);
    }),
  ),
);

/// Dias com check-in.
final diasCheckinProvider = Provider<Set<DateTime>>(
  (ref) => {
    for (final c in ref.watch(checkinProvider).value ?? const [])
      DateTime(c.data.year, c.data.month, c.data.day),
  },
);

/// A subida de hoje; null enquanto os dados carregam.
final subidaProvider = Provider<Subida?>((ref) {
  final concs = ref.watch(conclusaoProvider).value;
  if (concs == null || !ref.watch(checkinProvider).hasValue) return null;
  return calcularSubida(
    concs,
    ref.watch(diasCheckinProvider),
    hoje: ref.watch(hojeProvider),
  );
});

/// A chama (com folgas e escudos) de hoje.
final correnteProvider = Provider<Corrente>(
  (ref) => calcularCorrente(
    ref.watch(conclusaoProvider).value ?? const [],
    ref.watch(treinosProvider).value ?? const [],
    hoje: ref.watch(hojeProvider),
    diasValidos: ref.watch(diasCheckinProvider),
    diasEscudo: diasCobertosPorEscudo(
      ref.watch(escudoProvider).value ?? const [],
    ),
  ),
);

/// Quantos baús da subida já foram pagos. Fica só no aparelho, junto das moedas.
final bausProvider = AsyncNotifierProvider<BausNotifier, int>(BausNotifier.new);

class BausNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveSubidaPremios);
    if (raw != null) return (jsonDecode(raw) as Map)['baus'] as int;
    // 1ª vez: os degraus antigos contam, mas os baús deles não pagam moedas atrasadas.
    final concs = await ref.read(conclusaoProvider.future);
    final checkins = await ref.read(checkinProvider.future);
    final s = calcularSubida(concs, checkins.map((c) => c.data));
    final baus = (s.degraus - (s.praticouHoje ? 1 : 0)) ~/ kDegrausPorBau;
    await _gravar(baus);
    return baus;
  }

  /// Muda só os baús: a lista das portas (até a v0.129.0) continua guardada.
  Future<void> _gravar(int baus) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveSubidaPremios);
    await prefs.setString(
      chaveSubidaPremios,
      jsonEncode({if (raw != null) ...jsonDecode(raw) as Map, 'baus': baus}),
    );
  }

  /// Paga os baús que [agora] já alcançou. Devolve as moedas (0 se nada faltava).
  Future<int> receber(Subida agora) async {
    final pagos = await future;
    if (agora.bausAbertos <= pagos) return 0;
    final moedas = (agora.bausAbertos - pagos) * kMoedasPorBau;
    await ref.read(moedasProvider.notifier).ganhar(moedas);
    await _gravar(agora.bausAbertos);
    state = AsyncData(agora.bausAbertos);
    return moedas;
  }
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/gamificacao.dart';
import '../util/subida.dart';
import 'cards_repository.dart';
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

/// O que a subida já entregou. Fica só no aparelho, junto das moedas e dos cards.
class PremiosSubida {
  const PremiosSubida({required this.baus, this.portas = const []});

  /// Baús já pagos.
  final int baus;

  /// O que saiu de cada porta aberta, em ordem: o id do card, ou [portaMoedas] quando
  /// a coleção já estava completa.
  final List<String> portas;

  static const portaMoedas = 'moedas';
}

/// O que se ganhou ao fechar um treino.
class GanhoSubida {
  const GanhoSubida({this.moedas = 0, this.portas = const []});

  final int moedas;

  /// (número da porta, o que saiu dela).
  final List<(int, String)> portas;
}

final premiosSubidaProvider =
    AsyncNotifierProvider<PremiosSubidaNotifier, PremiosSubida>(
      PremiosSubidaNotifier.new,
    );

class PremiosSubidaNotifier extends AsyncNotifier<PremiosSubida> {
  @override
  Future<PremiosSubida> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveSubidaPremios);
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return PremiosSubida(
        baus: j['baus'] as int,
        portas: (j['portas'] as List).cast<String>(),
      );
    }
    // 1ª vez: os degraus antigos já contam. As portas que eles passaram ficam para
    // abrir (um card cada); os baús antigos não pagam moedas atrasadas.
    final concs = await ref.read(conclusaoProvider.future);
    final checkins = await ref.read(checkinProvider.future);
    final s = calcularSubida(concs, checkins.map((c) => c.data));
    final inicio = PremiosSubida(
      baus: (s.degraus - (s.praticouHoje ? 1 : 0)) ~/ kDegrausPorBau,
    );
    await _gravar(prefs, inicio);
    return inicio;
  }

  Future<void> _gravar(SharedPreferences prefs, PremiosSubida p) =>
      prefs.setString(
        chaveSubidaPremios,
        jsonEncode({'baus': p.baus, 'portas': p.portas}),
      );

  Future<void> _salvar(PremiosSubida p) async {
    await _gravar(await SharedPreferences.getInstance(), p);
    state = AsyncData(p);
  }

  /// Paga os baús que faltam e, se HOJE se chegou a uma porta, abre-a. As portas de
  /// antes ficam para a pessoa abrir na aba Subida, uma a uma; no modo Movimento, que
  /// não tem portas ([comPorta] falso), a de hoje também fica guardada.
  Future<GanhoSubida> receber(
    Subida antes,
    Subida agora, {
    bool comPorta = true,
  }) async {
    final p = await future;
    var moedas = 0;
    if (agora.bausAbertos > p.baus) {
      moedas = (agora.bausAbertos - p.baus) * kMoedasPorBau;
      await ref.read(moedasProvider.notifier).ganhar(moedas);
      await _salvar(PremiosSubida(baus: agora.bausAbertos, portas: p.portas));
    }
    final portas = <(int, String)>[];
    if (comPorta &&
        agora.portasAbertas > antes.portasAbertas &&
        p.portas.length == agora.portasAbertas - 1) {
      final saiu = await abrirPorta(agora);
      if (saiu != null) portas.add(saiu);
    }
    return GanhoSubida(moedas: moedas, portas: portas);
  }

  bool _abrindo = false;

  /// Abre a próxima porta já alcançada: sai um card novo ou, com a coleção completa,
  /// moedas (o prêmio nunca acaba). Null se não há porta para abrir.
  Future<(int, String)?> abrirPorta(Subida s) async {
    final p = await future;
    if (_abrindo || p.portas.length >= s.portasAbertas) return null;
    _abrindo = true;
    try {
      var saiu = await ref.read(cardsProvider.notifier).comprar();
      if (saiu == null) {
        saiu = PremiosSubida.portaMoedas;
        await ref.read(moedasProvider.notifier).ganhar(kMoedasPorPorta);
      }
      await _salvar(PremiosSubida(baus: p.baus, portas: [...p.portas, saiu]));
      return (p.portas.length + 1, saiu);
    } finally {
      _abrindo = false;
    }
  }
}

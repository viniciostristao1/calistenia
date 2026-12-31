import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/gamificacao_pref.dart';
import '../../services/home_layout_pref.dart';
import '../../services/idioma_repository.dart';
import '../../services/navegacao.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../l10n/strings.dart';
import '../../util/dias.dart';
import '../../util/subida.dart';
import '../../widgets/barra_navegacao.dart';
import '../../widgets/fundo_tela.dart';
import '../cards/card_pretreino.dart';
import '../checkin/checkin_screen.dart';
import '../home/home_screen.dart';
import '../movimento/botoes.dart';
import '../movimento/efeitos.dart';
import '../progressao/progressao_screen.dart';
import '../subida/volta_screen.dart';

/// Casca do app com a barra de abas embaixo: Treinos e Progressão.
class RootScreen extends ConsumerStatefulWidget {
  const RootScreen({super.key});

  @override
  ConsumerState<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends ConsumerState<RootScreen> {
  int _aba = 0;
  final _progressaoKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    abaSolicitada.addListener(_irParaAbaSolicitada);
    ref.listenManual(subidaProvider, fireImmediately: true, (_, s) {
      if (s != null && s.volta) unawaited(_boasVindas(s));
    });
  }

  /// Quem ficou 2 dias ou mais parado é recebido com a tela de volta, uma vez no dia
  /// (nunca por cima do cronômetro ou de outra tela).
  Future<void> _boasVindas(Subida s) async {
    final gamiOn = await ref.read(gamificacaoProvider.future);
    final treinos = await ref.read(treinosProvider.future);
    if (!gamiOn || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (!await primeiraVezNoDia(chaveVoltaVista) || !mounted) return;
    final treino = treinos
        .where((t) => t.dias.contains(diaDeHoje) && t.exercicios.isNotEmpty)
        .firstOrNull;
    final escolha = await Navigator.of(context).push<EscolhaVolta>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => VoltaScreen(subida: s, treino: treino),
      ),
    );
    if (escolha == null || treino == null || !mounted) return;
    await iniciarTreinoComCard(
      context,
      ref,
      titulo: treino.nome,
      exercicios: treino.exercicios,
      treino: treino,
      leve: escolha == EscolhaVolta.leve,
    );
  }

  @override
  void dispose() {
    abaSolicitada.removeListener(_irParaAbaSolicitada);
    super.dispose();
  }

  /// Deep-link (ex.: tocar na moeda → Progressão): troca a aba e limpa o pedido.
  void _irParaAbaSolicitada() {
    final a = abaSolicitada.value;
    if (a == null || !mounted) return;
    setState(() => _aba = a);
    abaSolicitada.value = null;
  }

  @override
  Widget build(BuildContext context) {
    // A barra inferior usa AppColors.surface (cor estática). Observa o tema p/
    // repintar na troca — senão a barra fica com a cor do tema anterior
    // (mesmo motivo do MoedasBadge; ver test/tema_troca_repinta_test.dart).
    ref.watch(temaProvider);
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    final movimento = ref.watch(movimentoProvider);
    // No modo Movimento os desenhos vivem em laço: só anda a aba que está à vista.
    Widget aba(int i, Widget tela) =>
        TickerMode(enabled: !movimento || _aba == i, child: tela);
    void trocar(int i) {
      final prev = _aba;
      setState(() => _aba = i);
      if (i == 2 && prev != 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            (_progressaoKey.currentState as dynamic)?.restartRatingAnimation();
          } catch (_) {}
        });
      }
    }

    final destinos = [
      DestinoNavegacao(
        rotulo: s.treinos,
        icone: Icons.fitness_center_outlined,
        iconeSelecionado: Icons.fitness_center,
      ),
      DestinoNavegacao(
        rotulo: s.checkIn,
        icone: Icons.calendar_month_outlined,
        iconeSelecionado: Icons.calendar_month,
      ),
      DestinoNavegacao(
        rotulo: s.progressao,
        icone: Icons.trending_up_outlined,
        iconeSelecionado: Icons.trending_up,
      ),
    ];
    return Scaffold(
      // IndexedStack preserva o estado de cada aba ao alternar.
      body: IndexedStack(
        index: _aba,
        children: [
          aba(
            0,
            FundoTela(
              cena: CenaTela.treinos,
              fundo: movimento ? const FundoLiso() : null,
              child: const HomeScreen(),
            ),
          ),
          aba(
            1,
            FundoTela(
              cena: CenaTela.checkin,
              fundo: movimento ? const FundoLiso() : null,
              child: const CheckinScreen(),
            ),
          ),
          aba(
            2,
            ProgressaoScreen(
              key: _progressaoKey,
              onIrParaAba: (i) => setState(() => _aba = i),
            ),
          ),
        ],
      ),
      bottomNavigationBar: movimento
          ? BarraViva(selecionado: _aba, onSelect: trocar, destinos: destinos)
          : BarraNavegacao(
              selecionado: _aba,
              onSelect: trocar,
              destinos: destinos,
            ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/conclusao.dart';
import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/checkin_repository.dart';
import '../../services/conclusao_repository.dart';
import '../../services/drive_resumo_service.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/home_layout_pref.dart';
import '../../services/idioma_repository.dart';
import '../../services/insignias_repository.dart';
import '../../services/moedas_repository.dart';
import '../../services/navegacao.dart';
import '../../services/progressao_repository.dart';
import '../../services/relogio.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/dias.dart';
import '../../util/exercicio_texto.dart';
import '../../util/exportar_treino.dart';
import '../../util/format.dart';
import '../../util/gamificacao.dart';
import '../../util/subida.dart';
import '../../util/treino_leve.dart';
import '../../l10n/strings.dart';
import '../../widgets/botao_tracejado.dart';
import '../../widgets/sub_abas.dart';
import '../cards/card_pretreino.dart';
import '../config/config_screen.dart';
import '../subida/cartao_bau.dart';
import '../treino/treino_editor_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _dia = diaDeHoje;

  @override
  void initState() {
    super.initState();
    // Reenvia resumos do Drive que ficaram pendentes (offline), sem UI.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(driveResumoServiceProvider).tentarPendentes(
            conclusoes:
                ref.read(conclusaoProvider).value ?? const [],
            checkins: ref.read(checkinProvider).value ?? const [],
            treinos: ref.read(treinosProvider).value ?? const [],
          ));
    });
  }

  /// Aba interna do modo Hoje/Semana (ideia 8).
  bool _verSemana = false;

  Future<void> _novoTreino([int? dia]) async {
    final t = Treino(nome: '', dias: [dia ?? _dia]);
    await ref.read(treinosProvider.notifier).salvar(t);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TreinoEditorScreen(treinoId: t.id)),
    );
  }

  void _abrirConfig() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ConfigScreen()));

  /// Escolhe o layout da página Treinos (o atual vem marcado).
  Future<void> _escolherModo() async {
    final s = Strings(ref.read(idiomaProvider).value ?? Idioma.pt);
    final atual = ref.read(homeLayoutProvider).value ?? HomeLayout.atual;
    final novo = await showDialog<HomeLayout>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppColors.surface,
        title: Text(s.modoLayout),
        children: [
          for (final m in HomeLayout.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, m),
              child: Row(
                children: [
                  Icon(
                    m == atual
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 20,
                    color: m == atual ? ctx.accent : AppColors.dim,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(m.label)),
                ],
              ),
            ),
        ],
      ),
    );
    if (novo != null) await ref.read(homeLayoutProvider.notifier).definir(novo);
  }

  void _escolherNoMenu(_ItemMenu item) {
    switch (item) {
      case _ItemMenu.moedas:
        // Leva à coleção de Cards (Progressão › Cards), como a pílula 🪙.
        progressaoVistaInicial.value = VistaProgressao.cards;
        abaSolicitada.value = 2;
      case _ItemMenu.modo:
        _escolherModo();
      case _ItemMenu.config:
        _abrirConfig();
      case _ItemMenu.compartilharDia:
        _compartilharDia();
      case _ItemMenu.compartilharSemana:
        _compartilharSemana();
      case _ItemMenu.sair:
        _sair();
    }
  }

  void _compartilharDia() {
    final treinos = (ref.read(treinosProvider).value ?? const <Treino>[])
        .where((t) => t.dias.contains(_dia))
        .toList();
    final s = Strings(ref.read(idiomaProvider).value ?? Idioma.pt);
    if (treinos.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.nenhumTreinoDiaCompartilhar)));
      return;
    }
    _mostrarCompartilhar(s.compartilharDia, treinosParaTexto(treinos));
  }

  void _compartilharSemana() {
    final todos = ref.read(treinosProvider).value ?? const <Treino>[];
    final s = Strings(ref.read(idiomaProvider).value ?? Idioma.pt);
    if (todos.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.nenhumTreinoCadastrado)));
      return;
    }
    _mostrarCompartilhar(s.compartilharSemana, semanaParaTexto(todos));
  }

  void _mostrarCompartilhar(String titulo, String texto) {
    final s = Strings(ref.read(idiomaProvider).value ?? Idioma.pt);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(titulo),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              texto,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.fechar),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: context.accent,
              foregroundColor: context.onAccent,
            ),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: texto));
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(s.copiado)));
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text(s.copiar),
          ),
        ],
      ),
    );
  }

  Future<void> _sair() async {
    final s = Strings(ref.read(idiomaProvider).value ?? Idioma.pt);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(s.sairApp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.sair),
          ),
        ],
      ),
    );
    if (ok == true) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Vários cartões usam cores estáticas (AppColors.surface etc.). Observa o
    // tema p/ repintar na troca; ver test/tema_troca_repinta_test.dart.
    ref.watch(temaProvider);
    final async = ref.watch(treinosProvider);
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    final layout = ref.watch(homeLayoutProvider).value ?? HomeLayout.atual;

    // No modo Hoje/Semana não há seletor de dias: o topo mostra sempre hoje.
    final diaTopo = layout == HomeLayout.abas ? diaDeHoje : _dia;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 74,
        // Logo e menu nas pontas; dia e data no MEIO da tela (pedido do dono).
        leadingWidth: 78,
        leading: const _Logo(),
        centerTitle: true,
        // A serifa do Colheita vale só para o dia; a data segue na letra comum.
        titleTextStyle: Theme.of(context).textTheme.bodyMedium,
        titleSpacing: 8,
        title: _TituloDia(dia: diaTopo, s: s),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: _MenuInicio(
              s: s,
              layout: layout,
              onEscolher: _escolherNoMenu,
            ),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro ao carregar: $e')),
        data: (treinos) {
          final diasComTreino = treinos.expand((t) => t.dias).toSet();
          final seletor = _SeletorDias(
            selecionado: _dia,
            diasComTreino: diasComTreino,
            onSelect: (d) => setState(() => _dia = d),
          );
          return switch (layout) {
            HomeLayout.atual => Column(
              children: [
                seletor,
                Expanded(child: _listaDoDia(treinos, _dia, _novoTreino)),
              ],
            ),
            HomeLayout.desempenho => Column(
              children: [
                _FaixaDesempenho(treinos: treinos),
                // Seletor de dias também neste modo (antes só dava p/ ver HOJE).
                seletor,
                Expanded(child: _listaDoDia(treinos, _dia, _novoTreino)),
              ],
            ),
            HomeLayout.abas => _ModoAbas(
              treinos: treinos,
              verSemana: _verSemana,
              onVerSemana: (v) => setState(() => _verSemana = v),
              onNovo: () => _novoTreino(diaDeHoje),
            ),
            HomeLayout.carrossel => _ModoCarrossel(
              treinos: treinos,
              dia: _dia,
              onDia: (d) => setState(() => _dia = d),
              onNovo: _novoTreino,
            ),
          };
        },
      ),
    );
  }
}

enum _ItemMenu { moedas, modo, config, compartilharDia, compartilharSemana, sair }

/// Data do dia [d] (0 = segunda) na semana atual.
DateTime _dataDoDia(int d) {
  final h = DateTime.now();
  return DateTime(h.year, h.month, h.day - (h.weekday - 1) + d);
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 20),
    child: Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          'assets/icon/logo.png',
          height: 46,
          width: 46,
          fit: BoxFit.cover,
        ),
      ),
    ),
  );
}

/// Topo do início: dia mostrado + data, centralizados. Encolhe em vez de quebrar.
class _TituloDia extends StatelessWidget {
  const _TituloDia({required this.dia, required this.s});

  final int dia;
  final Strings s;

  @override
  Widget build(BuildContext context) {
    final data = s.diaMes(_dataDoDia(dia));
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            s.diasLongos[dia],
            style: TextStyle(
              fontFamily: AppColors.fonteTitulo,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          Text(
            dia == diaDeHoje ? '$data · ${s.hoje.toLowerCase()}' : data,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
              color: AppColors.dim,
            ),
          ),
        ],
      ),
    );
  }
}

/// Menu único do topo: junta o que eram cinco botões na barra.
class _MenuInicio extends ConsumerWidget {
  const _MenuInicio({
    required this.s,
    required this.layout,
    required this.onEscolher,
  });

  final Strings s;
  final HomeLayout layout;
  final ValueChanged<_ItemMenu> onEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamiOn = ref.watch(gamificacaoProvider).value ?? true;
    final moedas = ref.watch(moedasProvider).value ?? 0;
    PopupMenuItem<_ItemMenu> item(_ItemMenu v, IconData icone, String texto) =>
        PopupMenuItem(
          value: v,
          child: Row(
            children: [
              Icon(icone, size: 21, color: AppColors.dim),
              const SizedBox(width: 14),
              Flexible(child: Text(texto)),
            ],
          ),
        );
    return Center(
      child: PopupMenuButton<_ItemMenu>(
        tooltip: s.menu,
        color: AppColors.surface2,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onSelected: onEscolher,
        itemBuilder: (_) => [
          if (gamiOn)
            item(
              _ItemMenu.moedas,
              Icons.monetization_on_outlined,
              '${s.moedas}: \$$moedas',
            ),
          item(
            _ItemMenu.modo,
            Icons.view_quilt_outlined,
            '${s.modoLayout}: ${layout.label}',
          ),
          item(_ItemMenu.config, Icons.settings_outlined, s.configTitulo),
          PopupMenuDivider(color: AppColors.lineStrong),
          item(
            _ItemMenu.compartilharDia,
            Icons.share_outlined,
            s.compartilharDia,
          ),
          item(
            _ItemMenu.compartilharSemana,
            Icons.date_range_outlined,
            s.compartilharSemana,
          ),
          PopupMenuDivider(color: AppColors.lineStrong),
          item(_ItemMenu.sair, Icons.logout, s.sairDoApp),
        ],
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.cartao,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.line),
          ),
          child: Icon(Icons.menu_rounded, color: AppColors.text),
        ),
      ),
    );
  }
}

class _SeletorDias extends ConsumerWidget {
  const _SeletorDias({
    required this.selecionado,
    required this.diasComTreino,
    required this.onSelect,
  });

  final int selecionado;
  final Set<int> diasComTreino;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    final gamiOn = ref.watch(gamificacaoProvider).value ?? true;
    final concs = ref.watch(conclusaoProvider).value ?? const <Conclusao>[];
    final feitos = diasPraticados(concs, ref.watch(diasCheckinProvider));
    final folgas = ref.watch(correnteProvider).folgas;
    _MarcaDia marca(int d) {
      final data = _dataDoDia(d);
      if (gamiOn) {
        if (feitos.contains(DateTime.utc(data.year, data.month, data.day))) {
          return _MarcaDia.feito;
        }
        if (folgas.contains(data)) return _MarcaDia.folga;
      }
      return diasComTreino.contains(d) ? _MarcaDia.temTreino : _MarcaDia.nada;
    }

    // Todos os 7 dias cabem na largura (cada um em um Expanded), sem scroll.
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
      child: Row(
        children: [
          for (var d = 0; d < 7; d++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _DiaPill(
                  rotulo: s.diasCurtos[d],
                  numero: _dataDoDia(d).day,
                  selecionado: d == selecionado,
                  hoje: d == diaDeHoje,
                  marca: marca(d),
                  onTap: () => onSelect(d),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// O que se vê embaixo do número: praticado (✓), folga (lua) ou treino marcado (•).
enum _MarcaDia { nada, temTreino, feito, folga }

class _DiaPill extends StatelessWidget {
  const _DiaPill({
    required this.rotulo,
    required this.numero,
    required this.selecionado,
    required this.hoje,
    required this.marca,
    required this.onTap,
  });

  final String rotulo;
  final int numero;
  final bool selecionado;
  final bool hoje;
  final _MarcaDia marca;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 9, 0, 8),
        decoration: BoxDecoration(
          color: selecionado ? context.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hoje ? context.accent : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            Text(
              rotulo,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selecionado ? context.onAccent : AppColors.dim,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$numero',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: selecionado ? context.onAccent : AppColors.text,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 13,
              child: switch (marca) {
                _MarcaDia.nada => null,
                _MarcaDia.temTreino => Center(
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selecionado ? context.onAccent : AppColors.dim2,
                    ),
                  ),
                ),
                _MarcaDia.feito => Icon(
                  Icons.check_circle_rounded,
                  size: 13,
                  color: selecionado ? context.onAccent : context.accent,
                  semanticLabel: 'praticado',
                ),
                _MarcaDia.folga => Icon(
                  Icons.nightlight_round,
                  size: 12,
                  color: selecionado
                      ? context.onAccent
                      : AppColors.legivel(AppColors.rest),
                  semanticLabel: 'folga',
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtítulo do treino nos dois layouts da home. Sem exercício (treino novo ou
/// com todos arquivados) o ▶ fica desabilitado: o texto diz o porquê.
String _resumoTreino(int n, int durSeg) => n == 0
    ? 'Nenhum exercício ativo'
    : '$n ${n == 1 ? 'exercício' : 'exercícios'} · ${fmtMinutos(durSeg)}';

class _TreinoCard extends ConsumerWidget {
  const _TreinoCard({required this.treino, required this.hoje});

  final Treino treino;

  /// No dia de hoje, oferece também a versão leve.
  final bool hoje;

  void _abrirEditor(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => TreinoEditorScreen(treinoId: treino.id)),
  );

  /// Roda o treino/exercício. Treino inteiro mostra ANTES o card motivacional
  /// (ver [iniciarTreinoComCard]); ao voltar, o relógio da UI é reemitido.
  Future<void> _rodar(
    BuildContext context,
    WidgetRef ref,
    String titulo,
    List<Exercicio> exs, {
    Treino? treino,
  }) => iniciarTreinoComCard(
    context,
    ref,
    titulo: titulo,
    exercicios: exs,
    treino: treino,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Relógio da UI: sem ele, a previsão "~hora" ficava presa no valor do
    // primeiro build (aparecia no passado depois de um treino longo).
    final agora = ref.watch(relogioProvider).value ?? DateTime.now();
    final n = treino.exercicios.length;
    final dur = treino.duracaoTotalSeg;
    final base = _resumoTreino(n, dur);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho: toca no texto -> edita; ▶ grande -> roda o treino todo.
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _abrirEditor(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: treino.nome.isEmpty
                                      ? 'Novo treino'
                                      : treino.nome,
                                ),
                                // Lápis fraco: pista de que o título abre a edição.
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 7),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                      color: AppColors.dim2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontFamily: AppColors.fonteTitulo,
                              fontSize: 20,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              // nome vazio = sugestão neutra (cor fraca)
                              color: treino.nome.isEmpty
                                  ? AppColors.dim
                                  : AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dur > 0
                                ? '$base · termina ${fmtHora(agora.add(Duration(seconds: dur)))}'
                                : base,
                            style: TextStyle(
                              color: AppColors.dim,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _BotaoIniciar(
                  habilitado: treino.exercicios.isNotEmpty,
                  onTap: () => _rodar(
                    context,
                    ref,
                    treino.nome,
                    treino.exercicios,
                    treino: treino,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (hoje && n > 0) _BotaoLeve(treino: treino),
            // Lista de exercícios: toca em um -> roda só ele.
            for (final e in treino.exercicios) ...[
              Divider(height: 1, thickness: 1, color: AppColors.line),
              _ExercicioLinha(
                exercicio: e,
                onRodar: () => _rodar(context, ref, e.nome, [e]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Uma linha de exercício dentro do card do treino, na home. Tocar roda só
/// este exercício (o "executar separadamente").
class _ExercicioLinha extends StatelessWidget {
  const _ExercicioLinha({required this.exercicio, required this.onRodar});

  final Exercicio exercicio;
  final VoidCallback onRodar;

  @override
  Widget build(BuildContext context) {
    final e = exercicio;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onRodar,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 36,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: AppColors.corExercicio(e.corIndex),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.nome.isEmpty ? 'Sem nome' : e.nome,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalheExercicio(e),
                    style: TextStyle(color: AppColors.dim, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              placarExercicio(e),
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

/// ▶ do treino inteiro: a ação principal da tela.
class _BotaoIniciar extends StatelessWidget {
  const _BotaoIniciar({required this.habilitado, required this.onTap});

  final bool habilitado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Iniciar treino',
      child: Material(
        color: habilitado ? context.accent : AppColors.surface2,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: habilitado ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 31,
              color: habilitado ? context.onAccent : AppColors.dim2,
            ),
          ),
        ),
      ),
    );
  }
}

/// ▶ pequeno, sem preenchimento (linha compacta da visão Semana).
class _PlayCircle extends StatelessWidget {
  const _PlayCircle({required this.habilitado, required this.onTap});

  final bool habilitado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: CircleBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: habilitado ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            Icons.play_arrow_rounded,
            size: 20,
            color: habilitado ? context.accent : AppColors.dim2,
          ),
        ),
      ),
    );
  }
}

class _Vazio extends ConsumerWidget {
  const _Vazio({required this.dia, required this.onNovo});

  final int dia;
  final VoidCallback onNovo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center, size: 56, color: AppColors.dim2),
            const SizedBox(height: 16),
            Text(
              s.nenhumTreinoEm(s.diasLongos[dia]),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            BotaoTracejado(rotulo: s.novoTreinoNo(dia), onTap: onNovo),
          ],
        ),
      ),
    );
  }
}

/// Lista (ou vazio) dos treinos de um dia — usada pelos quatro modos. Termina no
/// botão de criar treino NESSE dia (era um botão flutuante, por cima da lista).
Widget _listaDoDia(List<Treino> treinos, int dia, VoidCallback onNovo) {
  final doDia = treinos.where((t) => t.dias.contains(dia)).toList();
  if (doDia.isEmpty) return _Vazio(dia: dia, onNovo: onNovo);
  final hoje = dia == diaDeHoje;
  final itens = [
    if (hoje) const _LinhaChama(),
    for (final t in doDia) _TreinoCard(treino: t, hoje: hoje),
    if (hoje) const _BauDoInicio(),
    _BotaoNovoTreino(dia: dia, onTap: onNovo),
  ];
  return ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    itemCount: itens.length,
    itemBuilder: (_, i) => itens[i],
  );
}

/// Abaixo dos dias: a chama e as folgas que ainda sobram na semana.
class _LinhaChama extends ConsumerWidget {
  const _LinhaChama();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    if (!(ref.watch(gamificacaoProvider).value ?? true)) {
      return const SizedBox.shrink();
    }
    final c = ref.watch(correnteProvider);
    final livres = folgasLivres(c, hoje: ref.watch(hojeProvider));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Row(
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 20,
            color: AppColors.exec,
          ),
          const SizedBox(width: 5),
          Text(
            c.atual == 0 ? 'Acenda a chama hoje' : diasTxt(c.atual),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              switch (livres) {
                _ when c.atual == 0 => '',
                0 => 'Folgas da semana já usadas',
                1 => 'Você ainda tem 1 folga nesta semana',
                _ => 'Você tem $livres folgas nesta semana',
              },
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 13.5, color: AppColors.dim),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quanto falta para o baú; tocar leva à Subida.
class _BauDoInicio extends ConsumerWidget {
  const _BauDoInicio();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    final s = ref.watch(subidaProvider);
    if (s == null || !(ref.watch(gamificacaoProvider).value ?? true)) {
      return const SizedBox.shrink();
    }
    final abertas = ref.watch(premiosSubidaProvider).value?.portas.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          progressaoVistaInicial.value = VistaProgressao.subida;
          abaSolicitada.value = 2;
        },
        child: CartaoBau(
          subida: s,
          portas: abertas == null ? 0 : s.portasAbertas - abertas,
        ),
      ),
    );
  }
}

class _BotaoNovoTreino extends ConsumerWidget {
  const _BotaoNovoTreino({required this.dia, required this.onTap});

  final int dia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings(ref.watch(idiomaProvider).value ?? Idioma.pt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BotaoTracejado(rotulo: s.novoTreinoNo(dia), onTap: onTap),
    );
  }
}

/// O mesmo treino em 1 série de cada: a saída para o dia de pouca energia.
class _BotaoLeve extends ConsumerWidget {
  const _BotaoLeve({required this.treino});

  final Treino treino;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamiOn = ref.watch(gamificacaoProvider).value ?? true;
    final serie = treino.exercicios.any((e) => e.series > 1)
        ? '1 série de cada.'
        : 'Metade das repetições.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.surface2,
            foregroundColor: AppColors.text,
            minimumSize: const Size(0, 48),
          ),
          onPressed: () => iniciarTreinoComCard(
            context,
            ref,
            titulo: treino.nome,
            exercicios: treino.exercicios,
            treino: treino,
            leve: true,
          ),
          icon: Icon(
            Icons.eco_rounded,
            size: 20,
            color: AppColors.legivel(AppColors.prep),
          ),
          label: Text(
            'Hoje vou de leve · '
            '${fmtMinutos(treinoLeve(treino).duracaoTotalSeg)}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          gamiOn ? '$serie Vale o degrau do mesmo jeito.' : serie,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.dim),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

/// **Modo 7** — faixa de desempenho no topo: sequência, Rating (0..100, o
/// mesmo da aba Progressão) e dias treinados na semana (check-in ou conclusão).
class _FaixaDesempenho extends ConsumerWidget {
  const _FaixaDesempenho({required this.treinos});

  final List<Treino> treinos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings(ref.watch(idiomaProvider).value ?? Idioma.pt);
    final concs = ref.watch(conclusaoProvider).value ?? const <Conclusao>[];
    final checkins = ref.watch(checkinProvider).value ?? const [];
    final prog = ref.watch(progressaoProvider).value ?? const [];
    final insignias = ref.watch(insigniasProvider).value ?? const [];

    final agora = DateTime.now();
    final hoje0 = DateTime(agora.year, agora.month, agora.day);
    final segunda = hoje0.subtract(Duration(days: agora.weekday - 1));
    final proxima = segunda.add(const Duration(days: 7));

    // Dias treinados nesta semana: conclusão OU check-in (o check-in é
    // automático por exercício, então reflete atividade mesmo sem responder a
    // pergunta de fim de treino).
    final diasAtivos = <DateTime>{
      for (final c in concs)
        if (!c.data.isBefore(segunda) && c.data.isBefore(proxima)) c.data,
      for (final c in checkins)
        if (!c.data.isBefore(segunda) && c.data.isBefore(proxima))
          DateTime(c.data.year, c.data.month, c.data.day),
    };
    final previstos = diasAgendados(
      treinos,
    ).where((d) => d <= agora.weekday - 1).length;
    final rating = ratingForma(
      concs,
      treinos,
      prog,
      diasInsignia: diasComInsignia(insignias),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        children: [
          _Stat(
            icone: Icons.local_fire_department_rounded,
            valor: '${ref.watch(correnteProvider).atual}',
            rotulo: s.sequencia,
            cor: AppColors.exec,
          ),
          const SizedBox(width: 8),
          _Stat(
            icone: Icons.speed_rounded,
            valor: '${rating.total}',
            rotulo: 'Rating',
            cor: context.accent,
          ),
          const SizedBox(width: 8),
          _Stat(
            icone: Icons.event_available_rounded,
            valor: previstos == 0 ? '—' : '${diasAtivos.length}/$previstos',
            rotulo: s.semana,
            cor: AppColors.prep,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icone,
    required this.valor,
    required this.rotulo,
    required this.cor,
  });

  final IconData icone;
  final String valor;
  final String rotulo;
  final Color cor;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, size: 16, color: cor),
              const SizedBox(width: 4),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            rotulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.dim, fontSize: 10.5),
          ),
        ],
      ),
    ),
  );
}

/// **Modo 8** — duas visões: Hoje (ação) e Semana (planejamento).
class _ModoAbas extends ConsumerWidget {
  const _ModoAbas({
    required this.treinos,
    required this.verSemana,
    required this.onVerSemana,
    required this.onNovo,
  });

  final List<Treino> treinos;
  final bool verSemana;
  final ValueChanged<bool> onVerSemana;
  final VoidCallback onNovo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings(ref.watch(idiomaProvider).value ?? Idioma.pt);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SubAbas(
            abas: [s.hoje, s.semana],
            selecionado: verSemana ? 1 : 0,
            onSelect: (i) => onVerSemana(i == 1),
          ),
        ),
        Expanded(
          child: verSemana
              ? _SemanaLista(treinos: treinos, onNovo: onNovo)
              : _listaDoDia(treinos, diaDeHoje, onNovo),
        ),
      ],
    );
  }
}

/// Visão da semana inteira (modo 8): cada dia com seus treinos, hoje marcado.
class _SemanaLista extends ConsumerWidget {
  const _SemanaLista({required this.treinos, required this.onNovo});

  final List<Treino> treinos;
  final VoidCallback onNovo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings(ref.watch(idiomaProvider).value ?? Idioma.pt);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        for (var d = 0; d < 7; d++)
          _DiaSemana(dia: d, treinos: treinos, hoje: d == diaDeHoje, s: s),
        const SizedBox(height: 12),
        _BotaoNovoTreino(dia: diaDeHoje, onTap: onNovo),
      ],
    );
  }
}

class _DiaSemana extends StatelessWidget {
  const _DiaSemana({
    required this.dia,
    required this.treinos,
    required this.hoje,
    required this.s,
  });

  final int dia;
  final List<Treino> treinos;
  final bool hoje;
  final Strings s;

  @override
  Widget build(BuildContext context) {
    final doDia = treinos.where((t) => t.dias.contains(dia)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              s.diasLongos[dia],
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: hoje ? context.accent : AppColors.text,
              ),
            ),
            if (hoje) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: context.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  s.hoje,
                  style: TextStyle(
                    color: context.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const Spacer(),
            Text(
              doDia.isEmpty ? '—' : '${doDia.length}',
              style: TextStyle(color: AppColors.dim, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (doDia.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              s.nenhumTreinoEm(s.diasLongos[dia]),
              style: TextStyle(color: AppColors.dim2, fontSize: 12.5),
            ),
          )
        else
          for (final t in doDia)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TreinoLinha(treino: t),
            ),
      ],
    );
  }
}

/// Linha compacta de treino (modo Semana): abre o editor ao tocar; ▶ roda.
class _TreinoLinha extends ConsumerWidget {
  const _TreinoLinha({required this.treino});

  final Treino treino;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = treino.exercicios.length;
    final dur = treino.duracaoTotalSeg;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TreinoEditorScreen(treinoId: treino.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      treino.nome.isEmpty ? 'Novo treino' : treino.nome,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _resumoTreino(n, dur),
                      style: TextStyle(color: AppColors.dim, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _PlayCircle(
                habilitado: treino.exercicios.isNotEmpty,
                onTap: () => iniciarTreinoComCard(
                  context,
                  ref,
                  titulo: treino.nome,
                  exercicios: treino.exercicios,
                  treino: treino,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// **Modo 9** — carrossel de dias: setas, bolinhas e deslize lateral.
class _ModoCarrossel extends ConsumerWidget {
  const _ModoCarrossel({
    required this.treinos,
    required this.dia,
    required this.onDia,
    required this.onNovo,
  });

  final List<Treino> treinos;
  final int dia;
  final ValueChanged<int> onDia;
  final VoidCallback onNovo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings(ref.watch(idiomaProvider).value ?? Idioma.pt);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
          child: Row(
            children: [
              IconButton(
                tooltip: s.diasLongos[(dia + 6) % 7],
                icon: const Icon(Icons.chevron_left),
                onPressed: () => onDia((dia + 6) % 7),
              ),
              // O nome do dia está no topo da tela; aqui só a posição na semana.
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var d = 0; d < 7; d++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: d == dia ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: d == dia
                              ? context.accent
                              : AppColors.lineStrong,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.diasLongos[(dia + 1) % 7],
                icon: const Icon(Icons.chevron_right),
                onPressed: () => onDia((dia + 1) % 7),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (det) {
              final v = det.primaryVelocity ?? 0;
              if (v <= -250) {
                onDia((dia + 1) % 7);
              } else if (v >= 250) {
                onDia((dia + 6) % 7);
              }
            },
            child: _listaDoDia(treinos, dia, onNovo),
          ),
        ),
      ],
    );
  }
}

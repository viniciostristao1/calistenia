import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/medida.dart';
import '../services/checkin_repository.dart';
import '../services/conclusao_repository.dart';
import '../services/drive_resumo_service.dart';
import '../services/idioma_repository.dart';
import '../services/medidas_repository.dart';
import '../services/ponte.dart';
import '../services/tema_repository.dart';
import '../services/treinos_repository.dart';
import '../theme/app_colors.dart';
import '../l10n/strings.dart';
import 'sub_abas.dart';

/// Ícone do botão/folha de medidas: uma RÉGUA (bem distinta do ícone de notas).
const IconData _iconeMedidas = Icons.straighten;

/// Botão das MEDIDAS do corpo p/ a AppBar do Check-in — fica à ESQUERDA do
/// bloco de notas (pedido do usuário). Abre a folha [_MedidasSheet].
/// Sem badge de contagem no topo e sem contador no cabeçalho (pedido do
/// usuário, v0.117.0).
class MedidasButton extends ConsumerWidget {
  const MedidasButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    return IconButton(
      tooltip: s.medidas,
      icon: const Icon(_iconeMedidas),
      onPressed: () => abrirMedidas(context),
    );
  }
}

/// Abre a folha de medidas do corpo (modal).
Future<void> abrirMedidas(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AppColors.bg,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (_) => const _MedidasSheet(),
);

String _duas(int n) => n.toString().padLeft(2, '0');
String _fmtData(DateTime d) => '${_duas(d.day)}/${_duas(d.month)}/${d.year}';
String _fmtDataCurta(DateTime d) => '${_duas(d.day)}/${_duas(d.month)}';

/// Número "limpo": sem casa decimal quando é inteiro (72, não 72.0); senão até
/// 2 casas, sem zero à toa — o peso de balança preserva as 2 casas (56,75) e
/// 56,80 vira 56,8. Vírgula como separador (padrão pt).
String _fmtNum(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  var s = v.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1); // "56.80" -> "56.8"
  return s.replaceAll('.', ',');
}

String _rotuloMetrica(Strings s, MetricaCorporal m) => switch (m) {
  MetricaCorporal.peso => s.peso,
  MetricaCorporal.cintura => s.cintura,
  MetricaCorporal.braco => s.braco,
  MetricaCorporal.peito => s.peito,
  MetricaCorporal.coxa => s.coxa,
};

/// Folha de MEDIDAS: sub-abas Gráfico | Histórico. Gráfico = evolução de UMA
/// métrica (linha de aumento/diminuição + resumo). Histórico = tabela de TODAS
/// as medidas por data, com seta de evolução por valor (comparar o passado).
class _MedidasSheet extends ConsumerStatefulWidget {
  const _MedidasSheet();

  @override
  ConsumerState<_MedidasSheet> createState() => _MedidasSheetState();
}

class _MedidasSheetState extends ConsumerState<_MedidasSheet> {
  MetricaCorporal _metrica = MetricaCorporal.peso;
  int _vista = 0; // 0 = Gráfico, 1 = Histórico

  Future<void> _puxarPonte() async {
    final antes = ref.read(medidasProvider).value;
    final msg = await sincronizarPonte(ref) ??
        'Ponte não conectada. Cole o código em Configurações → Dados → Ponte com o chat.';
    if (mounted) {
      // Mudou pelo chat: refaz a tabela do treinos.md, como na edição à mão.
      if (!identical(antes, ref.read(medidasProvider).value)) _syncMedidasDrive();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    final async = ref.watch(medidasProvider);
    final todas = async.value ?? const <Medida>[];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 10,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        // Altura de conteúdo (até 95% da tela), arrastável; cabeçalho e botão
        // "+ Nova medição" fixos, só o miolo rola (com o controller da sheet).
        child: DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollCtrl) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(_iconeMedidas, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.medidasCorpo,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  // Botão confiável p/ buscar o que o chat deixou (o puxar-para-baixo
                  // compete com o arrastar da folha e nem sempre dispara).
                  IconButton(
                    tooltip: 'Atualizar com o chat',
                    icon: const Icon(Icons.sync),
                    onPressed: _puxarPonte,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (todas.isNotEmpty) ...[
                SubAbas(
                  abas: [s.grafico, s.historico],
                  selecionado: _vista,
                  onSelect: (i) => setState(() => _vista = i),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: async.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (e, _) => Center(child: Text('$e')),
                  // Puxar para baixo = buscar o que o chat deixou (ponte); sem
                  // código de conexão não faz nada (ver services/ponte.dart).
                  data: (_) => RefreshIndicator(
                    onRefresh: _puxarPonte,
                    child: todas.isEmpty
                        ? ListView(
                            controller: scrollCtrl,
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [_vazio(s)],
                          )
                        : ListView(
                            controller: scrollCtrl,
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              if (_vista == 0) ..._filhosGrafico(s, todas) else ..._filhosHistorico(s, todas),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.accent,
                  side: BorderSide(color: context.accent),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => _novaMedicao(s),
                icon: const Icon(Icons.add),
                label: Text(s.novaMedicao),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Gráfico: seletor de métrica + painel (valor atual + variações + linha).
  /// O seletor ocupa a largura toda em 5 partes iguais (nada fica cortado).
  List<Widget> _filhosGrafico(Strings s, List<Medida> todas) => [
    SegmentedButton<MetricaCorporal>(
      segments: [
        for (final m in MetricaCorporal.values)
          ButtonSegment(
            value: m,
            label: Text(
              _rotuloMetrica(s, m),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      selected: {_metrica},
      onSelectionChanged: (v) => setState(() => _metrica = v.first),
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        foregroundColor: AppColors.text,
        selectedBackgroundColor: context.accent,
        selectedForegroundColor: context.onAccent,
        side: BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    const SizedBox(height: 12),
    _PainelMetrica(metrica: _metrica, medidas: todas, s: s),
  ];

  /// Histórico: um cartão por medição + legenda com as unidades.
  List<Widget> _filhosHistorico(Strings s, List<Medida> todas) => [
    _CartoesHistorico(medidas: todas, s: s, onEditar: (m) => _editar(s, m)),
    const SizedBox(height: 8),
    Text(
      s.medidasLegenda,
      style: TextStyle(color: AppColors.dim2, fontSize: 11),
    ),
  ];

  Widget _vazio(Strings s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_iconeMedidas, size: 48, color: AppColors.dim2),
        const SizedBox(height: 12),
        Text(
          s.nenhumaMedida,
          style: TextStyle(color: AppColors.dim),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  /// Atualiza a seção "Medidas do corpo" no treinos.md do Drive após qualquer
  /// mudança da lista (salvar/editar/apagar/desfazer). Best-effort e sem travar
  /// a UI — o serviço reescreve a tabela do estado atual e cuida de fila/retry,
  /// igual aos treinos.
  void _syncMedidasDrive() {
    unawaited(ref.read(driveResumoServiceProvider).enviarAposMedida(
          conclusoes: ref.read(conclusaoProvider).value ?? const [],
          checkins: ref.read(checkinProvider).value ?? const [],
          treinos: ref.read(treinosProvider).value ?? const [],
        ));
  }

  Future<void> _novaMedicao(Strings s) async {
    // SEMPRE cria um registro novo (em branco). Cada medição que o usuário faz é
    // um item do histórico — nunca sobrescreve a anterior. Para alterar uma
    // medição já feita, ele toca na linha dela no Histórico (aí sim edita).
    final r = await _abrirEditor(inicial: null, dataPadrao: DateTime.now());
    if (mounted && r == 'salvou') {
      _syncMedidasDrive();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s.salvo)));
    }
  }

  Future<void> _editar(Strings s, Medida m) async {
    // Snapshot ANTES de abrir (p/ o desfazer, caso a edição vire exclusão).
    final antes = ref.read(medidasProvider).value ?? const <Medida>[];
    final r = await _abrirEditor(inicial: m, dataPadrao: m.data);
    if (!mounted) return;
    if (r == 'excluiu') {
      _syncMedidasDrive();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(s.excluirMedicao),
            action: SnackBarAction(
              label: s.desfazer,
              onPressed: () {
                ref.read(medidasProvider.notifier).restaurar(antes);
                _syncMedidasDrive();
              },
            ),
          ),
        );
    } else if (r == 'salvou') {
      _syncMedidasDrive();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s.salvo)));
    }
  }

  Future<String?> _abrirEditor({
    Medida? inicial,
    required DateTime dataPadrao,
  }) => showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.bg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) =>
        _EditorMedicaoSheet(inicial: inicial, dataPadrao: dataPadrao),
  );
}

/// Painel da métrica escolhida: valor atual grande, variações (desde a 1ª e vs.
/// anterior) e o gráfico de aumento/diminuição.
class _PainelMetrica extends StatelessWidget {
  const _PainelMetrica({
    required this.metrica,
    required this.medidas,
    required this.s,
  });

  final MetricaCorporal metrica;
  final List<Medida> medidas; // mais recente primeiro
  final Strings s;

  @override
  Widget build(BuildContext context) {
    // Só as medições que têm a métrica, em ordem CRONOLÓGICA (antiga → nova).
    final pontos = medidas
        .where((m) => m.valorDe(metrica) != null)
        .toList()
        .reversed
        .toList();
    final unidade = metrica.unidade;

    if (pontos.isEmpty) {
      return _box(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.semDadosMetrica,
                style: TextStyle(color: AppColors.dim),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                s.toqueNovaMedicao,
                style: TextStyle(color: AppColors.dim2, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final valores = [for (final m in pontos) m.valorDe(metrica)!];
    final atual = valores.last;
    final primeiro = valores.first;
    final deltaInicio = atual - primeiro;
    final deltaAnterior = valores.length >= 2
        ? atual - valores[valores.length - 2]
        : null;

    return _box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _rotuloMetrica(s, metrica),
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                _fmtNum(atual),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unidade,
                  style: TextStyle(color: AppColors.dim, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _DeltaChip(
                rotulo: s.desdeInicio,
                delta: deltaInicio,
                unidade: unidade,
              ),
              if (deltaAnterior != null)
                _DeltaChip(
                  rotulo: s.vsAnterior,
                  delta: deltaAnterior,
                  unidade: unidade,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (valores.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                s.precisaDuasMedicoes,
                style: TextStyle(color: AppColors.dim, fontSize: 12.5),
              ),
            )
          else
            SizedBox(
              height: 170,
              child: CustomPaint(
                painter: _GraficoMedidaPainter(
                  valores: valores,
                  datas: [for (final m in pontos) m.data],
                  accent: context.accent,
                ),
                child: const SizedBox.expand(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _box({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

/// Pílula de variação: seta p/ cima (verde) ou p/ baixo (vermelha) + o valor.
class _DeltaChip extends StatelessWidget {
  const _DeltaChip({
    required this.rotulo,
    required this.delta,
    required this.unidade,
  });

  final String rotulo;
  final double delta;
  final String unidade;

  @override
  Widget build(BuildContext context) {
    final sobe = delta > 0.0001;
    final desce = delta < -0.0001;
    final cor = sobe
        ? AppColors.legivel(AppColors.prep)
        : desce
        ? AppColors.legivel(AppColors.danger)
        : AppColors.dim;
    final icone = sobe
        ? Icons.arrow_upward_rounded
        : desce
        ? Icons.arrow_downward_rounded
        : Icons.remove_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 14, color: cor),
          const SizedBox(width: 4),
          Text(
            '${_fmtNum(delta.abs())} $unidade',
            style: TextStyle(
              color: cor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          Text(rotulo, style: TextStyle(color: AppColors.dim, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Histórico: um CARTÃO por medição (mais recente em cima). Cada cartão mostra
/// a data + grade com as métricas PREENCHIDAS (rótulo com unidade + valor +
/// setinha vs. o valor anterior daquela métrica). Métrica vazia nem aparece
/// (sem traço "–"). Tocar no cartão edita (altura mínima de 48dp).
class _CartoesHistorico extends StatelessWidget {
  const _CartoesHistorico({
    required this.medidas,
    required this.s,
    required this.onEditar,
  });

  final List<Medida> medidas; // mais recente primeiro
  final Strings s;
  final void Function(Medida) onEditar;

  @override
  Widget build(BuildContext context) {
    // Delta por (id da medição, métrica): valor − valor anterior daquela
    // métrica (na ordem cronológica, pulando medições que não a têm).
    final asc = medidas.reversed.toList(); // antiga → nova
    final deltas = <String, Map<MetricaCorporal, double?>>{};
    for (final metrica in MetricaCorporal.values) {
      double? prev;
      for (final m in asc) {
        final v = m.valorDe(metrica);
        if (v == null) continue;
        (deltas[m.id] ??= {})[metrica] = prev == null ? null : v - prev;
        prev = v;
      }
    }

    final filhos = <Widget>[];
    for (var i = 0; i < medidas.length; i++) {
      if (i > 0) filhos.add(const SizedBox(height: 10));
      final medida = medidas[i];
      filhos.add(
        _CartaoMedicao(
          medida: medida,
          s: s,
          deltas: deltas[medida.id] ?? const {},
          onTap: () => onEditar(medida),
        ),
      );
    }
    return Column(children: filhos);
  }
}

/// Um cartão de medição: data + grade de até 3 colunas com as métricas.
/// Só entra na grade quem tem valor (o resto nem é mostrado).
class _CartaoMedicao extends StatelessWidget {
  const _CartaoMedicao({
    required this.medida,
    required this.s,
    required this.deltas,
    required this.onTap,
  });

  final Medida medida;
  final Strings s;
  final Map<MetricaCorporal, double?> deltas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final comValor = [
      for (final m in MetricaCorporal.values)
        if (medida.valorDe(m) != null) m,
    ];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    _fmtDataCurta(medida.data),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.dim,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, c) {
                  // Célula com ~76dp de altura em qualquer largura (sem
                  // estouro e sem sobra): a grade só define a largura.
                  final chipW = (c.maxWidth - 16) / 3;
                  return GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: chipW / 76,
                    children: [
                      for (final m in comValor)
                        _MiniMetrica(
                          s: s,
                          metrica: m,
                          valor: medida.valorDe(m)!,
                          delta: deltas[m],
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uma medida dentro do cartão: rótulo com unidade + valor + evolução.
/// A linha da evolução sempre ocupa a mesma altura (alinhamento estável).
class _MiniMetrica extends StatelessWidget {
  const _MiniMetrica({
    required this.s,
    required this.metrica,
    required this.valor,
    required this.delta,
  });

  final Strings s;
  final MetricaCorporal metrica;
  final double valor;
  final double? delta;

  @override
  Widget build(BuildContext context) {
    final sobe = delta != null && delta! > 0.0001;
    final desce = delta != null && delta! < -0.0001;
    final cor = sobe
        ? AppColors.legivel(AppColors.prep)
        : desce
        ? AppColors.legivel(AppColors.danger)
        : AppColors.dim;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_rotuloMetrica(s, metrica)} (${metrica.unidade})',
            style: TextStyle(
              color: AppColors.dim,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            _fmtNum(valor),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 14,
            child: delta == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sobe
                            ? Icons.arrow_upward_rounded
                            : desce
                            ? Icons.arrow_downward_rounded
                            : Icons.remove_rounded,
                        size: 12,
                        color: cor,
                      ),
                      if (sobe || desce)
                        Text(
                          _fmtNum(delta!.abs()),
                          style: TextStyle(
                            color: cor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Editor de uma medição: data + os 5 campos (todos opcionais) + (ao editar)
/// um botão de excluir. Devolve pelo Navigator: `'salvou'`, `'excluiu'` ou nada.
class _EditorMedicaoSheet extends ConsumerStatefulWidget {
  const _EditorMedicaoSheet({required this.inicial, required this.dataPadrao});

  final Medida? inicial;
  final DateTime dataPadrao;

  @override
  ConsumerState<_EditorMedicaoSheet> createState() =>
      _EditorMedicaoSheetState();
}

class _EditorMedicaoSheetState extends ConsumerState<_EditorMedicaoSheet> {
  late DateTime _data;
  late final Map<MetricaCorporal, TextEditingController> _ctls;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _data = DateTime(
      widget.dataPadrao.year,
      widget.dataPadrao.month,
      widget.dataPadrao.day,
    );
    _ctls = {
      for (final m in MetricaCorporal.values)
        m: TextEditingController(
          text: widget.inicial?.valorDe(m) == null
              ? ''
              : _fmtNum(widget.inicial!.valorDe(m)!),
        ),
    };
  }

  @override
  void dispose() {
    for (final c in _ctls.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Aceita vírgula ou ponto; vazio/invalido → null.
  double? _parse(String raw) {
    final t = raw.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2015),
      lastDate: DateTime(hoje.year, hoje.month, hoje.day),
    );
    if (escolhida != null) {
      setState(
        () => _data = DateTime(
          escolhida.year,
          escolhida.month,
          escolhida.day,
        ),
      );
    }
  }

  Future<void> _salvar(Strings s) async {
    final valores = {
      for (final m in MetricaCorporal.values) m: _parse(_ctls[m]!.text),
    };
    if (valores.values.every((v) => v == null)) {
      setState(() => _erro = s.preenchaAlgo);
      return;
    }
    // Só reaproveita o id quando está EDITANDO uma medição existente (linha do
    // Histórico). "Nova medição" tem inicial == null → vira um registro novo,
    // mesmo que já exista outra no mesmo dia (o usuário quer TODAS no histórico).
    final notifier = ref.read(medidasProvider.notifier);
    final m = Medida(
      id: widget.inicial?.id,
      data: _data,
      peso: valores[MetricaCorporal.peso],
      cintura: valores[MetricaCorporal.cintura],
      braco: valores[MetricaCorporal.braco],
      peito: valores[MetricaCorporal.peito],
      coxa: valores[MetricaCorporal.coxa],
    );
    await notifier.salvar(m);
    if (mounted) Navigator.of(context).pop('salvou');
  }

  Future<void> _excluir(Strings s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(s.excluirMedicao),
        content: Text(s.excluirMedicaoDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              s.apagar,
              style: TextStyle(color: AppColors.legivel(AppColors.danger)),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(medidasProvider.notifier).remover(widget.inicial!.id);
    if (mounted) Navigator.of(context).pop('excluiu');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final idioma = ref.watch(idiomaProvider).value ?? Idioma.pt;
    final s = Strings(idioma);
    final editando = widget.inicial != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 10,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      editando ? s.editarMedicao : s.novaMedicao,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (editando)
                    IconButton(
                      tooltip: s.excluirMedicao,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      onPressed: () => _excluir(s),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Data (tocar abre o seletor).
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _escolherData,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: context.accent,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        s.data,
                        style: TextStyle(color: AppColors.dim, fontSize: 13),
                      ),
                      const Spacer(),
                      Text(
                        _fmtData(_data),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: AppColors.dim,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final m in MetricaCorporal.values) ...[
                _CampoMetrica(
                  rotulo: _rotuloMetrica(s, m),
                  unidade: m.unidade,
                  controller: _ctls[m]!,
                ),
                const SizedBox(height: 10),
              ],
              if (_erro != null) ...[
                const SizedBox(height: 2),
                Text(
                  _erro!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12.5,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: context.accent,
                  foregroundColor: context.onAccent,
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () => _salvar(s),
                icon: const Icon(Icons.check_rounded),
                label: Text(s.salvar),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Um campo numérico do editor (rótulo + unidade à direita).
class _CampoMetrica extends StatelessWidget {
  const _CampoMetrica({
    required this.rotulo,
    required this.unidade,
    required this.controller,
  });

  final String rotulo;
  final String unidade;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            rotulo,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              isDense: true,
              hintText: '—',
              hintStyle: TextStyle(color: AppColors.dim2),
              suffixText: ' $unidade',
              suffixStyle: TextStyle(color: AppColors.dim, fontSize: 13),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.accent),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Gráfico de linha da métrica ao longo do tempo. Cada segmento é colorido pela
/// direção: subida = verde ([AppColors.prep]), descida = vermelho
/// ([AppColors.danger]), igual = cinza. Pontos espaçados por índice (ordem
/// cronológica); rótulos de min/max e das datas das pontas.
class _GraficoMedidaPainter extends CustomPainter {
  _GraficoMedidaPainter({
    required this.valores,
    required this.datas,
    required this.accent,
  });

  final List<double> valores; // cronológico (antigo → novo), >= 2
  final List<DateTime> datas;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 6.0, padR = 6.0, padTop = 18.0, padBot = 22.0;
    final w = size.width - padL - padR;
    final h = size.height - padTop - padBot;

    var vMin = valores.reduce((a, b) => a < b ? a : b);
    var vMax = valores.reduce((a, b) => a > b ? a : b);
    if (vMax == vMin) {
      // Série plana: dá uma folga p/ a linha ficar centralizada.
      vMin -= 1;
      vMax += 1;
    }
    final range = vMax - vMin;
    final n = valores.length;

    double x(int i) => padL + (n == 1 ? w / 2 : w * i / (n - 1));
    double y(double v) => padTop + h - ((v - vMin) / range) * h;

    // Linhas-guia faint no topo (máx) e na base (mín).
    final guia = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(padL, padTop), Offset(padL + w, padTop), guia);
    canvas.drawLine(
      Offset(padL, padTop + h),
      Offset(padL + w, padTop + h),
      guia,
    );

    // Segmentos coloridos pela direção.
    for (var i = 0; i < n - 1; i++) {
      final sobe = valores[i + 1] > valores[i];
      final desce = valores[i + 1] < valores[i];
      final cor = sobe
          ? AppColors.legivel(AppColors.prep)
          : desce
          ? AppColors.legivel(AppColors.danger)
          : AppColors.dim;
      final p = Paint()
        ..color = cor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(x(i), y(valores[i])),
        Offset(x(i + 1), y(valores[i + 1])),
        p,
      );
    }

    // Pontos (o último em destaque com o accent).
    for (var i = 0; i < n; i++) {
      final ultimo = i == n - 1;
      final dot = Paint()
        ..color = ultimo ? accent : AppColors.text
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x(i), y(valores[i])), ultimo ? 4.5 : 2.6, dot);
    }

    // Rótulos: máx (topo-esq), mín (base-esq), data da 1ª e da última ponta.
    _texto(canvas, _fmtNum(vMax), Offset(padL, 1), AppColors.dim, 10);
    _texto(
      canvas,
      _fmtNum(vMin),
      Offset(padL, padTop + h + 2),
      AppColors.dim,
      10,
    );
    _texto(
      canvas,
      _fmtDataCurta(datas.first),
      Offset(padL, size.height - 12),
      AppColors.dim2,
      9.5,
    );
    _texto(
      canvas,
      _fmtDataCurta(datas.last),
      Offset(size.width - padR, size.height - 12),
      AppColors.dim2,
      9.5,
      alinharDireita: true,
    );
  }

  void _texto(
    Canvas canvas,
    String txt,
    Offset pos,
    Color cor,
    double tam, {
    bool alinharDireita = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: txt,
        style: TextStyle(
          color: cor,
          fontSize: tam,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = alinharDireita ? pos.dx - tp.width : pos.dx;
    tp.paint(canvas, Offset(dx, pos.dy));
  }

  @override
  bool shouldRepaint(_GraficoMedidaPainter old) =>
      old.valores != valores || old.accent != accent;
}

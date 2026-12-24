import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/checkin_repository.dart';
import '../../services/lembretes_service.dart';
import '../../services/progressao_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/format.dart';
import '../../util/fundos.dart';
import '../../util/messenger.dart';

/// Estilo único dos rótulos do editor (séries, repetições, um lado por vez,
/// preparação, etc.) — todos com a MESMA fonte e tamanho.
const _kLabelEditor = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

/// Abre a folha de edição de um exercício. Retorna o exercício editado
/// (ou `null` se cancelado). Passe `existente` para editar; `null` para criar.
Future<Exercicio?> showExercicioEditor(
  BuildContext context,
  Exercicio? existente,
) {
  return showModalBottomSheet<Exercicio>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true, // não encostar na barra de status (relógio/bateria)
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ExercicioEditor(existente: existente),
  );
}

class _ExercicioEditor extends ConsumerStatefulWidget {
  const _ExercicioEditor({required this.existente});

  final Exercicio? existente;

  @override
  ConsumerState<_ExercicioEditor> createState() => _ExercicioEditorState();
}

class _ExercicioEditorState extends ConsumerState<_ExercicioEditor> {
  late final TextEditingController _nomeCtrl;
  late int _prep;
  late int _exec;
  late int _desc;
  late int _reps;
  late int _series;
  late bool _unilateral; // um lado por vez (ex.: um braço)
  late bool _longo; // exercício longo (bicicleta): min:seg + segue minimizado
  List<int>? _descansos; // descanso por série; null = descanso único (_desc)
  late double _peso;
  late int _cor;
  String? _fundo; // imagem de fundo do cronômetro (asset); null = nenhum

  @override
  void initState() {
    super.initState();
    final e = widget.existente;
    _nomeCtrl = TextEditingController(text: e?.nome ?? '');
    // Rebuild ao digitar: o botão "Salvar exercício" (flutuante) só aparece
    // quando o texto difere do original.
    _nomeCtrl.addListener(_aoDigitarNome);
    _prep = e?.preparacaoSeg ?? 10;
    _exec = e?.execucaoSeg ?? 3;
    _desc = e?.descansoSeg ?? 60;
    _reps = e?.repeticoes ?? 10;
    _series = e?.series ?? 3;
    _unilateral = e?.unilateral ?? false;
    _longo = e?.longo ?? false;
    _descansos = e?.descansos == null ? null : List<int>.of(e!.descansos!);
    _peso = e?.pesoKg ?? 0;
    _cor = e?.corIndex ?? 0;
    _fundo = e?.fundo;
  }

  void _aoDigitarNome() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nomeCtrl.removeListener(_aoDigitarNome);
    _nomeCtrl.dispose();
    super.dispose();
  }

  /// O usuário mexeu em algo? (compara com o estado inicial — edição: o
  /// exercício original; novo: os valores padrão da folha).
  bool get _temAlteracoes {
    final e = widget.existente;
    final nome = _nomeCtrl.text.trim();
    if (e == null) {
      return nome.isNotEmpty ||
          _prep != 10 ||
          _exec != 3 ||
          _desc != 60 ||
          _reps != 10 ||
          _series != 3 ||
          _unilateral ||
          _longo ||
          _descansos != null ||
          _peso != 0 ||
          _cor != 0 ||
          _fundo != null;
    }
    return nome != e.nome ||
        _prep != e.preparacaoSeg ||
        _exec != e.execucaoSeg ||
        _desc != e.descansoSeg ||
        _reps != e.repeticoes ||
        _series != e.series ||
        _unilateral != e.unilateral ||
        _longo != e.longo ||
        _peso != e.pesoKg ||
        _cor != e.corIndex ||
        _fundo != e.fundo ||
        !_mesmosDescansos(e.descansos);
  }

  bool _mesmosDescansos(List<int>? original) {
    final a = _descansos;
    if (a == null || original == null) return a == original;
    if (a.length != original.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != original[i]) return false;
    }
    return true;
  }

  /// Mantém a lista de descansos por série do tamanho de `_series` (preenche
  /// novos com o descanso padrão, corta os que sobram).
  void _ajustarDescansos() {
    final d = _descansos;
    if (d == null) return;
    if (d.length < _series) {
      d.addAll(List<int>.filled(_series - d.length, _desc));
    } else if (d.length > _series) {
      d.removeRange(_series, d.length);
    }
  }

  void _mudarSeries(int novo) {
    setState(() {
      _series = novo.clamp(1, 99);
      _ajustarDescansos();
    });
  }

  Future<void> _salvar() async {
    if (_descansos != null) _ajustarDescansos();
    final nomeNovo = _nomeCtrl.text.trim().isEmpty
        ? 'Exercício'
        : _nomeCtrl.text.trim();
    final nomeAntigo = widget.existente?.nome.trim() ?? '';
    // Renomeou um exercício existente? Leva o HISTÓRICO junto (progressão +
    // check-ins) — senão o gráfico orfana e abre um novo vazio. A migração vem
    // ANTES do garantirBaseline, que então não cria linha de base fantasma.
    if (widget.existente != null &&
        nomeAntigo.isNotEmpty &&
        nomeNovo != nomeAntigo) {
      final prog = await ref.read(progressaoProvider.future);
      final checks = await ref.read(checkinProvider.future);
      final colide = prog.any((r) => r.exercicio.trim() == nomeNovo) ||
          checks.any((c) => c.exercicio.trim() == nomeNovo);
      if (colide && mounted) {
        final juntar = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Juntar históricos?'),
            content: Text(
                '“$nomeNovo” já tem registros. Juntar o histórico de “$nomeAntigo” nele?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Juntar'),
              ),
            ],
          ),
        );
        if (juntar != true) return;
      }
      final movProg = await ref
          .read(progressaoProvider.notifier)
          .renomear(nomeAntigo, nomeNovo);
      final movCheck = await ref
          .read(checkinProvider.notifier)
          .renomear(nomeAntigo, nomeNovo);
      final total = movProg + movCheck;
      if (total > 0 && mounted) {
        scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
              content: Text(
                  'Histórico movido para “$nomeNovo” '
                  '($total registro${total == 1 ? '' : 's'}).')),
        );
      }
    }
    final e = (widget.existente ?? Exercicio(nome: ''))
      ..nome = nomeNovo
      ..preparacaoSeg = _prep
      ..execucaoSeg = _exec < 0
          ? 0
          : _exec // 0 = execução ausente (removida)
      ..descansoSeg = _desc
      ..repeticoes = _reps < 1 ? 1 : _reps
      ..series = _series < 1 ? 1 : _series
      ..unilateral = _unilateral
      ..longo = _longo
      ..descansos = _descansos == null ? null : List<int>.of(_descansos!)
      ..pesoKg = _peso < 0 ? 0 : _peso
      ..corIndex = _cor
      ..fundo = _fundo;
    // Todo exercício já entra na Progressão como "alvo a bater" (linha de base
    // = repetições + peso atuais). Não duplica se já tiver registro.
    ref
        .read(progressaoProvider.notifier)
        .garantirBaseline(e.nome, e.repeticoes, e.pesoKg);
    if (!mounted) return;
    Navigator.of(context).pop(e);
  }

  /// Copia o nome do exercício para a área de transferência (p/ mandar a alguém).
  void _copiarNome() {
    final nome = _nomeCtrl.text.trim();
    if (nome.isEmpty) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Escreva o nome do exercício primeiro.')),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: nome));
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('Copiado: $nome')),
    );
  }

  /// A seção de descanso: um descanso único (padrão) OU um por série.
  List<Widget> _descansoSection() {
    final d = _descansos;
    if (d == null) {
      return [
        _TempoLinha(
          rotulo: 'Descanso',
          detalhe: 'entre séries',
          cor: AppColors.legivel(AppColors.rest),
          segundos: _desc,
          aoLigar: 60,
          onChanged: (v) => setState(() => _desc = v),
        ),
        if (_series > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.legivel(AppColors.rest),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              onPressed: () =>
                  setState(() => _descansos = List<int>.filled(_series, _desc)),
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Descanso diferente por série'),
            ),
          ),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            const _Ponto(AppColors.rest),
            const Expanded(
              child: Text('Descanso por série', style: _kLabelEditor),
            ),
            TextButton(
              onPressed: () => setState(() => _descansos = null),
              child: const Text('Um só'),
            ),
          ],
        ),
      ),
      for (var s = 0; s < d.length; s++)
        _TempoLinha(
          rotulo: 'Após série ${s + 1}',
          cor: AppColors.legivel(AppColors.rest),
          segundos: d[s],
          aoLigar: 5,
          onChanged: (v) => setState(() => d[s] = v),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final alterou = _temAlteracoes;
    return Stack(
      children: [
        _conteudo(bottom, alterou),
        // "Salvar exercício" FLUTUANTE: só surge quando o usuário altera algo;
        // fica ancorado embaixo, sobre o conteúdo, na cor do tema.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !alterou,
            child: AnimatedSlide(
              offset: alterou ? Offset.zero : const Offset(0, 1.3),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: AnimatedOpacity(
                opacity: alterou ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: context.accent,
                      foregroundColor: context.onAccent,
                      minimumSize: const Size.fromHeight(56),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 8,
                      shadowColor: Colors.black54,
                    ),
                    onPressed: _salvar,
                    child: const Text('Salvar exercício'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _conteudo(double bottom, bool alterou) => Padding(
    padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottom),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.lineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Voltar',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.existente == null
                      ? 'Novo exercício'
                      : 'Editar exercício',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copiar o nome do exercício',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded),
                onPressed: _copiarNome,
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nomeCtrl,
            autofocus: widget.existente == null,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'Ex.: Flexão, Agachamento, Prancha…',
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              // A cor do exercício (escolhida mais abaixo).
              prefixIcon: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: _Ponto(AppColors.corExercicio(_cor), tamanho: 14),
              ),
              suffixIcon: Icon(Icons.edit_outlined, color: AppColors.dim),
            ),
          ),
          const SizedBox(height: 12),
          _Bloco(
            children: [
              _LinhaPasso(
                rotulo: 'Séries',
                valorTexto: '$_series',
                onMenos: () => _mudarSeries(_series - 1),
                onMais: () => _mudarSeries(_series + 1),
                onTapValor: () async {
                  final v = await _pedirNumero(context, 'Séries', _series, 1);
                  if (v != null) _mudarSeries(v);
                },
              ),
              _LinhaPasso(
                rotulo: 'Repetições',
                valorTexto: '$_reps',
                onMenos: () =>
                    setState(() => _reps = (_reps - 1).clamp(1, 999)),
                onMais: () =>
                    setState(() => _reps = (_reps + 1).clamp(1, 999)),
                onTapValor: () async {
                  final v = await _pedirNumero(context, 'Repetições', _reps, 1);
                  if (v != null) setState(() => _reps = v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _unilateral,
                onChanged: (v) => setState(() => _unilateral = v),
                activeThumbColor: context.onAccent,
                activeTrackColor: context.accent,
                title: const Text('Um lado por vez', style: _kLabelEditor),
                subtitle: Text(
                  'Um lado e depois o outro, em cada série',
                  style: TextStyle(color: AppColors.dim, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Bloco(
            children: [
              _TempoLinha(
                rotulo: 'Preparação',
                cor: AppColors.legivel(AppColors.prep),
                segundos: _prep,
                aoLigar: 10,
                onChanged: (v) => setState(() => _prep = v),
              ),
              _TempoLinha(
                // Longo (bicicleta): a duração é digitada/ajustada em MINUTOS.
                rotulo: _longo ? 'Duração' : 'Execução',
                detalhe: _longo ? 'em minutos' : 'por repetição',
                cor: AppColors.legivel(AppColors.exec),
                segundos: _exec,
                aoLigar: _longo ? 60 : 3,
                passo: 1, // ajuste fino: uma flexão pode durar 2, 3, 4s…
                emMinutos: _longo,
                maximo: _longo ? 7200 : 3600,
                onChanged: (v) => setState(() => _exec = v),
              ),
              ..._descansoSection(),
            ],
          ),
          const SizedBox(height: 12),
          _Bloco(
            children: [
              _LinhaPasso(
                rotulo: 'Peso',
                valorTexto: _peso > 0 ? fmtPeso(_peso) : '0 kg',
                onMenos: () =>
                    setState(() => _peso = (_peso - 2.5).clamp(0, 999)),
                onMais: () =>
                    setState(() => _peso = (_peso + 2.5).clamp(0, 999)),
                onTapValor: () async {
                  final v = await _pedirPeso(context, _peso);
                  if (v != null) setState(() => _peso = v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _longo,
                onChanged: (v) {
                  setState(() {
                    _longo = v;
                    // Começa em 1 min (o campo de minutos não mostra "3s").
                    if (v && _exec < 60) _exec = 60;
                  });
                  if (v) LembretesService.instance.pedirPermissao();
                },
                activeThumbColor: context.onAccent,
                activeTrackColor: context.accent,
                title: const Text(
                  'Exercício longo (bicicleta)',
                  style: _kLabelEditor,
                ),
                subtitle: Text(
                  'Tempo em minutos (14:59) e aviso quando terminar',
                  style: TextStyle(color: AppColors.dim, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Bloco(
            children: [
              const SizedBox(height: 8),
              _SeletorCor(
                selecionado: _cor,
                onSelect: (i) => setState(() => _cor = i),
              ),
              const SizedBox(height: 20),
              _SeletorFundo(
                selecionado: _fundo,
                onSelect: (f) => setState(() => _fundo = f),
              ),
              const SizedBox(height: 8),
            ],
          ),
          const SizedBox(height: 12),
          _Resumo(
            series: _series,
            reps: _reps,
            execSeg: _exec,
            descSeg: _desc,
            descansos: _descansos,
            unilateral: _unilateral,
            duracaoSeg: Treino(
              nome: '',
              exercicios: [
                Exercicio(
                  nome: '',
                  preparacaoSeg: _prep,
                  execucaoSeg: _exec,
                  descansoSeg: _desc,
                  repeticoes: _reps,
                  series: _series,
                  descansos: _descansos,
                  unilateral: _unilateral,
                ),
              ],
            ).duracaoTotalSeg,
          ),
          // espaço p/ o botão flutuante não cobrir o fim do conteúdo
          if (alterou) const SizedBox(height: 92),
        ],
      ),
    ),
  );
}

/// Cartão que agrupa linhas do editor.
class _Bloco extends StatelessWidget {
  const _Bloco({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _Ponto extends StatelessWidget {
  const _Ponto(this.cor, {this.tamanho = 10});

  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Container(
    width: tamanho,
    height: tamanho,
    margin: EdgeInsets.only(
      left: tamanho > 10 ? 16 : 0,
      right: tamanho > 10 ? 12 : 10,
    ),
    decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
  );
}

/// Linha de um tempo (preparação/execução/descanso), em segundos. Em 0 a etapa
/// não existe ("sem"); o + a liga de novo com [aoLigar].
class _TempoLinha extends StatelessWidget {
  const _TempoLinha({
    required this.rotulo,
    required this.cor,
    required this.segundos,
    required this.aoLigar,
    required this.onChanged,
    this.detalhe,
    this.passo = 5,
    this.emMinutos = false,
    this.maximo = 3600,
  });

  final String rotulo;
  final String? detalhe;
  final Color cor;
  final int segundos;
  final int aoLigar;
  final int passo;
  final bool emMinutos; // ajuste/digitação em MINUTOS (ex.: bicicleta)
  final int maximo; // teto do valor em segundos
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = emMinutos ? 60 : passo;
    return _LinhaPasso(
      rotulo: rotulo,
      detalhe: detalhe,
      cor: cor,
      valorTexto: segundos <= 0
          ? 'sem'
          : segundos < 60
          ? '${segundos}s'
          : '${segundos ~/ 60}:${(segundos % 60).toString().padLeft(2, '0')}',
      onMenos: () => onChanged((segundos - p).clamp(0, maximo)),
      onMais: () => onChanged(
        segundos <= 0 ? aoLigar : (segundos + p).clamp(0, maximo),
      ),
      onTapValor: () async {
        final v = await _pedirNumero(
          context,
          '$rotulo (${emMinutos ? 'minutos' : 'segundos'})',
          emMinutos ? (segundos / 60).round() : segundos,
          0,
        );
        if (v != null) onChanged((emMinutos ? v * 60 : v).clamp(0, maximo));
      },
    );
  }
}

/// Rótulo à esquerda, − valor + à direita. Tocar no valor abre a digitação.
class _LinhaPasso extends StatelessWidget {
  const _LinhaPasso({
    required this.rotulo,
    required this.valorTexto,
    required this.onMenos,
    required this.onMais,
    required this.onTapValor,
    this.detalhe,
    this.cor,
  });

  final String rotulo;
  final String? detalhe;
  final Color? cor; // com cor: ponto antes do rótulo e valor colorido
  final String valorTexto;
  final VoidCallback onMenos;
  final VoidCallback onMais;
  final VoidCallback onTapValor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (cor != null) _Ponto(cor!),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo, style: _kLabelEditor),
                if (detalhe != null)
                  Text(
                    detalhe!,
                    style: TextStyle(color: AppColors.dim, fontSize: 13),
                  ),
              ],
            ),
          ),
          _BotaoPasso(icon: Icons.remove, dica: 'Menos', onTap: onMenos),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTapValor,
            child: Container(
              width: 68,
              height: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              // Letra grande do aparelho: encolhe em vez de quebrar.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  valorTexto,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: cor ?? AppColors.text,
                  ),
                ),
              ),
            ),
          ),
          _BotaoPasso(icon: Icons.add, dica: 'Mais', onTap: onMais),
        ],
      ),
    );
  }
}

/// Resuminho em linguagem natural do que o cronômetro vai fazer.
class _Resumo extends StatelessWidget {
  const _Resumo({
    required this.series,
    required this.reps,
    required this.execSeg,
    required this.descSeg,
    required this.descansos,
    required this.unilateral,
    required this.duracaoSeg,
  });

  final int duracaoSeg;
  final int series;
  final int reps;
  final int execSeg;
  final int descSeg;
  final List<int>? descansos;
  final bool unilateral;

  String get _serieTxt {
    if (execSeg <= 0) return 'sem execução';
    return reps > 1
        ? '$reps reps de ${fmtSeg(execSeg)}'
        : 'segure ${fmtSeg(execSeg)}';
  }

  String get _descTxt {
    final lista = descansos;
    if (lista != null && lista.isNotEmpty) {
      var mn = 1 << 30, mx = 0, ativos = 0;
      for (final d in lista) {
        if (d > 0) {
          ativos++;
          if (d < mn) mn = d;
          if (d > mx) mx = d;
        }
      }
      if (ativos == 0) return '';
      return mn == mx
          ? ' · descanso ${fmtSeg(mn)}'
          : ' · descanso ${fmtSeg(mn)}–${fmtSeg(mx)}';
    }
    return descSeg > 0 ? ' · descanso ${fmtSeg(descSeg)}' : '';
  }

  @override
  Widget build(BuildContext context) {
    final serieTxt = _serieTxt;
    final descTxt = _descTxt;
    final vezes = series > 1 ? '$series séries' : '1 série';
    final ladoTxt = unilateral ? ' · um lado por vez' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: AppColors.dim),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$vezes de ($serieTxt)$descTxt$ladoTxt'
              ' · cerca de ${fmtMinutos(duracaoSeg)}',
              style: TextStyle(color: AppColors.dim, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seletor de cor (marca do exercício): 10 bolinhas.
class _SeletorCor extends StatelessWidget {
  const _SeletorCor({required this.selecionado, required this.onSelect});

  final int selecionado;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cor do exercício', style: _kLabelEditor),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < AppColors.paletaExercicio.length; i++)
              GestureDetector(
                onTap: () => onSelect(i),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.corExercicio(i),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i == selecionado
                          ? AppColors.text
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: i == selecionado
                      ? const Icon(
                          Icons.check,
                          size: 18,
                          color: Color(0xFF06111F),
                        )
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Seletor de imagem de fundo do cronômetro (miniaturas; a 1ª é "nenhuma").
class _SeletorFundo extends StatelessWidget {
  const _SeletorFundo({required this.selecionado, required this.onSelect});

  final String? selecionado;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Imagem de fundo do cronômetro', style: _kLabelEditor),
        const SizedBox(height: 4),
        Text(
          'Motivação atrás do contador deste exercício.',
          style: TextStyle(color: AppColors.dim, fontSize: 13),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _MiniaturaFundo(
                selecionado: selecionado == null,
                onTap: () => onSelect(null),
              ),
              for (final f in fundosDisponiveis)
                _MiniaturaFundo(
                  asset: fundoAsset(f),
                  selecionado: selecionado == f,
                  onTap: () => onSelect(f),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniaturaFundo extends StatelessWidget {
  const _MiniaturaFundo({
    this.asset,
    required this.selecionado,
    required this.onTap,
  });

  final String? asset;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        margin: const EdgeInsets.only(right: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selecionado ? context.accent : AppColors.line,
            width: selecionado ? 3 : 1,
          ),
        ),
        child: asset == null
            ? Center(child: Icon(Icons.block, color: AppColors.dim2, size: 22))
            : Image.asset(asset!, fit: BoxFit.cover),
      ),
    );
  }
}

class _BotaoPasso extends StatelessWidget {
  const _BotaoPasso({
    required this.icon,
    required this.dica,
    required this.onTap,
  });

  final IconData icon;
  final String dica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: dica,
      child: Material(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, size: 20, color: AppColors.text),
          ),
        ),
      ),
    );
  }
}

Future<double?> _pedirPeso(BuildContext context, double atual) {
  final txt = atual <= 0
      ? ''
      : (atual == atual.roundToDouble()
            ? atual.toInt().toString()
            : atual.toString().replaceAll('.', ','));
  final ctrl = TextEditingController(text: txt);
  return showDialog<double>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Peso (kg)'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: const InputDecoration(hintText: 'Ex.: 10 ou 2,5'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () {
            final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
            Navigator.pop(context, v == null || v < 0 ? null : v);
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

Future<int?> _pedirNumero(
  BuildContext context,
  String titulo,
  int atual,
  int minimo,
) {
  final ctrl = TextEditingController(text: '$atual');
  return showDialog<int>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(titulo),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(hintText: 'Digite um número'),
        onSubmitted: (_) => _confirmarNumero(context, ctrl, minimo),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => _confirmarNumero(context, ctrl, minimo),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void _confirmarNumero(
  BuildContext context,
  TextEditingController ctrl,
  int minimo,
) {
  final v = int.tryParse(ctrl.text);
  Navigator.pop(context, v == null ? null : (v < minimo ? minimo : v));
}

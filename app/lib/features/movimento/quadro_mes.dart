import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/conclusao_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/quadro_repository.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/dias.dart';
import '../../util/fundos.dart';
import '../../util/gamificacao.dart';
import '../../util/subida.dart';
import '../subida/cartao_bau.dart';
import 'efeitos.dart';
import 'laco.dart';

const _chaveQuadroVisto = 'quadro_visto_v1';

/// **O quadro do mês** (modo Movimento): cada dia praticado abre um pedaço da imagem. A
/// imagem é escolhida pela pessoa, uma por mês. Dia sem treino só continua fechado, sem
/// marca nenhuma.
class QuadroMes extends ConsumerStatefulWidget {
  const QuadroMes({
    super.key,
    required this.mes,
    required this.nome,
    required this.onMes,
    required this.onDia,
    required this.estrelas,
    required this.escudos,
  });

  /// Primeiro dia do mês mostrado e o nome dele.
  final DateTime mes;
  final String nome;
  final ValueChanged<int> onMes;
  final ValueChanged<DateTime> onDia;

  /// Dias com estrela e dias cobertos por escudo ('ano-mes-dia', sem zero à esquerda).
  final Set<String> estrelas, escudos;

  @override
  ConsumerState<QuadroMes> createState() => _QuadroMesState();
}

class _QuadroMesState extends ConsumerState<QuadroMes>
    with SingleTickerProviderStateMixin {
  /// O pedaço de hoje virando. Parado em 1 = já virou.
  late final _vira = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    value: 1,
  );
  bool _conferiu = false;

  @override
  void dispose() {
    _vira.dispose();
    super.dispose();
  }

  /// Festeja o pedaço de hoje uma vez, com o quadro na tela.
  Future<void> _talvezVirar() async {
    if (_conferiu) return;
    _conferiu = true;
    if (!await primeiraVezNoDia(_chaveQuadroVisto) || !mounted) return;
    if (!MediaQuery.disableAnimationsOf(context)) await _vira.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final mes = widget.mes;
    final hoje = ref.watch(hojeProvider);
    final gami = ref.watch(gamificacaoProvider).value ?? true;
    final praticados = diasPraticados(
      ref.watch(conclusaoProvider).value ?? const [],
      ref.watch(diasCheckinProvider),
    );
    final folgas = gami
        ? ref.watch(correnteProvider).folgas
        : const <DateTime>{};
    final total = DateTime(mes.year, mes.month + 1, 0).day;
    final antes = mes.weekday - 1;
    _Dia situacao(int d) {
      final dia = DateTime(mes.year, mes.month, d);
      if (praticados.contains(DateTime.utc(mes.year, mes.month, d))) {
        return _Dia.aberto;
      }
      if (widget.escudos.contains('${mes.year}-${mes.month}-$d')) {
        return _Dia.escudo;
      }
      if (folgas.contains(dia)) return _Dia.folga;
      return _Dia.fechado;
    }

    final dias = [for (var d = 1; d <= total; d++) situacao(d)];
    final abertos = dias.where((d) => d == _Dia.aberto).length;
    final desteMes = hoje.year == mes.year && hoje.month == mes.month;
    if (desteMes &&
        dias[hoje.day - 1] == _Dia.aberto &&
        TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_talvezVirar());
      });
    } else if (desteMes && dias[hoje.day - 1] != _Dia.aberto) {
      _conferiu = false;
    }
    final imagem = imagemDoQuadro(
      ref.watch(quadroProvider).value?[chaveDoMes(mes)] ?? quadroPadrao(mes),
    );
    return Column(
      children: [
        _cabecalho(context, abertos, hoje),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 5),
          child: Row(
            children: [
              for (final d in nomesDiasCurtos)
                Expanded(
                  child: Text(
                    d,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.dim,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _Grade(
            imagem: imagem,
            reserva: imagemDoQuadro(quadroPadrao(mes)),
            dias: dias,
            antes: antes,
            hoje: desteMes ? hoje.day : null,
            estrelas: {
              for (var d = 1; d <= total; d++)
                if (widget.estrelas.contains('${mes.year}-${mes.month}-$d')) d,
            },
            vira: _vira,
            onDia: (d) => widget.onDia(DateTime(mes.year, mes.month, d)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: _Barra(fracao: abertos / total),
        ),
        if (gami) ...[
          const _Numeros(),
          if (ref.watch(subidaProvider) case final s?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: CartaoBau(subida: s),
            ),
        ],
      ],
    );
  }

  Widget _cabecalho(BuildContext context, int abertos, DateTime hoje) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 16, 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Mês anterior',
              onPressed: () => widget.onMes(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Flexible(
              child: FittedBox(
                child: Text(
                  widget.mes.year == hoje.year
                      ? widget.nome
                      : '${widget.nome} ${widget.mes.year}',
                  style: TextStyle(
                    fontFamily: AppColors.fonteTitulo,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próximo mês',
              onPressed: () => widget.onMes(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
            const Spacer(),
            Text(
              diasTxt(abertos),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.accent,
              ),
            ),
            const SizedBox(width: 12),
            IconButton.filled(
              tooltip: 'Escolher a imagem',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface2,
                foregroundColor: AppColors.text,
              ),
              onPressed: _escolherImagem,
              icon: const Icon(Icons.image_outlined, size: 22),
            ),
          ],
        ),
      );

  Future<void> _escolherImagem() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _Imagens(mes: widget.mes, nome: widget.nome),
  );
}

enum _Dia { fechado, aberto, escudo, folga }

/// A grade de sete colunas com a imagem por trás.
class _Grade extends StatelessWidget {
  const _Grade({
    required this.imagem,
    required this.reserva,
    required this.dias,
    required this.antes,
    required this.hoje,
    required this.estrelas,
    required this.vira,
    required this.onDia,
  });

  final ImageProvider imagem, reserva;
  final List<_Dia> dias;

  /// Casas vazias antes do dia 1.
  final int antes;
  final int? hoje;
  final Set<int> estrelas;
  final Animation<double> vira;
  final ValueChanged<int> onDia;

  Widget _foto() => Image(
    image: imagem,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    // A foto escolhida pode ter sumido do aparelho.
    errorBuilder: (_, _, _) => Image(image: reserva, fit: BoxFit.cover),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final semanas = ((antes + dias.length) / 7).ceil();
      final larg = c.maxWidth / 7;
      final alt = (larg * 1.36).clamp(58.0, 78.0);
      Rect casa(int d) {
        final i = antes + d - 1;
        return Rect.fromLTWH((i % 7) * larg, (i ~/ 7) * alt, larg, alt);
      }

      final h = hoje;
      final tela = Size(c.maxWidth, semanas * alt);
      final foto = RepaintBoundary(child: _foto());
      return AnimatedBuilder(
        animation: vira,
        child: foto,
        builder: (context, foto) {
          final virando = h != null && vira.value < 1;
          final abertas = [
            for (final (i, d) in dias.indexed)
              if (d != _Dia.fechado && !(virando && i + 1 == h)) casa(i + 1),
          ];
          return SizedBox.fromSize(
            size: tela,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  // O que ainda falta abrir aparece bem de leve.
                  Positioned.fill(
                    child: ColoredBox(
                      color: AppColors.surface,
                      child: Opacity(opacity: .13, child: foto),
                    ),
                  ),
                  Positioned.fill(
                    child: ClipPath(clipper: _Casas(abertas), child: foto),
                  ),
                  for (final (i, d) in dias.indexed)
                    if (!(virando && i + 1 == h))
                      Positioned.fromRect(
                        rect: casa(i + 1),
                        child: _Casa(
                          dia: i + 1,
                          situacao: d,
                          hoje: i + 1 == h,
                          estrela: estrelas.contains(i + 1),
                          onTap: () => onDia(i + 1),
                        ),
                      ),
                  if (virando) ..._virando(context, casa(h), tela, foto!, h),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  /// O pedaço de hoje: gira como uma carta e solta faíscas.
  List<Widget> _virando(
    BuildContext context,
    Rect casa,
    Size tela,
    Widget foto,
    int h,
  ) {
    final g = Curves.easeInOutCubic.transform(trecho(vira.value, .2, .62)) * pi;
    final frente = g > pi / 2;
    return [
      Positioned.fromRect(
        rect: casa,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .002)
            ..rotateY(frente ? g - pi : g)
            ..scaleByDouble(1 + .22 * sin(g), 1 + .22 * sin(g), 1, 1),
          child: frente
              ? ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: tela.width,
                    maxWidth: tela.width,
                    minHeight: tela.height,
                    maxHeight: tela.height,
                    child: Transform.translate(
                      offset: -casa.topLeft,
                      child: SizedBox.fromSize(size: tela, child: foto),
                    ),
                  ),
                )
              : _Casa(
                  dia: h,
                  situacao: _Dia.fechado,
                  hoje: true,
                  estrela: false,
                  onTap: () => onDia(h),
                ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _Brilhinhos(vira, casa.center, context.accent),
          ),
        ),
      ),
    ];
  }
}

class _Brilhinhos extends CustomPainter {
  _Brilhinhos(this.t, this.centro, this.cor) : super(repaint: t);

  final Animation<double> t;
  final Offset centro;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) => faiscas(
    canvas,
    centro,
    trecho(t.value, .42, .98),
    n: 26,
    raio: 110,
    cor: cor,
    semente: 7,
  );

  @override
  bool shouldRepaint(_Brilhinhos old) => old.centro != centro;
}

class _Casas extends CustomClipper<Path> {
  const _Casas(this.casas);

  final List<Rect> casas;

  @override
  Path getClip(Size size) {
    final p = Path();
    for (final r in casas) {
      p.addRect(r.inflate(.3)); // sem risco entre vizinhas
    }
    return p;
  }

  @override
  bool shouldReclip(_Casas old) => old.casas != casas;
}

class _Casa extends StatelessWidget {
  const _Casa({
    required this.dia,
    required this.situacao,
    required this.hoje,
    required this.estrela,
    required this.onTap,
  });

  final int dia;
  final _Dia situacao;
  final bool hoje, estrela;
  final VoidCallback onTap;

  static const _sombra = [Shadow(blurRadius: 4), Shadow(blurRadius: 9)];

  @override
  Widget build(BuildContext context) {
    final fechado = situacao == _Dia.fechado;
    final canto = situacao == _Dia.escudo
        ? const Icon(
            Icons.shield_rounded,
            size: 17,
            color: AppColors.escudo,
            shadows: _sombra,
          )
        : estrela
        ? const Icon(
            Icons.star_rounded,
            size: 19,
            color: AppColors.estrela,
            shadows: _sombra,
          )
        : null;
    return Semantics(
      button: true,
      label:
          'Dia $dia${switch (situacao) {
            _Dia.fechado => '',
            _Dia.aberto => ', praticado',
            _Dia.escudo => ', coberto pelo escudo',
            _Dia.folga => ', folga',
          }}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: fechado ? const EdgeInsets.all(2) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: switch (situacao) {
              _Dia.fechado => AppColors.surface.withValues(alpha: .72),
              _Dia.folga => const Color(0xB30A1230),
              _ => null,
            },
            borderRadius: fechado ? BorderRadius.circular(10) : null,
            border: hoje && fechado
                ? Border.all(color: context.accent, width: 2.5)
                : null,
          ),
          child: Stack(
            children: [
              if (situacao == _Dia.folga)
                const Center(
                  child: Icon(
                    Icons.nightlight_round,
                    size: 21,
                    color: Color(0xFF8FB4FF),
                  ),
                ),
              if (fechado)
                Center(
                  child: Text(
                    '$dia',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: hoje ? FontWeight.w900 : FontWeight.w600,
                      color: hoje ? context.accent : AppColors.dim2,
                    ),
                  ),
                )
              else
                Positioned(
                  left: 6,
                  top: 4,
                  child: Text(
                    '$dia',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: .92),
                      shadows: _sombra,
                    ),
                  ),
                ),
              if (canto != null) Positioned(right: 3, bottom: 3, child: canto),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quanto do quadro já abriu.
class _Barra extends StatelessWidget {
  const _Barra({required this.fracao});

  final double fracao;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fracao),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: v,
          minHeight: 11,
          color: context.accent,
          backgroundColor: AppColors.surface2,
        ),
      ),
    ),
  );
}

/// A chama, o recorde e as folgas que restam, em ícone e número (tocar explica).
class _Numeros extends ConsumerWidget {
  const _Numeros();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider); // usado como const: sem isto fica na cor antiga
    final c = ref.watch(correnteProvider);
    final livres = folgasLivres(c, hoje: ref.watch(hojeProvider));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _Numero(
            icone: Chama(tamanho: 25, acesa: c.atual > 0),
            valor: '${c.atual}',
            explica: 'Dias com a chama acesa',
          ),
          const SizedBox(width: 10),
          _Numero(
            icone: Icon(
              Icons.emoji_events_rounded,
              size: 24,
              color: AppColors.legivel(AppColors.estrela),
            ),
            valor: '${c.recorde}',
            explica: 'Sua maior chama, em dias',
          ),
          const SizedBox(width: 10),
          _Numero(
            icone: Icon(
              Icons.nightlight_round,
              size: 21,
              color: AppColors.legivel(AppColors.rest),
            ),
            valor: '$livres',
            explica: 'Folgas que você ainda tem nesta semana',
          ),
        ],
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({
    required this.icone,
    required this.valor,
    required this.explica,
  });

  final Widget icone;
  final String valor, explica;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Tooltip(
      message: explica,
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.cartao,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icone,
            const SizedBox(width: 9),
            Text(
              valor,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Escolha da imagem do mês: a foto da pessoa, as paisagens ou as fotos do app.
class _Imagens extends ConsumerWidget {
  const _Imagens({required this.mes, required this.nome});

  final DateTime mes;
  final String nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escolha = ref.watch(quadroProvider).value?[chaveDoMes(mes)];
    final atual = escolha ?? quadroPadrao(mes);
    final minha = atual.startsWith('/');
    Future<void> usar(String id) async {
      await ref.read(quadroProvider.notifier).definir(mes, id);
      if (context.mounted) Navigator.of(context).pop();
    }

    Future<void> daGaleria() async {
      final avisos = ScaffoldMessenger.of(context);
      final volta = Navigator.of(context);
      try {
        final ok = await ref.read(quadroProvider.notifier).escolherFoto(mes);
        if (ok && context.mounted) volta.pop();
      } catch (_) {
        if (context.mounted) volta.pop();
        avisos.showSnackBar(
          const SnackBar(content: Text('Não deu para abrir essa foto.')),
        );
      }
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .82,
      ),
      child: SafeArea(
        child: GridView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .84,
          ),
          children: [
            _Opcao(
              rotulo: 'Sua foto',
              imagem: minha ? imagemDoQuadro(atual) : null,
              marcada: minha,
              onTap: daGaleria,
            ),
            for (final id in [
              ...kPaisagens,
              for (final f in fundosDisponiveis) fundoAsset(f),
            ])
              _Opcao(
                rotulo: null,
                imagem: imagemDoQuadro(id),
                marcada: id == atual,
                onTap: () => usar(id),
              ),
          ],
        ),
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.rotulo,
    required this.imagem,
    required this.marcada,
    required this.onTap,
  });

  final String? rotulo;
  final ImageProvider? imagem;
  final bool marcada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: marcada,
    label: rotulo ?? 'Imagem',
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: marcada
            ? BorderSide(color: context.accent, width: 3.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imagem != null)
            Image(
              image: ResizeImage(imagem!, width: 330),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          if (rotulo != null)
            ColoredBox(
              color: imagem == null
                  ? Colors.transparent
                  : const Color(0x73000000),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 30,
                    color: imagem == null ? context.accent : Colors.white,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rotulo!,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: imagem == null ? AppColors.text : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    ),
  );
}

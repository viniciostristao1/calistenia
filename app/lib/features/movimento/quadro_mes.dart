import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/conclusao_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/quadro_repository.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/dias.dart';
import '../../util/fundos.dart';
import '../../util/gamificacao.dart';
import '../../util/subida.dart';
import '../subida/cartao_bau.dart';
import 'botoes.dart';
import 'efeitos.dart';
import 'laco.dart';

/// **O mês no modo Movimento: a foto inteira.** A foto começa de noite, e a luz se abre
/// nela a cada dia praticado ([metaDoMes] acende tudo). Embaixo, os dias do mês. A foto é
/// escolhida pela pessoa, uma por mês.
class QuadroMes extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(temaProvider);
    final hoje = ref.watch(hojeProvider);
    final gami = ref.watch(gamificacaoProvider).value ?? true;
    final concs = ref.watch(conclusaoProvider).value ?? const [];
    final checkins = ref.watch(diasCheckinProvider);
    final corrente = ref.watch(correnteProvider);
    final praticados = diasPraticados(concs, checkins);
    final completos = diasCompletos(concs, checkins);
    // Antes da 1ª conclusão só havia check-in: esses dias valem como completos.
    final desde = concs.isEmpty
        ? null
        : concs.map((c) => c.data).reduce((a, b) => a.isBefore(b) ? a : b);
    final folgas = gami ? corrente.folgas : const <DateTime>{};
    final total = DateTime(mes.year, mes.month + 1, 0).day;
    String chave(int d) => '${mes.year}-${mes.month}-$d';

    _Dia situacao(int d) {
      final dia = DateTime(mes.year, mes.month, d);
      if (praticados.contains(DateTime.utc(mes.year, mes.month, d))) {
        final antigo =
            desde == null ||
            dia.isBefore(DateTime(desde.year, desde.month, desde.day));
        return antigo || completos.contains(dia) ? _Dia.completo : _Dia.parcial;
      }
      if (escudos.contains(chave(d))) return _Dia.escudo;
      if (folgas.contains(dia)) return _Dia.folga;
      return _Dia.fechado;
    }

    final treinos = ref.watch(treinosProvider).value ?? const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: _Mes(
        mes: mes,
        titulo: mes.year == hoje.year ? nome : '$nome ${mes.year}',
        imagem: imagemDoQuadro(
          ref.watch(quadroProvider).value?[chaveDoMes(mes)] ??
              quadroPadrao(mes),
        ),
        reserva: imagemDoQuadro(quadroPadrao(mes)),
        dias: [for (var d = 1; d <= total; d++) situacao(d)],
        meta: metaDoMes(mes, diasAgendados(treinos)),
        hoje: hoje.year == mes.year && hoje.month == mes.month
            ? hoje.day
            : null,
        estrelas: {
          for (var d = 1; d <= total; d++)
            if (estrelas.contains(chave(d))) d,
        },
        subida: gami ? ref.watch(subidaProvider) : null,
        chama: gami
            ? _chamaTxt(corrente, folgasLivres(corrente, hoje: hoje))
            : null,
        onMes: onMes,
        onDia: (d) => onDia(DateTime(mes.year, mes.month, d)),
        onImagem: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppColors.surface,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _Imagens(mes: mes, nome: nome),
        ),
      ),
    );
  }

  static String _chamaTxt(Corrente c, int livres) =>
      'Chama ${c.atual} · recorde ${c.recorde} · '
      '$livres ${livres == 1 ? 'folga' : 'folgas'}';
}

/// [parcial] = praticou sem completar o treino: não soma na chama, mas acende a foto.
enum _Dia {
  fechado,
  completo,
  parcial,
  escudo,
  folga;

  bool get praticado => this == completo || this == parcial;
}

class _Mes extends StatefulWidget {
  const _Mes({
    required this.mes,
    required this.titulo,
    required this.imagem,
    required this.reserva,
    required this.dias,
    required this.meta,
    required this.hoje,
    required this.estrelas,
    required this.subida,
    required this.chama,
    required this.onMes,
    required this.onDia,
    required this.onImagem,
  });

  final DateTime mes;
  final String titulo;
  final ImageProvider imagem, reserva;
  final List<_Dia> dias;
  final int meta;
  final int? hoje;
  final Set<int> estrelas;

  /// null = sem gamificação.
  final Subida? subida;
  final String? chama;
  final ValueChanged<int> onMes, onDia;
  final VoidCallback onImagem;

  Set<int> get praticados => {
    for (final (i, d) in dias.indexed)
      if (d.praticado) i + 1,
  };

  @override
  State<_Mes> createState() => _MesState();
}

class _MesState extends State<_Mes> with SingleTickerProviderStateMixin {
  /// Os dias novos acendendo, um a um, e a luz da foto crescendo junto.
  late final AnimationController _luz;
  List<int> _novos = const [];
  double _de = 0, _ate = 0;
  bool _comecou = false;
  String? _dica;
  Timer? _tempoDica;

  @override
  void initState() {
    super.initState();
    _luz = AnimationController(vsync: this, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_comecou) return;
    _comecou = true;
    _acender(widget.praticados);
  }

  @override
  void didUpdateWidget(_Mes old) {
    super.didUpdateWidget(old);
    final agora = widget.praticados;
    if (old.mes != widget.mes) {
      _luz.value = 1;
      _ate = 0;
      _acender(agora);
    } else if (!setEquals(old.praticados, agora)) {
      _acender(agora.difference(old.praticados));
    }
  }

  @override
  void dispose() {
    _tempoDica?.cancel();
    _luz.dispose();
    super.dispose();
  }

  /// Quantos dias a luz da foto já conta (com fração, enquanto corre).
  double get _conta => mistura(
    _de,
    _ate,
    Curves.easeInOut.transform(trecho(_luz.value, 0, .88)),
  );

  /// Quanto o dia [d] já acendeu (os que já estavam acesos ficam em 1).
  double _aceso(int d) {
    final i = _novos.indexOf(d);
    if (i < 0) return 1;
    final a = .04 + .7 * i / _novos.length;
    return trecho(_luz.value, a, a + .16);
  }

  void _acender(Set<int> novos) {
    _de = _conta;
    _ate = widget.praticados.length.toDouble();
    _novos = novos.toList()..sort();
    if (_de == _ate || MediaQuery.disableAnimationsOf(context)) {
      _luz.value = 1;
      return;
    }
    _luz
      ..duration = Duration(milliseconds: 900 + 50 * min(novos.length, 24))
      ..forward(from: 0);
  }

  void _explicar(String texto) {
    _tempoDica?.cancel();
    HapticFeedback.selectionClick();
    setState(() => _dica = texto);
    _tempoDica = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _dica = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final antes = widget.mes.weekday - 1;
    final semanas = ((antes + widget.dias.length) / 7).ceil();
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, c) => SizedBox(
            height: min(
              c.maxWidth * .8,
              max(200, MediaQuery.sizeOf(context).height * .34),
            ),
            child: _foto(context),
          ),
        ),
        const SizedBox(height: 14),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final d in nomesDiasCurtos)
                Expanded(
                  child: Text(
                    d[0],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.dim,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        AnimatedBuilder(
          animation: _luz,
          builder: (context, _) => Column(
            children: [
              for (var s = 0; s < semanas; s++)
                Row(
                  children: [
                    for (var i = s * 7 - antes; i < s * 7 - antes + 7; i++)
                      Expanded(
                        child: i < 0 || i >= widget.dias.length
                            ? const SizedBox(height: 48)
                            : _Casa(
                                dia: i + 1,
                                situacao: widget.dias[i],
                                hoje: i + 1 == widget.hoje,
                                estrela: widget.estrelas.contains(i + 1),
                                aceso: _aceso(i + 1),
                                onTap: () => widget.onDia(i + 1),
                              ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _foto(BuildContext context) {
    final foto = RepaintBoundary(
      child: Image(
        image: widget.imagem,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -.7),
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        // A foto escolhida pode ter sumido do aparelho.
        errorBuilder: (_, _, _) => Image(
          image: widget.reserva,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
    final s = widget.subida;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Chega perto e se afasta bem devagar.
          Laco(
            periodo: const Duration(seconds: 18),
            parado: 0,
            builder: (_, t) => AnimatedBuilder(
              animation: t,
              builder: (_, foto) =>
                  Transform.scale(scale: 1 + .09 * onda(t.value), child: foto),
              child: foto,
            ),
          ),
          CustomPaint(
            painter: _Noite(
              _luz,
              () => min(1, _conta / widget.meta),
              festa: widget.hoje != null && _novos.isNotEmpty,
            ),
          ),
          Positioned(
            left: 2,
            right: 60,
            top: 2,
            height: 48,
            child: Row(
              children: [
                _seta('Mês anterior', Icons.chevron_left_rounded, -1),
                Flexible(
                  child: FittedBox(
                    child: Text(
                      widget.titulo,
                      style: TextStyle(
                        fontFamily: AppColors.fonteTitulo,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                _seta('Próximo mês', Icons.chevron_right_rounded, 1),
              ],
            ),
          ),
          Positioned(
            right: 6,
            top: 2,
            child: IconButton(
              tooltip: 'Escolher a imagem',
              color: Colors.white,
              onPressed: widget.onImagem,
              icon: const Icon(Icons.image_rounded, size: 23),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: AnimatedBuilder(
              animation: _luz,
              builder: (_, _) => _Toque(
                rotulo:
                    '${diasTxt(widget.praticados.length)} no mês. '
                    '${widget.chama ?? ''}',
                onTap: widget.chama == null
                    ? null
                    : () => _explicar(widget.chama!),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_conta.round()}',
                      style: const TextStyle(
                        fontSize: 46,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _conta.round() == 1 ? 'dia' : 'dias',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDCE6FF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (s != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: _Toque(
                rotulo: faltaBauTxt(s),
                onTap: () => _explicar(faltaBauTxt(s)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DesenhoBau(largura: 52),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < kDegrausPorBau; i++)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < s.acesosDoBau
                                  ? const Color(0xFFFFB32E)
                                  : Colors.white.withValues(alpha: .32),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 88,
            child: Center(child: Dica(_dica)),
          ),
        ],
      ),
    );
  }

  Widget _seta(String dica, IconData icone, int delta) => IconButton(
    tooltip: dica,
    color: Colors.white,
    visualDensity: VisualDensity.compact,
    onPressed: () => widget.onMes(delta),
    icon: Icon(icone),
  );
}

/// Um canto da foto que se toca para saber mais.
class _Toque extends StatelessWidget {
  const _Toque({
    required this.rotulo,
    required this.onTap,
    required this.child,
  });

  final String rotulo;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: rotulo,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: child,
      ),
    ),
  );
}

/// A noite por cima da foto, com a luz se abrindo do meio para as bordas.
class _Noite extends CustomPainter {
  _Noite(this.t, this.quanto, {required this.festa}) : super(repaint: t);

  final Animation<double> t;

  /// 0 = toda de noite; 1 = toda acesa.
  final double Function() quanto;
  final bool festa;

  @override
  void paint(Canvas canvas, Size size) {
    final tela = Offset.zero & size;
    final centro = Offset(size.width / 2, size.height * .47);
    final k = quanto();
    final canto = (size.bottomRight(Offset.zero) - centro).distance;
    // Até onde a luz é cheia antes de se perder na noite: poucos dias, borda bem suave.
    final cheia = mistura(.05, .62, k);
    final raio = canto / .6 * (k <= 0 ? .001 : mistura(.24, 1, k));
    Shader roda(List<Color> cores, [List<double>? onde]) => RadialGradient(
      colors: cores,
      stops: onde,
    ).createShader(Rect.fromCircle(center: centro, radius: raio));
    canvas.drawRect(
      tela,
      Paint()
        ..blendMode = BlendMode.modulate
        ..shader = roda(
          const [Colors.white, Colors.white, Color(0xFF34488C)],
          [0, cheia, 1],
        ),
    );
    final correndo = sin(pi * t.value);
    if (correndo > .01) {
      const ouro = Color(0xFFFFCF6B);
      canvas.drawRect(
        tela,
        Paint()
          ..shader = roda([
            ouro.withValues(alpha: .34 * correndo),
            ouro.withValues(alpha: 0),
          ]),
      );
    }
    // Escurece em cima e embaixo para o texto branco aparecer em qualquer foto.
    canvas.drawRect(
      tela,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xB3060A14),
            Color(0x00060A14),
            Color(0x00060A14),
            Color(0xD9060A14),
          ],
          stops: [0, .28, .52, 1],
        ).createShader(tela),
    );
    if (festa) {
      faiscas(
        canvas,
        centro,
        trecho(t.value, .66, 1),
        n: 26,
        raio: size.width * .52,
        cor: const Color(0xFFFFCF6B),
        semente: 9,
      );
    }
  }

  @override
  bool shouldRepaint(_Noite old) => true;
}

/// Um dia do mês.
class _Casa extends StatelessWidget {
  const _Casa({
    required this.dia,
    required this.situacao,
    required this.hoje,
    required this.estrela,
    required this.aceso,
    required this.onTap,
  });

  final int dia;
  final _Dia situacao;
  final bool hoje, estrela;

  /// 0 a 1: o disco nascendo.
  final double aceso;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = context.accent;
    final parcial = situacao == _Dia.parcial;
    Widget numero(Color c, {bool forte = false}) => Text(
      '$dia',
      style: TextStyle(
        fontSize: 16,
        fontWeight: forte ? FontWeight.w900 : FontWeight.w600,
        color: c,
      ),
    );
    return Semantics(
      button: true,
      label:
          'Dia $dia${switch (situacao) {
            _Dia.fechado => '',
            _Dia.completo => ', praticado',
            _Dia.parcial => ', praticado sem completar',
            _Dia.escudo => ', coberto pelo escudo',
            _Dia.folga => ', folga',
          }}${estrela ? ', com insígnia' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (hoje) _Anel(cor: cor, feito: situacao.praticado),
              if (situacao == _Dia.folga)
                Icon(
                  Icons.nightlight_round,
                  size: 21,
                  color: AppColors.legivel(AppColors.rest),
                )
              else if (situacao == _Dia.escudo)
                Icon(
                  Icons.shield_rounded,
                  size: 24,
                  color: AppColors.legivel(AppColors.escudo),
                )
              else if (!situacao.praticado)
                numero(hoje ? cor : AppColors.dim2, forte: hoje)
              else ...[
                if (aceso < 1) numero(AppColors.dim2),
                if (aceso > 0)
                  Transform.scale(
                    scale: pula(aceso),
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: parcial ? cor.withValues(alpha: .22) : cor,
                        border: parcial
                            ? Border.all(
                                width: 2,
                                color: cor.withValues(alpha: .6),
                              )
                            : null,
                        boxShadow: parcial
                            ? null
                            : [
                                BoxShadow(
                                  color: cor.withValues(
                                    alpha: .28 + .5 * sin(pi * aceso),
                                  ),
                                  blurRadius: 9 + 9 * sin(pi * aceso),
                                ),
                              ],
                      ),
                      child: numero(
                        parcial ? AppColors.text : context.onAccent,
                        forte: true,
                      ),
                    ),
                  ),
              ],
              if (estrela)
                Transform.translate(
                  offset: const Offset(16, -16),
                  child: Transform.scale(
                    scale: pula(trecho(aceso, .5, 1)),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(Icons.star_rounded, size: 25, color: AppColors.bg),
                        const Icon(
                          Icons.star_rounded,
                          size: 19,
                          color: AppColors.estrela,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O anel de hoje: pulsa até a pessoa treinar.
class _Anel extends StatelessWidget {
  const _Anel({required this.cor, required this.feito});

  final Color cor;
  final bool feito;

  @override
  Widget build(BuildContext context) => Laco(
    periodo: const Duration(milliseconds: 1500),
    parado: .5,
    ligado: !feito,
    builder: (_, t) => AnimatedBuilder(
      animation: t,
      builder: (_, _) {
        final k = feito ? 1.0 : onda(t.value);
        return Container(
          width: feito ? 46 : 39 + 3 * k,
          height: feito ? 46 : 39 + 3 * k,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: feito ? 2 : 2.6,
              color: cor.withValues(alpha: .5 + .5 * k),
            ),
          ),
        );
      },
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

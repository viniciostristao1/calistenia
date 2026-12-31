import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../widgets/barra_navegacao.dart';
import 'efeitos.dart';
import 'laco.dart';

Color _sombraDe(Color c) => Color.lerp(c, Colors.black, .34)!;

/// Botão que afunda no toque e tem um brilho que passa de vez em quando.
class BotaoVivo extends StatefulWidget {
  const BotaoVivo({
    super.key,
    required this.onTap,
    required this.child,
    this.rotulo,
    this.altura = 58,
    this.cor,
    this.letra,
    this.apagado = false,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// Sem cor, mas ainda responde: [onTap] explica o que falta.
  final bool apagado;

  /// Nome para o leitor de tela quando [child] é só um ícone.
  final String? rotulo;
  final double altura;
  final Color? cor, letra;

  @override
  State<BotaoVivo> createState() => _BotaoVivoState();
}

class _BotaoVivoState extends State<BotaoVivo> {
  bool _fundo = false;

  void _aperta(bool v) {
    if (widget.onTap == null) return;
    if (v) HapticFeedback.selectionClick();
    setState(() => _fundo = v);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = widget.onTap != null && !widget.apagado;
    final letra = ativo ? (widget.letra ?? context.onAccent) : AppColors.dim2;
    final cor = ativo ? (widget.cor ?? context.accent) : AppColors.surface2;
    final raio = BorderRadius.circular(widget.altura / 2);
    return Semantics(
      button: true,
      enabled: ativo,
      label: widget.rotulo,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _aperta(true),
        onTapUp: (_) => _aperta(false),
        onTapCancel: () => _aperta(false),
        onTap: widget.onTap,
        child: SizedBox(
          height: widget.altura + 5,
          child: Stack(
            children: [
              Positioned.fill(
                top: 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _sombraDe(cor),
                    borderRadius: raio,
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 90),
                left: 0,
                right: 0,
                top: _fundo ? 5 : 0,
                height: widget.altura,
                child: ClipRRect(
                  borderRadius: raio,
                  child: ColoredBox(
                    color: cor,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (ativo) const _Brilho(),
                        Center(
                          child: IconTheme(
                            data: IconThemeData(
                              color: letra,
                              size: widget.altura * .56,
                            ),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                color: letra,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                              child: widget.child,
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// Um aviso curto que salta perto do botão ("Segure", "Faltam \$30"). Null = recolhido.
class Dica extends StatefulWidget {
  const Dica(this.texto, {super.key});

  final String? texto;

  @override
  State<Dica> createState() => _DicaState();
}

class _DicaState extends State<Dica> {
  /// O último texto: continua escrito enquanto a dica se recolhe.
  late String _texto = widget.texto ?? '';

  @override
  void didUpdateWidget(Dica old) {
    super.didUpdateWidget(old);
    _texto = widget.texto ?? _texto;
  }

  @override
  Widget build(BuildContext context) {
    final aberta = widget.texto != null;
    return IgnorePointer(
      child: AnimatedScale(
        scale: aberta ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: aberta ? Curves.easeOutBack : Curves.easeIn,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.text,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Text(
              _texto,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.bg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brilho extends StatelessWidget {
  const _Brilho();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Laco(
      periodo: const Duration(milliseconds: 3800),
      parado: 0,
      builder: (_, t) => CustomPaint(painter: _Faixa(t)),
    ),
  );
}

class _Faixa extends CustomPainter {
  _Faixa(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size s) {
    final k = trecho(t.value, .1, .45);
    if (k <= 0 || k >= 1) return;
    final x = -s.height + k * (s.width + 2 * s.height);
    canvas.drawPath(
      Path()..addPolygon([
        Offset(x, 0),
        Offset(x + s.height * .55, 0),
        Offset(x, s.height),
        Offset(x - s.height * .55, s.height),
      ], true),
      Paint()..color = Colors.white.withValues(alpha: .28),
    );
  }

  @override
  bool shouldRepaint(_Faixa old) => old.t != t;
}

/// O ▶ grande do início: **segure** até o anel fechar e o treino abre a partir dele. Um
/// toque curto não começa nada: o botão responde e [onCurto] avisa.
class BotaoSegurar extends StatefulWidget {
  const BotaoSegurar({
    super.key,
    required this.onPronto,
    this.onCurto,
    this.raio = 41,
  });

  /// Recebe o centro do botão na tela, de onde a transição nasce.
  final void Function(Offset centro)? onPronto;
  final VoidCallback? onCurto;
  final double raio;

  static const duracao = Duration(milliseconds: 620);

  @override
  State<BotaoSegurar> createState() => _BotaoSegurarState();
}

class _BotaoSegurarState extends State<BotaoSegurar>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: BotaoSegurar.duracao,
    reverseDuration: const Duration(milliseconds: 260),
  )..addStatusListener(_aoMudar);
  bool _segurando = false;

  void _aoMudar(AnimationStatus s) {
    if (s != AnimationStatus.completed || !_segurando) return;
    _segurando = false;
    HapticFeedback.heavyImpact();
    _comecar();
    _c.reverse();
  }

  void _comecar() {
    final caixa = context.findRenderObject()! as RenderBox;
    widget.onPronto?.call(caixa.localToGlobal(caixa.size.center(Offset.zero)));
  }

  void _desce(_) {
    if (widget.onPronto == null) return;
    HapticFeedback.selectionClick();
    _segurando = true;
    _c.forward();
  }

  void _solta() {
    if (!_segurando) return;
    _segurando = false;
    if (_c.value < .5) widget.onCurto?.call();
    _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lado = widget.raio * 3.1;
    return Semantics(
      button: true,
      enabled: widget.onPronto != null,
      label: 'Iniciar treino',
      onTap: widget.onPronto == null ? null : _comecar,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _desce,
        onPointerUp: (_) => _solta(),
        onPointerCancel: (_) => _solta(),
        // Segura o gesto: sem isso, o dedo que escorrega um pouco troca o dia.
        child: GestureDetector(
          onHorizontalDragStart: (_) {},
          onVerticalDragStart: (_) {},
          child: SizedBox.square(
            dimension: lado,
            child: Laco(
              periodo: const Duration(milliseconds: 2600),
              ligado: widget.onPronto != null,
              builder: (context, t) => CustomPaint(
                painter: _Disco(
                  t,
                  _c,
                  widget.raio,
                  widget.onPronto == null ? AppColors.surface2 : context.accent,
                  widget.onPronto == null ? AppColors.dim2 : context.onAccent,
                  AppColors.brilho == Brightness.light
                      ? AppColors.text
                      : Colors.white,
                  widget.onPronto != null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Disco extends CustomPainter {
  _Disco(
    this.t,
    this.carga,
    this.raio,
    this.cor,
    this.icone,
    this.anel,
    this.ativo,
  ) : super(repaint: Listenable.merge([t, carga]));

  final Animation<double> t, carga;
  final double raio;
  final Color cor, icone, anel;
  final bool ativo;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero);
    final k = carga.value;
    if (ativo && k == 0) {
      for (final q in const [0.0, .5]) {
        final u = (t.value + q) % 1;
        canvas.drawCircle(
          o,
          raio + raio * .55 * u,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = cor.withValues(alpha: .5 * (1 - u)),
        );
      }
    }
    final r = raio * (1 + .02 * onda(t.value, 2) - .06 * min(1, k * 4));
    canvas
      ..drawCircle(o + const Offset(0, 5), r, Paint()..color = _sombraDe(cor))
      ..drawCircle(o + Offset(0, 4 * min(1, k * 4)), r, Paint()..color = cor);
    final c = o + Offset(r * .06, 4 * min(1, k * 4));
    final e = r * .36;
    canvas.drawPath(
      Path()..addPolygon([
        c + Offset(-e * .82, -e * 1.05),
        c + Offset(e, 0),
        c + Offset(-e * .82, e * 1.05),
      ], true),
      Paint()
        ..color = icone
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = e * .3
        ..style = PaintingStyle.fill,
    );
    if (k > 0) {
      final caixa = Rect.fromCircle(center: o, radius: raio * 1.28);
      final traco = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 7;
      canvas
        ..drawArc(
          caixa,
          0,
          2 * pi,
          false,
          traco..color = cor.withValues(alpha: .2),
        )
        ..drawArc(caixa, -pi / 2, 2 * pi * k, false, traco..color = anel);
      faiscas(
        canvas,
        o,
        trecho(k, .5, 1.05),
        n: 14,
        raio: raio * 1.5,
        cor: cor,
      );
    }
  }

  @override
  bool shouldRepaint(_Disco old) =>
      old.cor != cor || old.ativo != ativo || old.t != t || old.raio != raio;
}

/// A barra de baixo viva: a pílula corre até a aba tocada e o ícone dela se mexe.
class BarraViva extends StatelessWidget {
  const BarraViva({
    super.key,
    required this.destinos,
    required this.selecionado,
    required this.onSelect,
  });

  final List<DestinoNavegacao> destinos;
  final int selecionado;
  final ValueChanged<int> onSelect;

  static const _tempo = Duration(milliseconds: 340);

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bg,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: SizedBox(
          height: 47,
          child: LayoutBuilder(
            builder: (context, c) {
              // A aba aberta tem o nome: fica com mais espaço que as outras.
              final aberta = c.maxWidth * .44;
              final outra = (c.maxWidth - aberta) / (destinos.length - 1);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedPositioned(
                    duration: _tempo,
                    curve: Curves.easeOutBack,
                    left: outra * selecionado,
                    top: 0,
                    bottom: 0,
                    width: aberta,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.accent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  for (final (i, d) in destinos.indexed)
                    AnimatedPositioned(
                      duration: _tempo,
                      curve: Curves.easeOutCubic,
                      left: outra * i + (i > selecionado ? aberta - outra : 0),
                      top: 0,
                      bottom: 0,
                      width: i == selecionado ? aberta : outra,
                      child: _Destino(
                        destino: d,
                        indice: i,
                        ativo: i == selecionado,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Destino extends StatelessWidget {
  const _Destino({
    required this.destino,
    required this.indice,
    required this.ativo,
    required this.onTap,
  });

  final DestinoNavegacao destino;
  final int indice;
  final bool ativo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: ativo,
    label: ativo ? null : destino.rotulo,
    child: InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            // A chave refaz o movimento toda vez que a aba é aberta.
            key: ValueKey(ativo),
            tween: Tween(begin: ativo ? 0 : 1, end: 1),
            duration: const Duration(milliseconds: 620),
            builder: (_, t, icone) {
              final x = sin(t * pi * 3) * (1 - t);
              return switch (indice) {
                0 => Transform.rotate(angle: -.34 * x, child: icone),
                1 => Transform.scale(scale: 1 + .3 * sin(t * pi), child: icone),
                _ => ClipRect(
                  clipper: _Abre(Curves.easeOut.transform(t)),
                  child: Transform.translate(
                    offset: Offset(0, -5 * sin(t * pi)),
                    child: icone,
                  ),
                ),
              };
            },
            child: Icon(
              ativo ? destino.iconeSelecionado : destino.icone,
              size: 22.5,
              color: ativo ? context.onAccent : AppColors.dim,
            ),
          ),
          if (ativo) ...[
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  destino.rotulo,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: context.onAccent,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Revela o ícone da esquerda para a direita, como uma linha que sobe.
class _Abre extends CustomClipper<Rect> {
  const _Abre(this.k);

  final double k;

  @override
  Rect getClip(Size s) =>
      Rect.fromLTRB(-4, -8, s.width * k + 4 * k, s.height + 8);

  @override
  bool shouldReclip(_Abre old) => old.k != k;
}

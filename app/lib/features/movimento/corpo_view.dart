import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/checkin.dart';
import '../../models/exercicio.dart';
import '../../models/treino.dart';
import '../../services/arquivados_repository.dart';
import '../../services/checkin_repository.dart';
import '../../services/musculos_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/arquivamento.dart';
import '../../util/exercicio_texto.dart';
import '../../util/format.dart';
import '../../util/musculos.dart';
import 'boneco.dart';
import 'corpo.dart';
import 'exercicio_tela.dart';
import 'laco.dart';

/// **A Progressão no modo Movimento**: o corpo com cada músculo na força que já ganhou,
/// quanto cada grupo cresceu e, embaixo, quanto se faz hoje em cada exercício.
class CorpoView extends ConsumerStatefulWidget {
  const CorpoView({super.key});

  @override
  ConsumerState<CorpoView> createState() => _CorpoViewState();
}

class _CorpoViewState extends ConsumerState<CorpoView> {
  Grupo? _so; // grupo filtrado

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider);
    final treinos = ref.watch(treinosProvider).value ?? const <Treino>[];
    final escolhas = ref.watch(musculosProvider).value ?? const {};
    final mapa = mapaDoCorpo(
      ref.watch(checkinProvider).value ?? const <CheckIn>[],
      escolhas: escolhas,
    );
    final todos = agruparPorExercicio(
      ref.watch(progressaoProvider).value ?? const [],
    );
    final arquivados = arquivadosVisiveis(
      ref.watch(arquivadosProvider).value,
      treinos,
    );
    Trabalho trab(GrupoProgressao g) =>
        trabalhoDe(g.exercicio, escolhido: escolhas[chaveNome(g.exercicio)]);
    // Quanto cada grupo cresceu, somando os exercícios dele que estão em uso.
    final ganho = <Grupo, int>{};
    for (final g in todos) {
      final grupo = trab(g).grupo;
      if (grupo == null || arquivados.containsKey(g.exercicio)) continue;
      ganho[grupo] = (ganho[grupo] ?? 0) + max(0, Evolucao.de(g).reps);
    }
    final lista = [
      for (final arq in const [false, true])
        for (final g in todos)
          if (arquivados.containsKey(g.exercicio) == arq &&
              (_so == null || trab(g).grupo == _so))
            g,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .43).clamp(250.0, 400.0),
          child: _CorpoQueVira(mapa: mapa, so: _so),
        ),
        const SizedBox(height: 12),
        _Colunas(
          pontos: mapa.grupos,
          ganho: ganho,
          so: _so,
          onTocar: (g) => setState(() => _so = _so == g ? null : g),
        ),
        const SizedBox(height: 18),
        if (todos.isEmpty)
          Text(
            'Cada treino acende um pouco mais.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.dim),
          ),
        for (final g in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Linha(
              grupo: g,
              trabalho: trab(g),
              plano: planoDe(g.exercicio, treinos)?.$2,
              arquivado: arquivados.containsKey(g.exercicio),
            ),
          ),
      ],
    );
  }
}

/// O corpo inteiro; vira sozinho de tempos em tempos, até alguém virar com o dedo.
class _CorpoQueVira extends StatefulWidget {
  const _CorpoQueVira({required this.mapa, required this.so});

  final MapaCorpo mapa;
  final Grupo? so;

  @override
  State<_CorpoQueVira> createState() => _CorpoQueViraState();
}

class _CorpoQueViraState extends State<_CorpoQueVira>
    with TickerProviderStateMixin {
  late final _entra = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();
  late final _espera = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  /// 0 = de frente, 1 = de costas, 2 = de frente outra vez…
  late final _giro = AnimationController.unbounded(vsync: this, value: 0);
  int _lado = 0;
  bool _sozinho = true;

  @override
  void initState() {
    super.initState();
    _espera.addStatusListener((s) {
      if (s == AnimationStatus.completed && _sozinho) _virar();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entra.value = 1;
      _espera.stop();
    } else if (_sozinho && !_espera.isAnimating) {
      _espera.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(_CorpoQueVira old) {
    super.didUpdateWidget(old);
    final so = widget.so;
    if (so == null || so == old.so) return;
    // Escolheu um grupo: mostra o lado em que ele aparece.
    _parar();
    if ((so == Grupo.costas) != _deCostas) _virar();
  }

  bool get _deCostas => _lado.isOdd;

  void _parar() {
    _sozinho = false;
    _espera.stop();
  }

  void _virar() {
    setState(() => _lado++);
    _giro.animateTo(
      _lado.toDouble(),
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeInOutCubic,
    );
    if (_sozinho) _espera.forward(from: 0);
  }

  void _comODedo() {
    _parar();
    _virar();
  }

  @override
  void dispose() {
    _entra.dispose();
    _espera.dispose();
    _giro.dispose();
    super.dispose();
  }

  Map<Musculo, Luz> _luzes(double t) {
    final e = Curves.easeOutCubic.transform(t);
    return {
      for (final MapEntry(key: m, value: pontos)
          in widget.mapa.musculos.entries)
        if (nivelDe(pontos) case (final n, final f) when n > 0)
          m: (
            corDoNivel(1 + (n + f - 1) * e),
            widget.so == null || m.grupo == widget.so ? e : .22 * e,
          ),
    };
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: _deCostas ? 'Seu corpo, de costas' : 'Seu corpo, de frente',
    hint: 'Virar',
    excludeSemantics: true,
    onTap: _comODedo,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _comODedo,
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0).abs() > 200) _comODedo();
      },
      child: Stack(
        children: [
          Center(
            child: AnimatedBuilder(
              animation: _giro,
              builder: (_, _) {
                final costas = cos(_giro.value * pi) < 0;
                return Transform.scale(
                  scaleX: max(.03, cos(_giro.value * pi).abs()),
                  child: Corpo(
                    key: ValueKey(costas),
                    costas: costas,
                    luzesEm: _luzes,
                    t: _entra,
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.surface2,
                shape: BoxShape.circle,
              ),
              child: AnimatedBuilder(
                animation: _giro,
                builder: (_, icone) =>
                    Transform.rotate(angle: _giro.value * pi, child: icone),
                child: Icon(
                  Icons.sync_rounded,
                  size: 25,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// As pilhas de blocos: a força de cada grupo e quantas repetições ele já ganhou.
class _Colunas extends StatelessWidget {
  const _Colunas({
    required this.pontos,
    required this.ganho,
    required this.so,
    required this.onTocar,
  });

  final Map<Grupo, double> pontos;
  final Map<Grupo, int> ganho;
  final Grupo? so;
  final ValueChanged<Grupo> onTocar;

  @override
  Widget build(BuildContext context) {
    // A seta fica só no grupo que mais cresceu.
    Grupo? melhor;
    for (final g in Grupo.values) {
      if ((ganho[g] ?? 0) > (ganho[melhor] ?? 0)) melhor = g;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final g in Grupo.values)
          if (g != Grupo.abdomen || pontos.containsKey(g))
            Expanded(
              // O abdômen entra só para quem o treina.
              child: _Pilha(
                grupo: g,
                nivel: nivelDe(pontos[g] ?? 0).$1,
                ganho: ganho[g] ?? 0,
                melhor: g == melhor,
                apagado: so != null && so != g,
                onTap: () => onTocar(g),
              ),
            ),
      ],
    );
  }
}

class _Pilha extends StatelessWidget {
  const _Pilha({
    required this.grupo,
    required this.nivel,
    required this.ganho,
    required this.melhor,
    required this.apagado,
    required this.onTap,
  });

  final Grupo grupo;
  final int nivel, ganho;
  final bool melhor, apagado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = corDoNivel(nivel.toDouble());
    return Semantics(
      button: true,
      selected: !apagado,
      label:
          '${grupo.rotulo}, nível $nivel de 5'
          '${ganho > 0 ? ', $ganho repetições a mais' : ''}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: apagado ? .35 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                SizedBox(
                  height: 24,
                  child: melhor
                      ? Laco(
                          periodo: const Duration(milliseconds: 1600),
                          builder: (_, t) => AnimatedBuilder(
                            animation: t,
                            builder: (_, icone) => Transform.translate(
                              offset: Offset(0, 2 - 4 * onda(t.value)),
                              child: icone,
                            ),
                            child: Icon(
                              Icons.arrow_upward_rounded,
                              size: 21,
                              color: corDoGrupo(Grupo.costas),
                            ),
                          ),
                        )
                      : null,
                ),
                for (var i = 5; i >= 1; i--)
                  Container(
                    width: 32,
                    height: 9,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: i <= nivel ? cor : AppColors.surface2,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                const SizedBox(height: 7),
                FittedBox(
                  child: Text(
                    grupo.rotulo,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(
                  height: 19,
                  child: FittedBox(
                    child: Text(
                      ganho > 0 ? '+$ganho reps' : ' ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: context.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Um exercício: quanto se faz hoje e quanto já subiu. Só mostra o que cresceu; o que
/// ficou igual não ganha comentário.
class _Linha extends StatelessWidget {
  const _Linha({
    required this.grupo,
    required this.trabalho,
    required this.plano,
    required this.arquivado,
  });

  final GrupoProgressao grupo;
  final Trabalho trabalho;
  final Exercicio? plano;
  final bool arquivado;

  @override
  Widget build(BuildContext context) {
    final ev = Evolucao.de(grupo);
    final cor = trabalho.grupo == null
        ? context.accent
        : corDoGrupo(trabalho.grupo!);
    final kg = plano?.pesoKg ?? ev.kgHoje;
    final faz = [
      plano == null ? '${ev.repsHoje} reps' : placarExercicio(plano!),
      if (kg > 0) fmtPeso(kg),
    ].join(' · ');
    return Opacity(
      opacity: arquivado ? .6 : 1,
      child: Builder(
        builder: (context) => Material(
          color: AppColors.cartao,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => abrirExercicio(context, grupo.exercicio),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 62,
                    height: 58,
                    child: Boneco(trabalho: trabalho, cor: cor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          grupo.exercicio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dim,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(
                            faz,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (arquivado)
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                      color: AppColors.dim,
                    )
                  else if (ev.subiu)
                    _Subiu(evolucao: ev),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+9" em destaque e, embaixo, de quanto para quanto.
class _Subiu extends StatelessWidget {
  const _Subiu({required this.evolucao});

  final Evolucao evolucao;

  @override
  Widget build(BuildContext context) {
    final e = evolucao;
    final (mais, conta) = e.reps > 0
        ? ('+${e.reps}', '${e.repsAntes} → ${e.repsHoje}')
        : ('+${fmtPeso(e.kg)}', '${fmtPeso(e.kgAntes)} → ${fmtPeso(e.kgHoje)}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.arrow_upward_rounded, size: 17, color: context.accent),
            const SizedBox(width: 2),
            Text(
              mais,
              style: TextStyle(
                fontSize: 19,
                height: 1.2,
                fontWeight: FontWeight.w900,
                color: context.accent,
              ),
            ),
          ],
        ),
        Text(
          conta,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.dim,
          ),
        ),
        if (e.reps > 0 && e.kg > 0)
          Text(
            '+${fmtPeso(e.kg)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: context.accent,
            ),
          ),
      ],
    );
  }
}

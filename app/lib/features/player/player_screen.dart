import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../fx/fx.dart';
import '../../models/conquista.dart';
import '../../models/exercicio.dart';
import '../../models/fase.dart';
import '../../models/registro_progressao.dart';
import '../../models/treino.dart';
import '../../services/auth_service.dart';
import '../../services/checkin_repository.dart';
import '../../services/conclusao_repository.dart';
import '../../services/conquistas_repository.dart';
import '../../services/drive_resumo_service.dart';
import '../../services/escudo_repository.dart';
import '../../services/gamificacao_pref.dart';
import '../../services/home_layout_pref.dart';
import '../../services/insignias_repository.dart';
import '../../services/lembretes_service.dart';
import '../../services/moedas_repository.dart';
import '../../services/passo_repository.dart';
import '../../services/progressao_repository.dart';
import '../../services/som_repository.dart';
import '../../services/subida_repository.dart';
import '../../services/tema_repository.dart';
import '../../services/treino_foreground_service.dart';
import '../../services/treinos_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/conquista_badge.dart';
import '../../util/format.dart';
import '../../util/frases.dart';
import '../../util/fundos.dart';
import '../../util/gamificacao.dart';
import '../../util/insignias.dart';
import '../../util/passo.dart';
import '../../util/subida.dart';
import '../../fx/effects/pop_in.dart';
import '../../fx/rewards/chest_open2.dart';
import '../../widgets/moedas_badge.dart';
import '../movimento/coach_passo.dart';
import '../movimento/fim.dart';
import '../movimento/transicoes.dart';
import '../subida/cartao_bau.dart';
import '../subida/subida_view.dart';
import '../subida/tela_subida.dart';
import 'anel.dart';

/// Roda o cronômetro: percorre a linha do tempo (preparação → execução × reps
/// → descanso, por série) contando segundo a segundo, com pausa, pular/voltar
/// etapa e vibração nas transições. Mantém a tela ligada. Serve tanto para o
/// treino inteiro quanto para um único exercício (basta a lista `exercicios`).
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({
    super.key,
    required this.titulo,
    required this.exercicios,
    this.treino,
    this.leve = false,
    this.passo,
    this.capa,
  });

  final String titulo;
  final List<Exercicio> exercicios;

  /// Quando presente, esta sessão é um TREINO inteiro (não um exercício avulso)
  /// e, com a gamificação ligada, o fim pergunta se o treino foi concluído.
  final Treino? treino;

  /// Versão leve do treino (`treinoLeve`): vale o dia inteiro, mas não vira recorde.
  final bool leve;

  /// O passo do Coach que já está dentro de [exercicios] e de [treino].
  final Passo? passo;

  /// Modo Movimento: a tela que cobre a primeira preparação. Recebe os segundos que
  /// faltam e a ação de começar já. Null = a preparação aparece no cronômetro.
  final Widget Function(int segundos, VoidCallback comecar)? capa;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WidgetsBindingObserver {
  late final List<Fase> _fases;
  late final int _duracaoTotal; // soma das fases, em segundos
  late final List<int> _segPorExercicio; // idem, por exercício (barra do topo)
  int _idx = 0;
  int _restanteMs = 0;
  bool _running = false;
  bool _concluido = false;
  Timer? _timer;
  final Stopwatch _sw = Stopwatch();
  int _ultimoBip = -1;
  final Set<int> _marcados = {}; // exercícios já registrados no check-in
  Future<void> _checkins = Future.value(); // gravações em andamento

  // Gamificação (só quando é um treino inteiro e a opção está ligada).
  bool _passoFeito = true; // conseguiu o passo do Coach? (a pessoa pode desmarcar)
  bool? _respostaCompleto; // null = ainda não respondeu; true/false = respondeu
  List<TipoConquista> _novasConquistas = const []; // conquistas recém-obtidas
  String? _fraseIncompleto; // frase sorteada quando não completou
  List<String> _novosRecordes =
      const []; // "Nome · N reps" batidos ao completar
  String? _fraseCompleto; // frase sorteada quando completou

  /// A subida antes e depois de hoje (null = ainda não fechou o dia).
  (Subida, Subida)? _subida;

  /// O degrau de hoje já foi festejado (2º treino do dia): sem "+1" de novo.
  bool _degrauVisto = false;

  /// Fila de prêmios do dia (baús/rating), tocada ao tocar "Continuar".
  /// Fica pendente se o usuário tocar "Repetir treino".
  List<PremioDia> _premios = const [];

  /// Moedas ($) ganhas nesta conclusão (marco de 3 dias de sequência).
  int _moedasGanhas = 0;

  /// Cerimônia em andamento (tocando a fila de prêmios): a tela de fim SAI de
  /// cena para a animação vir **depois** da mensagem, nunca por cima dela.
  bool _emCerimonia = false;

  String? _carimbo; // "Série 2/3 ✓" mostrado ao concluir uma série
  Timer? _carimboTimer;

  // Foreground service (cronômetro minimizado): mantém o Timer vivo em 2º
  // plano e espelha o tempo na notificação persistente (a "ilha dinâmica").
  bool _fgAtivo = false;
  int _ultimoSegNotificado = -1;

  // POOL de players (baixa latência): reusar UM player a cada repetição curta
  // fazia o som falhar. Com vários players em rodízio, cada bip usa um livre.
  static const _nBeeps = 5;
  final List<AudioPlayer> _beeps = List.generate(
    _nBeeps,
    (i) => AudioPlayer(playerId: 'calis_beep$i'),
  );
  final AudioPlayer _fim = AudioPlayer(playerId: 'calis_fim');
  int _beepIdx = 0;

  Future<void> _prepararSom() async {
    for (final p in _beeps) {
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume(1.0);
      // Carrega o WAV UMA vez. Em lowLatency (SoundPool), dar play(AssetSource)
      // a cada repetição re-prepara o som toda vez; com muitas reps isso vaza,
      // trava progressivamente e o app fecha. Pré-carregado, cada bip vira só
      // stop()+resume() (SoundPool.play) — sem recarregar.
      await p.setSource(AssetSource('sounds/beep.wav'));
    }
    await _fim.setPlayerMode(PlayerMode.lowLatency);
    await _fim.setReleaseMode(ReleaseMode.stop);
    await _fim.setVolume(1.0);
    await _fim.setSource(AssetSource('sounds/fim.wav'));
  }

  /// Toca um efeito (fim de série ou bip) se o som estiver ligado.
  void _tocarSom({required bool fim}) {
    if (!(ref.read(somProvider).value ?? true)) return;
    if (fim) {
      _replay(_fim);
      return;
    }
    // Rodízio: cada bip num player diferente (evita o "reuso rápido").
    final p = _beeps[_beepIdx];
    _beepIdx = (_beepIdx + 1) % _nBeeps;
    _replay(p);
  }

  /// Re-toca um player JÁ carregado, do início, sem re-preparar o asset (ver
  /// [_prepararSom]): stop() zera o stream, resume() dispara SoundPool.play.
  /// Erros de áudio são engolidos — som nunca derruba o cronômetro.
  void _replay(AudioPlayer p) {
    p.stop().whenComplete(() => p.resume()).catchError((_) {});
  }

  /// Check-in automático quando o exercício [ei] termina (uma vez por sessão).
  void _talvezMarcar(int ei) {
    if (_marcados.contains(ei)) return;
    _marcados.add(ei);
    if (ei >= 0 && ei < widget.exercicios.length) {
      _checkins = Future.wait([
        _checkins,
        ref.read(checkinProvider.notifier).registrar(widget.exercicios[ei]),
      ]);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepararSom();
    _fases = montarLinhaDoTempoDe(widget.exercicios);
    _duracaoTotal = _fases.fold(0, (a, f) => a + f.segundos);
    _segPorExercicio = List.filled(widget.exercicios.length, 0);
    for (final f in _fases) {
      _segPorExercicio[f.exercicioIndex] += f.segundos;
    }
    if (_fases.isNotEmpty) {
      _restanteMs = _fases[0].segundos * 1000;
      WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
    }
  }

  /// Minimizar NÃO pausa mais: o foreground service mantém o Timer rodando e
  /// a notificação persistente mostra o tempo (caso do bike). Ao voltar,
  /// cancela o aviso one-shot e força um frame + refresh da notificação.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      if (_running) {
        _fgGarantir();
        if (_faseAtualLonga) _agendarFimLongo();
      }
    } else if (mounted && !_concluido) {
      LembretesService.instance.cancelarFimExercicio();
      _fgSincronizar(forcar: true);
      setState(() {});
    }
  }

  /// Agenda a notificação do FIM da fase longa atual (one-shot), p/ avisar mesmo
  /// com o app minimizado.
  void _agendarFimLongo() {
    if (_restanteMs <= 0) return;
    LembretesService.instance
        .agendarFimExercicio(
          Duration(milliseconds: _restanteMs),
          _fases[_idx].exercicioNome,
        )
        .catchError((_) {});
  }

  /// Título da notificação persistente (rodando vs pausado).
  String _fgTitulo() =>
      _running ? '⏱ ${widget.titulo}' : '⏸ ${widget.titulo} (pausado)';

  /// Texto da notificação: "Execução 12 • Flexão" (curto p/ caber na pílula).
  String _fgTexto() {
    if (_fases.isEmpty) return 'Treino em andamento';
    final i = _idx.clamp(0, _fases.length - 1);
    final f = _fases[i];
    final numero = _faseAtualLonga
        ? _mmss(_restanteMs)
        : '${(_restanteMs / 1000).ceil().clamp(0, 99999)}';
    return '${f.tipo.rotulo} $numero • ${f.exercicioNome}';
  }

  /// Garante o foreground service de pé (e a 1ª sincronização). Se
  /// [pedirPermissao] for true (chamado com o app em 1º plano), pede a
  /// permissão de notificação antes; em 2º plano, só tenta subir.
  void _fgGarantir({bool pedirPermissao = false}) {
    if (_fases.isEmpty || _concluido) return;
    if (_fgAtivo) {
      _fgSincronizar(forcar: true);
      return;
    }
    Future<void>(() async {
      try {
        if (pedirPermissao) {
          final ok = await TreinoForegroundService.garantirPermissao();
          if (!ok) return;
        }
        _fgAtivo = await TreinoForegroundService.iniciar(
          titulo: _fgTitulo(),
          texto: _fgTexto(),
        );
        if (_fgAtivo) {
          _ultimoSegNotificado = -1;
          _fgSincronizar(forcar: true);
        }
      } catch (_) {
        _fgAtivo = false;
      }
    });
  }

  /// Espelha o tempo na notificação, no máximo 1× por segundo cheio (o tick é
  /// de 100ms p/ o anel ficar fluido; a notificação não precisa disso).
  void _fgSincronizar({bool forcar = false}) {
    if (!_fgAtivo || _fases.isEmpty || _concluido) return;
    final seg = (_restanteMs / 1000).ceil();
    if (!forcar && seg == _ultimoSegNotificado) return;
    _ultimoSegNotificado = seg;
    TreinoForegroundService.atualizar(
      titulo: _fgTitulo(),
      texto: _fgTexto(),
      // ignore: discarded_futures
    ).catchError((_) => false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _carimboTimer?.cancel();
    for (final p in _beeps) {
      p.dispose();
    }
    _fim.dispose();
    WakelockPlus.disable();
    LembretesService.instance.cancelarFimExercicio();
    TreinoForegroundService.parar();
    _fgAtivo = false;
    super.dispose();
  }

  void _iniciar() {
    if (_fases.isEmpty || _concluido) return;
    LembretesService.instance.cancelarFimExercicio();
    WakelockPlus.enable();
    _sw
      ..reset()
      ..start();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), _tick);
    setState(() => _running = true);
    // Sobe a notificação persistente (pede permissão na 1ª vez). Fire-and-
    // forget: o cronômetro não depende dela para contar.
    _fgGarantir(pedirPermissao: true);
  }

  void _pausar() {
    _timer?.cancel();
    _sw.stop();
    WakelockPlus.disable();
    LembretesService.instance.cancelarFimExercicio();
    setState(() => _running = false);
    // Mantém o service exibindo "pausado" para retomar de onde parou.
    _fgSincronizar(forcar: true);
  }

  void _alternarPausa() => _running ? _pausar() : _iniciar();

  /// A fase atual é de um exercício "longo" (min:seg + segue com app minimizado)?
  bool get _faseAtualLonga {
    if (_fases.isEmpty) return false;
    final ei = _fases[_idx].exercicioIndex;
    return ei >= 0 &&
        ei < widget.exercicios.length &&
        widget.exercicios[ei].longo;
  }

  /// Formata [ms] como "m:ss" (usado nos exercícios longos).
  String _mmss(int ms) {
    final s = (ms / 1000).ceil().clamp(0, 359999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void _tick(Timer t) {
    // Limita o avanço por tick: se o app foi suspenso (tela apagada / economia
    // de bateria), o Stopwatch acumula segundos e o Timer volta com um delta
    // gigante — sem o teto, isso faz o cronômetro "pular" as fases até o fim.
    // EXCEÇÃO: exercício LONGO (bicicleta) NÃO pausa em 2º plano e deve SE
    // ACERTAR pelo relógio ao voltar — por isso o teto é "solto".
    final teto = _faseAtualLonga ? 24 * 60 * 60 * 1000 : 1000;
    final delta = _sw.elapsedMilliseconds.clamp(0, teto);
    _sw
      ..reset()
      ..start();
    _restanteMs -= delta;

    final segRestante = (_restanteMs / 1000).ceil();
    if (segRestante >= 1 && segRestante <= 3 && segRestante != _ultimoBip) {
      _ultimoBip = segRestante;
      HapticFeedback.lightImpact();
    }

    if (_restanteMs <= 0) {
      _avancar(auto: true);
    } else {
      // Reconstrói a cada tick (100ms) para o ANEL drenar fluido. O travamento
      // que existia NÃO era daqui — era o áudio (ver _prepararSom/_replay) —, então
      // manter a fluidez é seguro. A notificação atualiza 1×/s (ver _fgSincronizar).
      setState(() {});
      _fgSincronizar();
    }
  }

  void _avancar({bool auto = false}) {
    if (_idx >= _fases.length - 1) {
      _finalizar();
      return;
    }
    final faseTerm = _fases[_idx]; // a fase que está terminando
    final exAntes = faseTerm.exercicioIndex;
    final resto = auto
        ? _restanteMs
        : 0; // carrega o "estouro" p/ manter o ritmo
    _idx++;
    // Trocou de exercício? O anterior foi concluído -> check-in.
    if (_fases[_idx].exercicioIndex != exAntes) _talvezMarcar(exAntes);
    _ultimoBip = -1;
    _restanteMs = _fases[_idx].segundos * 1000 + resto;
    HapticFeedback.heavyImpact();
    // Última repetição da série = fim de série (som diferente); senão, bip.
    final fimDeSerie =
        faseTerm.tipo == FaseTipo.execucao &&
        faseTerm.rep == faseTerm.totalReps;
    _tocarSom(fim: fimDeSerie);
    if (fimDeSerie && faseTerm.totalSeries > 1) {
      _mostrarCarimbo(faseTerm.serie, faseTerm.totalSeries);
    }
    setState(() {});
    _fgSincronizar(forcar: true);
  }

  /// Mostra o carimbo "Série X/Y ✓" por ~1,6s ao concluir uma série.
  void _mostrarCarimbo(int serie, int total) {
    _carimboTimer?.cancel();
    _carimbo = 'Série $serie/$total ✓';
    _carimboTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _carimbo = null);
    });
  }

  void _anterior() {
    _ultimoBip = -1;
    final gastou = _fases[_idx].segundos * 1000 - _restanteMs;
    if (gastou > 2000 || _idx == 0) {
      _restanteMs = _fases[_idx].segundos * 1000; // reinicia a etapa atual
    } else {
      _idx--;
      _restanteMs = _fases[_idx].segundos * 1000;
    }
    HapticFeedback.mediumImpact();
    setState(() {});
    _fgSincronizar(forcar: true);
  }

  void _finalizar() {
    _timer?.cancel();
    _sw.stop();
    WakelockPlus.disable();
    HapticFeedback.heavyImpact();
    _tocarSom(fim: true); // som de fim marcando o término
    _talvezMarcar(_fases[_idx].exercicioIndex); // último exercício concluído
    TreinoForegroundService.parar();
    _fgAtivo = false;
    setState(() {
      _concluido = true;
      _running = false;
    });
    if (widget.treino == null &&
        (ref.read(gamificacaoProvider).value ?? true)) {
      unawaited(_fecharAvulso());
    }
  }

  void _reiniciar() {
    setState(() {
      _idx = 0;
      _concluido = false;
      _ultimoBip = -1;
      _respostaCompleto = null;
      _novasConquistas = const [];
      _fraseIncompleto = null;
      _novosRecordes = const [];
      _fraseCompleto = null;
      _moedasGanhas = 0;
      _subida = null;
      _emCerimonia = false;
      _restanteMs = _fases.isEmpty ? 0 : _fases[0].segundos * 1000;
    });
    _iniciar();
  }

  /// Há foto atrás do cronômetro nesta fase? (Ela é escurecida, então o texto
  /// vai a branco em qualquer tema; sem foto, vale o texto do tema.)
  bool _temFoto = false;
  Color get _corTexto => _temFoto ? Colors.white : AppColors.text;
  Color get _corFraca => _temFoto ? Colors.white70 : AppColors.dim;
  Color get _corTrilho => _temFoto ? Colors.white24 : AppColors.surface2;

  /// Esta sessão pergunta "treino completo?" no fim? (Só para treino inteiro,
  /// com a gamificação ligada.)
  bool get _gamificaTreino =>
      widget.treino != null && (ref.read(gamificacaoProvider).value ?? true);

  /// "Sim, completei": registra a conclusão, grava recordes automáticos e avalia
  /// novas conquistas.
  Future<void> _marcarCompleto() async {
    var treino = widget.treino;
    if (treino == null) return;
    // O passo do Coach: conseguiu, vira o plano e paga; não deu, vale o plano de antes.
    var moedasPasso = 0;
    if (widget.passo case final p?) {
      if (_passoFeito) {
        moedasPasso = await ref.read(passoProvider.notifier).vencer(p);
      } else {
        treino = p.voltar(treino);
      }
    }
    final conc =
        await ref.read(conclusaoProvider.notifier).registrar(treino);
    // Progressão automática: completar = fez o planejado; se as reps do plano
    // superam o recorde, vira recorde novo (sem folha manual).
    final novosRecordes = widget.leve
        ? const <String>[]
        : await _registrarRecordes(treino.exercicios);
    final concs = ref.read(conclusaoProvider).value ?? const [];
    final treinos = ref.read(treinosProvider).value ?? const [];
    final prog = ref.read(progressaoProvider).value ?? const [];
    final checkins = ref.read(checkinProvider).value ?? const [];
    // Resumo no Drive (best-effort, sem travar o fluxo): só se algo mudou.
    if (conc != null) {
      unawaited(ref.read(driveResumoServiceProvider).enviarAposConclusao(
            conclusao: conc,
            treino: treino,
            progressoes: prog,
            checkins: checkins,
            conclusoes: concs,
            treinos: treinos,
          ));
    }
    final diasValidos = checkins
        .map((c) => DateTime(c.data.year, c.data.month, c.data.day))
        .toSet();
    final atuais = conquistasAtuais(
      concs,
      treinos,
      prog,
      diasValidos: diasValidos,
    );
    final notifier = ref.read(conquistasProvider.notifier);
    final novas = await notifier.registrarNovas(atuais);
    await notifier.reconciliar(atuais); // move p/ histórico o que tiver caído
    final uid = ref.read(authStateProvider).value?.uid;
    final hoje = DateTime.now();
    // Escudos (dias cobertos contam como completos na corrente).
    final escudos = ref.read(escudoProvider).value ?? const [];
    final cobertos = diasCobertosPorEscudo(escudos);
    final streakHoje = sequenciaIninterrupta(
      concs,
      treinos,
      hoje: hoje,
      diasValidos: diasValidos,
      diasEscudo: cobertos,
    );
    // ESCUDO (troféu raro): sorteado numa sequência consecutiva, num dia entre o
    // 13º e o 26º (pulando o 20º), seed + "sorte". Máx 1 guardado por vez.
    var ganhouEscudo = false;
    if (!temEscudoDisponivel(escudos) &&
        streakHoje >= escudoMin &&
        streakHoje <= escudoMax &&
        streakHoje != escudoSkip) {
      final inicio = inicioSequenciaAtual(
        concs,
        treinos,
        hoje: hoje,
        diasValidos: diasValidos,
        diasEscudo: cobertos,
      );
      if (inicio != null &&
          alvoEscudo(sementeInsignia(uid), inicio) == streakHoje) {
        ganhouEscudo = await ref.read(escudoProvider.notifier).ganhar(hoje);
      }
    }
    // Insígnia do dia (surpresa, sorteio congelado): só ao concluir de verdade,
    // e só se o dia é um dos 7 sorteados do mês. CONFLITO: se o escudo também caiu
    // hoje, o escudo tem prioridade e a insígnia vai pro dia seguinte (calendário).
    final insigniasNotifier = ref.read(insigniasProvider.notifier);
    final ehSorteado = await insigniasNotifier.ehDiaSorteado(
      hoje,
      diasAgendados(treinos),
      sementeInsignia(uid),
    );
    var ganhouInsignia = false;
    if (ehSorteado) {
      if (ganhouEscudo) {
        await insigniasNotifier.registrarSeNova(
          hoje.add(const Duration(days: 1)),
        );
      } else {
        ganhouInsignia = await insigniasNotifier.registrarSeNova(hoje);
      }
    }
    // Moedas: +$10 a cada 3 dias de sequência consecutiva (acumulam p/ comprar
    // cards). Idempotente p/ a mesma sequência.
    final moedasGanhas = await ref
        .read(moedasProvider.notifier)
        .creditarPorStreak(streakHoje);
    final subida = await _fecharDia();
    // Fila da cerimônia: conquista/marco → escudo → estrela → baú e porta da Subida;
    // sem prêmio nenhum, o ganho de Rating do dia (setas do "subiu de nível").
    final premios = recompensasDoDia(
      novasConquistas: novas,
      streak: streakHoje,
      ganhouEscudo: ganhouEscudo,
      ganhouEstrela: ganhouInsignia,
      moedasBau: subida.moedas,
      portas: subida.portas,
      ratingGanho: ratingDoDia(concs, treinos, prog, hoje: hoje),
    );
    if (!mounted) return;
    setState(() {
      _respostaCompleto = true;
      _novasConquistas = novas;
      _novosRecordes = novosRecordes;
      _fraseCompleto = fraseCompletoAleatoria();
      _enfileirar(premios);
      _moedasGanhas = moedasGanhas + moedasPasso;
    });
  }

  /// Para cada exercício da sessão, grava um novo recorde quando as reps OU o
  /// PESO planejados superam o recorde atual daquela dimensão (dupla progressão).
  /// Retorna "Nome · N reps" / "Nome · Xkg" dos recordes batidos — só quando já
  /// havia recorde anterior naquela dimensão (o primeiro é linha de base, não
  /// comemoração; um peso saindo de 0 = estabelece a base, sem alarde).
  Future<List<String>> _registrarRecordes(List<Exercicio> feitos) async {
    final notifier = ref.read(progressaoProvider.notifier);
    final grupos = agruparPorExercicio(
      ref.read(progressaoProvider).value ?? const [],
    );
    // Registros anteriores por exercício (para a checagem de recorde "não
    // dominado" — reps numa carga maior também contam; ver ehNovoRecorde).
    final anteriores = {
      for (final g in grupos) g.exercicio.trim().toLowerCase(): g.registros,
    };
    final batidos = <String>[];
    final vistos = <String>{};
    for (final e in feitos) {
      final nome = e.nome.trim();
      final key = nome.toLowerCase();
      if (nome.isEmpty || e.repeticoes < 1 || vistos.contains(key)) continue;
      vistos.add(key);
      final base = anteriores[key] ?? const <RegistroProgressao>[];
      if (ehNovoRecorde(base, e.repeticoes, e.pesoKg)) {
        await notifier.adicionar(
          RegistroProgressao(
            exercicio: nome,
            valor: e.repeticoes,
            peso: e.pesoKg,
          ),
        );
        // Só celebra quando havia base para comparar (não no 1º registro).
        if (base.isNotEmpty) {
          final partes = <String>[
            '${e.repeticoes} reps',
            if (e.pesoKg > 0) fmtPeso(e.pesoKg),
          ];
          batidos.add('$nome · ${partes.join(' · ')}');
        }
      }
    }
    return batidos;
  }

  bool _fechando = false;

  /// Um toque só: fechar o dia leva um instante, e o 2º toque contaria de novo.
  Future<void> _umaVez(Future<void> Function() acao) async {
    if (_fechando) return;
    _fechando = true;
    try {
      await acao();
    } finally {
      _fechando = false;
    }
  }

  /// Junta os prêmios [novos] aos que ficaram por mostrar (quem tocou "Repetir treino"
  /// antes de "Continuar"). Marco e rating são recalculados, não acumulam.
  void _enfileirar(List<PremioDia> novos) => _premios = [
    for (final p in _premios)
      if (p.tipo != PremioTipo.sequencia && p.tipo != PremioTipo.rating) p,
    ...novos,
  ];

  /// Conta o degrau de hoje e recebe os prêmios da subida (baú, porta).
  Future<GanhoSubida> _fecharDia() async {
    await _checkins; // o do último exercício ainda pode estar gravando
    final concs = await ref.read(conclusaoProvider.future);
    final checkins = await ref.read(checkinProvider.future);
    final hoje = DateTime.now();
    bool passado(DateTime d) =>
        d.year != hoje.year || d.month != hoje.month || d.day != hoje.day;
    final dias = checkins.map((c) => c.data);
    final antes = calcularSubida(
      concs.where((c) => passado(c.data)),
      dias.where(passado),
      hoje: hoje,
    );
    final agora = calcularSubida(concs, dias, hoje: hoje);
    if (!agora.praticouHoje) return const GanhoSubida();
    final ganho = await ref
        .read(premiosSubidaProvider.notifier)
        .receber(antes, agora, comPorta: !ref.read(movimentoProvider));
    final primeira = await primeiraVezNoDia(chaveDegrauVisto);
    if (mounted) {
      setState(() {
        _subida = (antes, agora);
        _degrauVisto = !primeira;
      });
    }
    return ganho;
  }

  /// Exercício avulso, sem a pergunta de fim de treino: o dia também conta.
  Future<void> _fecharAvulso() async {
    final g = await _fecharDia();
    if (!mounted) return;
    setState(
      () => _enfileirar(
        recompensasDoDia(moedasBau: g.moedas, portas: g.portas),
      ),
    );
  }

  /// "Não consegui hoje": registra uma TENTATIVA (não completou, mas praticou: vale o
  /// degrau, meia consistência no rating e não apaga a chama) e sorteia uma frase.
  Future<void> _marcarIncompleto() async {
    final treino = widget.treino;
    if (treino == null) return;
    final conc = await ref
        .read(conclusaoProvider.notifier)
        .registrar(treino, completo: false);
    if (conc != null) {
      final prog = ref.read(progressaoProvider).value ?? const [];
      final checkins = ref.read(checkinProvider).value ?? const [];
      final concs = ref.read(conclusaoProvider).value ?? const [];
      final treinos = ref.read(treinosProvider).value ?? const [];
      unawaited(ref.read(driveResumoServiceProvider).enviarAposConclusao(
            conclusao: conc,
            treino: treino,
            progressoes: prog,
            checkins: checkins,
            conclusoes: concs,
            treinos: treinos,
          ));
    }
    final g = await _fecharDia();
    if (!mounted) return;
    setState(() {
      _respostaCompleto = false;
      _enfileirar(recompensasDoDia(moedasBau: g.moedas, portas: g.portas));
      _fraseIncompleto = fraseIncompletoAleatoria();
    });
  }

  Color _cor(FaseTipo t) => switch (t) {
    FaseTipo.preparacao => AppColors.prep,
    FaseTipo.execucao => AppColors.exec,
    FaseTipo.descanso => AppColors.rest,
  };

  @override
  Widget build(BuildContext context) {
    ref.watch(temaProvider); // cores estáticas: repinta na troca de tema
    if (_fases.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            'Este treino não tem etapas.',
            style: TextStyle(color: AppColors.dim),
          ),
        ),
      );
    }
    if (_concluido) return _telaConcluido();

    final fase = _fases[_idx];
    final cor = _cor(fase.tipo);
    final totalMs = (fase.segundos * 1000).clamp(1, 1 << 30);
    final fracao = (_restanteMs / totalMs).clamp(0.0, 1.0);
    final segundos = (_restanteMs / 1000).ceil().clamp(0, 99999);
    // Exercício "longo" (bicicleta): número em min:seg (senão fica enorme).
    final numero = _faseAtualLonga ? _mmss(_restanteMs) : '$segundos';

    // Fundo do EXERCÍCIO da fase atual (muda ao longo do treino).
    final ei = fase.exercicioIndex;
    final fundo = (ei >= 0 && ei < widget.exercicios.length)
        ? widget.exercicios[ei].fundo
        : null;
    _temFoto = fundo != null;
    final naCapa =
        widget.capa != null && _idx == 0 && fase.tipo == FaseTipo.preparacao;
    // Treino em andamento: o botão voltar do Android também confirma antes de
    // sair (mesma proteção do X — não perder o treino sem querer).
    final tela = PopScope(
      // Na capa nada começou ainda: voltar sai sem perguntar.
      canPop: naCapa,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmarSaida();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Stack(
          children: [
            if (fundo != null) ...[
              Positioned.fill(
                child: Image.asset(fundoAsset(fundo), fit: BoxFit.cover),
              ),
              // Escurece a foto p/ o anel/números ficarem legíveis.
              Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.55)),
              ),
            ],
            SafeArea(
              child: Column(
                children: [
                  _barraTopo(),
                  const SizedBox(height: 10),
                  _progressoGeral(),
                  const SizedBox(height: 22),
                  _nomeESerie(fase),
                  const SizedBox(height: 12),
                  // O anel ocupa o que sobrar (até 322): nunca estoura em tela
                  // baixa nem com fonte grande.
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, c) => Center(
                        child: _anel(
                          cor,
                          fracao,
                          numero,
                          fase,
                          min(322.0, min(c.maxWidth - 40, c.maxHeight)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _legendaProxima(),
                  const SizedBox(height: 26),
                  _controles(),
                  const SizedBox(height: 26),
                ],
              ),
            ),
            if (_carimbo != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 76,
                left: 0,
                right: 0,
                child: Center(child: _CarimboPill(texto: _carimbo!)),
              ),
          ],
        ),
      ),
    );
    final capa = widget.capa;
    if (capa == null) return tela;
    return CobreEAbre(
      cobre: naCapa,
      capa: capa(segundos, () {
        _avancar();
        if (!_running) _iniciar();
      }),
      child: tela,
    );
  }

  /// Confirma antes de abandonar o treino em andamento (o X é fácil de encostar
  /// sem querer; sair joga fora o progresso da sessão).
  Future<void> _confirmarSaida() async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Sair mesmo?'),
        content: const Text('Você não concluiu o treino.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Continuar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.accent,
              foregroundColor: context.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (sair == true && mounted) Navigator.of(context).pop();
  }

  Widget _barraTopo() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 20, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Sair do treino',
            icon: Icon(Icons.close, color: _corTexto),
            onPressed: _confirmarSaida,
          ),
          Expanded(
            child: Text(
              widget.titulo,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _corTexto,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          // Previsão do fim: anda se pausar ou voltar etapas.
          Text(
            'termina ${fmtHora(_horaFimTreino())}',
            style: TextStyle(fontSize: 14, color: _corFraca),
          ),
        ],
      ),
    );
  }

  /// Quanto do exercício [ei] já passou (0..1), em tempo.
  double _fracaoExercicio(int ei) {
    final atual = _fases[_idx].exercicioIndex;
    if (ei != atual) return ei < atual ? 1 : 0;
    var feitoMs = _fases[_idx].segundos * 1000 - _restanteMs;
    for (var i = _idx - 1; i >= 0 && _fases[i].exercicioIndex == ei; i--) {
      feitoMs += _fases[i].segundos * 1000;
    }
    final total = _segPorExercicio[ei] * 1000;
    return total <= 0 ? 0 : (feitoMs / total).clamp(0.0, 1.0);
  }

  /// Uma barra por exercício, do tamanho do tempo dele, e o que falta.
  Widget _progressoGeral() {
    final n = widget.exercicios.length;
    final estilo = TextStyle(color: _corFraca, fontSize: 13);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < n; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  flex: max(1, _segPorExercicio[i]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _fracaoExercicio(i),
                      minHeight: 6,
                      backgroundColor: _corTrilho,
                      valueColor: AlwaysStoppedAnimation(context.accent),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: n > 1
                    ? Text(
                        'Exercício ${_fases[_idx].exercicioIndex + 1} de $n',
                        style: estilo,
                      )
                    : const SizedBox.shrink(),
              ),
              Text('faltam ${fmtRelogio(_restanteTreinoSeg())}', style: estilo),
            ],
          ),
        ],
      ),
    );
  }

  /// Horário previsto do FIM do treino: agora + o que falta (dinâmico — anda
  /// para frente se pausar ou voltar etapas, igual ao "~hora" do card da home).
  DateTime _horaFimTreino() =>
      DateTime.now().add(Duration(seconds: _restanteTreinoSeg()));

  /// Segundos restantes até o FIM do treino: o que falta da fase atual + a soma
  /// das fases seguintes. Atualiza a cada tick (contagem regressiva).
  int _restanteTreinoSeg() {
    var ms = _restanteMs;
    for (var i = _idx + 1; i < _fases.length; i++) {
      ms += _fases[i].segundos * 1000;
    }
    if (ms < 0) ms = 0;
    return (ms / 1000).ceil();
  }

  /// Nome do exercício e, embaixo, a série (e o lado, no unilateral).
  Widget _nomeESerie(Fase f) {
    final partes = [
      if (f.serie > 0 && f.totalSeries > 1)
        'Série ${f.serie} de ${f.totalSeries}',
      if (f.lado > 0) 'Lado ${f.lado} de 2',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Nome longo encolhe para caber numa linha, sem quebrar.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              f.exercicioNome,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 32,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: _corTexto,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Sem série (preparação inicial): mesma altura, para nada pular.
          Text(
            partes.isEmpty ? ' ' : partes.join(' · '),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: _corFraca,
            ),
          ),
        ],
      ),
    );
  }

  /// Texto sob o número: repetições CONCLUÍDAS da série (começa em 0; a última
  /// fecha a série), ou o que fazer nas outras fases.
  Widget _subtextoAnel(Fase f) {
    final estilo = TextStyle(color: _corTexto, fontSize: 22, height: 1.2);
    if (f.tipo == FaseTipo.execucao && f.totalReps > 1) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${f.rep - 1}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: ' de ${f.totalReps} reps'),
          ],
        ),
        style: estilo,
      );
    }
    return Text(switch (f.tipo) {
      FaseTipo.preparacao => 'Prepare-se',
      FaseTipo.descanso => 'Recupere',
      FaseTipo.execucao => 'Vai!',
    }, style: estilo.copyWith(color: _corFraca));
  }

  /// Anel de [lado] dp. O miolo é desenhado no tamanho 322 e encolhe junto.
  Widget _anel(Color cor, double fracao, String numero, Fase fase, double lado) {
    final comReps = fase.tipo == FaseTipo.execucao && fase.totalReps > 1;
    return SizedBox.square(
      dimension: max(0, lado),
      child: FittedBox(
        child: SizedBox.square(
          dimension: 322,
          child: CustomPaint(
            painter: AnelPainter(
              cor: cor,
              trilho: _corTrilho,
              largura: 16,
              fracaoRestante: fracao,
              segmentos: comReps ? fase.totalReps : 1,
              completos: comReps ? fase.rep - 1 : 0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  fase.tipo.rotulo.toUpperCase(),
                  style: TextStyle(
                    // No tema claro a cor da fase some sobre o fundo.
                    color: AppColors.brilho == Brightness.light && !_temFoto
                        ? _corTexto
                        : cor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 254,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      numero,
                      style: TextStyle(
                        fontSize: 200,
                        fontWeight: FontWeight.w800,
                        // Sem isto a folga da fonte empurra os textos para fora.
                        height: 0.82,
                        letterSpacing: -6,
                        color: _corTexto,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _subtextoAnel(fase),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "A seguir: …" com o ícone na cor da fase que vem.
  Widget _legendaProxima() {
    final j = proximaEtapaIdx(_fases, _idx);
    final prox = j < 0 ? null : _fases[j];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            switch (prox?.tipo) {
              null => Icons.flag_rounded,
              FaseTipo.descanso => Icons.hourglass_bottom_rounded,
              FaseTipo.preparacao => Icons.timer_outlined,
              FaseTipo.execucao => Icons.fitness_center_rounded,
            },
            size: 19,
            color: prox == null ? _corFraca : _cor(prox.tipo),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              prox == null
                  ? 'A seguir: fim do treino'
                  : 'A seguir: ${descricaoEtapa(prox)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, color: _corFraca),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controles() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CtrlSecundario(
          icon: Icons.skip_previous_rounded,
          dica: 'Etapa anterior',
          onTap: _anterior,
        ),
        const SizedBox(width: 16),
        Tooltip(
          message: _running ? 'Pausar' : 'Continuar',
          child: Material(
            color: context.accent,
            borderRadius: BorderRadius.circular(32),
            child: InkWell(
              borderRadius: BorderRadius.circular(32),
              onTap: _alternarPausa,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 38,
                  vertical: 21,
                ),
                child: Icon(
                  _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 46,
                  color: context.onAccent,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        _CtrlSecundario(
          icon: Icons.skip_next_rounded,
          dica: 'Próxima etapa',
          onTap: () => _avancar(),
        ),
      ],
    );
  }

  Widget _telaConcluido() {
    // Cerimônia: some com a tela de fim (mensagem/cards) antes de animar.
    if (_emCerimonia) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: const SizedBox.shrink(),
      );
    }
    // Treino inteiro + gamificação ligada e ainda sem resposta -> pergunta.
    if (_gamificaTreino && _respostaCompleto == null) return _telaPergunta();
    final s = _subida;
    if (ref.watch(movimentoProvider)) return _telaCorpo(s);
    return s == null ? _telaSimples() : _telaDegrau(s.$1, s.$2);
  }

  /// Modo Movimento: o corpo carrega de luz com o que foi feito.
  Widget _telaCorpo((Subida, Subida)? subida) => Stack(
    children: [
      FimCorpo(
        exercicios: [
          for (final (i, e)
              in (_passoFeito || widget.passo == null || widget.treino == null
                      ? widget.exercicios
                      : widget.passo!.voltar(widget.treino!).exercicios)
                  .indexed)
            if (_marcados.isEmpty || _marcados.contains(i)) e,
        ],
        subida: subida,
        degrauVisto: _degrauVisto,
        moedas: _moedasGanhas,
        recordes: _novosRecordes,
        conquistas: _novasConquistas,
        onContinuar: _sairComCerimonia,
        onRepetir: _reiniciar,
      ),
      if (_novosRecordes.isNotEmpty) const _ConfettiLayer(),
    ],
  );

  /// Moldura comum das telas de fim (fundo + centralização vertical, rolando
  /// só quando o conteúdo não couber na tela).
  Widget _molduraFim(List<Widget> filhos) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: filhos,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Toca a fila de prêmios do dia (baús e/ou o Rating) e volta pra home.
  ///
  /// A cerimônia vem DEPOIS da mensagem: ao tocar "Continuar" a tela de fim sai de
  /// cena (fica só o fundo) e só então a animação começa — nada de baú/estrela
  /// por cima do "Treino completo!".
  Future<void> _sairComCerimonia() async {
    final premios = _premios;
    _premios = const []; // consome a fila (uma vez só)
    if (premios.isNotEmpty && mounted) {
      setState(() => _emCerimonia = true);
      // Um respiro de tela limpa antes do 1º prêmio (a troca é visível).
      await Future<void>.delayed(const Duration(milliseconds: 140));
    }
    for (final p in premios) {
      if (!mounted) break;
      await _tocarPremio(p);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _tocarPremio(PremioDia p) async {
    switch (p.tipo) {
      case PremioTipo.conquista:
        // O baú abre no toque e a medalha/troféu **sai de dentro** dele.
        final t = p.conquista!;
        await _cena(
          (ctx, fim) => ChestOpen2(
            params: const FxParams(duration: Duration(milliseconds: 1000)),
            item: ChestItem.medalha,
            itemCor: corConquista(t),
            label: t.titulo,
            conteudo: ConquistaBadge(tipo: t, size: 52),
            onFim: () =>
                Future<void>.delayed(const Duration(milliseconds: 800), fim),
          ),
        );
      case PremioTipo.sequencia:
        // Idem: a chama sai de dentro do baú, com os dias embaixo.
        await _cena(
          (ctx, fim) => ChestOpen2(
            params: const FxParams(duration: Duration(milliseconds: 1000)),
            item: ChestItem.chama,
            itemCor: AppColors.exec,
            valor: p.valor,
            label: '${p.valor} dias',
            onFim: () =>
                Future<void>.delayed(const Duration(milliseconds: 800), fim),
          ),
        );
      case PremioTipo.escudo:
        await _bauEscudo();
      case PremioTipo.estrela:
        await _bauEstrela(p.valor);
      case PremioTipo.bau:
        await _cena(
          (ctx, fim) => ChestOpen2(
            params: const FxParams(duration: Duration(milliseconds: 1000)),
            item: ChestItem.medalha,
            itemCor: AppColors.estrela,
            label: '+\$${p.valor} em moedas',
            conteudo: const IconeMoeda(tamanho: 46),
            onFim: () =>
                Future<void>.delayed(const Duration(milliseconds: 1000), fim),
          ),
        );
      case PremioTipo.porta:
        await mostrarPorta(context, (p.valor, p.saiu!));
      case PremioTipo.rating:
        // Dias comuns: só as setas do "subiu de nível" com o ganho do dia.
        await _mostrarReveal(
          RewardType.levelUp,
          value: p.valor,
          duracao: const Duration(milliseconds: 2000),
        );
    }
  }

  /// **Cena em tela cheia** (fundo escurecido): monta o widget e o fecha quando
  /// ele avisa que terminou ([fim]).
  Future<void> _cena(
    Widget Function(BuildContext ctx, VoidCallback fim) build,
  ) {
    final pronto = Completer<void>();
    showGeneralDialog<void>(
      context: context,
      barrierColor: Colors.black45,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 160),
      // Material (transparente) dá o DefaultTextStyle que o showGeneralDialog não
      // traz: sem ele os textos da cena (rótulo do baú, pills de pontos) saem com
      // o SUBLINHADO DUPLO AMARELO de debug do Flutter.
      pageBuilder: (ctx, _, _) => Material(
        type: MaterialType.transparency,
        child: Center(
          child: build(ctx, () {
            if (!pronto.isCompleted) pronto.complete();
            Navigator.of(ctx).pop();
          }),
        ),
      ),
    );
    return pronto.future;
  }

  /// **Baú do ESCUDO**: o escudo sai de dentro girando, com o pill de +20 no
  /// rating ao lado. Mesmo ritmo do baú da estrela.
  Future<void> _bauEscudo() => _cena(
    (ctx, fim) => ChestOpen2(
      params: const FxParams(duration: Duration(milliseconds: 1000)),
      item: ChestItem.escudo,
      itemCor: AppColors.escudo,
      valor: 20, // +20 no rating
      label: 'Escudo',
      onFim: () => Future<void>.delayed(const Duration(milliseconds: 800), fim),
    ),
  );

  /// **Baú da estrela**: espera o toque, faz a abertura completa e, quando a
  /// estrela termina de subir, sai de cena.
  Future<void> _bauEstrela(int pontosDia) => _cena(
    (ctx, fim) => ChestOpen2(
      params: FxParams(
        duration: const Duration(milliseconds: 1000),
        valor2: pontosDia.toDouble(),
      ),
      valor: 10,
      // Deixa a estrela sair de cena antes de fechar o baú.
      onFim: () => Future<void>.delayed(const Duration(milliseconds: 800), fim),
    ),
  );

  /// Mostra uma revelação do `fx/` (overlay) e espera ela terminar.
  Future<void> _mostrarReveal(
    RewardType t, {
    num? value,
    Duration duracao = const Duration(milliseconds: 900),
  }) {
    final pronto = Completer<void>();
    RewardFx.show(
      context,
      t,
      params: FxParams(duration: duracao),
      value: value,
      onDone: () {
        if (!pronto.isCompleted) pronto.complete();
      },
    );
    return pronto.future;
  }

  /// Pergunta de conclusão: "Você completou o treino?".
  Widget _telaPergunta() {
    return _molduraFim([
      Icon(Icons.emoji_events_outlined, size: 80, color: context.accent),
      const SizedBox(height: 20),
      const Text(
        'Você completou o treino?',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Text(
        widget.leve
            ? 'Leve ou completo, o dia de hoje já é seu.'
            : 'Todas as repetições, do jeito que você planejou.',
        style: TextStyle(color: AppColors.dim),
        textAlign: TextAlign.center,
      ),
      if (widget.passo case final p?
          when ref.watch(passoProvider).value?.combinado == p) ...[
        const SizedBox(height: 22),
        MarcaPasso(
          passo: p,
          feito: _passoFeito,
          onTap: () => setState(() => _passoFeito = !_passoFeito),
        ),
      ],
      const SizedBox(height: 28),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: context.accent,
          foregroundColor: context.onAccent,
          minimumSize: const Size(240, 54),
        ),
        onPressed: () => _umaVez(_marcarCompleto),
        icon: const Icon(Icons.check_rounded),
        label: const Text('Sim, completei'),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          side: BorderSide(color: AppColors.lineStrong),
          minimumSize: const Size(240, 52),
        ),
        onPressed: () => _umaVez(_marcarIncompleto),
        child: const Text('Não consegui hoje'),
      ),
    ]);
  }

  /// Fim com a gamificação desligada (e o instante até a subida ficar pronta).
  Widget _telaSimples() => _molduraFim([
    _IconeComemora(Icons.check_circle, size: 88, color: context.accent),
    const SizedBox(height: 20),
    const Text(
      'Check-in concluído',
      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Text(
      '${widget.titulo} · ${fmtSeg(_duracaoTotal)}',
      style: TextStyle(color: AppColors.dim, fontSize: 13),
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 32),
    ..._botoesFim(),
  ]);

  List<Widget> _botoesFim() => [
    FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: context.accent,
        foregroundColor: context.onAccent,
        minimumSize: const Size(220, 56),
      ),
      onPressed: _sairComCerimonia,
      child: const Text('Continuar'),
    ),
    const SizedBox(height: 4),
    TextButton(
      onPressed: _reiniciar,
      child: Text(
        _respostaCompleto == false ? 'Tentar de novo' : 'Repetir treino',
        style: TextStyle(color: AppColors.dim),
      ),
    ),
  ];

  /// Fim de treino: o degrau de hoje, a escada e o que mais se ganhou.
  Widget _telaDegrau(Subida antes, Subida agora) {
    final ganho = agora.degraus - antes.degraus;
    final tentou = _respostaCompleto == false;
    final frase = tentou ? _fraseIncompleto : _fraseCompleto;
    // Passou da porta: o trecho novo começa do pé da escada.
    final de = _degrauVisto || antes.noTrecho > agora.noTrecho
        ? (_degrauVisto ? agora.noTrecho : 0)
        : antes.noTrecho;
    final titulo = _degrauVisto
        ? (_respostaCompleto == true ? 'Treino completo!' : 'Mais um na conta!')
        : ganho > 1
        ? 'Você subiu dois degraus'
        : 'Você subiu um degrau';
    final n = agora.degraus;
    return Stack(
      children: [
        TelaSubida(
          degrau: agora.noTrecho,
          de: de,
          topo: [
            if (!_degrauVisto)
              PopIn(
                params: const FxParams(duration: Duration(milliseconds: 900)),
                child: Text(
                  '+$ganho',
                  style: TextStyle(
                    fontSize: 78,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                    color: context.accent,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              titulo,
              style: TextStyle(
                fontFamily: AppColors.fonteTitulo,
                fontSize: 27,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _degrauVisto
                        ? 'O degrau de hoje já era seu. São '
                        : n == 1
                        ? 'É o seu '
                        : 'Já são ',
                  ),
                  TextSpan(
                    text: n == 1 && !_degrauVisto ? 'primeiro' : '$n',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  TextSpan(
                    text: _degrauVisto
                        ? '.'
                        : tentou
                        ? '. Tentar também conta.'
                        : '. E nenhum se perde.',
                  ),
                ],
              ),
              style: TextStyle(fontSize: 16.5, color: AppColors.dim),
              textAlign: TextAlign.center,
            ),
            if (frase != null) ...[
              const SizedBox(height: 6),
              Text(
                frase,
                style: TextStyle(fontSize: 14, color: AppColors.dim),
                textAlign: TextAlign.center,
              ),
            ],
          ],
          painel: [
            CartaoBau(subida: agora),
            if (_moedasGanhas > 0) ...[
              const SizedBox(height: 12),
              Center(child: _MoedasGanhasPill(valor: _moedasGanhas)),
            ],
            if (_novosRecordes.isNotEmpty) ...[
              const SizedBox(height: 12),
              _NovosRecordes(recordes: _novosRecordes),
            ],
            if (_novasConquistas.isNotEmpty) ...[
              const SizedBox(height: 12),
              _NovasConquistas(tipos: _novasConquistas),
            ],
            // A estrela só aparece ao abrir o baú dela (cerimônia do "Continuar").
            const SizedBox(height: 14),
            ..._botoesFim(),
          ],
        ),
        // Confete só para recorde (conquista e estrela têm o próprio baú).
        if (_novosRecordes.isNotEmpty) const _ConfettiLayer(),
      ],
    );
  }
}

/// Faixa comemorativa das conquistas recém-desbloqueadas no fim do treino.
/// Pílula "🪙 +$N moedas" na tela de sucesso — a cada 3 dias de sequência.
class _MoedasGanhasPill extends StatelessWidget {
  const _MoedasGanhasPill({required this.valor});

  final int valor;

  @override
  Widget build(BuildContext context) {
    // No tema claro (Colheita, fundo creme), o amarelo fixo da estrela some;
    // usa um ouro escurecido para manter o contraste sem perder a identidade.
    final claro = AppColors.brilho == Brightness.light;
    final ouro = claro ? const Color(0xFF8A5A00) : AppColors.estrela;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.estrela.withValues(alpha: claro ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: ouro),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IconeMoeda(tamanho: 16),
          const SizedBox(width: 6),
          Text(
            '+\$$valor',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
              color: ouro,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'para trocar por cards',
            style: TextStyle(color: AppColors.dim, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _NovasConquistas extends StatelessWidget {
  const _NovasConquistas({required this.tipos});

  final List<TipoConquista> tipos;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.accent, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tipos.length > 1 ? '🎉 Novas conquistas!' : '🎉 Nova conquista!',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: context.accent,
            ),
          ),
          const SizedBox(height: 10),
          for (final t in tipos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConquistaBadge(tipo: t, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    t.titulo,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ícone que "salta" ao entrar — comemora o fim do treino (com ou sem recorde).
class _IconeComemora extends StatelessWidget {
  const _IconeComemora(this.icon, {required this.size, required this.color});

  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: (0.4 + 0.6 * t).clamp(0.0, 1.2),
          child: child,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.55,
            height: size * 1.55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.14),
            ),
          ),
          Icon(icon, size: size, color: color),
        ],
      ),
    );
  }
}

class _ConfettiLayer extends StatelessWidget {
  const _ConfettiLayer();
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    return IgnorePointer(
      child: Stack(
        children: List.generate(16, (i) {
          final left = (w * (0.05 + 0.06 * i + (i % 3) * 0.07)) % w;
          final colors = [
            AppColors.estrela,
            AppColors.exec,
            AppColors.prep,
            context.accent,
          ];
          final c = colors[i % colors.length];
          final icon = [
            Icons.star_rounded,
            Icons.circle,
            Icons.favorite_rounded,
          ][i % 3];
          final sz = 10.0 + (i % 4) * 2;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: -30, end: h + 30),
            duration: Duration(milliseconds: 2400 + (i % 5) * 320),
            curve: Curves.linear,
            builder: (context, top, ch) => Positioned(
              left: left,
              top: top,
              child: Opacity(
                opacity: (1 - (top + 30) / (h + 60)).clamp(0.0, 0.75),
                child: Transform.rotate(angle: top * 0.015 + i, child: ch),
              ),
            ),
            child: Icon(icon, size: sz, color: c),
          );
        }),
      ),
    );
  }
}

/// Faixa comemorativa dos recordes recém-batidos ("Nome · N reps").
class _NovosRecordes extends StatelessWidget {
  const _NovosRecordes({required this.recordes});

  final List<String> recordes;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.85 + 0.15 * t.clamp(0.0, 1.0),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: context.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.accent, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              recordes.length > 1 ? '🎉 Novos recordes!' : '🎉 Novo recorde!',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: context.accent,
              ),
            ),
            const SizedBox(height: 10),
            for (final r in recordes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events, size: 20, color: context.accent),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        r,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Carimbo "Série X/Y ✓" que aparece por um instante ao concluir uma série.
class _CarimboPill extends StatelessWidget {
  const _CarimboPill({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: context.accent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          texto,
          style: TextStyle(
            color: context.onAccent,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _CtrlSecundario extends StatelessWidget {
  const _CtrlSecundario({
    required this.icon,
    required this.dica,
    required this.onTap,
  });

  final IconData icon;
  final String dica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: dica,
      child: Material(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Icon(icon, size: 30, color: AppColors.text),
          ),
        ),
      ),
    );
  }
}

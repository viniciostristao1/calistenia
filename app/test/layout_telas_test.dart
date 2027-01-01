import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:calistenia/models/checkin.dart';
import 'package:calistenia/services/checkin_repository.dart';
import 'package:calistenia/services/subida_repository.dart';
import 'package:calistenia/util/treino_leve.dart';
import 'package:calistenia/features/movimento/botoes.dart';
import 'package:calistenia/features/movimento/card_arte.dart';
import 'package:calistenia/features/movimento/coach_passo.dart';
import 'package:calistenia/features/movimento/corpo_view.dart';
import 'package:calistenia/features/movimento/exercicio_tela.dart';
import 'package:calistenia/features/movimento/fim.dart';
import 'package:calistenia/features/movimento/inicio.dart';
import 'package:calistenia/features/movimento/parede_cards.dart';
import 'package:calistenia/features/movimento/quadro_mes.dart';
import 'package:calistenia/features/movimento/roda_premios.dart';
import 'package:calistenia/features/movimento/transicoes.dart';
import 'package:calistenia/features/player/player_screen.dart';
import 'package:calistenia/features/root/root_screen.dart';
import 'package:calistenia/features/subida/cartao_bau.dart';
import 'package:calistenia/features/treino/treino_editor_screen.dart';
import 'package:calistenia/models/conclusao.dart';
import 'package:calistenia/models/conquista.dart';
import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/insignia.dart';
import 'package:calistenia/models/medida.dart';
import 'package:calistenia/models/registro_progressao.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/conclusao_repository.dart';
import 'package:calistenia/services/conquistas_repository.dart';
import 'package:calistenia/services/insignias_repository.dart';
import 'package:calistenia/services/medidas_repository.dart';
import 'package:calistenia/services/passo_repository.dart';
import 'package:calistenia/services/progressao_repository.dart';
import 'package:calistenia/services/quadro_repository.dart';
import 'package:calistenia/services/tema_repository.dart';
import 'package:calistenia/services/treinos_repository.dart';
import 'package:calistenia/theme/app_colors.dart';
import 'package:calistenia/theme/app_theme.dart';
import 'package:calistenia/util/dias.dart';
import 'package:calistenia/util/exercicio_texto.dart';
import 'package:calistenia/util/format.dart';
import 'package:calistenia/util/passo.dart';
import 'package:calistenia/widgets/escala_texto.dart';
import 'package:calistenia/widgets/medidas_bloco.dart';
import 'package:calistenia/widgets/sub_abas.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layout da v0.125.0 (início, cronômetro, editores, Evolução, Rating): nada
/// estoura em tela pequena com letra grande, e cada ação continua alcançável.
///
/// Prévia em PNG (a VPS não tem tela): `PREVIA=/pasta flutter test
/// test/layout_telas_test.dart` grava uma imagem de cada tela em 390×844.
final _previa = Platform.environment['PREVIA'];
final _raiz = GlobalKey();

/// `TEMA=colheita` roda (e fotografa) tudo no tema claro.
final _temaPadrao = Platform.environment['TEMA'] == 'colheita'
    ? TemaApp.colheita
    : TemaApp.ambar;

List<Exercicio> _exercicios() => [
  Exercicio(
    id: 'e1',
    nome: 'Flexão arqueiro',
    series: 3,
    repeticoes: 8,
    descansoSeg: 90,
    corIndex: 6,
    unilateral: true,
  ),
  Exercicio(
    id: 'e2',
    nome: 'Paralelas',
    series: 4,
    repeticoes: 10,
    descansoSeg: 90,
    pesoKg: 5,
  ),
  Exercicio(
    id: 'e3',
    nome: 'Flexão diamante com pés elevados',
    series: 3,
    repeticoes: 12,
    execucaoSeg: 2,
    descansos: [60, 60, 120],
    corIndex: 2,
  ),
  Exercicio(
    id: 'e4',
    nome: 'Prancha',
    series: 3,
    repeticoes: 1,
    execucaoSeg: 45,
    descansoSeg: 45,
    corIndex: 5,
  ),
];

Future<void> _fontes() async {
  // .../bin/cache/artifacts/engine/linux-x64/flutter_tester
  final artefatos = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final base = '$artefatos/material_fonts';
  Future<ByteData> ler(String f) async =>
      ByteData.sublistView(await File('$base/$f').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final p in ['Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(ler('Roboto-$p.ttf'));
  }
  await roboto.load();
  final serifa = await File('assets/fonts/Fraunces-SemiBold.ttf').readAsBytes();
  await (FontLoader('Fraunces')
        ..addFont(Future.value(ByteData.sublistView(serifa))))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(ler('MaterialIcons-Regular.otf')))
      .load();
}

/// O estilo do título não cita fonte (no aparelho vale a do sistema); o teste
/// precisa dela para medir e desenhar de verdade.
ThemeData _comRoboto(ThemeData b) => b.copyWith(
  filledButtonTheme: FilledButtonThemeData(
    style: b.filledButtonTheme.style?.copyWith(
      textStyle: WidgetStatePropertyAll(
        (b.filledButtonTheme.style?.textStyle?.resolve({}) ?? const TextStyle())
            .copyWith(fontFamily: 'Roboto'),
      ),
    ),
  ),
  appBarTheme: b.appBarTheme.copyWith(
    titleTextStyle: b.appBarTheme.titleTextStyle?.copyWith(
      fontFamily: AppColors.fonteTitulo ?? 'Roboto',
    ),
  ),
);

Future<void> _montar(
  WidgetTester t,
  Widget tela, {
  Size tamanho = const Size(390, 844),
  double letra = 1,
  TemaApp? tema,
  Map<String, Object> extra = const {},
}) async {
  t.view.physicalSize = tamanho * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final hoje = DateTime.now();
  final treino = Treino(
    id: 't1',
    nome: 'Peito e tríceps',
    dias: [diaDeHoje, (diaDeHoje + 3) % 7],
    exercicios: _exercicios(),
  );
  RegistroProgressao reg(String e, int v, int diasAtras, [double kg = 0]) =>
      RegistroProgressao(
        exercicio: e,
        valor: v,
        peso: kg,
        data: hoje.subtract(Duration(days: diasAtras)),
      );
  SharedPreferences.setMockInitialValues({
    'idioma_v1': jsonEncode({'codigo': 'pt'}),
    chaveTreinos: jsonEncode([treino.toJson()]),
    chaveProgressao: jsonEncode([
      for (final (i, v) in [5, 6, 6, 7, 8].indexed)
        reg('Flexão arqueiro', v, 32 - i * 7).toJson(),
      for (final (i, v) in [6, 8, 9, 10, 10, 11, 12].indexed)
        reg('Paralelas', v, 46 - i * 7, 5).toJson(),
      reg('Prancha', 1, 10).toJson(),
    ]),
    chaveConclusao: jsonEncode([
      for (var d = 1; d < 60; d += 3)
        Conclusao(
          treinoId: 't1',
          treino: 'Peito e tríceps',
          data: hoje.subtract(Duration(days: d)),
        ).toJson(),
    ]),
    chaveMedidas: jsonEncode([
      Medida(data: DateTime(2026, 11, 10), peso: 70, cintura: 80).toJson(),
      Medida(data: DateTime(2026, 11, 3), peso: 71).toJson(),
    ]),
    ...extra,
  });
  await t.pumpWidget(
    ProviderScope(
      child: Consumer(
        builder: (_, ref, _) {
          ref.watch(temaProvider);
          return RepaintBoundary(
            key: _raiz,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: _comRoboto(buildAppTheme(tema ?? _temaPadrao)),
              builder: (c, filho) => MediaQuery(
                data: MediaQuery.of(
                  c,
                ).copyWith(textScaler: TextScaler.linear(letra)),
                child: TextoReduzido(child: filho!), // como no main.dart
              ),
              home: tela is PlayerScreen ? TamanhoCheio(child: tela) : tela,
            ),
          );
        },
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _foto(WidgetTester t, String nome) async {
  if (_previa == null) return;
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump();
  await t.runAsync(() async {
    final b =
        _raiz.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_previa/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Plugins do player (áudio, tela ligada, avisos, serviço em 2º plano) não
/// existem no teste: respondem "nada" em vez de derrubar a tela.
void _semPlugins(WidgetTester t) {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final m = t.binding.defaultBinaryMessenger;
  for (final canal in [
    'dexterous.com/flutter/local_notifications',
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
    'xyz.luan/audioplayers/events/calis_fim',
    for (var i = 0; i < 5; i++) 'xyz.luan/audioplayers/events/calis_beep$i',
  ]) {
    m.setMockMethodCallHandler(MethodChannel(canal), (_) async => null);
  }
  m.setMockMethodCallHandler(
    const MethodChannel('flutter_foreground_task/methods'),
    (c) async => c.method == 'isRunningService' ? false : null,
  );
  m.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => Directory.systemTemp.path,
  );
  const pigeon = StandardMessageCodec();
  m.setMockMessageHandler(
    'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
    (_) async => pigeon.encodeMessage(<Object?>[null]),
  );
}

/// O nome do treino no cartão do início (texto com o lápis no fim).
final _cartao = find.textContaining('Peito e tríceps', findRichText: true);

/// Deixa as animações de entrada terminarem.
Future<void> _assentar(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 600));
  }
}

Future<void> _fechar(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
}

void main() {
  setUpAll(_fontes);

  test('textos de tela do exercício', () {
    final e = _exercicios();
    expect(placarExercicio(e[0]), '3×8');
    expect(
      detalheExercicio(e[0]),
      '3s por rep · 2 lados · descanso 1min 30s',
    );
    expect(detalheExercicio(e[1]), '3s por rep · 5kg · descanso 1min 30s');
    expect(detalheExercicio(e[2]), '2s por rep · descanso 1min–2min');
    expect(placarExercicio(e[3]), '3×45s');
    expect(detalheExercicio(e[3]), 'por tempo · descanso 45s');
    expect(fmtMinutos(45), '45s');
    expect(fmtMinutos(22 * 60 + 20), '22 min');
    expect(fmtMinutos(3900), '1h 05min');
  });

  testWidgets('barra de baixo: só a aba aberta mostra o nome', (t) async {
    await _montar(t, const RootScreen());
    await _foto(t, '1_inicio');
    // Dia e data no meio da tela, entre o logo e o menu.
    expect(t.getCenter(find.textContaining('· hoje')).dx, closeTo(195, 1));
    expect(find.text('Treinos'), findsOneWidget);
    expect(find.text('Progressão'), findsNothing);

    await t.tap(find.byIcon(Icons.trending_up_outlined));
    await _assentar(t);
    expect(find.text('Treinos'), findsNothing);
    // Título da tela + pílula.
    expect(find.text('Progressão'), findsNWidgets(2));
    // Abre na Evolução; a sub-aba Subida saiu.
    expect(find.text('Subida'), findsNothing);
    expect(find.text('Flexão arqueiro'), findsWidgets);
    await _foto(t, '5_evolucao');

    await t.tap(find.text('Rating'));
    await _assentar(t);
    await _foto(t, '6_rating');
    await t.tap(find.text('Consistência'));
    await _assentar(t);
    expect(find.textContaining('28 dias'), findsOneWidget);
    await _foto(t, '6b_rating_aberto');
    for (final (aba, nome) in [('Cards', '6c_cards'), ('Coach', '6d_coach')]) {
      await t.tap(find.text(aba));
      await _assentar(t);
      expect(t.takeException(), isNull, reason: aba);
      await _foto(t, nome);
    }

    await t.tap(find.byIcon(Icons.calendar_month_outlined));
    await _assentar(t);
    await _foto(t, '7_checkin');
    await t.tap(find.text('Histórico'));
    await _assentar(t);
    await _foto(t, '7b_historico');
    await t.tap(find.text('Galeria'));
    await _assentar(t);
    await _foto(t, '7c_galeria');
    await t.tap(find.byType(MedidasButton));
    await _assentar(t);
    await _foto(t, '8_medidas_grafico');
    await t.tap(find.text('Histórico').last);
    await _assentar(t);
    // Respiro entre as abas e o primeiro cartão.
    final abas = t.getBottomLeft(find.byType(SubAbas).last).dy;
    final cartao = t.getTopLeft(
      find
          .ancestor(of: find.text('10/11'), matching: find.byType(InkWell))
          .first,
    );
    expect(cartao.dy - abas, greaterThanOrEqualTo(10));
    await _foto(t, '8b_medidas_historico');
    await _fechar(t);
  });

  testWidgets('início: o menu guarda tudo o que era botão no topo', (t) async {
    await _montar(t, const RootScreen());
    expect(_cartao, findsOneWidget);
    expect(find.textContaining('· hoje'), findsOneWidget);
    await t.tap(find.byIcon(Icons.menu_rounded));
    await _assentar(t);
    await _foto(t, '1b_menu');
    for (final item in [
      'Moedas: \$0',
      'Modo: Atual',
      'Configurações',
      'Compartilhar o dia',
      'Compartilhar a semana toda',
      'Sair do app',
    ]) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
    await t.tap(find.text('Modo: Atual'));
    await _assentar(t);
    await _foto(t, '1e_modos');
    // Só os dois modos (e o layout antigo de quem ainda está nele).
    expect(find.text('Desempenho'), findsNothing);
    expect(find.text('Ficar no layout Atual'), findsOneWidget);
    await t.tap(find.text('Carrossel'));
    await _assentar(t);
    await _foto(t, '1c_carrossel');
    await t.tap(find.byIcon(Icons.menu_rounded));
    await _assentar(t);
    await t.tap(find.text('Modo: Carrossel'));
    await _assentar(t);
    expect(find.textContaining('Ficar no layout'), findsNothing);
    await t.tap(find.text('Movimento'));
    await _assentar(t);
    expect(find.byType(InicioMovimento), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_layout_v1'), 'movimento');
    await _fechar(t);
  });

  testWidgets('início: treino novo entra no dia que está aberto', (t) async {
    await _montar(t, const RootScreen());
    final outro = (diaDeHoje + 1) % 7; // dia sem treino
    await t.tap(find.text(nomesDiasCurtos[outro]));
    await t.pump(const Duration(seconds: 1));
    await _foto(t, '1d_vazio');
    await t.tap(find.textContaining('Novo treino n'));
    await _assentar(t);
    expect(find.text('Editar treino'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final salvos = jsonDecode(prefs.getString(chaveTreinos)!) as List;
    expect(salvos.last['dias'], [outro]);
    await _fechar(t);
  });

  testWidgets('editar treino e exercício', (t) async {
    // Carrega os treinos antes de abrir o editor (ele lê o valor já pronto).
    await _montar(t, const RootScreen());
    await t.tap(_cartao);
    await _assentar(t);
    expect(find.byType(TreinoEditorScreen), findsOneWidget);
    await _foto(t, '3_editar_treino');
    await t.tap(find.text('Paralelas'));
    await _assentar(t);
    expect(find.text('Editar exercício'), findsOneWidget);
    await _foto(t, '4_editar_exercicio');

    // Etapa em 0 fica "sem"; o + liga de novo com o valor sugerido.
    final linha = find.ancestor(
      of: find.text('Preparação'),
      matching: find.byType(Row),
    );
    final menos = find.descendant(
      of: linha.first,
      matching: find.byIcon(Icons.remove),
    );
    final mais = find.descendant(
      of: linha.first,
      matching: find.byIcon(Icons.add),
    );
    await t.tap(menos);
    await t.pump();
    await t.tap(menos);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('sem'), findsOneWidget);
    await t.tap(mais);
    await t.pump();
    expect(find.text('10s'), findsOneWidget);
    await t.drag(find.text('Séries'), const Offset(0, -900));
    await t.pump(const Duration(seconds: 1));
    await _foto(t, '4b_editar_exercicio_fim');
    await _fechar(t);
  });

  /// Conclusões nos dias [atras] (0 = hoje), para montar a subida e a chama.
  Map<String, Object> feitos(Iterable<int> atras) => {
    chaveConclusao: jsonEncode([
      for (final k in atras)
        Conclusao(
          treinoId: 't1',
          treino: 'Peito e tríceps',
          data: DateTime.now().subtract(Duration(days: k)),
        ).toJson(),
    ]),
    chaveCheckin: jsonEncode([
      for (final k in atras)
        CheckIn(
          data: DateTime.now().subtract(Duration(days: k)),
          exercicio: 'Paralelas',
          corIndex: 1,
        ).toJson(),
    ]),
  };

  Future<void> terminar(WidgetTester t) async {
    while (find.byIcon(Icons.skip_next_rounded).evaluate().isNotEmpty) {
      await t.tap(find.byIcon(Icons.skip_next_rounded));
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('exercício avulso também sobe; o 2º do dia não repete', (t) async {
    _semPlugins(t);
    Future<void> avulso(Key k, Map<String, Object> extra) => _montar(
      t,
      PlayerScreen(key: k, titulo: 'Prancha', exercicios: [_exercicios().last]),
      extra: extra,
    );
    await avulso(const Key('a'), feitos([1, 2, 3]));
    await terminar(t);
    expect(find.text('+1'), findsOneWidget);
    expect(find.textContaining('Já são 4', findRichText: true), findsOne);
    await t.tap(find.text('Repetir treino'));
    await t.pump(const Duration(seconds: 1));
    await terminar(t);
    expect(find.text('+1'), findsNothing);
    expect(find.text('Mais um na conta!'), findsOneWidget);
    expect(find.textContaining('São 4', findRichText: true), findsOne);
    expect(t.takeException(), isNull);
    await _fechar(t);
  });

  for (final (nome, tam, letra, tema) in [
    ('390×844', const Size(390, 844), 1.0, TemaApp.ambar),
    ('390×844 claro', const Size(390, 844), 1.0, TemaApp.colheita),
    ('360×640 letra 1,3', const Size(360, 640), 1.3, TemaApp.ambar),
  ]) {
    final f = 's_${tam.width.toInt()}_${tema.name}';

    testWidgets('início: o baú leva aos Cards ($nome)', (t) async {
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: feitos([for (var k = 1; k <= 68; k++) k]),
      );
      expect(find.textContaining('Hoje vou de leve'), findsOneWidget);
      expect(find.textContaining('série de cada'), findsNothing);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_inicio');
      await t.dragUntilVisible(
        find.byType(CartaoBau),
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await _assentar(t);
      expect(find.textContaining('porta'), findsNothing);
      await _foto(t, '${f}_bau');
      await t.tap(find.byType(CartaoBau));
      await _assentar(t);
      expect(find.textContaining('Comprar'), findsWidgets);
      expect(find.text('Subida'), findsNothing);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_cards');
      await _fechar(t);
    });

    testWidgets('fim de treino leve: +1, baú e sem recorde ($nome)', (t) async {
      _semPlugins(t);
      final treino = Treino(
        id: 't1',
        nome: 'Peito e tríceps',
        dias: [diaDeHoje],
        exercicios: _exercicios(),
      );
      await _montar(
        t,
        PlayerScreen(
          titulo: 'Peito e tríceps · leve',
          exercicios: treinoLeve(treino).exercicios,
          treino: treinoLeve(treino),
          leve: true,
        ),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: feitos([for (var k = 1; k <= 14; k++) k]),
      );
      final prefs = await SharedPreferences.getInstance();
      final recordes = prefs.getString(chaveProgressao);
      await terminar(t);
      // Dois toques rápidos contam uma vez só.
      await t.tap(find.text('Sim, completei'));
      await t.tap(find.text('Sim, completei'), warnIfMissed: false);
      await _assentar(t);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('Você subiu um degrau'), findsOneWidget);
      expect(find.textContaining('Já são 15', findRichText: true), findsOne);
      expect(find.textContaining('Baú aberto'), findsOneWidget);
      expect(t.takeException(), isNull);
      expect(prefs.getString(chaveProgressao), recordes);
      await _foto(t, '${f}_fim');
      await t.ensureVisible(find.text('Continuar'));
      await t.tap(find.text('Continuar'));
      await _assentar(t);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_bau');
      await _fechar(t);
    });

    testWidgets('volta: recebe uma vez e começa de leve ($nome)', (t) async {
      _semPlugins(t);
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: {
          ...feitos([for (var k = 4; k <= 16; k++) k]),
          'cards_pretreino_v1': false,
        },
      );
      expect(find.text('Que bom te ver de volta'), findsOneWidget);
      expect(find.textContaining('13 degraus', findRichText: true), findsOne);
      expect(find.text('Hoje vale dois degraus'), findsOneWidget);
      expect(find.text('E com eles o seu próximo baú abre.'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_volta');
      await t.ensureVisible(find.textContaining('Voltar de leve'));
      await t.tap(find.textContaining('Voltar de leve'));
      await _assentar(t);
      expect(find.byType(PlayerScreen), findsOneWidget);
      expect(t.widget<PlayerScreen>(find.byType(PlayerScreen)).leve, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(chaveVoltaVista), isNotNull);
      await terminar(t);
      await t.tap(find.text('Não consegui hoje'));
      await _assentar(t);
      expect(find.text('+2'), findsOneWidget);
      expect(find.text('Você subiu dois degraus'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_fim_volta');
      await _fechar(t);
    });
  }

  // ---------------------------------------------------------------- modo Movimento

  final exsMovimento = [
    for (final (i, (nome, reps, kg)) in const [
      ('Rosca direta', 12, 10.0),
      ('Elevação lateral', 15, 4.0),
      ('Agachamento', 20, 0.0),
    ].indexed)
      Exercicio(
        id: 'm$i',
        nome: nome,
        series: 3,
        repeticoes: reps,
        pesoKg: kg,
        descansoSeg: 60,
        corIndex: i,
      ),
  ];

  /// O treino de hoje com [exs], e a prática dos dias [atras].
  Map<String, Object> movimento(
    List<Exercicio> exs, {
    Iterable<int> atras = const [1, 2, 4, 5, 6, 8, 9, 11, 12, 13],
  }) {
    DateTime dia(int k) => DateTime.now().subtract(Duration(days: k));
    return {
      'home_layout_v1': 'movimento',
      'cards_pretreino_v1': false,
      chaveTreinos: jsonEncode([
        Treino(
          id: 't1',
          nome: 'Braço e perna',
          dias: [diaDeHoje],
          exercicios: exs,
        ).toJson(),
      ]),
      chaveConclusao: jsonEncode([
        for (final k in atras)
          Conclusao(
            treinoId: 't1',
            treino: 'Braço e perna',
            data: dia(k),
          ).toJson(),
      ]),
      chaveCheckin: jsonEncode([
        for (final k in atras)
          for (final (i, e) in exs.indexed)
            if (k % (i + 1) == 0)
              CheckIn(
                data: dia(k),
                exercicio: e.nome,
                corIndex: e.corIndex,
              ).toJson(),
      ]),
      chaveProgressao: jsonEncode([
        for (final e in exs)
          for (final (j, k) in const [40, 20, 3].indexed)
            RegistroProgressao(
              exercicio: e.nome,
              valor: e.repeticoes - 4 + j * 2,
              peso: e.pesoKg,
              data: dia(k),
            ).toJson(),
      ]),
    };
  }

  for (final (nome, tam, letra, tema) in [
    ('385×857', const Size(385, 857), 1.0, TemaApp.ambar),
    ('385×857 claro', const Size(385, 857), 1.0, TemaApp.colheita),
    ('360×640 letra 1,3', const Size(360, 640), 1.3, TemaApp.ambar),
  ]) {
    final f = 'm_${tam.width.toInt()}_${tema.name}';

    testWidgets('Movimento: início, quadro e corpo ($nome)', (t) async {
      _semPlugins(t);
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: movimento(exsMovimento),
      );
      expect(find.byType(InicioMovimento), findsOneWidget);
      expect(find.text('3×12  10kg', findRichText: true), findsOneWidget);
      // A que horas acaba, começando agora.
      expect(find.text('termina'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d\d:\d\d$')), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'início');
      await _foto(t, '${f}_1inicio');

      // Um toque curto não começa: avisa que é para segurar.
      await t.ensureVisible(find.byType(BotaoSegurar));
      await t.tap(find.byType(BotaoSegurar));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Segure'), findsOneWidget);
      expect(find.byType(PlayerScreen), findsNothing);
      await _foto(t, '${f}_1segure');
      await t.pump(const Duration(seconds: 2));

      // O cartão cresce até a tela do exercício e cabe nele de novo.
      await t.ensureVisible(find.text('3×20', findRichText: true));
      await t.tap(find.text('3×20', findRichText: true));
      await t.pump();
      await t.pump(const Duration(milliseconds: 230));
      await _foto(t, '${f}_2crescendo');
      await _assentar(t);
      expect(find.byType(ExercicioTela), findsOneWidget);
      expect(find.text('20'), findsWidgets);
      expect(t.takeException(), isNull, reason: 'exercício');
      await _foto(t, '${f}_2exercicio');
      // Trocar o músculo na mão vale para o app todo.
      await t.tap(find.text('Perna').first);
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'músculos');
      await _foto(t, '${f}_2musculos');
      await t.tap(find.text('Costas').last);
      await _assentar(t);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('musculos_exercicio_v1'), contains('costas'));
      await t.pageBack();
      await _assentar(t);
      expect(find.byType(ExercicioTela), findsNothing);

      await t.tap(find.byIcon(Icons.calendar_month_outlined));
      await _assentar(t);
      expect(find.byType(QuadroMes), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'quadro');
      await _foto(t, '${f}_3quadro');
      await t.tap(find.byTooltip('Escolher a imagem'));
      await _assentar(t);
      expect(find.text('Sua foto'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'imagens');
      await _foto(t, '${f}_3imagens');
      await t.tap(find.bySemanticsLabel('Imagem').at(1));
      await _assentar(t);
      expect(prefs.getString('quadro_mes_v1'), contains('mar'));
      await _foto(t, '${f}_3mar');

      await t.tap(find.byIcon(Icons.trending_up_outlined));
      await _assentar(t);
      expect(find.text('Corpo'), findsOneWidget);
      expect(find.text('Subida'), findsNothing);
      expect(t.takeException(), isNull, reason: 'corpo');
      await _foto(t, '${f}_4corpo');
      await t.tap(find.byIcon(Icons.sync_rounded));
      await _assentar(t);
      await _foto(t, '${f}_4costas');
      await t.ensureVisible(find.text('Braço'));
      await t.tap(find.text('Braço'));
      await _assentar(t);
      await t.drag(find.byType(CorpoView), const Offset(0, -500));
      await _assentar(t);
      expect(find.text('Rosca direta'), findsOneWidget);
      expect(find.text('Agachamento'), findsNothing);
      expect(find.text('8 → 12'), findsOneWidget);
      await _foto(t, '${f}_4lista');
      for (final aba in ['Cards', 'Coach', 'Rating']) {
        await t.tap(find.text(aba));
        await _assentar(t);
        expect(t.takeException(), isNull, reason: aba);
        await _foto(t, '${f}_4${aba.toLowerCase()}');
      }
      await _fechar(t);
    });

    testWidgets('Movimento: segurar, treinar e o corpo carrega ($nome)', (
      t,
    ) async {
      _semPlugins(t);
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: movimento(exsMovimento, atras: [for (var k = 1; k < 25; k++) k]),
      );
      await t.ensureVisible(find.byType(BotaoSegurar));
      final dedo = await t.startGesture(
        t.getCenter(find.byType(BotaoSegurar)),
      );
      await t.pump(const Duration(milliseconds: 16));
      await t.pump(const Duration(milliseconds: 400));
      await _foto(t, '${f}_5segurando');
      await t.pump(const Duration(milliseconds: 300));
      await dedo.up();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 220));
      await _foto(t, '${f}_5cor');
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 300));
      // A preparação é a própria tela de cor, com o tempo do exercício.
      expect(find.byType(CapaPreparacao), findsOneWidget);
      expect(find.text('10').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'preparação');
      await _foto(t, '${f}_5contagem');
      // Um toque começa já, direto na 1ª repetição.
      await t.tap(find.byType(CapaPreparacao));
      await t.pump();
      await t.pump(const Duration(milliseconds: 280));
      await _foto(t, '${f}_5furo');
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(CapaPreparacao), findsNothing);
      expect(find.byType(PlayerScreen), findsOneWidget);
      expect(find.textContaining('Preparação'), findsNothing);
      expect(t.takeException(), isNull, reason: 'cronômetro');
      await _foto(t, '${f}_5cronometro');
      await terminar(t);
      await t.tap(find.text('Sim, completei'));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 1000));
      await _foto(t, '${f}_6carregando');
      await _assentar(t);
      expect(find.byType(FimCorpo), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'fim');
      await _foto(t, '${f}_6fim');
      final prefs = await SharedPreferences.getInstance();
      final premios = jsonDecode(prefs.getString(chaveSubidaPremios)!) as Map;
      expect(premios['baus'], 5);
      await t.ensureVisible(find.byIcon(Icons.check_rounded));
      await t.tap(find.byIcon(Icons.check_rounded));
      await _assentar(t);
      expect(t.takeException(), isNull);
      await _fechar(t);
    });

    testWidgets('Movimento: 6 exercícios, 2 treinos e dia vazio ($nome)', (
      t,
    ) async {
      final muitos = [
        ...exsMovimento,
        ..._exercicios().take(3),
      ];
      final extra = movimento(muitos);
      final outro = Treino(
        id: 't2',
        nome: 'Corrida leve no parque',
        dias: [diaDeHoje],
        exercicios: [Exercicio(id: 'c1', nome: 'Corrida', execucaoSeg: 600)],
      );
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: {
          ...extra,
          chaveTreinos: jsonEncode([
            ...jsonDecode(extra[chaveTreinos]! as String) as List,
            outro.toJson(),
          ]),
        },
      );
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_7muitos');
      await t.tap(find.text('Corrida leve no parque'));
      await _assentar(t);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_7outro');
      await t.tap(find.text(nomesDiasCurtos[(diaDeHoje + 1) % 7]));
      await _assentar(t);
      expect(find.textContaining('Novo treino n'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_7vazio');
      await _fechar(t);
    });
  }

  testWidgets('Movimento: o card e o treino leve na preparação', (t) async {
    _semPlugins(t);
    await _montar(
      t,
      const RootScreen(),
      tamanho: const Size(385, 857),
      extra: {
        ...movimento([
          Exercicio(id: 'r', nome: 'Rosca direta', preparacaoSeg: 2),
          ...exsMovimento.skip(1),
        ]),
        'cards_pretreino_v1': true,
      },
    );
    // A folha não precisa segurar: um toque já começa.
    await t.tap(find.byIcon(Icons.eco_rounded));
    await t.pump();
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final capa = find.byType(CapaPreparacao);
    expect(capa, findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(t.widget<CapaPreparacao>(capa).card, isNotNull);
    await _foto(t, 'm_card');
    // Sem tocar, a preparação acaba e o exercício começa sozinho (o cronômetro conta
    // pelo relógio de verdade).
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 450)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(capa, findsNothing);
    expect(t.widget<PlayerScreen>(find.byType(PlayerScreen)).leve, isTrue);
    expect(t.takeException(), isNull);
    await _fechar(t);
  });

  // Cards e Coach do modo Movimento, nos três tamanhos.
  Future<void> aba(WidgetTester t, String nome) async {
    await t.tap(find.byIcon(Icons.trending_up_outlined));
    await _assentar(t);
    await t.tap(find.text(nome));
    await _assentar(t);
  }

  for (final (nome, tam, letra, tema) in [
    ('385×857', const Size(385, 857), 1.0, TemaApp.ambar),
    ('385×857 claro', const Size(385, 857), 1.0, TemaApp.colheita),
    ('360×640 letra 1,3', const Size(360, 640), 1.3, TemaApp.ambar),
  ]) {
    final f = 'n_${tam.width.toInt()}_${tema.name}';

    testWidgets('Movimento: a parede de cards ($nome)', (t) async {
      final meus = ['meta', 'saude', 'constancia', 'forca'];
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: {
          ...movimento(exsMovimento),
          'moedas_v1': 60,
          'cards_v1': jsonEncode(meus),
        },
      );
      await aba(t, 'Cards');
      expect(find.byType(ParedeCards), findsOneWidget);
      expect(find.byType(CardArte), findsNWidgets(16));
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_cards');

      // Um que já é seu vem para perto e volta.
      await t.tapAt(t.getCenter(find.byType(CardArte).first));
      await _assentar(t);
      final perto = find.bySemanticsLabel(RegExp('^Meta. Foco'));
      expect(perto, findsOneWidget);
      await _foto(t, '${f}_cards_perto');
      await t.tap(perto);
      await _assentar(t);
      expect(perto, findsNothing);

      // A compra: a luz corre, para, e o card vira.
      await t.tap(find.text('Novo card'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      await t.pump(const Duration(milliseconds: 700));
      await _foto(t, '${f}_cards_luz');
      expect(find.byType(CardArte), findsNWidgets(16));
      final prefs = await SharedPreferences.getInstance();
      final depois = jsonDecode(prefs.getString('cards_v1')!) as List;
      expect(depois, hasLength(5), reason: 'já é seu antes da festa');
      expect(prefs.getInt('moedas_v1'), 10);
      for (var i = 0; i < 9; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      await t.pump(const Duration(milliseconds: 300));
      await _foto(t, '${f}_cards_vira');
      await _assentar(t);
      final aberto = find.bySemanticsLabel(RegExp('Toque para fechar'));
      expect(aberto, findsOneWidget);
      expect(t.takeException(), isNull, reason: 'card novo');
      await _foto(t, '${f}_cards_novo');
      await t.tap(aberto);
      await _assentar(t);
      expect(aberto, findsNothing);
      // Sem saldo, o botão apagado diz quanto falta.
      await t.tap(find.text('Novo card'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text(r'Faltam $40'), findsOneWidget);
      expect(prefs.getInt('moedas_v1'), 10);
      await _foto(t, '${f}_cards_falta');
      await _fechar(t);
    });

    testWidgets('Movimento: um degrau por vez ($nome)', (t) async {
      _semPlugins(t);
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: movimento(exsMovimento),
      );
      await aba(t, 'Coach');
      expect(find.byType(CoachPasso), findsOneWidget);
      expect(find.text('1 repetição a mais'), findsOneWidget);
      expect(find.text('13'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_coach');
      // Outra saída e outro exercício.
      await t.ensureVisible(find.text('mais lento'));
      await t.tap(find.text('mais lento'));
      await _assentar(t);
      expect(find.text('4s'), findsOneWidget);
      await _foto(t, '${f}_coach_lento');
      await t.ensureVisible(find.byIcon(Icons.chevron_right_rounded));
      await t.tap(find.byIcon(Icons.chevron_right_rounded));
      await _assentar(t);
      expect(find.text('Elevação lateral'), findsOneWidget);
      await t.tap(find.byIcon(Icons.chevron_left_rounded));
      await _assentar(t);
      // Combina, e o treino de hoje já mostra o passo.
      await t.ensureVisible(find.text('Tentar hoje'));
      await t.tap(find.text('Tentar hoje'));
      await _assentar(t);
      expect(find.text('Combinado'), findsOneWidget);
      expect(find.text('Já está no treino de hoje'), findsOneWidget);
      await _foto(t, '${f}_coach_combinado');
      await t.tap(find.byIcon(Icons.fitness_center_outlined));
      await _assentar(t);
      expect(find.text('3×13  10kg', findRichText: true), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'início com o passo');
      await _foto(t, '${f}_inicio_passo');
      // Treina até o fim; o passo começa marcado.
      await t.ensureVisible(find.byType(BotaoSegurar));
      final dedo = await t.startGesture(
        t.getCenter(find.byType(BotaoSegurar)),
      );
      await t.pump(const Duration(milliseconds: 16));
      await t.pump(const Duration(milliseconds: 700));
      await dedo.up();
      await _assentar(t);
      await t.tap(find.byType(CapaPreparacao));
      await _assentar(t);
      await terminar(t);
      expect(find.text('Rosca direta: 13'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'pergunta');
      await _foto(t, '${f}_pergunta');
      await t.ensureVisible(find.text('Sim, completei'));
      await t.tap(find.text('Sim, completei'));
      await _assentar(t);
      final prefs = await SharedPreferences.getInstance();
      int reps() => Treino.fromJson(
        (jsonDecode(prefs.getString(chaveTreinos)!) as List).first
            as Map<String, dynamic>,
      ).exercicios.first.repeticoes;
      expect(reps(), 13, reason: 'virou o plano');
      expect(prefs.getInt('moedas_v1'), greaterThanOrEqualTo(kMoedasPasso));
      await _assentar(t);
      await t.ensureVisible(find.byIcon(Icons.check_rounded));
      await t.tap(find.byIcon(Icons.check_rounded));
      // Os prêmios do dia (baú) esperam um toque.
      for (var i = 0; i < 8; i++) {
        await _assentar(t);
        if (find.byType(PlayerScreen).evaluate().isEmpty) break;
        await t.tapAt(tam.center(Offset.zero));
      }
      expect(find.byType(PlayerScreen), findsNothing);
      // De volta ao Coach, o boneco sobe, e o degrau seguinte aparece.
      await t.tap(find.byIcon(Icons.trending_up_outlined));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Rosca direta'), findsOneWidget);
      expect(find.text('13'), findsOneWidget, reason: 'já abre na certa');
      await t.pump(const Duration(milliseconds: 16));
      expect(find.text('Você subiu!'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 620));
      await _foto(t, '${f}_coach_pulo');
      await t.pump(const Duration(milliseconds: 500));
      await _foto(t, '${f}_coach_subiu');
      await _assentar(t);
      expect(find.text('Você subiu!'), findsNothing);
      expect(find.text('14'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'subiu');
      await _fechar(t);
    });
  }

  testWidgets('Movimento: não deu, o plano fica como era', (t) async {
    _semPlugins(t);
    final passo = Passo.de(exsMovimento.first, Saida.rep);
    await _montar(
      t,
      const RootScreen(),
      tamanho: const Size(385, 857),
      extra: {
        ...movimento(exsMovimento, atras: const [1]),
        chavePasso: jsonEncode({'combinado': passo.toJson()}),
      },
    );
    // No leve o passo não entra.
    await t.tap(find.byIcon(Icons.eco_rounded));
    await _assentar(t);
    expect(t.widget<PlayerScreen>(find.byType(PlayerScreen)).passo, isNull);
    await t.binding.handlePopRoute();
    await _assentar(t);
    expect(find.byType(PlayerScreen), findsNothing);

    final dedo = await t.startGesture(t.getCenter(find.byType(BotaoSegurar)));
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 700));
    await dedo.up();
    await _assentar(t);
    expect(
      t.widget<PlayerScreen>(find.byType(PlayerScreen)).exercicios.first
          .repeticoes,
      13,
    );
    await t.tap(find.byType(CapaPreparacao));
    await _assentar(t);
    await terminar(t);
    await t.tap(find.text('Rosca direta: 13'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Rosca direta: 12'), findsOneWidget);
    await t.tap(find.text('Sim, completei'));
    await _assentar(t);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('moedas_v1') ?? 0, 0);
    expect(prefs.getString(chaveTreinos), contains('"repeticoes":12'));
    expect(prefs.getString(chaveTreinos), isNot(contains('"repeticoes":13')));
    final rosca = [
      for (final r in jsonDecode(prefs.getString(chaveProgressao)!) as List)
        if ((r as Map)['exercicio'] == 'Rosca direta') r['valor'],
    ];
    expect(rosca, [8, 10, 12], reason: 'sem recorde do que não foi feito');
    // Continua combinado: dá para tentar de novo.
    expect(prefs.getString(chavePasso), contains('"nome":"Rosca direta"'));
    expect(t.takeException(), isNull);
    await _fechar(t);
  });

  for (final (nome, tam, letra, tema) in [
    ('385×857', const Size(385, 857), 1.0, TemaApp.ambar),
    ('385×857 claro', const Size(385, 857), 1.0, TemaApp.colheita),
    ('360×640 letra 1,3', const Size(360, 640), 1.3, TemaApp.ambar),
  ]) {
    final f = 'g_${tam.width.toInt()}_${tema.name}';
    testWidgets('Galeria do Movimento: a roda de luz ($nome)', (t) async {
      final dados = movimento(exsMovimento);
      // O recorde de metade dos exercícios é antigo: o Ouro pede também os recordes.
      dados[chaveProgressao] = '[]';
      dados[chaveConquistas] = jsonEncode([
        Conquista(
          tipo: TipoConquista.medalhaOuro.chave,
          data: DateTime(2026, 12, 9),
        ).toJson(),
      ]);
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: dados,
      );
      await t.tap(find.byIcon(Icons.calendar_month_outlined));
      await _assentar(t);
      await t.tap(find.text('Galeria'));
      await t.pump();
      // A luz corre: sai do zero e acende os prêmios por onde passa.
      for (final (i, ms) in [350, 500, 250, 300].indexed) {
        await t.pump(Duration(milliseconds: ms));
        if (i == 0) expect(find.text('10'), findsNothing);
        expect(t.takeException(), isNull, reason: 'luz $i');
        await _foto(t, '${f}_luz$i');
      }
      await _assentar(t);
      expect(find.byType(RodaPremios), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Faltam 5'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'roda');
      await _foto(t, '${f}_roda');

      // O que é meu: o dia em que ganhei.
      await t.tap(find.bySemanticsLabel(RegExp('Medalha de Ouro')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      await _foto(t, '${f}_vindo');
      await _assentar(t);
      expect(find.text('9 de dezembro de 2026'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'de perto');
      await _foto(t, '${f}_ouro');
      await t.tap(find.text('9 de dezembro de 2026'));
      await _assentar(t);
      expect(find.text('9 de dezembro de 2026'), findsNothing);

      // O que falta: os dias e, no Ouro, os recordes. Voltar fecha sem sair da tela.
      await t.tap(find.bySemanticsLabel(RegExp('Troféu de Ouro')));
      await _assentar(t);
      expect(find.text('Faltam 11 treinos'), findsOneWidget);
      expect(find.textContaining('Recorde em'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'taça');
      await _foto(t, '${f}_taca');
      await t.binding.handlePopRoute();
      await _assentar(t);
      expect(find.text('Faltam 11 treinos'), findsNothing);
      expect(find.byType(RodaPremios), findsOneWidget);

      // Tocar na chama explica o número.
      await t.tap(find.text('10'));
      await _assentar(t);
      expect(find.text('Cada treino completo soma 1'), findsOneWidget);
      await _foto(t, '${f}_dica');
      await t.pump(const Duration(seconds: 3));
      await _assentar(t);
      expect(t.takeException(), isNull);
      await _fechar(t);
    });
  }

  for (final (nome, dias, texto) in [
    ('começo', 0, 'Faltam 4'),
    ('falta um', 14, 'Falta 1'),
    ('os quatro', 24, 'Os 4 são seus'),
  ]) {
    testWidgets('Galeria do Movimento: $nome', (t) async {
      await _montar(
        t,
        const RootScreen(),
        tamanho: const Size(385, 857),
        extra: movimento(
          exsMovimento,
          atras: [for (var k = 1; k <= dias; k++) k],
        ),
      );
      await t.tap(find.byIcon(Icons.calendar_month_outlined));
      await _assentar(t);
      await t.tap(find.text('Galeria'));
      for (var i = 0; i < 4; i++) {
        await _assentar(t);
      }
      expect(find.text('$dias'), findsOneWidget);
      expect(find.text(texto), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, 'g_dias$dias');
      await _fechar(t);
    });
  }

  testWidgets('Galeria do Movimento: com menos animações, já abre pronta', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _montar(t, const RootScreen(), extra: movimento(exsMovimento));
    await t.tap(find.byIcon(Icons.calendar_month_outlined));
    await _assentar(t);
    await t.tap(find.text('Galeria'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(find.text('10'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp('Troféu de Prata')));
    await t.pump();
    expect(find.text('Faltam 5 treinos'), findsOneWidget);
    await t.tap(find.text('Faltam 5 treinos'));
    await t.pump();
    await t.pump();
    expect(find.text('Faltam 5 treinos'), findsNothing);
    expect(t.takeException(), isNull);
    await _fechar(t);
  });

  testWidgets('A Galeria do Carrossel continua a mesma', (t) async {
    await _montar(t, const RootScreen());
    await t.tap(find.byIcon(Icons.calendar_month_outlined));
    await _assentar(t);
    await t.tap(find.text('Galeria'));
    await _assentar(t);
    expect(find.byType(RodaPremios), findsNothing);
    expect(find.text('Medalhas'), findsOneWidget);
    await _fechar(t);
  });

  testWidgets('Calendário do Movimento: o treino de hoje acende o dia', (
    t,
  ) async {
    await _montar(
      t,
      const RootScreen(),
      tamanho: const Size(385, 857),
      extra: movimento(exsMovimento, atras: const [0]),
    );
    await t.tap(find.byIcon(Icons.calendar_month_outlined));
    await t.pump();
    // A luz só corre com a tela à vista: começa do zero.
    expect(find.text('dias'), findsOneWidget);
    for (final (i, ms) in [300, 300, 250].indexed) {
      await t.pump(Duration(milliseconds: ms));
      await _foto(t, 'c_hoje$i');
    }
    await _assentar(t);
    expect(find.text('dia'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^1 dia no mês')), findsOneWidget);
    await _foto(t, 'c_hoje');
    expect(t.takeException(), isNull);
    await _fechar(t);
  });

  for (final (nome, tam, letra, tema) in [
    ('385×857', const Size(385, 857), 1.0, TemaApp.ambar),
    ('385×857 claro', const Size(385, 857), 1.0, TemaApp.colheita),
    ('360×640 letra 1,3', const Size(360, 640), 1.3, TemaApp.ambar),
  ]) {
    final f = 'c_${tam.width.toInt()}_${tema.name}';
    testWidgets('Calendário do Movimento: a foto inteira ($nome)', (t) async {
      final hoje = DateTime.now();
      DateTime dia(int d) => DateTime(hoje.year, hoje.month - 1, d, 9);
      const feitos = [1, 2, 4, 7, 8, 9, 10, 11, 12, 15, 16, 18, 21, 23, 26, 27];
      final dados = movimento(exsMovimento, atras: const [])
        ..[chaveTreinos] = jsonEncode([
          Treino(
            id: 't1',
            nome: 'Braço e perna',
            dias: const [0, 1, 2, 3, 4, 5, 6],
            exercicios: exsMovimento,
          ).toJson(),
        ])
        ..[chaveConclusao] = jsonEncode([
          // O de hoje evita a tela da volta.
          for (final q in [...feitos.map(dia), hoje])
            Conclusao(
              treinoId: 't1',
              treino: 'Braço e perna',
              data: q,
              completo: q.day != 26 || q == hoje,
            ).toJson(),
        ])
        ..[chaveCheckin] = jsonEncode([
          for (final q in [...feitos.map(dia), hoje])
            CheckIn(
              data: q,
              exercicio: 'Rosca direta',
              corIndex: 0,
            ).toJson(),
        ])
        ..[chaveInsignias] = jsonEncode([
          for (final d in [9, 23])
            Insignia(data: dia(d)).toJson(),
        ])
        ..[chaveQuadro] = jsonEncode({
          chaveDoMes(dia(1)): 'assets/fundos/fundo10.jpg',
        });
      await _montar(
        t,
        const RootScreen(),
        tamanho: tam,
        letra: letra,
        tema: tema,
        extra: dados,
      );
      await t.tap(find.byIcon(Icons.calendar_month_outlined));
      await _assentar(t);
      await t.tap(find.byTooltip('Mês anterior'));
      await t.pump();
      expect(find.text('${feitos.length}'), findsOneWidget, reason: 'só o dia');
      for (final (i, ms) in [400, 500, 400].indexed) {
        await t.pump(Duration(milliseconds: ms));
        expect(t.takeException(), isNull, reason: 'luz $i');
        await _foto(t, '${f}_luz$i');
      }
      await _assentar(t);
      expect(find.text('${feitos.length}'), findsNWidgets(2));
      expect(find.byIcon(Icons.nightlight_round), findsWidgets);
      expect(
        find.bySemanticsLabel('Dia 26, praticado sem completar'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Dia 9, praticado, com insígnia'),
        findsOneWidget,
      );
      // Menos cartões: as insígnias estão nos dias.
      expect(find.text('Insígnias do mês'), findsNothing);
      await _foto(t, '${f}_mes');

      await t.tap(find.bySemanticsLabel(RegExp('para o baú')));
      await _assentar(t);
      expect(find.textContaining('para o baú'), findsOneWidget);
      await _foto(t, '${f}_bau');
      await t.tap(find.text('dias'));
      await _assentar(t);
      expect(find.textContaining('recorde'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'dica');
      await _foto(t, '${f}_chama');
      await t.pump(const Duration(seconds: 3));

      // Tocar num dia abre o dia.
      await t.ensureVisible(find.bySemanticsLabel('Dia 2, praticado'));
      await t.tap(find.bySemanticsLabel('Dia 2, praticado'));
      await _assentar(t);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(t.takeException(), isNull);
      await _fechar(t);
    });
  }

  for (final (nome, tam, letra) in [
    ('360×640', const Size(360, 640), 1.0),
    ('360×640 letra 1,3', const Size(360, 640), 1.3),
    ('411×914', const Size(411, 914), 1.0),
  ]) {
    testWidgets('nada estoura: $nome', (t) async {
      await _montar(t, const RootScreen(), tamanho: tam, letra: letra);
      expect(t.takeException(), isNull, reason: 'início');
      await _foto(t, 'x_${tam.width.toInt()}_${letra}_inicio');
      await t.tap(_cartao);
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'editar treino');
      await _foto(t, 'x_${tam.width.toInt()}_${letra}_treino');
      await t.ensureVisible(find.text('Paralelas'));
      await t.tap(find.text('Paralelas'));
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'editar exercício');
      await _foto(t, 'x_${tam.width.toInt()}_${letra}_exercicio');
      await t.tap(find.byTooltip('Voltar'));
      await t.pump(const Duration(seconds: 1));
      await t.pageBack();
      await _assentar(t);
      await t.tap(find.byIcon(Icons.trending_up_outlined));
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'subida');
      await t.tap(find.text('Evolução'));
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'evolução');
      await _foto(t, 'x_${tam.width.toInt()}_${letra}_evolucao');
      await t.tap(find.text('Rating'));
      await _assentar(t);
      expect(t.takeException(), isNull, reason: 'rating');
      await _fechar(t);
    });

    testWidgets('cronômetro cabe: $nome', (t) async {
      _semPlugins(t);
      await _montar(
        t,
        PlayerScreen(titulo: 'Peito e tríceps', exercicios: _exercicios()),
        tamanho: tam,
        letra: letra,
      );
      expect(t.takeException(), isNull);
      expect(find.text('Exercício 1 de 4'), findsOneWidget);
      await _foto(t, 'x_${tam.width.toInt()}_${letra}_player');
      await _fechar(t);
    });
  }

  testWidgets('cronômetro: preparação, execução e descanso', (t) async {
    _semPlugins(t);
    final ex = _exercicios()..first.unilateral = false;
    ex.first.fundo = 'fundo5.jpg';
    await _montar(t, PlayerScreen(titulo: 'Peito e tríceps', exercicios: ex));
    expect(find.text('PREPARAÇÃO'), findsOneWidget);
    await _foto(t, '2a_preparacao');
    Future<void> proxima() async {
      await t.tap(find.byIcon(Icons.skip_next_rounded));
      await t.pump(const Duration(milliseconds: 300));
    }

    for (var i = 0; i < 5; i++) {
      await proxima();
    }
    expect(find.text('EXECUÇÃO'), findsOneWidget);
    expect(find.text('Série 1 de 3'), findsOneWidget);
    expect(find.text('4 de 8 reps', findRichText: true), findsOneWidget);
    expect(find.text('A seguir: Descanso · 1min 30s'), findsOneWidget);
    await _foto(t, '2b_execucao');
    for (var i = 0; i < 4; i++) {
      await proxima();
    }
    expect(find.text('DESCANSO'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Série 1/3 ✓'), findsOneWidget);
    await _foto(t, '2c_descanso_carimbo');
    await t.pump(const Duration(seconds: 2));
    await _fechar(t);
  });

  for (final tema in TemaApp.values) {
    testWidgets('prévia do tema ${tema.name}', (t) async {
      _semPlugins(t);
      await _montar(t, const RootScreen(), tema: tema);
      await _foto(t, 't_${tema.name}_inicio');
      await t.tap(find.byIcon(Icons.trending_up_outlined));
      await _assentar(t);
      await t.tap(find.text('Evolução'));
      await _assentar(t);
      await _foto(t, 't_${tema.name}_evolucao');
      await _montar(
        t,
        PlayerScreen(
          key: const Key('p'),
          titulo: 'Peito',
          exercicios: _exercicios(),
        ),
        tema: tema,
      );
      await _foto(t, 't_${tema.name}_player');
      expect(t.takeException(), isNull);
      await _fechar(t);
    }, skip: _previa == null);
  }
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:calistenia/models/checkin.dart';
import 'package:calistenia/services/checkin_repository.dart';
import 'package:calistenia/services/subida_repository.dart';
import 'package:calistenia/util/treino_leve.dart';
import 'package:calistenia/features/player/player_screen.dart';
import 'package:calistenia/features/root/root_screen.dart';
import 'package:calistenia/features/treino/treino_editor_screen.dart';
import 'package:calistenia/models/conclusao.dart';
import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/medida.dart';
import 'package:calistenia/models/registro_progressao.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/conclusao_repository.dart';
import 'package:calistenia/services/medidas_repository.dart';
import 'package:calistenia/services/progressao_repository.dart';
import 'package:calistenia/services/tema_repository.dart';
import 'package:calistenia/services/treinos_repository.dart';
import 'package:calistenia/theme/app_colors.dart';
import 'package:calistenia/theme/app_theme.dart';
import 'package:calistenia/util/dias.dart';
import 'package:calistenia/util/exercicio_texto.dart';
import 'package:calistenia/util/format.dart';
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
    await _foto(t, '5_subida');
    await t.tap(find.text('Evolução'));
    await _assentar(t);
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
      'Modo de layout: Atual',
      'Configurações',
      'Compartilhar o dia',
      'Compartilhar a semana toda',
      'Sair do app',
    ]) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
    await t.tap(find.text('Modo de layout: Atual'));
    await _assentar(t);
    await _foto(t, '1e_modos');
    await t.tap(find.text('Desempenho'));
    await _assentar(t);
    expect(find.text('Sequência'), findsOneWidget);
    await _foto(t, '1c_desempenho');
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

    testWidgets('Subida: degraus, portas e abertura ($nome)', (t) async {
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
      if (letra == 1) {
        await t.drag(find.text('Paralelas'), const Offset(0, -300));
        await t.pump(const Duration(seconds: 1));
        expect(find.textContaining('2 portas para abrir'), findsOneWidget);
        await t.drag(find.text('Paralelas'), const Offset(0, 400));
        await t.pump(const Duration(seconds: 1));
      }
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_inicio');
      await t.tap(find.byIcon(Icons.trending_up_outlined));
      await _assentar(t);
      expect(find.text('68'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'^desde [^ ]+ de 20\d\d$')),
        findsOneWidget,
      );
      // Em tela baixa a etiqueta sai da frente das abas.
      expect(
        find.text('Porta 3 · faltam 7'),
        tam.height < 720 ? findsNothing : findsOneWidget,
      );
      expect(find.text('2 para abrir'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _foto(t, '${f}_subida');
      await t.ensureVisible(find.text('Abrir').first);
      await t.tap(find.text('Abrir').first);
      await _assentar(t);
      expect(find.text('Porta 1 aberta!'), findsOneWidget);
      await _foto(t, '${f}_porta');
      await t.tapAt(const Offset(5, 5));
      await _assentar(t);
      expect(find.text('1 para abrir'), findsOneWidget);
      await _foto(t, '${f}_subida2');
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

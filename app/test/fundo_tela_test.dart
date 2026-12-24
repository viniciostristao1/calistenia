import 'dart:io';

import 'package:calistenia/services/tema_repository.dart';
import 'package:calistenia/theme/app_colors.dart';
import 'package:calistenia/theme/app_theme.dart';
import 'package:calistenia/widgets/fundo_tela.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contraste(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  test('tema que saiu abre no parecido', () async {
    for (final (salvo, espera) in [
      (null, TemaApp.ambar),
      ('ambar', TemaApp.ambar),
      ('azul', TemaApp.ambar),
      ('espresso', TemaApp.ambar),
      ('madeira', TemaApp.colheita),
      ('colheita', TemaApp.colheita),
    ]) {
      SharedPreferences.setMockInitialValues({'tema_v1': ?salvo});
      final c = ProviderContainer();
      expect(await c.read(temaProvider.future), espera, reason: '$salvo');
      c.dispose();
    }
  });

  test('todas as cenas existem, nos dois temas', () {
    for (final cena in CenaTela.values) {
      for (final b in Brightness.values) {
        expect(File(FundoTela.asset(cena, b)).existsSync(), isTrue);
      }
    }
  });

  for (final tema in TemaApp.values) {
    testWidgets('$tema: cena do tema; fundo some só dentro da aba', (t) async {
      late ThemeData dentro;
      final base = buildAppTheme(tema);
      await t.pumpWidget(
        MaterialApp(
          theme: base,
          home: FundoTela(
            cena: CenaTela.checkin,
            child: Builder(
              builder: (c) {
                dentro = Theme.of(c);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final img = t.widget<Image>(find.byType(Image)).image as AssetImage;
      expect(img.assetName, FundoTela.asset(CenaTela.checkin, base.brightness));
      expect(dentro.scaffoldBackgroundColor, Colors.transparent);
      expect(base.scaffoldBackgroundColor, AppColors.bg);
    });

    test('$tema: letra legível', () {
      AppColors.aplicarTema(tema);
      for (final f in [AppColors.bg, AppColors.surface]) {
        expect(_contraste(AppColors.text, f), greaterThan(7));
        expect(_contraste(AppColors.dim, f), greaterThan(4.5));
        expect(_contraste(AppColors.accentDoTema(tema), f), greaterThan(4.3));
      }
      expect(
        _contraste(
          AppColors.onAccentDoTema(tema),
          AppColors.accentDoTema(tema),
        ),
        greaterThan(4.5),
      );
    });
  }
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const chaveQuadro = 'quadro_mes_v1';

/// As paisagens do quadro do mês (`tools/fundos_telas/quadros.js`).
const kPaisagens = [
  'amanhecer',
  'mar',
  'neve',
  'deserto',
  'floresta',
  'espaco',
];

/// Quantas fotos da pessoa ficam guardadas: elas entram no backup do Android, que
/// aceita no máximo 25 MB por app.
const kFotosGuardadas = 8;

String chaveDoMes(DateTime mes) =>
    '${mes.year}-${mes.month.toString().padLeft(2, '0')}';

/// A imagem de um mês sem escolha: uma paisagem diferente a cada mês.
String quadroPadrao(DateTime mes) =>
    kPaisagens[(mes.year * 12 + mes.month) % kPaisagens.length];

/// A imagem do quadro de cada mês ('2026-12' → id). O id é o nome de uma paisagem, o
/// caminho de uma foto do app ('assets/…') ou o de uma foto da pessoa ('/…').
final quadroProvider =
    AsyncNotifierProvider<QuadroNotifier, Map<String, String>>(
      QuadroNotifier.new,
    );

ImageProvider imagemDoQuadro(String id) => id.startsWith('/')
    ? FileImage(File(id))
    : AssetImage(id.startsWith('assets/') ? id : 'assets/quadros/$id.webp');

class QuadroNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveQuadro);
    return raw == null
        ? const {}
        : (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
  }

  Future<void> definir(DateTime mes, String id) async {
    final novo = {...await future, chaveDoMes(mes): id};
    final fotos = [
      for (final k in novo.keys.toList()..sort())
        if (novo[k]!.startsWith('/')) k,
    ];
    // Passou do limite: os meses mais antigos voltam para a paisagem deles.
    for (final k in fotos.take(
      (fotos.length - kFotosGuardadas).clamp(0, fotos.length),
    )) {
      novo.remove(k);
    }
    final antes = await future;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chaveQuadro, jsonEncode(novo));
    state = AsyncData(novo);
    for (final f in antes.values.toSet().difference(novo.values.toSet())) {
      if (f.startsWith('/')) _apagar(f);
    }
  }

  void _apagar(String caminho) {
    try {
      File(caminho).deleteSync();
    } catch (_) {} // já não existe: nada a fazer
  }

  /// Abre a galeria do celular e usa a foto escolhida no quadro de [mes]. Guarda uma
  /// cópia pequena: a original pode ser apagada depois. `false` = não escolheu.
  Future<bool> escolherFoto(DateTime mes) async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    final origem = r?.files.single.path;
    if (origem == null) return false;
    final bytes = await File(origem).readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) => w > 800
          ? ui.TargetImageSize(width: 800, height: (h * 800 / w).round())
          : ui.TargetImageSize(width: w, height: h),
    );
    final img = (await codec.getNextFrame()).image;
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    codec.dispose();
    if (png == null) return false;
    final pasta = Directory(
      '${(await getApplicationSupportDirectory()).path}/quadros',
    );
    await pasta.create(recursive: true);
    final destino = File(
      '${pasta.path}/${chaveDoMes(mes)}_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await destino.writeAsBytes(png.buffer.asUint8List());
    await definir(mes, destino.path);
    return true;
  }
}

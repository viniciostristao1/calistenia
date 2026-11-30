// CONTRATO do `treinos.md` (Drive) — ver /CONTRATO_MUSE.md na raiz do repo.
//
// A Muse lê esse arquivo. Este teste monta o arquivo COMPLETO pelo serviço real
// (Drive falso em memória, data fixa) e compara byte a byte com
// `test/fixtures/treinos_md_contrato.md`. Se falhar, o FORMATO mudou:
//   1. a mudança foi de propósito e o usuário foi avisado? Se não → desfazer.
//   2. se sim: atualizar CONTRATO_MUSE.md e regravar a referência com
//      ATUALIZAR_CONTRATO=1 flutter test test/treinos_md_contrato_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:calistenia/models/checkin.dart';
import 'package:calistenia/models/conclusao.dart';
import 'package:calistenia/models/exercicio.dart';
import 'package:calistenia/models/medida.dart';
import 'package:calistenia/models/registro_progressao.dart';
import 'package:calistenia/models/treino.dart';
import 'package:calistenia/services/drive_resumo_service.dart';
import 'package:calistenia/services/medidas_repository.dart' show chaveMedidas;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _referencia = 'test/fixtures/treinos_md_contrato.md';

class _DriveMemoria implements DriveArquivos {
  final Map<String, String> arquivos = {};

  @override
  Future<String?> acharArquivoId(String nomePasta, String nomeArquivo) async =>
      arquivos.containsKey(nomeArquivo) ? 'id-$nomeArquivo' : null;

  @override
  Future<String> ler(String fileId) async {
    final t = arquivos[fileId.replaceFirst('id-', '')];
    if (t == null) throw Exception('notFound 404');
    return t;
  }

  @override
  Future<void> salvar(String fileId, String texto) async =>
      arquivos[fileId.replaceFirst('id-', '')] = texto;

  @override
  Future<String> criar(String nomePasta, String nomeArquivo, String texto) async {
    arquivos[nomeArquivo] = texto;
    return 'id-$nomeArquivo';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('treinos.md completo continua no formato que a Muse lê', () async {
    final hoje = DateTime(2026, 10, 16);
    final ontem = DateTime(2026, 10, 15);
    final agora = DateTime.utc(2026, 10, 16, 15); // 12:00 em Brasília

    final medidas = [
      Medida(id: 'm1', data: DateTime(2026, 9, 1), peso: 82, cintura: 88,
          braco: 38, peito: 102, coxa: 58),
      Medida(id: 'm2', data: DateTime(2026, 10, 1), peso: 56.75, cintura: 86.8),
    ];
    SharedPreferences.setMockInitialValues({
      chaveMedidas: jsonEncode(medidas.map((m) => m.toJson()).toList()),
    });

    final treinos = [
      Treino(id: 't1', nome: 'Peito', dias: const [0, 3], exercicios: [
        Exercicio(nome: 'Flexão', series: 3, repeticoes: 10, pesoKg: 10),
        Exercicio(nome: 'Barra', series: 5, repeticoes: 5),
      ]),
      Treino(id: 't2', nome: 'Pernas', dias: const [], exercicios: [
        Exercicio(nome: 'Agachamento', series: 4, repeticoes: 12),
      ]),
    ];
    final tentativa = Conclusao(
        id: 'c0', data: ontem, treinoId: 't1', treino: 'Peito', completo: false);
    final completo = Conclusao(
        id: 'c1', data: hoje, treinoId: 't1', treino: 'Peito', completo: true);
    final checkins = [
      CheckIn(data: ontem, exercicio: 'Barra', corIndex: 1),
      CheckIn(data: hoje, exercicio: 'Flexão', corIndex: 0),
    ];
    final progressoes = [
      RegistroProgressao(exercicio: 'Flexão', valor: 12, peso: 10, data: hoje),
    ];

    final drive = _DriveMemoria();
    final svc = DriveResumoService(
      arquivos: drive,
      tokens: ({required bool interativo}) async => 'tok',
    );
    // 1º envio (tentativa de ontem) → carga inicial + bloco; 2º = treino de hoje.
    await svc.enviarAposConclusao(
      conclusao: tentativa,
      treino: treinos.first,
      checkins: checkins,
      conclusoes: [tentativa],
      treinos: treinos,
      agora: agora,
    );
    await svc.enviarAposConclusao(
      conclusao: completo,
      treino: treinos.first,
      progressoes: progressoes,
      checkins: checkins,
      conclusoes: [tentativa, completo],
      treinos: treinos,
      agora: agora,
    );

    final gerado = drive.arquivos['treinos.md']!;
    final ref = File(_referencia);
    if (Platform.environment['ATUALIZAR_CONTRATO'] == '1') {
      ref.parent.createSync(recursive: true);
      ref.writeAsStringSync(gerado);
    }
    expect(gerado, ref.readAsStringSync(),
        reason: 'O formato do treinos.md mudou — ver CONTRATO_MUSE.md');
  });
}

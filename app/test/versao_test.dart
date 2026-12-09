// Guarda da versão: `pubspec.yaml` (X.Y.Z+N) e `lib/util/versao.dart` (kVersao) têm que
// ser iguais (AGENTS.md §4). Antes isso era conferido só à mão.
import 'dart:io';

import 'package:calistenia/util/versao.dart';
import 'package:flutter_test/flutter_test.dart';

/// Devolve [versao, build] do texto do pubspec ('0.121.0+180' → ['0.121.0', '180']).
List<String> lerVersaoDoPubspec(String yaml) {
  final m = RegExp(r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$', multiLine: true).firstMatch(yaml);
  if (m == null) throw FormatException('pubspec sem "version: X.Y.Z+N"');
  return [m.group(1)!, m.group(2)!];
}

void main() {
  test('pubspec.yaml e kVersao têm a mesma versão (e +N é um número)', () {
    final v = lerVersaoDoPubspec(File('pubspec.yaml').readAsStringSync());
    expect(kVersao, v[0], reason: 'pubspec=${v[0]} mas versao.dart=$kVersao — suba os DOIS');
    expect(int.parse(v[1]), greaterThan(0));
  });

  test('o guarda reprova um pubspec fora do formato e versões diferentes', () {
    expect(() => lerVersaoDoPubspec('name: x\nversion: 1.2\n'), throwsFormatException);
    expect(() => lerVersaoDoPubspec('version: 0.121.0\n'), throwsFormatException);
    expect(lerVersaoDoPubspec('name: x\nversion: 0.121.0+180\n'), ['0.121.0', '180']);
    // Uma versão que o app NUNCA terá (não usar número real: aqui estava 0.122.0
    // e o teste quebrou quando o app chegou nela).
    expect(lerVersaoDoPubspec('version: 0.0.0+1\n')[0] == kVersao, isFalse);
  });
}

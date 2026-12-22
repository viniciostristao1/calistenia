import '../models/exercicio.dart';
import 'format.dart';

/// Textos de exercício para as TELAS (início, editor). Não confundir com
/// `Exercicio.resumoCurto`, que entra no `treinos.md` e faz parte do contrato
/// (AGENTS §6): aquele não muda por causa de layout.

/// "3×8", "3×45s" (por tempo) ou "3 séries" (sem execução).
String placarExercicio(Exercicio e) {
  if (e.execucaoSeg <= 0) {
    return '${e.series} ${e.series == 1 ? 'série' : 'séries'}';
  }
  return e.repeticoes > 1
      ? '${e.series}×${e.repeticoes}'
      : '${e.series}×${fmtSeg(e.execucaoSeg)}';
}

/// "3s por rep · 10kg · descanso 1min 30s".
String detalheExercicio(Exercicio e) => [
  if (e.execucaoSeg <= 0)
    'sem execução'
  else if (e.repeticoes > 1)
    '${fmtSeg(e.execucaoSeg)} por rep'
  else
    'por tempo',
  if (e.unilateral) '2 lados',
  if (e.pesoKg > 0) fmtPeso(e.pesoKg),
  if (_descanso(e) case final d when d.isNotEmpty) 'descanso $d',
].join(' · ');

/// Descanso único ("1min") ou a faixa, quando muda por série ("1min–2min").
String _descanso(Exercicio e) {
  final ativos = (e.descansos ?? [e.descansoSeg]).where((d) => d > 0).toList()
    ..sort();
  if (ativos.isEmpty) return '';
  return ativos.first == ativos.last
      ? fmtSeg(ativos.first)
      : '${fmtSeg(ativos.first)}–${fmtSeg(ativos.last)}';
}

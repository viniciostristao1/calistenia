import '../models/conclusao.dart';

/// **A Subida** (v0.127.0): cada dia PRATICADO vale um degrau e nenhum se perde.
/// Lógica pura, derivada dos check-ins e das conclusões: nada é guardado aqui, então o
/// número é o mesmo em qualquer aparelho e os treinos antigos já entram na conta.

/// Baú a cada 5 degraus; porta (com um card novo) a cada 25.
const int kDegrausPorBau = 5;
const int kDegrausPorPorta = 25;

/// Quantas moedas saem de um baú.
const int kMoedasPorBau = 10;

/// O que a porta dá quando já não há card novo.
const int kMoedasPorPorta = 50;

/// Quem ficou este número de dias (ou mais) sem praticar volta valendo 2 degraus.
/// Com 2, parar de propósito rende menos do que praticar: 2 degraus em 3 dias.
const int kDiasParadoParaVolta = 2;

/// A volta em dobro só vale daqui para a frente; o histórico conta 1 por dia.
final DateTime kInicioDaVolta = DateTime.utc(2026, 12, 31);

/// Dia em UTC: a diferença entre dois dias não sofre com horário de verão.
DateTime _utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// Situação da subida num dia ([calcularSubida]).
class Subida {
  const Subida({
    required this.degraus,
    required this.desde,
    required this.praticouHoje,
    required this.volta,
  });

  /// Total de degraus subidos.
  final int degraus;

  /// Primeiro dia praticado (null = ainda não começou).
  final DateTime? desde;
  final bool praticouHoje;

  /// Hoje é dia de VOLTA: ficou parado e ainda não praticou hoje.
  final bool volta;

  /// Quanto vale praticar hoje (0 se já praticou).
  int get valeHoje => praticouHoje ? 0 : (volta ? 2 : 1);

  int get bausAbertos => degraus ~/ kDegrausPorBau;
  int get portasAbertas => degraus ~/ kDegrausPorPorta;

  /// Degrau dentro do trecho atual, de 0 a 25. Em 25 ele está na porta que acabou
  /// de abrir; o trecho seguinte começa no próximo degrau.
  int get noTrecho => _noCiclo(kDegrausPorPorta);

  /// Quantos dos 5 degraus do baú atual já subiu (5 = abriu agora).
  int get noBau => _noCiclo(kDegrausPorBau);

  int _noCiclo(int n) => degraus == 0 ? 0 : (degraus - 1) % n + 1;

  int get proximaPorta => portasAbertas + 1;
  int get faltamPorta => kDegrausPorPorta - degraus % kDegrausPorPorta;
  int get faltamBau => kDegrausPorBau - degraus % kDegrausPorBau;

  /// Dias de prática até o próximo baú e até a próxima porta (a volta adianta um).
  int get diasParaBau => _dias(faltamBau);
  int get diasParaPorta => _dias(faltamPorta);

  int _dias(int degraus) => volta && degraus > 1 ? degraus - 1 : degraus;
}

/// Dias praticados: com check-in ou com conclusão (completa, leve ou tentativa).
Set<DateTime> diasPraticados(
  Iterable<Conclusao> concs,
  Iterable<DateTime> checkins,
) => {for (final c in concs) _utc(c.data), for (final d in checkins) _utc(d)};

Subida calcularSubida(
  Iterable<Conclusao> concs,
  Iterable<DateTime> checkins, {
  DateTime? hoje,
}) {
  final hj = _utc(hoje ?? DateTime.now());
  final dias = diasPraticados(
    concs,
    checkins,
  ).where((d) => !d.isAfter(hj)).toList()..sort();
  bool ehVolta(DateTime de, DateTime ate) =>
      !ate.isBefore(kInicioDaVolta) &&
      ate.difference(de).inDays > kDiasParadoParaVolta;

  var degraus = 0;
  for (var i = 0; i < dias.length; i++) {
    degraus += i > 0 && ehVolta(dias[i - 1], dias[i]) ? 2 : 1;
  }
  final praticou = dias.isNotEmpty && dias.last == hj;
  return Subida(
    degraus: degraus,
    desde: dias.isEmpty ? null : dias.first,
    praticouHoje: praticou,
    volta: dias.isNotEmpty && !praticou && ehVolta(dias.last, hj),
  );
}

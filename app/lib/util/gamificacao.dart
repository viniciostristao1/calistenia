import 'dart:math' show max, min;

import '../models/conclusao.dart';
import '../models/conquista.dart';
import '../models/registro_progressao.dart';
import '../models/treino.dart';
import '../services/progressao_repository.dart' show agruparPorExercicio;

/// Lógica (pura) da gamificação: sequência de dias, totais e avaliação das
/// conquistas. Sem estado nem I/O — recebe os dados e devolve números.

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

/// Dias da semana (0=seg..6=dom) que têm algum treino agendado.
Set<int> diasAgendados(List<Treino> treinos) {
  final s = <int>{};
  for (final t in treinos) {
    s.addAll(t.dias);
  }
  return s;
}

/// Mapa dia → "houve treino COMPLETO nesse dia" (o completo vence a tentativa
/// no mesmo dia). Fora dos [diasValidos] (check-ins), conclusões órfãs são
/// ignoradas — mesma regra do [nivelInfo].
Map<DateTime, bool> _completoPorDia(
  List<Conclusao> concs,
  Set<DateTime>? diasValidos, {
  Set<DateTime> diasEscudo = const {},
}) {
  final validos = diasValidos?.map(_dia).toSet();
  final mapa = <DateTime, bool>{};
  for (final c in concs) {
    final d = _dia(c.data);
    if (validos != null && !validos.contains(d)) continue;
    mapa[d] = (mapa[d] ?? false) || c.completo;
  }
  // ESCUDO: um dia coberto conta como COMPLETO (mantém a corrente), mesmo que
  // tenha sido falha/falta. Entra sempre, independente de diasValidos.
  for (final e in diasEscudo) {
    mapa[_dia(e)] = true;
  }
  return mapa;
}

/// Dias que somam na chama: treino completo com check-in ([calcularCorrente]).
Set<DateTime> diasCompletos(List<Conclusao> concs, Set<DateTime> diasValidos) =>
    {
      for (final e in _completoPorDia(concs, diasValidos).entries)
        if (e.value) e.key,
    };

/// Quantos dias praticados acendem a foto do mês inteira: os dias agendados, e nunca
/// mais que o mês menos as folgas de cada semana.
int metaDoMes(DateTime mes, Set<int> agendados) {
  final total = DateTime(mes.year, mes.month + 1, 0).day;
  final comFolgas = total - (total * kFolgasPorSemana / 7).round();
  var noPlano = 0;
  for (var d = 1; d <= total; d++) {
    if (agendados.contains(DateTime(mes.year, mes.month, d).weekday - 1)) {
      noPlano++;
    }
  }
  return noPlano == 0 ? comFolgas : min(noPlano, comFolgas);
}

/// Folgas por semana (segunda a domingo) que NÃO apagam a chama (v0.127.0): quem
/// treina para hipertrofia precisa descansar, e um dia ruim não pode apagar tudo.
const int kFolgasPorSemana = 2;

/// A corrente de treinos ("chama") e o que aconteceu com ela.
class Corrente {
  const Corrente({
    required this.atual,
    required this.recorde,
    required this.inicio,
    required this.folgas,
    required this.quebra,
  });

  final int atual;
  final int recorde;

  /// Primeiro dia completo da corrente atual (null = sem corrente).
  final DateTime? inicio;

  /// Dias agendados sem treino que uma folga da semana cobriu.
  final Set<DateTime> folgas;

  /// O dia que apagou a chama por último (null = nunca apagou).
  final DateTime? quebra;
}

/// **A chama.** Regra (v0.127.0), do dia mais antigo para hoje:
/// - treino **completo** (ou dia coberto por escudo) soma 1;
/// - dia praticado sem completar ("não consegui", ou só check-in de um exercício) é
///   NEUTRO: não soma e não apaga;
/// - dia agendado sem praticar gasta uma das [kFolgasPorSemana] folgas da semana; sem
///   folga sobrando, a chama apaga;
/// - dia sem treino agendado e hoje ainda pendente são neutros.
Corrente calcularCorrente(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
  Set<DateTime> diasEscudo = const {},
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final agendados = diasAgendados(treinos);
  final praticados = {...?diasValidos?.map(_dia)};
  final completo = _completoPorDia(concs, diasValidos, diasEscudo: diasEscudo);
  final completos = [
    for (final e in completo.entries)
      if (e.value) e.key,
  ];
  var seq = 0, recorde = 0, gastas = 0;
  DateTime? inicio, quebra;
  final folgas = <DateTime>{};
  if (completos.isNotEmpty) {
    var d = completos.reduce((a, b) => a.isBefore(b) ? a : b);
    while (!d.isAfter(hj)) {
      if (d.weekday == DateTime.monday) gastas = 0;
      if (completo[d] == true) {
        seq++;
        inicio ??= d;
        if (seq > recorde) recorde = seq;
      } else if (d.isBefore(hj) &&
          agendados.contains(d.weekday - 1) &&
          !completo.containsKey(d) &&
          !praticados.contains(d)) {
        if (gastas < kFolgasPorSemana) {
          gastas++;
          folgas.add(d);
        } else {
          seq = 0;
          inicio = null;
          quebra = d;
        }
      }
      d = DateTime(d.year, d.month, d.day + 1);
    }
  }
  return Corrente(
    atual: seq,
    recorde: recorde,
    inicio: inicio,
    folgas: folgas,
    quebra: quebra,
  );
}

/// Folgas que ainda sobram na semana de [hoje].
int folgasLivres(Corrente c, {DateTime? hoje}) {
  final hj = _dia(hoje ?? DateTime.now());
  final segunda = DateTime(hj.year, hj.month, hj.day - (hj.weekday - 1));
  return kFolgasPorSemana - c.folgas.where((d) => !d.isBefore(segunda)).length;
}

/// Tamanho atual da chama ([calcularCorrente]).
int sequenciaIninterrupta(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
  Set<DateTime> diasEscudo = const {},
}) => calcularCorrente(
  concs,
  treinos,
  hoje: hoje,
  diasValidos: diasValidos,
  diasEscudo: diasEscudo,
).atual;

/// Maior chama já atingida, com as mesmas regras.
int sequenciaRecorde(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
  Set<DateTime> diasEscudo = const {},
}) => calcularCorrente(
  concs,
  treinos,
  hoje: hoje,
  diasValidos: diasValidos,
  diasEscudo: diasEscudo,
).recorde;

/// **Dia de INÍCIO da sequência atual**, ou `null` se não há corrente. Âncora
/// determinística do sorteio do escudo ([alvoEscudo]).
DateTime? inicioSequenciaAtual(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
  Set<DateTime> diasEscudo = const {},
}) => calcularCorrente(
  concs,
  treinos,
  hoje: hoje,
  diasValidos: diasValidos,
  diasEscudo: diasEscudo,
).inicio;

/// **A falta que o escudo cobriria** — o dia que o escudo cobriria p/
/// restaurar (ou manter) a corrente. Ordem de prioridade, andando p/ trás a
/// partir de hoje:
/// 1. **HOJE agendado e ainda não completo** (pendente ou tentativa "não
///    consegui") — cobertura PROATIVA (v0.109.0): o usuário pode gastar o
///    escudo hoje mesmo, e hoje vira completo na hora;
/// 2. senão, o dia que apagou a chama por último (falta coberta por folga não conta).
/// `null` = não há falta a cobrir (a corrente está intacta e hoje não precisa).
DateTime? ultimaFaltaCobrivel(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
  Set<DateTime> diasEscudo = const {},
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final completo = _completoPorDia(concs, diasValidos, diasEscudo: diasEscudo);
  // Sem nenhum treino completo ainda, não há corrente a proteger.
  if (!completo.containsValue(true)) return null;
  if (diasAgendados(treinos).contains(hj.weekday - 1) && completo[hj] != true) {
    return hj;
  }
  return calcularCorrente(
    concs,
    treinos,
    hoje: hj,
    diasValidos: diasValidos,
    diasEscudo: diasEscudo,
  ).quebra;
}

/// Limiares dos prêmios (dias de sequência): 🥈4 · 🥇8 · 🏆Prata15 · 🏆Ouro21.
const tiersPremios = <int>[4, 8, 15, 21];

/// Ao pular um dia agendado, o nível cai para o degrau do prêmio ANTERIOR
/// (perde só o último prêmio), não para 0. Ex.: 8→4, 15→8, 21→15, 4→0.
int _dropTier(int nivel) {
  var h = -1;
  for (var i = 0; i < tiersPremios.length; i++) {
    if (nivel >= tiersPremios[i]) h = i;
  }
  if (h <= 0) return 0;
  return tiersPremios[h - 1];
}

/// Nível atual (o que dá prêmio) + recorde de todos os tempos. Diferente de uma
/// sequência crua: +1 por dia concluído; falhas gastam um "orçamento" e, ao
/// estourá-lo, cai UM degrau de prêmio (perda escalonada), não zera.
class NivelInfo {
  final int atual;
  final int recorde;
  const NivelInfo(this.atual, this.recorde);
}

/// Orçamento de falhas por corrente. Um dia CONCLUÍDO ("consegui") zera o
/// orçamento; uma TENTATIVA ("não consegui") gasta 1; FALTAR (dia agendado sem
/// registro) gasta 2. Ao gasto PASSAR de [_orcamentoFalhas], cai um degrau e o
/// orçamento zera. Assim: "não consegui" 2 dias ok / 3º quebra; faltar 1 dia ok
/// / 2º quebra (falta pesa o dobro). As [kFolgasPorSemana] primeiras faltas da semana
/// são folga (v0.127.0) e não gastam nada, como na chama.
const int _orcamentoFalhas = 2;

NivelInfo nivelInfo(
  List<Conclusao> concs,
  List<Treino> treinos, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final agendados = diasAgendados(treinos);
  final validos = diasValidos?.map(_dia).toSet();
  // Por dia: houve alguma conclusão COMPLETA? (completo vence tentativa no dia)
  // Se diasValidos for fornecido (check-ins), ignora conclusões órfãs.
  final completoPorDia = <DateTime, bool>{};
  for (final c in concs) {
    final d = _dia(c.data);
    if (validos != null && !validos.contains(d)) continue;
    completoPorDia[d] = (completoPorDia[d] ?? false) || c.completo;
  }
  if (completoPorDia.isEmpty) return const NivelInfo(0, 0);
  final inicio = completoPorDia.keys.reduce((a, b) => a.isBefore(b) ? a : b);
  var nivel = 0, recorde = 0, gasto = 0, folgas = 0, i = 0;
  var d = inicio;
  while (!d.isAfter(hj) && i < 4000) {
    final wd = d.weekday - 1;
    if (wd == 0) folgas = 0;
    final registro = completoPorDia[d];
    if (registro == true) {
      // Concluiu de verdade: avança e zera o orçamento de falhas.
      nivel += 1;
      gasto = 0;
      if (nivel > recorde) recorde = nivel;
    } else if (registro == false && agendados.contains(wd)) {
      // "Não consegui" num dia agendado: falha leve (custa 1).
      gasto += 1;
      if (gasto > _orcamentoFalhas) {
        nivel = _dropTier(nivel);
        gasto = 0;
      }
    } else if (registro == null && agendados.contains(wd) && d.isBefore(hj)) {
      // Faltou num dia agendado já passado: folga da semana ou falha (custa 2).
      if (folgas < kFolgasPorSemana) {
        folgas++;
      } else {
        gasto += 2;
      }
      if (gasto > _orcamentoFalhas) {
        nivel = _dropTier(nivel);
        gasto = 0;
      }
    }
    // Descanso (não agendado), tentativa fora de dia agendado, ou hoje ainda
    // pendente (sem registro) -> neutro.
    d = d.add(const Duration(days: 1));
    i++;
  }
  return NivelInfo(nivel, recorde);
}

/// Total de DIAS distintos com treino concluído.
int totalDiasConcluidos(List<Conclusao> concs) =>
    concs.map((c) => _dia(c.data)).toSet().length;

/// Exercícios distintos (por nome, minúsculo) presentes nos treinos.
Set<String> exerciciosDistintos(List<Treino> treinos) {
  final s = <String>{};
  for (final t in treinos) {
    for (final e in t.exercicios) {
      final n = e.nome.trim().toLowerCase();
      if (n.isNotEmpty) s.add(n);
    }
  }
  return s;
}

/// Quantos exercícios distintos precisam de recorde para o Troféu de Ouro
/// (metade, arredondando para cima). 0 se não há exercícios.
int exigenciaRecordeOuro(List<Treino> treinos) {
  final n = exerciciosDistintos(treinos).length;
  return n == 0 ? 0 : (n / 2).ceil();
}

/// Exercícios distintos (nos treinos) cujo RECORDE foi batido nos últimos [dias]
/// dias. Usado na regra "não progressão em N dias" do Troféu de Ouro (que deixa
/// de ser "conquista atual" se a evolução estagnar).
int recordesRecentes(
  List<Treino> treinos,
  List<RegistroProgressao> progressao, {
  int dias = 21,
  DateTime? hoje,
}) {
  final limite = (hoje ?? DateTime.now()).subtract(Duration(days: dias));
  final distintos = exerciciosDistintos(treinos);
  var n = 0;
  for (final g in agruparPorExercicio(progressao)) {
    final nome = g.exercicio.trim().toLowerCase();
    if (!distintos.contains(nome)) continue;
    if (g.registros.length < 2) continue;
    var recente = false;
    // Recorde de REPS batido recentemente?
    if (g.maior > g.primeiro) {
      final dataDoMaior = g.registros
          .where((r) => r.valor == g.maior)
          .map((r) => r.data)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      if (dataDoMaior.isAfter(limite)) recente = true;
    }
    // Ou recorde de PESO (dupla progressão conta igual).
    if (!recente && g.maiorPeso > 0 && g.maiorPeso > g.primeiroPeso) {
      final dataDoMaiorPeso = g.registros
          .where((r) => r.peso == g.maiorPeso)
          .map((r) => r.data)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      if (dataDoMaiorPeso.isAfter(limite)) recente = true;
    }
    if (recente) n++;
  }
  return n;
}

/// Limiar de sequência (dias agendados seguidos) de cada conquista de sequência.
int limiarSequencia(TipoConquista t) => switch (t) {
  TipoConquista.medalhaPrata => 4,
  TipoConquista.medalhaOuro => 8,
  TipoConquista.trofeuPrata => 15,
  TipoConquista.trofeuOuro => 21,
};

/// Conquistas ATUAIS (sustentadas AGORA). Tudo é por SEQUÊNCIA de dias agendados
/// (consecutivos): 🥈4 · 🥇8 · 🏆Prata15 · 🏆Ouro21. Se pular um dia agendado, a
/// sequência quebra e TODAS caem. O Ouro exige ainda progressão em >=50% dos
/// exercícios nos últimos 21 dias — cai também se a evolução estagnar.
Set<TipoConquista> conquistasAtuais(
  List<Conclusao> concs,
  List<Treino> treinos,
  List<RegistroProgressao> progressao, {
  DateTime? hoje,
  Set<DateTime>? diasValidos,
}) {
  final atuais = <TipoConquista>{};
  final nivel = nivelInfo(
    concs,
    treinos,
    hoje: hoje,
    diasValidos: diasValidos,
  ).atual;
  if (nivel >= 4) atuais.add(TipoConquista.medalhaPrata);
  if (nivel >= 8) atuais.add(TipoConquista.medalhaOuro);
  if (nivel >= 15) atuais.add(TipoConquista.trofeuPrata);
  final necessarios = exigenciaRecordeOuro(treinos);
  if (nivel >= 21 &&
      necessarios > 0 &&
      recordesRecentes(treinos, progressao, hoje: hoje) >= necessarios) {
    atuais.add(TipoConquista.trofeuOuro);
  }
  return atuais;
}

/// Consistência (0..400): % dos dias AGENDADOS cumpridos nos últimos 28 dias,
/// ×4 (escala do Rating 0..1000). Hoje é NEUTRO — não entra no denominador enquanto você não treinar
/// (não derruba a nota de manhã num dia agendado). Peso por dia: completou = 1,0;
/// só tentou ("não consegui") = 0,5. O componente é limitado ao teto de 40.
///
/// v0.48.0: a INSÍGNIA SAIU daqui — não pesa mais na consistência. Dentro do teto
/// ela era diluída (quem já estava em 40/40 não ganhava nada) e podia "comprar"
/// faltas. Virou um bônus separado, fora dos 100 (ver [_bonusEstrelas]).
int _consistencia(List<Conclusao> concs, List<Treino> treinos, DateTime hj) {
  final agendados = diasAgendados(treinos);
  if (agendados.isEmpty) return 0;
  final pesoDia = <DateTime, double>{};
  for (final c in concs) {
    final d = _dia(c.data);
    final p = c.completo ? 1.0 : 0.5;
    if (p > (pesoDia[d] ?? 0)) pesoDia[d] = p;
  }
  var total = 0;
  var feitos = 0.0;
  for (var k = 0; k < 28; k++) {
    final d = hj.subtract(Duration(days: k));
    if (!agendados.contains(d.weekday - 1)) continue;
    final peso = pesoDia[d] ?? 0.0;
    if (k == 0 && peso == 0) continue; // hoje pendente = neutro
    total++;
    feitos += peso;
  }
  return total == 0 ? 0 : ((feitos / total) * 400).round().clamp(0, 400);
}

/// Frequência (0..200): volume real — média de dias treinados por semana nas
/// últimas 4 semanas, com teto em ~5/semana (×10 da escala antiga). Só SOMA (não pune quem treina menos).
int _frequencia(List<Conclusao> concs, DateTime hj) {
  final diasConc = concs.map((c) => _dia(c.data)).toSet();
  var feitos = 0;
  for (var k = 0; k < 28; k++) {
    if (diasConc.contains(hj.subtract(Duration(days: k)))) feitos++;
  }
  final porSemana = feitos / 4.0;
  return ((porSemana / 5).clamp(0.0, 1.0) * 200).round();
}

/// Progressão (0..400): melhora REAL do recorde de cada exercício na janela de
/// [dias] (recorde agora vs. início da janela), fração capada em 100%/exercício;
/// soma com retorno decrescente 400·soma/(soma+2) (×10 da escala antiga — com
/// mais resolução, um recorde pequeno aparece como alguns pontos).
///
/// Cada exercício progride por DUAS dimensões — repetições e PESO — medidas como
/// % de melhora sobre a própria base. Conta o **melhor dos dois** (não soma nem
/// converte kg↔reps): é a "dupla progressão" (empurra-se uma dimensão por vez).
/// Quem só evolui em reps (bodyweight, peso 0) fica idêntico ao antigo: a fração
/// de peso é 0 e o `max` devolve a de reps.
int _progressao(
  List<Treino> treinos,
  List<RegistroProgressao> progressao,
  DateTime hj,
  int dias,
) {
  final distintos = exerciciosDistintos(treinos);
  final corte = hj.subtract(Duration(days: dias));
  var soma = 0.0;
  for (final g in agruparPorExercicio(progressao)) {
    if (!distintos.contains(g.exercicio.trim().toLowerCase())) continue;
    // Reps: recorde agora vs. base (o melhor antes do corte, ou o 1º registro).
    final antesReps = g.registros
        .where((r) => r.data.isBefore(corte))
        .map((r) => r.valor);
    final baseReps = antesReps.isEmpty ? g.primeiro : antesReps.reduce(max);
    final fracReps = baseReps > 0
        ? ((g.maior - baseReps) / baseReps).clamp(0.0, 1.0)
        : 0.0;
    // Peso: idem, só quando há carga (base > 0). Sem carga = fração 0.
    final antesPeso = g.registros
        .where((r) => r.data.isBefore(corte))
        .map((r) => r.peso);
    final basePeso = antesPeso.isEmpty ? g.primeiroPeso : antesPeso.reduce(max);
    final fracPeso = basePeso > 0
        ? ((g.maiorPeso - basePeso) / basePeso).clamp(0.0, 1.0)
        : 0.0;
    // Melhor dos dois.
    final frac = fracReps > fracPeso ? fracReps : fracPeso;
    if (frac > 0) soma += frac;
  }
  return (400 * (soma / (soma + 2))).round();
}

/// Bônus de estrelas (0..70): EXTRA fora dos 1000, LINEAR — cada insígnia ganha
/// no MÊS-CALENDÁRIO corrente vale +10. Prêmio limpo: não dilui a consistência nem
/// mascara faltas (só quem CONCLUIU dias sorteados soma). Capado em 7 (limite/mês).
/// Reseta no dia 1º de cada mês (bate com o quadro de estrelas do Check-in).
int _bonusEstrelas(Set<DateTime> diasInsignia, DateTime hj) {
  var n = 0;
  for (final d in diasInsignia) {
    if (d.year == hj.year && d.month == hj.month) n++;
  }
  return (n.clamp(0, 7)) * 10;
}

/// Bônus de ESCUDO: EXTRA fora dos 1000, +20 por escudo GANHO no mês-calendário
/// corrente (mesma lógica do bônus de estrela, reseta todo dia 1º). Escudo é
/// raro, então na prática some 20/40.
int _bonusEscudos(Set<DateTime> diasEscudoGanho, DateTime hj) {
  var n = 0;
  for (final d in diasEscudoGanho) {
    if (d.year == hj.year && d.month == hj.month) n++;
  }
  return n * 20;
}

/// Rating de forma = Consistência (400) + Frequência (200) + Progressão (400) =
/// base 0..1000, MAIS o bônus de estrelas (0..70) como EXTRA fora do teto.
/// Número único "nota de desempenho": consistência é o alicerce, mas só bater
/// recordes (progressão) leva além do platô. Quem não evolui fica estável, não
/// despenca. A escala 0..1000 (era 0..100) dá resolução: um recorde modesto
/// aparece como alguns pontos em vez de arredondar para zero.
class RatingForma {
  final int consistencia; // 0..400
  final int frequencia; // 0..200
  final int progressao; // 0..400
  final int bonusEstrelas; // 0..70 — EXTRA de insígnias do mês, fora dos 1000
  final int bonusEscudos; // EXTRA de escudos do mês (+20 cada), fora dos 1000
  const RatingForma(
    this.consistencia,
    this.frequencia,
    this.progressao, [
    this.bonusEstrelas = 0,
    this.bonusEscudos = 0,
  ]);

  /// Nota-base "de forma" (0..1000): consistência + frequência + progressão.
  int get total => consistencia + frequencia + progressao;

  /// Nota com os bônus (estrela + escudo) somados (pode passar de 1000 = extra).
  int get totalComBonus => total + bonusEstrelas + bonusEscudos;

  static const int maximo = 1000;
}

RatingForma ratingForma(
  List<Conclusao> concs,
  List<Treino> treinos,
  List<RegistroProgressao> progressao, {
  DateTime? hoje,
  Set<DateTime> diasInsignia = const {},
  Set<DateTime> diasEscudoGanho = const {},
}) {
  final hj = _dia(hoje ?? DateTime.now());
  return RatingForma(
    _consistencia(concs, treinos, hj),
    _frequencia(concs, hj),
    _progressao(treinos, progressao, hj, 42),
    _bonusEstrelas(diasInsignia, hj),
    _bonusEscudos(diasEscudoGanho, hj),
  );
}

/// **Marco de sequência "redondo":** 10, 20, 30… dias (0 se não for marco).
/// São as surpresas que vão além das 7 estrelas do mês: baú + chama com o nº.
int marcoSequencia(int streak) => (streak > 0 && streak % 10 == 0) ? streak : 0;

/// Quanto o Rating **base** (consistência + frequência + progressão; SEM o bônus
/// de estrela) mudou do fim de ontem para hoje — o "ganho do dia" que aparece no
/// pill 📅 do baú da estrela e nas setas dos dias comuns. Reaproveita as mesmas
/// funções puras do [ratingForma].
int ratingDoDia(
  List<Conclusao> concs,
  List<Treino> treinos,
  List<RegistroProgressao> prog, {
  DateTime? hoje,
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final ontem = hj.subtract(const Duration(days: 1));
  List<T> ate<T>(List<T> lista, DateTime limite, DateTime Function(T) data) => [
    for (final item in lista)
      if (!data(item).isAfter(limite)) item,
  ];
  // Mesma janela/referência (hoje): só os DADOS mudam (até ontem × até hoje).
  // Comparar "hoje" com "ontem" mudando também a janela dava um ganho fantasma
  // (o dia mais antigo sai da janela e a % sobe sozinha).
  final antes = ratingForma(
    ate(concs, ontem, (c) => _dia(c.data)),
    treinos,
    ate(prog, ontem, (r) => _dia(r.data)),
    hoje: hj,
  ).total;
  final agora = ratingForma(
    ate(concs, hj, (c) => _dia(c.data)),
    treinos,
    ate(prog, hj, (r) => _dia(r.data)),
    hoje: hj,
  ).total;
  return agora - antes;
}

/// **Tipo de prêmio do dia** (o que a cerimônia de fim de treino apresenta).
enum PremioTipo { conquista, sequencia, escudo, estrela, bau, rating }

/// **Um prêmio do dia.** Conquista e marco de sequência saem do **baú rápido**
/// (intro); a estrela sai do **baú 2** (completo); o rating é o "subiu de nível"
/// (setas) dos dias sem baú.
class PremioDia {
  final PremioTipo tipo;
  final TipoConquista? conquista;
  final int valor; // dias (sequência), pontos ou moedas (baú)

  const PremioDia._(this.tipo, {this.conquista, this.valor = 0});
  const PremioDia.conquista(TipoConquista t)
    : this._(PremioTipo.conquista, conquista: t);
  const PremioDia.sequencia(int dias)
    : this._(PremioTipo.sequencia, valor: dias);
  const PremioDia.escudo() : this._(PremioTipo.escudo);
  const PremioDia.estrela() : this._(PremioTipo.estrela);
  const PremioDia.bau(int moedas) : this._(PremioTipo.bau, valor: moedas);
  const PremioDia.rating(int pontos) : this._(PremioTipo.rating, valor: pontos);
}

/// **Fila de prêmios do dia**, já na ordem da cerimônia: conquista/marco
/// primeiro, depois a **estrela** e, fechando, o baú da Subida. Sem prêmio
/// nenhum, sobra o ganho de Rating (as setas do "subiu de nível") — e nada se o ganho
/// for 0.
List<PremioDia> recompensasDoDia({
  List<TipoConquista> novasConquistas = const [],
  int streak = 0,
  bool ganhouEscudo = false,
  bool ganhouEstrela = false,
  int moedasBau = 0,
  int ratingGanho = 0,
}) {
  final premios = <PremioDia>[];
  for (final t in novasConquistas) {
    premios.add(PremioDia.conquista(t));
  }
  final marco = marcoSequencia(streak);
  if (marco > 0) premios.add(PremioDia.sequencia(marco));
  // Escudo antes da estrela (mais importante/raro). Na prática não coexistem no
  // mesmo dia: quando ambos cairiam, a insígnia é adiada p/ o dia seguinte.
  if (ganhouEscudo) premios.add(const PremioDia.escudo());
  if (ganhouEstrela) premios.add(const PremioDia.estrela());
  if (moedasBau > 0) premios.add(PremioDia.bau(moedasBau));
  if (premios.isEmpty && ratingGanho > 0) {
    premios.add(PremioDia.rating(ratingGanho));
  }
  return premios;
}

/// Um ponto do gráfico de tendência do Rating (data + valor total).
class PontoRating {
  final DateTime data;
  final int valor;
  const PontoRating(this.data, this.valor);
}

/// Série (semanal) do Rating ao longo do tempo, para o gráfico de linha. Para
/// cada data passada, recalcula o rating usando SÓ os dados até aquela data
/// (sem "olhar o futuro").
List<PontoRating> serieRating(
  List<Conclusao> concs,
  List<Treino> treinos,
  List<RegistroProgressao> progressao, {
  int semanas = 12,
  DateTime? hoje,
  Set<DateTime> diasInsignia = const {},
  Set<DateTime> diasEscudoGanho = const {},
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final pts = <PontoRating>[];
  for (var w = semanas - 1; w >= 0; w--) {
    final data = hj.subtract(Duration(days: w * 7));
    final concsAte = concs.where((c) => !c.data.isAfter(data)).toList();
    final progAte = progressao.where((r) => !r.data.isAfter(data)).toList();
    final insigAte = diasInsignia.where((d) => !d.isAfter(data)).toSet();
    final escAte = diasEscudoGanho.where((d) => !d.isAfter(data)).toSet();
    pts.add(
      PontoRating(
        data,
        ratingForma(
          concsAte,
          treinos,
          progAte,
          hoje: data,
          diasInsignia: insigAte,
          diasEscudoGanho: escAte,
        ).totalComBonus,
      ),
    );
  }
  return pts;
}

/// Séries do Rating ao longo do tempo, **separadas por componente** (para os
/// gráficos por categoria abaixo do "Geral"). Cada ponto é recalculado só com os
/// dados até aquela semana.
class SeriesRating {
  final List<PontoRating> total; // com bônus
  final List<PontoRating> consistencia; // 0..400
  final List<PontoRating> frequencia; // 0..200
  final List<PontoRating> progressao; // 0..400
  const SeriesRating(
    this.total,
    this.consistencia,
    this.frequencia,
    this.progressao,
  );
}

SeriesRating seriesRating(
  List<Conclusao> concs,
  List<Treino> treinos,
  List<RegistroProgressao> progressao, {
  int semanas = 12,
  DateTime? hoje,
  Set<DateTime> diasInsignia = const {},
  Set<DateTime> diasEscudoGanho = const {},
}) {
  final hj = _dia(hoje ?? DateTime.now());
  final total = <PontoRating>[];
  final cons = <PontoRating>[];
  final freq = <PontoRating>[];
  final prog = <PontoRating>[];
  for (var w = semanas - 1; w >= 0; w--) {
    final data = hj.subtract(Duration(days: w * 7));
    final concsAte = concs.where((c) => !c.data.isAfter(data)).toList();
    final progAte = progressao.where((r) => !r.data.isAfter(data)).toList();
    final insigAte = diasInsignia.where((d) => !d.isAfter(data)).toSet();
    final escAte = diasEscudoGanho.where((d) => !d.isAfter(data)).toSet();
    final rf = ratingForma(
      concsAte,
      treinos,
      progAte,
      hoje: data,
      diasInsignia: insigAte,
      diasEscudoGanho: escAte,
    );
    total.add(PontoRating(data, rf.totalComBonus));
    cons.add(PontoRating(data, rf.consistencia));
    freq.add(PontoRating(data, rf.frequencia));
    prog.add(PontoRating(data, rf.progressao));
  }
  return SeriesRating(total, cons, freq, prog);
}

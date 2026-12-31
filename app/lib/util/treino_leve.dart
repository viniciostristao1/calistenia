import '../models/exercicio.dart';
import '../models/treino.dart';

/// O mesmo treino em versão LEVE (v0.127.0), para o dia de pouca energia: 1 série de
/// cada exercício. O que já é de 1 série cai pela metade (nas repetições ou, se for por
/// tempo, na duração). Mantém id e nome: a conclusão é a do treino de sempre.
Treino treinoLeve(Treino t) {
  final leve = t.copy();
  for (final e in leve.exercicios) {
    _aliviar(e);
  }
  return leve;
}

void _aliviar(Exercicio e) {
  if (e.series > 1) {
    // O descanso que sobra é o da última série: é ele que leva ao próximo exercício.
    e.descansoSeg = e.descansoAposSerie(e.series);
    e.series = 1;
  } else {
    e.descansoSeg = e.descansoAposSerie(1);
    if (e.repeticoes > 1) {
      e.repeticoes = (e.repeticoes / 2).ceil();
    } else {
      e.execucaoSeg = (e.execucaoSeg / 2).ceil();
    }
  }
  e.descansos = null;
}

import 'package:calistenia/models/checkin.dart';
import 'package:calistenia/util/musculos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o nome diz o grupo e o movimento', () {
    const casos = {
      'Flexão arqueiro': (Grupo.peito, Movimento.flexao),
      'Flexão Declinada (42cm) +5,5cm': (Grupo.peito, Movimento.flexao),
      'Flexão PPP': (Grupo.peito, Movimento.flexao),
      'Supino reto com barra': (Grupo.peito, Movimento.flexao),
      'Paralelas': (Grupo.peito, Movimento.paralela),
      'Argola Pronada': (Grupo.costas, Movimento.barra),
      'Barra fixa': (Grupo.costas, Movimento.barra),
      'Remada curvada': (Grupo.costas, Movimento.barra),
      'Elevação lateral': (Grupo.ombro, Movimento.lateral),
      'Dumbbell Clean and Press': (Grupo.ombro, Movimento.desenvolve),
      'Pike push up': (Grupo.ombro, Movimento.desenvolve),
      'Rosca direta com barra': (Grupo.braco, Movimento.rosca),
      'Tríceps na barra': (Grupo.braco, Movimento.triceps),
      'Agachamento com halteres': (Grupo.perna, Movimento.agacha),
      'Afundo': (Grupo.perna, Movimento.agacha),
      'Leg press': (Grupo.perna, Movimento.agacha),
      'Elevação de panturrilha': (Grupo.perna, Movimento.panturrilha),
      'Elevação de quadril': (Grupo.perna, Movimento.ponte),
      'Bike': (Grupo.perna, Movimento.bike),
      'Pular corda': (Grupo.perna, Movimento.corrida),
      'Prancha': (Grupo.abdomen, Movimento.prancha),
      'Elevação de pernas na barra': (Grupo.abdomen, Movimento.abdominal),
      'Alongamento': (null, Movimento.livre),
    };
    casos.forEach((nome, esperado) {
      final t = trabalhoDe(nome);
      expect((t.grupo, t.movimento), esperado, reason: nome);
      expect(t.musculos.isEmpty, esperado.$1 == null, reason: nome);
    });
    expect(trabalhoDe('Argola supinada').argola, isTrue);
    expect(trabalhoDe('Flexão Declinada').elevado, isTrue);
  });

  test('o que a pessoa marca manda no nome', () {
    expect(trabalhoDe('Alongamento', escolhido: Grupo.costas).grupo, Grupo.costas);
    expect(
      trabalhoDe('Flexão', escolhido: Grupo.braco).musculos,
      contains(Musculo.biceps),
    );
    // Marcar o mesmo grupo do nome conserva o movimento certo.
    expect(
      trabalhoDe('Paralelas', escolhido: Grupo.peito).movimento,
      Movimento.paralela,
    );
  });

  test('a barra de um exercício enche até o marco e nunca volta', () {
    expect(marcoVezes(0), (0, 5, 0.0));
    expect(marcoVezes(1), (0, 5, .2));
    expect(marcoVezes(5), (0, 5, 1.0)); // chegou: cheia
    expect(marcoVezes(6), (5, 10, .2));
    expect(marcoVezes(300), (200, 300, 1.0));
    expect(marcoVezes(301), (300, 400, .01));
    expect(marcoVezes(950).$2, 1000);
  });

  test('níveis do corpo só sobem', () {
    expect(nivelDe(0), (0, 0));
    expect(nivelDe(1).$1, 1);
    var antes = (0, 0.0);
    for (var p = 0.0; p < 260; p += .5) {
      final n = nivelDe(p);
      expect(n.$1 + n.$2, greaterThanOrEqualTo(antes.$1 + antes.$2 - 1e-9));
      antes = n;
    }
    expect(antes, (5, 1.0));
  });

  test('o mapa soma dias por músculo e por grupo', () {
    CheckIn c(String e, int dia) =>
        CheckIn(data: DateTime(2026, 12, dia), exercicio: e, corIndex: 0);
    final m = mapaDoCorpo(
      [
        c('Flexão', 1),
        c('Flexão', 2),
        c('Rosca direta', 2),
        c('Coisa nova', 3),
      ],
      escolhas: {'coisa nova': Grupo.costas},
    );
    expect(m.grupos, {Grupo.peito: 2, Grupo.braco: 1, Grupo.costas: 1});
    expect(m.musculos[Musculo.peitoral], 2);
    expect(m.musculos[Musculo.triceps], closeTo(1.2, 1e-9));
  });
}

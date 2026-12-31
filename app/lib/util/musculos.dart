import '../models/checkin.dart';
import '../services/progressao_repository.dart' show GrupoProgressao;

/// **Que músculo cada exercício move** (modo Movimento, v0.128.0). Lógica pura: lê o
/// NOME do exercício. O que o nome não diz, a pessoa escolhe na tela do exercício
/// (`musculos_repository.dart`).

/// Os grupos do mapa do corpo.
enum Grupo {
  peito('Peito'),
  costas('Costas'),
  ombro('Ombro'),
  braco('Braço'),
  perna('Perna'),
  abdomen('Abdômen');

  const Grupo(this.rotulo);
  final String rotulo;
}

/// Partes do desenho do corpo que acendem; [traco] é a chave em `corpo_dados.dart`.
enum Musculo {
  peitoral('chest', Grupo.peito),
  dorsal('upper-back', Grupo.costas),
  trapezio('trapezius', Grupo.costas),
  lombar('lower-back', Grupo.costas),
  ombros('deltoids', Grupo.ombro),
  biceps('biceps', Grupo.braco),
  triceps('triceps', Grupo.braco),
  antebraco('forearm', Grupo.braco),
  quadriceps('quadriceps', Grupo.perna),
  posterior('hamstring', Grupo.perna),
  gluteo('gluteal', Grupo.perna),
  adutores('adductors', Grupo.perna),
  panturrilha('calves', Grupo.perna),
  tibial('tibialis', Grupo.perna),
  abdominal('abs', Grupo.abdomen),
  obliquos('obliques', Grupo.abdomen);

  const Musculo(this.traco, this.grupo);
  final String traco;
  final Grupo grupo;

  /// Só aparecem no corpo visto de costas.
  bool get soDeCostas =>
      this == dorsal || this == lombar || this == gluteo || this == posterior;
}

/// O que o boneco faz.
enum Movimento {
  flexao,
  barra,
  paralela,
  rosca,
  triceps,
  lateral,
  desenvolve,
  agacha,
  ponte,
  panturrilha,
  prancha,
  abdominal,
  bike,
  corrida,
  livre,
}

class Trabalho {
  const Trabalho(
    this.grupo,
    this.movimento,
    this.musculos, {
    this.argola = false,
    this.elevado = false,
  });

  /// Grupo principal; null = o nome não diz (ver [trabalhoDe]).
  final Grupo? grupo;
  final Movimento movimento;

  /// Quanto cada músculo trabalha, de 0 a 1.
  final Map<Musculo, double> musculos;

  /// Pendura em argolas, e não na barra.
  final bool argola;

  /// Flexão com os pés no alto.
  final bool elevado;
}

const _acentos = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c',
};

String _limpo(String s) =>
    s.toLowerCase().split('').map((c) => _acentos[c] ?? c).join();

/// Regras na ordem: a primeira que casa vale. As específicas vêm antes ("elevação de
/// pernas" antes de "elevação", "afundo" antes de "fundo").
final List<(RegExp, Trabalho)> _regras = [
  for (final (r, t) in <(String, Trabalho)>[
    (
      r'mesa flexora|nordic|stiff|\bterra\b|deadlift|bom dia|leg curl',
      const Trabalho(Grupo.perna, Movimento.ponte, {
        Musculo.posterior: 1,
        Musculo.gluteo: .8,
        Musculo.lombar: .6,
      }),
    ),
    (
      r'pular corda|corrida|correr|esteira|caminhada|polichinelo|burpee|cardio|hiit|mountain|escalador',
      const Trabalho(Grupo.perna, Movimento.corrida, {
        Musculo.panturrilha: 1,
        Musculo.quadriceps: .8,
        Musculo.posterior: .5,
      }),
    ),
    (
      r'\bbike\b|bicicleta|ciclismo|pedal|spinning',
      const Trabalho(Grupo.perna, Movimento.bike, {
        Musculo.quadriceps: 1,
        Musculo.posterior: .6,
        Musculo.panturrilha: .6,
        Musculo.gluteo: .5,
      }),
    ),
    (
      r'panturrilha|gemeos|calf',
      const Trabalho(Grupo.perna, Movimento.panturrilha, {
        Musculo.panturrilha: 1,
        Musculo.tibial: .3,
      }),
    ),
    (
      r'agacha|squat|pistol|afundo|avanco|passada|lunge|bulgar|leg ?press|extensora|cadeira|sissy|\bstep\b',
      const Trabalho(Grupo.perna, Movimento.agacha, {
        Musculo.quadriceps: 1,
        Musculo.gluteo: .8,
        Musculo.posterior: .4,
        Musculo.adutores: .4,
      }),
    ),
    (
      r'quadril|\bponte\b|gluteo|hip thrust|\bcoice\b',
      const Trabalho(Grupo.perna, Movimento.ponte, {
        Musculo.gluteo: 1,
        Musculo.posterior: .7,
        Musculo.lombar: .3,
      }),
    ),
    (
      r'front ?lever|back ?lever',
      const Trabalho(Grupo.costas, Movimento.barra, {
        Musculo.dorsal: 1,
        Musculo.abdominal: .8,
        Musculo.biceps: .4,
      }),
    ),
    (
      r'prancha|plank|hollow|l-?sit',
      const Trabalho(Grupo.abdomen, Movimento.prancha, {
        Musculo.abdominal: 1,
        Musculo.obliquos: .7,
        Musculo.ombros: .3,
      }),
    ),
    (
      r'abdomi|crunch|infra|canivete|elevacao d[ae]s? pernas?|leg raise|joelho|obliqu|russian|dragon|toes to bar',
      const Trabalho(Grupo.abdomen, Movimento.abdominal, {
        Musculo.abdominal: 1,
        Musculo.obliquos: .7,
      }),
    ),
    (
      r'paralela|mergulho|\bdips?\b|\bfundos?\b',
      const Trabalho(Grupo.peito, Movimento.paralela, {
        Musculo.peitoral: 1,
        Musculo.triceps: .9,
        Musculo.ombros: .4,
      }),
    ),
    (
      r'pike|parada de mao|handstand|bananeira',
      const Trabalho(Grupo.ombro, Movimento.desenvolve, {
        Musculo.ombros: 1,
        Musculo.triceps: .7,
        Musculo.trapezio: .4,
      }),
    ),
    (
      r'(flexao|flexoes|push).*(declinad|pes? elevad)|declinad',
      const Trabalho(Grupo.peito, Movimento.flexao, {
        Musculo.peitoral: 1,
        Musculo.ombros: .7,
        Musculo.triceps: .5,
      }, elevado: true),
    ),
    (
      r'diamante|fechada',
      const Trabalho(Grupo.peito, Movimento.flexao, {
        Musculo.peitoral: .8,
        Musculo.triceps: 1,
        Musculo.ombros: .4,
      }),
    ),
    (
      r'\bppp\b|planche',
      const Trabalho(Grupo.peito, Movimento.flexao, {
        Musculo.peitoral: 1,
        Musculo.ombros: .9,
        Musculo.triceps: .6,
      }),
    ),
    (
      r'flexao|flexoes|push|apoio|supino|bench|crucifixo(?! inv)|peitoral|peck|\bfly\b',
      const Trabalho(Grupo.peito, Movimento.flexao, {
        Musculo.peitoral: 1,
        Musculo.triceps: .6,
        Musculo.ombros: .5,
      }),
    ),
    (
      r'triceps|testa|frances',
      const Trabalho(Grupo.braco, Movimento.triceps, {
        Musculo.triceps: 1,
        Musculo.ombros: .2,
      }),
    ),
    (
      r'rosca|biceps|curl|martelo|antebraco|punho',
      const Trabalho(Grupo.braco, Movimento.rosca, {
        Musculo.biceps: 1,
        Musculo.antebraco: .5,
      }),
    ),
    (
      r'clean',
      const Trabalho(Grupo.ombro, Movimento.desenvolve, {
        Musculo.ombros: 1,
        Musculo.trapezio: .6,
        Musculo.triceps: .5,
        Musculo.quadriceps: .4,
        Musculo.gluteo: .4,
      }),
    ),
    (
      r'desenvolvimento|militar|press|arnold',
      const Trabalho(Grupo.ombro, Movimento.desenvolve, {
        Musculo.ombros: 1,
        Musculo.triceps: .6,
        Musculo.trapezio: .4,
      }),
    ),
    (
      r'encolhimento|shrug|trapezio',
      const Trabalho(Grupo.costas, Movimento.lateral, {
        Musculo.trapezio: 1,
        Musculo.ombros: .3,
      }),
    ),
    (
      r'lateral|frontal|crucifixo inv|face pull|elevacao|ombro',
      const Trabalho(Grupo.ombro, Movimento.lateral, {
        Musculo.ombros: 1,
        Musculo.trapezio: .4,
      }),
    ),
    (
      r'argolas?.*supinad|supinad.*argola',
      const Trabalho(Grupo.costas, Movimento.barra, {
        Musculo.dorsal: 1,
        Musculo.biceps: .9,
        Musculo.antebraco: .4,
      }, argola: true),
    ),
    (
      r'argola|\brings?\b',
      const Trabalho(Grupo.costas, Movimento.barra, {
        Musculo.dorsal: 1,
        Musculo.biceps: .6,
        Musculo.antebraco: .4,
      }, argola: true),
    ),
    (
      r'supinad|chin',
      const Trabalho(Grupo.costas, Movimento.barra, {
        Musculo.dorsal: 1,
        Musculo.biceps: .9,
        Musculo.antebraco: .4,
      }),
    ),
    (
      r'barra|pull|puxada|remada|australiana|muscle|dorsal|\brow\b|\bcosta',
      const Trabalho(Grupo.costas, Movimento.barra, {
        Musculo.dorsal: 1,
        Musculo.biceps: .6,
        Musculo.antebraco: .4,
        Musculo.trapezio: .4,
      }),
    ),
    (
      r'lombar|superman',
      const Trabalho(Grupo.costas, Movimento.ponte, {
        Musculo.lombar: 1,
        Musculo.gluteo: .5,
      }),
    ),
  ])
    (RegExp(r), t),
];

/// O trabalho de quem a pessoa disse que é do grupo [g].
Trabalho _doGrupo(Grupo g) => switch (g) {
  Grupo.peito => const Trabalho(Grupo.peito, Movimento.flexao, {
    Musculo.peitoral: 1,
    Musculo.triceps: .5,
    Musculo.ombros: .4,
  }),
  Grupo.costas => const Trabalho(Grupo.costas, Movimento.barra, {
    Musculo.dorsal: 1,
    Musculo.biceps: .5,
    Musculo.trapezio: .4,
  }),
  Grupo.ombro => const Trabalho(Grupo.ombro, Movimento.desenvolve, {
    Musculo.ombros: 1,
    Musculo.triceps: .4,
  }),
  Grupo.braco => const Trabalho(Grupo.braco, Movimento.rosca, {
    Musculo.biceps: 1,
    Musculo.triceps: .6,
    Musculo.antebraco: .5,
  }),
  Grupo.perna => const Trabalho(Grupo.perna, Movimento.agacha, {
    Musculo.quadriceps: 1,
    Musculo.gluteo: .7,
    Musculo.posterior: .5,
  }),
  Grupo.abdomen => const Trabalho(Grupo.abdomen, Movimento.abdominal, {
    Musculo.abdominal: 1,
    Musculo.obliquos: .7,
  }),
};

const _semNome = Trabalho(null, Movimento.livre, {});

final _cache = <String, Trabalho>{};

/// Os músculos e o movimento do exercício [nome]. [escolhido] é o grupo que a pessoa
/// marcou à mão: ele manda no nome quando os dois discordam.
Trabalho trabalhoDe(String nome, {Grupo? escolhido}) {
  final lido = _cache.putIfAbsent(nome, () {
    final n = _limpo(nome);
    for (final (r, t) in _regras) {
      if (r.hasMatch(n)) return t;
    }
    return _semNome;
  });
  if (escolhido == null || escolhido == lido.grupo) return lido;
  return _doGrupo(escolhido);
}

/// Chave de um exercício (o histórico liga pelo nome).
String chaveNome(String nome) => nome.trim().toLowerCase();

/// Em quantos dias cada exercício já foi feito.
Map<String, int> vezesPorExercicio(Iterable<CheckIn> checkins) {
  final m = <String, int>{};
  for (final c in checkins) {
    final k = chaveNome(c.exercicio);
    m[k] = (m[k] ?? 0) + 1;
  }
  return m;
}

/// Marcos do contador de um exercício (a barra enche até o próximo).
const List<int> kMarcosVezes = [0, 5, 10, 20, 35, 50, 75, 100, 150, 200, 300];

/// (marco anterior, próximo marco, quanto da barra está cheia). Quem acabou de chegar
/// a um marco vê a barra CHEIA; ela recomeça no dia seguinte. Depois do último marco,
/// um novo a cada 100.
(int, int, double) marcoVezes(int n) {
  if (n <= 0) return (0, kMarcosVezes[1], 0);
  var de = 0, ate = kMarcosVezes[1];
  for (var i = 1; n > ate; i++) {
    de = ate;
    ate = i + 1 < kMarcosVezes.length ? kMarcosVezes[i + 1] : ate + 100;
  }
  return (de, ate, (n - de) / (ate - de));
}

/// Níveis do corpo: quantos pontos (dias × quanto o músculo trabalha) abrem cada um.
/// Só somam, nunca caem.
const List<double> _pisos = [0, 8, 35, 90, 200];

/// Nível de 0 (nunca treinou) a 5, com a fração do caminho até o próximo.
(int, double) nivelDe(double pontos) {
  if (pontos <= 0) return (0, 0);
  for (var i = _pisos.length - 1; i >= 0; i--) {
    if (pontos >= _pisos[i]) {
      if (i == _pisos.length - 1) return (5, 1);
      return (i + 1, (pontos - _pisos[i]) / (_pisos[i + 1] - _pisos[i]));
    }
  }
  return (0, 0);
}

/// O retrato do corpo a partir dos check-ins.
class MapaCorpo {
  const MapaCorpo(this.musculos, this.grupos);

  /// Pontos de cada músculo.
  final Map<Musculo, double> musculos;

  /// Dias × exercícios de cada grupo (só o principal de cada exercício).
  final Map<Grupo, double> grupos;
}

MapaCorpo mapaDoCorpo(
  Iterable<CheckIn> checkins, {
  Map<String, Grupo> escolhas = const {},
}) {
  final musculos = <Musculo, double>{};
  final grupos = <Grupo, double>{};
  for (final MapEntry(key: nome, value: n) in vezesPorExercicio(
    checkins,
  ).entries) {
    final t = trabalhoDe(nome, escolhido: escolhas[nome]);
    final g = t.grupo;
    if (g == null) continue;
    grupos[g] = (grupos[g] ?? 0) + n;
    t.musculos.forEach((m, peso) {
      musculos[m] = (musculos[m] ?? 0) + n * peso;
    });
  }
  return MapaCorpo(musculos, grupos);
}

/// O quanto um exercício evoluiu, do primeiro registro ao último.
class Evolucao {
  const Evolucao({
    required this.repsAntes,
    required this.repsHoje,
    this.kgAntes = 0,
    this.kgHoje = 0,
  });

  factory Evolucao.de(GrupoProgressao g) => Evolucao(
    repsAntes: g.primeiro,
    repsHoje: g.ultimo,
    kgAntes: g.primeiroPeso,
    kgHoje: g.ultimoPeso,
  );

  final int repsAntes, repsHoje;
  final double kgAntes, kgHoje;

  int get reps => repsHoje - repsAntes;
  double get kg => kgHoje - kgAntes;
  bool get subiu => reps > 0 || kg > 0;
}

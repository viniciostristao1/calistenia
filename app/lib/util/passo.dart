import '../models/exercicio.dart';
import '../models/registro_progressao.dart';
import '../models/treino.dart';
import 'format.dart';
import 'musculos.dart';

/// **Um degrau por vez** (Coach do modo Movimento): um exercício, um passo a mais. O passo
/// combinado entra só no treino do dia; conseguindo, vira o plano. Não conseguindo, o
/// plano segue como estava. Lógica pura, sem tela.

/// Quantas moedas vale um passo vencido.
const int kMoedasPasso = 5;

/// As saídas para subir um degrau (e sair do platô).
enum Saida {
  rep('+1 rep'),
  lento('mais lento'),
  carga('+1 kg'),
  tempo('mais tempo');

  const Saida(this.rotulo);
  final String rotulo;
}

/// O que faz sentido para [e]: por repetição, por tempo (prancha) ou sem cronômetro.
List<Saida> saidasDe(Exercicio e) => [
  if (e.execucaoSeg > 0)
    if (e.repeticoes > 1) ...[Saida.rep, Saida.lento] else Saida.tempo,
  Saida.carga,
];

/// Por onde começar. Já com muitas repetições, mais uma rende pouco: melhor pesar mais
/// ou, sem carga, descer mais devagar.
Saida saidaSugerida(Exercicio e) {
  final s = saidasDe(e);
  if (e.repeticoes >= 20 && s.contains(Saida.lento)) {
    return e.pesoKg > 0 ? Saida.carga : Saida.lento;
  }
  return s.first;
}

/// Quanto o tempo de uma série cresce: 5 s na prancha, 1 min na bicicleta.
int _maisTempo(int segundos) => segundos >= 300 ? 60 : 5;

/// Um passo combinado: o exercício, a saída e o plano de onde ele parte.
class Passo {
  const Passo({
    required this.nome,
    required this.saida,
    required this.reps,
    required this.segundos,
    required this.peso,
  });

  Passo.de(Exercicio e, this.saida)
    : nome = e.nome.trim(),
      reps = e.repeticoes,
      segundos = e.execucaoSeg,
      peso = e.pesoKg;

  final String nome;
  final Saida saida;
  final int reps, segundos;
  final double peso;

  /// O número da saída hoje e com o passo dado.
  num get atual => switch (saida) {
    Saida.rep => reps,
    Saida.lento || Saida.tempo => segundos,
    Saida.carga => peso,
  };
  num get proximo => switch (saida) {
    Saida.rep || Saida.lento || Saida.carga => atual + 1,
    Saida.tempo => segundos + _maisTempo(segundos),
  };

  /// "13", "4s" ou "11kg".
  String numero(num v) => switch (saida) {
    Saida.rep => '$v',
    Saida.lento || Saida.tempo => fmtSeg(v.toInt()),
    Saida.carga => v == 0 ? 'corpo' : fmtPeso(v.toDouble()),
  };

  String get explica => switch (saida) {
    Saida.rep => '1 repetição a mais',
    Saida.lento => '1 segundo a mais em cada',
    Saida.carga => '1 kg a mais',
    Saida.tempo =>
      proximo - atual == 60
          ? '1 minuto a mais'
          : '${proximo - atual} segundos a mais',
  };

  /// [e] ainda está no plano de onde o passo parte? (Editou o treino: não serve mais.)
  bool serve(Exercicio e) =>
      chaveNome(e.nome) == chaveNome(nome) &&
      e.repeticoes == reps &&
      e.execucaoSeg == segundos &&
      e.pesoKg == peso;

  /// [e] já está com o passo dado?
  bool dado(Exercicio e) => serve(e.copy().._valor(this, atual));

  bool cabeEm(Treino t) => t.exercicios.any(serve);

  Treino aplicar(Treino t) => _trocar(t, serve, proximo);

  /// O caminho de volta: não deu, o plano é o de antes.
  Treino voltar(Treino t) => _trocar(t, dado, atual);

  Treino _trocar(Treino t, bool Function(Exercicio) qual, num valor) {
    final novo = t.copy();
    for (final e in novo.exercicios) {
      if (qual(e)) e._valor(this, valor);
    }
    return novo;
  }

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'saida': saida.name,
    'reps': reps,
    'segundos': segundos,
    'peso': peso,
  };

  static Passo? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final saida = Saida.values.asNameMap()[j['saida']];
    if (saida == null) return null;
    return Passo(
      nome: (j['nome'] ?? '') as String,
      saida: saida,
      reps: (j['reps'] ?? 0) as int,
      segundos: (j['segundos'] ?? 0) as int,
      peso: ((j['peso'] ?? 0) as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Passo &&
      other.nome == nome &&
      other.saida == saida &&
      other.reps == reps &&
      other.segundos == segundos &&
      other.peso == peso;

  @override
  int get hashCode => Object.hash(nome, saida, reps, segundos, peso);
}

extension on Exercicio {
  void _valor(Passo p, num v) {
    switch (p.saida) {
      case Saida.rep:
        repeticoes = v.toInt();
      case Saida.lento || Saida.tempo:
        execucaoSeg = v.toInt();
      case Saida.carga:
        pesoKg = v.toDouble();
    }
  }
}

/// Os degraus já subidos até o de hoje, do mais baixo ao mais alto (no máximo 3). Só o
/// que está registrado: nas repetições, com a mesma carga de agora. Tempo não tem
/// histórico.
List<num> degrausAntes(Passo p, List<RegistroProgressao> registros) {
  final meus = registros.where(
    (r) => chaveNome(r.exercicio) == chaveNome(p.nome),
  );
  final valores = <num>{
    ...switch (p.saida) {
      Saida.rep => meus.where((r) => r.peso == p.peso).map((r) => r.valor),
      Saida.carga => meus.map((r) => r.peso).where((v) => v > 0),
      Saida.lento || Saida.tempo => const <num>[],
    },
  }.where((v) => v > 0 && v < p.atual).toList()..sort();
  return valores.sublist(valores.length > 3 ? valores.length - 3 : 0);
}

/// Um exercício do plano e em quantos dias ele volta (0 = hoje; null = sem dia marcado).
typedef Candidato = ({Treino treino, Exercicio exercicio, int? em});

/// Os exercícios que podem subir um degrau: primeiro os que vêm antes na semana e, no
/// mesmo dia, o que está há mais tempo sem recorde. Um nome só aparece uma vez.
List<Candidato> candidatos(
  List<Treino> treinos,
  List<RegistroProgressao> registros, {
  required int hoje,
  Set<String> feitosHoje = const {},
}) {
  final ultimo = <String, DateTime>{};
  for (final r in registros) {
    final k = chaveNome(r.exercicio);
    if (ultimo[k]?.isAfter(r.data) ?? false) continue;
    ultimo[k] = r.data;
  }
  const nunca = 99;
  final melhores = <String, Candidato>{};
  for (final t in treinos) {
    for (final e in t.exercicios) {
      final k = chaveNome(e.nome);
      if (k.isEmpty) continue;
      int? em;
      for (final d in t.dias) {
        var n = (d - hoje) % 7;
        if (n == 0 && feitosHoje.contains(k)) n = 7;
        if (em == null || n < em) em = n;
      }
      final ja = melhores[k];
      if (ja != null && (ja.em ?? nunca) <= (em ?? nunca)) continue;
      melhores[k] = (treino: t, exercicio: e, em: em);
    }
  }
  final epoca = DateTime(2000);
  return melhores.values.toList()..sort((a, b) {
    final dia = (a.em ?? nunca).compareTo(b.em ?? nunca);
    if (dia != 0) return dia;
    return (ultimo[chaveNome(a.exercicio.nome)] ?? epoca).compareTo(
      ultimo[chaveNome(b.exercicio.nome)] ?? epoca,
    );
  });
}

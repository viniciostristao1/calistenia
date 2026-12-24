import 'package:flutter/material.dart';

/// Tema visual do app, só dois (escolha do dono, 24/12/2026): Âmbar (escuro, azul-noite
/// com dourado) e Colheita (claro, creme com laranja). Escolhido nas configurações.
enum TemaApp { ambar, colheita }

/// Uma paleta completa (tokens de cor de um tema). Fundo, superfícies e sombras
/// mudam por tema — por isso `AppColors` os expõe como getters que leem a
/// paleta atual (definida por [AppColors.aplicarTema]).
class Paleta {
  final Color bg, surface, surface2, line, lineStrong, text, dim, dim2;
  final Color accent, onAccent;
  final Color neuHi,
      neuLo; // sombras neumórficas: luz (topo-esq) / escuro (base-dir)
  final Brightness brilho;
  const Paleta({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.lineStrong,
    required this.text,
    required this.dim,
    required this.dim2,
    required this.accent,
    required this.onAccent,
    required this.neuHi,
    required this.neuLo,
    required this.brilho,
  });
}

/// Paleta do app. Cores de FASE (prep/exec/rest) e a paleta de exercícios são
/// semânticas e constantes; fundo/superfície/texto/sombra vêm da [Paleta] atual.
abstract final class AppColors {
  // ---- tokens dependentes de tema (getters lêem a paleta atual) ----
  static Paleta _pal = _palDe(TemaApp.ambar);

  /// Troca a paleta atual (chamado em `buildAppTheme`, a cada (re)build do tema).
  static void aplicarTema(TemaApp t) => _pal = _palDe(t);

  static Color get bg => _pal.bg;
  static Color get surface => _pal.surface;
  /// Cartão das telas com desenho no fundo (`FundoTela`): deixa passar um pouco dele.
  static Color get cartao => surface.withValues(alpha: .9);
  static Color get surface2 => _pal.surface2;
  static Color get line => _pal.line;
  static Color get lineStrong => _pal.lineStrong;
  static Color get text => _pal.text;
  static Color get dim => _pal.dim;
  static Color get dim2 => _pal.dim2;
  static Color get neuHi => _pal.neuHi;
  static Color get neuLo => _pal.neuLo;
  static Brightness get brilho => _pal.brilho;

  /// Letra dos títulos: serifa no Colheita; no Âmbar, a do sistema (nulo).
  static String? get fonteTitulo =>
      brilho == Brightness.light ? 'Fraunces' : null;

  // ---- accent (marca/ação) e fundo por tema (p/ preview no seletor) ----
  static Color accentDoTema(TemaApp t) => _palDe(t).accent;
  static Color onAccentDoTema(TemaApp t) => _palDe(t).onAccent;
  static Color fundoDoTema(TemaApp t) => _palDe(t).bg;

  // Constantes de accent (referência/compat).
  static const accentAmbar = Color(0xFFF5A524);
  static const onAccentAmbar = Color(0xFF231402);

  // ---- cores semânticas das fases do cronômetro (constantes) ----
  static const prep = Color(0xFF5DE0A0); // preparação (verde claro)
  static const exec = Color(0xFFFF9538); // execução (laranja)
  static const rest = Color(0xFF5B9CFF); // descanso (azul claro)
  static const onFase = Color(0xFF06111F); // texto sobre cor de fase clara
  static const danger = Color(0xFFFF6B6B);

  /// A mesma cor, escura o bastante para ser LETRA no tema claro (as cores de fase,
  /// de estrela e de escudo são claras e somem no branco). No escuro não muda.
  static Color legivel(Color c) {
    if (brilho == Brightness.dark) return c;
    var h = HSLColor.fromColor(c);
    while (h.lightness > .1 && h.toColor().computeLuminance() > .165) {
      h = h.withLightness(h.lightness - .02);
    }
    return h.toColor();
  }

  /// Amarelo fixo das INSÍGNIAS (estrela) — não muda com o tema (a estrela é
  /// sempre amarela, por definição do usuário).
  static const estrela = Color(0xFFFFC93C);

  /// Ciano fixo do ESCUDO (troféu raro) — distinto da estrela (âmbar) e das
  /// cores de fase; não muda com o tema.
  static const escudo = Color(0xFF34D1C9);

  /// 10 cores para marcar exercícios (o "pontinho" antes do nome).
  static const paletaExercicio = <Color>[
    Color(0xFF5B9CFF),
    Color(0xFF31C971),
    Color(0xFFF5A524),
    Color(0xFFFF6B6B),
    Color(0xFFB88BFF),
    Color(0xFF3DD6D0),
    Color(0xFFFF8FB0),
    Color(0xFFFF9538),
    Color(0xFF9CCC65),
    Color(0xFFC0C7D2),
  ];

  static Color corExercicio(int i) =>
      paletaExercicio[i % paletaExercicio.length];

  // ---- as 2 paletas ----
  static Paleta _palDe(TemaApp t) => switch (t) {
    TemaApp.ambar => _ambar,
    TemaApp.colheita => _colheita,
  };

  static const Paleta _ambar = Paleta(
    bg: Color(0xFF0A0F1C),
    surface: Color(0xFF121A2E),
    surface2: Color(0xFF1B2540),
    line: Color(0x14FFFFFF),
    lineStrong: Color(0x26FFFFFF),
    text: Color(0xFFEAF0FB),
    dim: Color(0xFF8A96AE),
    dim2: Color(0xFF56607A),
    accent: accentAmbar,
    onAccent: onAccentAmbar,
    neuHi: Color(0xFF141D33),
    neuLo: Color(0xFF05080A),
    brilho: Brightness.dark,
  );

  /// Mesmas cores do Colheita dos outros apps. O laranja é mais fechado que o da
  /// marca (#FA5D00) porque aqui ele também é cor de TEXTO sobre branco.
  static const Paleta _colheita = Paleta(
    bg: Color(0xFFFFF8F1),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF3E6D6),
    line: Color(0xFFEFE3D4),
    lineStrong: Color(0xFFDCCBB6),
    text: Color(0xFF1D1E1C),
    dim: Color(0xFF615F5C),
    dim2: Color(0xFFA39A8F),
    accent: Color(0xFFCC4A00),
    onAccent: Color(0xFFFFFFFF),
    neuHi: Color(0xFFFFFFFF),
    neuLo: Color(0xFFE3D6C5),
    brilho: Brightness.light,
  );
}

/// Cor de destaque atual, lida via Theme — widgets que a usam rebuildam na hora
/// quando o tema muda.
extension AccentContext on BuildContext {
  Color get accent => Theme.of(this).colorScheme.primary;
  Color get onAccent => Theme.of(this).colorScheme.onPrimary;
}

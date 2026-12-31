# Layout do Cronômetro (referência canônica)

Anatomia e **valores atuais** da tela do player (`app/lib/features/player/player_screen.dart` e `anel.dart`).
Quando o usuário pedir "aumenta/diminui/mais espaço", **consultar e atualizar aqui**.

> Fonte de verdade = o código. Última sync: **2026-12-22 (v0.125.0)**. O layout anterior (tarjas de nome e contador,
> anel 292) está no histórico do git, antes da v0.125.0.

## Ordem dos elementos (topo → base)

| # | Elemento | Onde | Valor atual |
|---|----------|------|-------------|
| 1 | ✕ + nome do treino + "termina HH:MM" | `_barraTopo` | nome 16 w600; previsão 14 fraca (anda ao pausar ou voltar) |
| 2 | Uma barra por exercício, do tamanho do tempo dele | `_progressoGeral` | altura 6, vão 5, cor de destaque |
| 3 | "Exercício X de N" e "faltam mm:ss" | `_progressoGeral` | 13 fraca; com 1 exercício só, some o "X de N" |
| 4 | Nome do exercício | `_nomeESerie` | 32 w800, uma linha (encolhe se longo) |
| 5 | "Série S de T · Lado L de 2" | `_nomeESerie` | 17 w600 fraca; sem série, linha vazia da mesma altura |
| 6 | Anel + miolo | `_anel` | ocupa o que sobra, até **322** |
| 7 | "A seguir: …" com ícone na cor da próxima fase | `_legendaProxima` | 16 fraca |
| 8 | ⏮ · pausa · ⏭ | `_controles` | centro 46 em bloco de raio 32 (destaque); lados 30, raio 22 (`surface2`) |

Carimbo "Série X/Y ✓" ao fechar a série: 76 abaixo da barra de status, 1,6 s.

## Miolo do anel (desenhado em 322 e encolhido junto)

| Elemento | Valor |
|---|---|
| Traço do anel | 16 (`AnelPainter`), na cor da fase |
| Rótulo da fase | 16 w800, espaçamento 1,5, cor da fase (no tema claro sem foto, cor do texto) |
| Número | **200** w800, `height 0.82`, `FittedBox` de largura 254 |
| Texto de baixo | 22: "4 de 8 reps" / "Prepare-se" / "Recupere" / "Vai!" |

⚠️ `height 0.82`: com 1.0 a folga da fonte empurra o rótulo e o texto de baixo para cima do anel.

## Regras que não mudam com o layout

- **Anel:** execução com repetições = um arco por repetição, que **enche** (concluídas cheias + a atual em andamento).
  Preparação, descanso e exercício por tempo = anel único que **esvazia**.
- **Repetições CONCLUÍDAS** (`f.rep - 1`): começa em 0 e vai a N-1; a última fecha a série.
- **"A seguir" = próxima ETAPA** (`proximaEtapaIdx`): pula as repetições que faltam da série e mostra o descanso.
- **Foto de fundo:** escurecida em 55%; por cima dela, texto branco em qualquer tema. Sem foto, vale o texto do tema.
- **Cores das fases** (`AppColors`): preparação `#5DE0A0`, execução `#FF9538`, descanso `#5B9CFF`.

## Fim do treino (v0.127.0)

`_telaDegrau` usa `TelaSubida` (`features/subida/tela_subida.dart`): "+1", a escada com a pessoa subindo, o cartão do baú e
"Continuar", que toca a fila de prêmios. No 2º treino do dia, sem "+1". Com a gamificação desligada, `_telaSimples`.

## Desempenho

- **Anel fluido:** `Timer` de 100 ms com `setState` a cada tick. Atualizar só por segundo deixou o anel aos saltos
  (v0.35, revertido na v0.37); o travamento da época era do áudio.
- **Áudio:** players pré-carregados uma vez; cada som é `stop()+resume()` (`_replay`), nunca `play(AssetSource)`.
- **Minimizado (v0.109.0):** não pausa; um serviço em primeiro plano (`treino_foreground_service.dart`) mantém a contagem e
  atualiza a notificação uma vez por segundo.

## Ajustes mais pedidos

- **Número** → 200 (junto com `height` e a largura 254). **Nome** → 32. **Repetições** → 22. **Anel** → 322.
- **Fotos de fundo** → `fundosDisponiveis` em `util/fundos.dart`.

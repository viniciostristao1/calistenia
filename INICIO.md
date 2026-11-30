# Calis Timer — INÍCIO (estado atual + mapa + glossário)

> Regras fixas e fluxo de trabalho: **`AGENTS.md`** (ler antes deste).
> Como publicar/desfazer: **`OPERACAO.md`**. Histórico antigo: `_arquivo/INICIO_ate_2026-11-30.md`.

## ⭐ Estado atual (2026-11-30)
- **Versão publicada:** v0.121.0 (+180). Canal único = APK do GitHub Releases (link fixo "latest").
- **Fase:** uso real pelo usuário → iterar pelo feedback. **Play Store: PARADA** (decisão
  2026-11-30; material pronto em `LANCAMENTO.md`).
- **Últimos blocos:** Drive automático `treinos.md` com plano semanal e medidas (v0.112–0.115),
  medidas em cartões (v0.116), navegação flutuante em pílula (v0.118–0.120), Config em lista
  agrupada (v0.121).
- **Pendências abertas:** `PENDENCIAS.md`. **Decisões tomadas:** `DECISOES.md`.

## O que o app é
App Flutter de **cronômetros de treino de calistenia**. O usuário monta treinos por dia da
semana; ao iniciar, o app roda `preparação → [execução × repetições → descanso] × séries`
para cada exercício, com som, vibração e tela ligada. Em volta disso: check-in de presença,
progressão (recordes), gamificação (sequência, medalhas, troféus, insígnias, escudos, rating,
moedas, cards), medidas do corpo, notas, lembretes e resumo para a Muse.

**Princípios:** (1) dados **locais primeiro** — tudo funciona sem conta; login Google é
opcional e liga sincronização (Firestore) + resumo no Drive; (2) tudo editável; (3) abrir e
treinar em poucos toques.

## Mapa do repositório
| Caminho | Para que serve |
|---|---|
| `AGENTS.md` | Regras fixas (ler 1º) |
| `INICIO.md` | Este arquivo: estado, mapa, glossário |
| `OPERACAO.md` | Testar, publicar, conferir, rollback, segredos |
| `CONTRATO_MUSE.md` | Formato do `treinos.md` (Drive) e campos do Firestore que a Muse lê |
| `PENDENCIAS.md` / `DECISOES.md` | O que falta / o que foi decidido (com data) |
| `APRENDIZADOS.md` | Diário técnico (topo = mais recente). Antes de out/2026: `_arquivo/APRENDIZADOS_2026-07a09.md` |
| `ATUALIZACOES.md` | Changelog para o usuário (o que mudou / o que re-testar) |
| `IDEIAS.md` | Ideias futuras e status de cada uma |
| `LAYOUT_CRONOMETRO.md` | Valores canônicos da tela do cronômetro (consultar antes de mexer) |
| `ANIMACOES.md` | Camada `fx/` (efeitos/recompensas) + Laboratório |
| `FIREBASE.md` | Configuração Firebase, Firestore, Drive e Crashlytics |
| `LANCAMENTO.md` + `store/` | Pacote da Play Store (PARADO) |
| `.github/workflows/` | `build-apk.yml` (a cada push em `app/**`), `build-aab.yml` (manual, Play) |
| `docs/` | **GitHub Pages** (`viniciostristao1.github.io/calistenia/`): página de ideias de layout. Não mover |
| `firestore.rules` | Regras do Firestore (cada usuário só lê/grava `users/{uid}`) |
| `tools/logo_para_icone.py` | Gera os PNGs do ícone/logo a partir da arte (venv `tools_venv/`, fora do git) |
| `_arquivo/` | Arquivo morto (ver `_arquivo/README.md`). Nada aqui é usado pelo app |
| `app/` | O app Flutter |

### `app/lib/`
| Pasta | Conteúdo |
|---|---|
| `features/` | Telas: `home` (Treinos), `checkin`, `progressao` (Evolução/Rating/Cards/Resumo), `player` (cronômetro), `treino` (editores), `config`, `root` (navegação), `cards`, `lab` (Laboratório, só com `LAB=true`) |
| `services/` | Repositórios (`*_repository.dart`, um por store do `shared_preferences`), `sync_service` (Firestore), `drive_resumo_service` (`treinos.md`), `resumo_claude_service` (texto da Muse), `backup_service` (.json), `lembretes_service`, `treino_foreground_service` |
| `models/` | Treino, Exercício, Fase (linha do tempo), CheckIn, Conclusão, RegistroProgressao, Medida, Nota, Conquista, Insígnia, Escudo |
| `util/` | Lógica pura: `gamificacao`, `insignias`, `extrato_rating`, `treinador`, formatação, `versao.dart` (**kVersao**), `flags.dart` (**LAB**) |
| `fx/` | Animações e recompensas (ver `ANIMACOES.md`) |
| `l10n/strings.dart` | Textos pt/en/es (muita UI recente ainda é só PT) |
| `theme/` | Cores (`AppColors`, âmbar padrão) e tema escuro |
| `widgets/` | Componentes compartilhados (barra de navegação, blocos de medidas/notas) |

`app/test/` = testes (`flutter test`); `app/test/fixtures/treinos_md_contrato.md` = referência do contrato.

## Onde ficam os dados do usuário
- **No celular** (`shared_preferences`, chaves `*_v1`): treinos, check-ins, progressão,
  conclusões, conquistas, insígnias, escudos, notas, medidas, arquivados + preferências.
- **Cópias:** Firestore `users/{uid}` (se logado; união por id no 1º sync, depois o mais
  recente vence) · Backup automático do Android (manifest) · Backup manual `.json`
  (Config → Dados).
- **Atualizar por cima:** nada se perde (assinatura fixa). **Desinstalar:** apaga o local;
  volta pelo Firestore (precisa login) e/ou backup do Android (pode trazer estado antigo).
  Moedas não sincronizam.

## Glossário
| Termo | Significado |
|---|---|
| **Treino** | Conjunto de exercícios com nome e dias da semana |
| **Exercício** | Item do treino: séries, repetições, tempos (prep/execução/descanso), peso, cor |
| **Série / repetição** | Rodadas / movimentos por rodada. Execução = tempo de UMA repetição |
| **Isométrico / longo** | Exercício por tempo (`repetições 1`, execução = duração) |
| **Fase / etapa** | Preparação, execução ou descanso na linha do tempo do player |
| **Check-in** | "Fiz este exercício hoje" (presença, por exercício; automático no player) |
| **Conclusão** | "Terminei o treino" no fim do player: **completo** ou **tentativa** |
| **Dia treinado** | Dia com check-in OU conclusão |
| **Sequência** | Dias treinados seguidos (com "orçamento de falhas") |
| **Progressão / recorde** | Melhor marca (reps × carga) por exercício |
| **Arquivado** | Exercício aposentado: sai dos treinos, mantém o histórico |
| **Conquista** | Medalha/troféu por sequência (prata/ouro) |
| **Insígnia** | Estrela mensal: até 7 dias sorteados, revelada ao concluir |
| **Escudo** | Troféu raro: cobre uma falha na sequência |
| **Rating** | Nota 0–1000 de forma/consistência |
| **Moedas / cards** | Moedas por marcos de sequência; compram cards motivacionais |
| **Lab** | Laboratório de Animações (ferramenta de dev, só no APK de teste) |
| **Muse** | A IA do usuário que lê o `treinos.md` e o Firestore (ver `CONTRATO_MUSE.md`) |

## Técnico
- Flutter **3.44.7** / Dart **3.12.2** em `/root/flutter`. Riverpod, shared_preferences,
  Firebase (auth, firestore, crashlytics), googleapis (Drive), audioplayers,
  flutter_local_notifications, flutter_foreground_task.
- Pacote `com.vinyapps.calistenia` (**nunca mudar**), nome visível "Calis Timer", `minSdk` 23.
- Repo `viniciostristao1/calistenia` **PÚBLICO**, commit direto na `main`.
- VPS fraca e sem tela: build só na nuvem; aqui só `analyze`/`test`.

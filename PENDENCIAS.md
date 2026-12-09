# PENDÊNCIAS — o que está aberto

Lista viva. Ao resolver: mover a linha para "Resolvidas" com a versão. Ideias de produto
(sem compromisso) ficam no `IDEIAS.md`; aqui só o que já se sabe que precisa ser feito ou decidido.

## 🐞 Bugs / riscos conhecidos (código — precisa de OK para mexer)
| # | O quê | Impacto | Onde |
|---|---|---|---|
| P1 | **`treinos.md` duplicado após reinstalar/limpar dados.** O id do arquivo vive só nas preferências (`drive_resumo_fileid_v1`); sem ele o app cria outro `treinos.md` na pasta. `acharArquivoId` existe mas nunca é chamado. O backup `.json` não leva as chaves `drive_resumo_*` | A Muse pode ler o arquivo velho. ⚠️ Corrigir não muda o formato, mas mexe no serviço do contrato → avisar | `app/lib/services/drive_resumo_service.dart` (`_enviarPendente`, `_regravarComMedidas`) |
| P2 | Recusar a permissão do Drive desliga o resumo **para sempre e sem aviso** (`drive_resumo_recusado_v1`); não há botão para reativar | Resumo para de ir ao Drive sem o usuário saber | `drive_resumo_service.dart` `_token` |
| P3 | Muse do Taskix falha **em silêncio** se um campo do Firestore mudar (`calis_resumo.py` devolve `''`) | Coach sem dados, sem erro | `CONTRATO_MUSE.md` §2 |
| P4 | 4 avisos "info" do `flutter analyze` (2× `withOpacity` obsoleto e 1× `if` sem chaves em `checkin_screen.dart`; comentário com `<>` em `util/extrato_rating.dart`) | Nenhum hoje; o CI ignora infos | `flutter analyze` |
| P5 | Código morto: `acharArquivoId` (ver P1); `somarTotais`/`trocarFlagTotais` públicos duplicam os privados `_somarComControle`/`_trocarFlag` | Confusão ao ler | `drive_resumo_service.dart` |
| P7 | **A união da 1ª leitura do sync não sobe na hora.** Ao abrir o app logado, o 1º snapshot une aparelho + nuvem, mas `_ultimoSync` recebe o estado JÁ unido antes do `_push`, que compara consigo mesmo e não envia (achado na revisão de 2026-12-09). A união só sobe na próxima mudança local; se antes disso chegar um snapshot novo do servidor ("nuvem manda"), o que só existia no aparelho é sobrescrito. Correção provável: igualar `_ultimoSync` ao estado REMOTO antes do `_push` (1 linha). Mas isso faz um item apagado em outro aparelho voltar mais rápido (a união é "não perder"), então pede ciclo próprio | Raro com 1 aparelho; pode perder item que só existia no aparelho | `app/lib/services/sync_service.dart` (`_onRemote`, 1º snapshot) |

## 📌 Produto (decidir com o usuário)
| # | O quê | Fonte |
|---|---|---|
| D1 | **Play Store** — PARADA (2026-11-30). Quando retomar: o link `latest/download/app-release.aab` do `LANCAMENTO.md` está quebrado (o AAB só existe no release v0.84.0; rodar `build-aab.yml` de novo) | `LANCAMENTO.md` |
| D2 | **i18n**: muita UI recente só em PT (player, check-in, cards, treinador). Só precisa antes de divulgar EN/ES | `LANCAMENTO.md` (topo) |
| D3 | **Premium** (desbloqueio único) — depende da Play Store (Billing) | `IDEIAS.md` |
| D4 | Itens `[A FAZER]`/`[EM DISCUSSÃO]` do `IDEIAS.md` § Curto prazo (duplicar treino/exercício, +10s na fase, descanso entre exercícios). Alguns podem já estar feitos — revisar com o usuário | `IDEIAS.md` |
| D5 | `ANIMACOES.md` Fase 5: o plug nos momentos reais foi feito (v0.80.0); a parte "extrair as animações que vivem no `player_screen.dart` para `fx/`" não tem registro de conclusão | `ANIMACOES.md` |
| D8 | **Pular um exercício inteiro só hoje, num toque** (resto do antigo D6). Hoje o ⏭ do player avança fase a fase. A pausa longa (lesão, falta de equipamento) já é o arquivar com motivo e volta exata (v0.122.0) | 2026-12-09 (revisão do arquivamento) |

## 🗂️ Estrutura
| # | O quê |
|---|---|
| E1 | `_arquivo/` — o usuário decide depois o que apagar de vez. **Não apagar `_arquivo/arte_fontes/`**: `tools/logo_para_icone.py` usa a fonte do logo de lá |
| E3 | Dependências: o `pub get` aponta versões maiores (ex.: `package_info_plus` 9 → 10). Não avaliado; revisar com `flutter pub outdated` num ciclo próprio (atualização major pode quebrar build) |
| E2 | `ATUALIZACOES.md` (~90 KB) pode ser dividido por trimestre como o `APRENDIZADOS.md`, se crescer muito |
| E4 | Skill nova `preview-tela-calis` (sugerida em 2026-12-09, ainda sem OK): renderiza uma tela em PNG num teste headless e lê a imagem, para conferir o layout antes de publicar (a VPS não tem tela). Frase do usuário para fazer: "pode criar a skill de preview" |

## ✅ Resolvidas
- 2026-12-09 — v0.122.0 (revisão das v0.121.2/0.121.3): **D6** arquivar virou pausa reversível: motivo opcional e data, e desarquivar devolve o exercício a TODOS os treinos de origem, na mesma posição e com a mesma configuração (sem mexer na Muse). Corrigidos: a união do sync descartava arquivados antigos só com o nome (bug da v0.121.3); o editor não devolvia arquivado sem configuração; a Progressão podia perder a configuração e desarquivava antes de salvar (v0.121.2); "0 exercícios" no layout compacto da home (D7 tinha ficado pela metade); arquivar exercício **sem nome** apagava todos os sem nome (pré-existente); nome arquivado que também está num treino aparecia como "Arquivado". Testes: `arquivados_test.dart` (34) + `arquivar_dialog_test.dart` (4).
- 2026-12-09 — v0.121.3: **P6** arquivados sincronizam com a conta (campo `arquivados` no `users/{uid}`, união por nome, nuvem vence em conflito; aviso e OK dados pelo dono). **D7** treino sem exercício ativo mostra a dica "Sem exercícios ativos" em vez de "0 exercícios". Testes em `app/test/arquivados_test.dart`.
- 2026-12-09 — v0.121.2: desarquivar pela Progressão **descartava** a definição guardada (agora volta ao treino de origem); arquivar um exercício fora de treinos guardava só o nome (agora `def: null`, sem valor inventado). Testes em `app/test/arquivados_test.dart`.
- 2026-12-02 — Padronização de docs/skills: `AGENTS.md` §0–§8 (INICIO fundido), `CLAUDE.md`, `PROTOCOLO_VPS.md`, `README.md`, skills `publicar-calis` (movida para o repo) e `contrato-muse`, `versao_test.dart`. **Resta:** subir o commit local de `app/**` junto com a próxima versão (ver `AGENTS.md` §7).
- 2026-11-30 — Auditoria de estrutura: `AGENTS.md` como fonte das regras; `INICIO.md` enxuto;
  `OPERACAO.md`, `CONTRATO_MUSE.md`, `DECISOES.md`, este arquivo; teste de contrato do
  `treinos.md`; CI roda analyze + test antes do build; arquivo morto `_arquivo/`; skill
  `publicar-calis`.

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
| P6 | **Arquivados não sincronizam com a conta.** `prog_arquivados_v1` fica fora do `sync_service` (só local + backup `.json`). Reinstalar com login: o exercício some dos treinos e volta na Progressão como ativo, sem o marcador "Arquivado". Corrigir = incluir a chave no Firestore → mudança no `users/{uid}` (contrato §6): **avisar e esperar OK** | Exercício arquivado "reaparece" como ativo após reinstalar | `app/lib/services/sync_service.dart` (`_mergeChave`), `arquivados_repository.dart` |

## 📌 Produto (decidir com o usuário)
| # | O quê | Fonte |
|---|---|---|
| D1 | **Play Store** — PARADA (2026-11-30). Quando retomar: o link `latest/download/app-release.aab` do `LANCAMENTO.md` está quebrado (o AAB só existe no release v0.84.0; rodar `build-aab.yml` de novo) | `LANCAMENTO.md` |
| D2 | **i18n**: muita UI recente só em PT (player, check-in, cards, treinador). Só precisa antes de divulgar EN/ES | `LANCAMENTO.md` (topo) |
| D3 | **Premium** (desbloqueio único) — depende da Play Store (Billing) | `IDEIAS.md` |
| D4 | Itens `[A FAZER]`/`[EM DISCUSSÃO]` do `IDEIAS.md` § Curto prazo (duplicar treino/exercício, +10s na fase, descanso entre exercícios). Alguns podem já estar feitos — revisar com o usuário | `IDEIAS.md` |
| D5 | `ANIMACOES.md` Fase 5: o plug nos momentos reais foi feito (v0.80.0); a parte "extrair as animações que vivem no `player_screen.dart` para `fx/`" não tem registro de conclusão | `ANIMACOES.md` |
| D6 | **"Não posso fazer AGORA" (pausa)**. Hoje só existe **arquivar** (aposentadoria): para uma lesão temporária o usuário arquiva e depois precisa desarquivar. Não há como pular um exercício só hoje, nem registrar o **motivo** (lesão / não gosto / outro). Proposta: pausa reversível com um toque, fora do cronômetro e sem apagar o histórico; motivo opcional. Mexe em UX e, se o motivo for para a Muse, no contrato §6 → **mostrar preview e decidir antes** | 2026-12-09 (auditoria do arquivamento) |
| D7 | Treino que ficou sem exercício ativo (todos arquivados) continua na home como cartão **desabilitado**, sem explicação do motivo | `home_screen.dart` (`habilitado: treino.exercicios.isNotEmpty`) |

## 🗂️ Estrutura
| # | O quê |
|---|---|
| E1 | `_arquivo/` — o usuário decide depois o que apagar de vez. **Não apagar `_arquivo/arte_fontes/`**: `tools/logo_para_icone.py` usa a fonte do logo de lá |
| E3 | Dependências: o `pub get` aponta versões maiores (ex.: `package_info_plus` 9 → 10). Não avaliado; revisar com `flutter pub outdated` num ciclo próprio (atualização major pode quebrar build) |
| E2 | `ATUALIZACOES.md` (~90 KB) pode ser dividido por trimestre como o `APRENDIZADOS.md`, se crescer muito |

## ✅ Resolvidas
- 2026-12-09 — v0.121.2: desarquivar pela Progressão **descartava** a definição guardada (agora volta ao treino de origem); arquivar um exercício fora de treinos guardava só o nome (agora `def: null`, sem valor inventado). Testes em `app/test/arquivados_test.dart`.
- 2026-12-02 — Padronização de docs/skills: `AGENTS.md` §0–§8 (INICIO fundido), `CLAUDE.md`, `PROTOCOLO_VPS.md`, `README.md`, skills `publicar-calis` (movida para o repo) e `contrato-muse`, `versao_test.dart`. **Resta:** subir o commit local de `app/**` junto com a próxima versão (ver `AGENTS.md` §7).
- 2026-11-30 — Auditoria de estrutura: `AGENTS.md` como fonte das regras; `INICIO.md` enxuto;
  `OPERACAO.md`, `CONTRATO_MUSE.md`, `DECISOES.md`, este arquivo; teste de contrato do
  `treinos.md`; CI roda analyze + test antes do build; arquivo morto `_arquivo/`; skill
  `publicar-calis`.

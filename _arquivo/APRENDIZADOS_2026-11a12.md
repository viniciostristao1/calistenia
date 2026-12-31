# Aprendizados do Calis Timer — 21/11 a 09/12/2026 (arquivo)

Texto intacto, movido de `APRENDIZADOS.md` em 2026-12-21 e 2026-12-31. O que ainda vale está no `AGENTS.md` §2.

---

## 2026-12-09 — v0.121.3: arquivados sincronizam com a conta; treino vazio explica a desabilitação

**Pedido:** aplicar as melhorias pendentes da auditoria (P6 e D7). D6 (pausa) ficou de fora: é redesenho e pede preview antes.
**Feito:**
- `prog_arquivados_v1` entra no sync: campo `arquivados` (string JSON, como os outros stores) no `users/{uid}`; push, merge da 1ª vez, aplicação da nuvem, impressão de estado (`_estadoDe` ganhou o 10º campo) e `ref.listen(arquivadosProvider)`. `_invalidar` também relê o provider.
- **Gotcha:** `_mergeChave` une por `id` e DESCARTA entradas sem `id` — o arquivado não tem `id`. Por isso há `mesclarArquivados` (util, pura) que une por **nome**, nuvem vence em conflito.
- Limite conhecido: a união é aditiva. Se um aparelho desarquiva e o outro ainda tem o item arquivado, o merge o ressuscita como arquivado. É o mesmo comportamento da união dos outros stores.
- D7: `home_screen` troca o subtítulo "0 exercícios · 0s" por "Sem exercícios ativos · abra o treino para adicionar" quando o treino ficou vazio.
- Contrato da Muse: `calis_resumo.py` lê só campos nomeados e ignora o resto, então o campo novo é aditivo. Documentado em `CONTRATO_MUSE.md` §2. Dono deu o OK ao pedir as melhorias.
**Validação:** `analyze --no-fatal-infos` = 4 infos antigos, 0 novos; `arquivados_test.dart` = 20 verdes (6 novos de `mesclarArquivados`); suíte inteira `flutter test -j 1` = 196 verdes.

## 2026-12-09 — v0.121.2: arquivar/desarquivar guarda o treino de origem e devolve a definição

**Pedido:** auditar o arquivamento (o arquivado vai para o cronômetro? o jeito de arquivar serve para "não posso/não quero fazer"?) e melhorar o app.

**Achados (conferidos no código):**
- Arquivado sai de **todos** os treinos (`TreinosNotifier.removerExercicioPorNome`, por nome) → fora do player, do check-in e do plano da Muse (`blocoPlanoSemanal` só vê treinos). O histórico (`progressao_v1`) é por nome e fica intacto.
- **Bug:** desarquivar pela Progressão descartava a definição guardada (`prog_arquivados_v1`); só o editor do treino restaurava. Agora `ArquivadoRec` guarda `def` + `treinoId`, e a decisão fica em `util/arquivamento.dart` (`decidirRestauro`: semDefinicao / jaNosTreinos / origem / escolher / semTreino).
- **Bug:** arquivar pela Progressão um exercício fora de treinos guardava só o nome (`Exercicio(nome:)`); ao voltar, virava exercício com valores padrão sem aviso. Agora guarda `def: null`.
- Formato de `prog_arquivados_v1` passou a `{nome, def, treinoId}`; lê o formato antigo (String ou Exercicio solto). O backup `.json` continua válido.
- **Não sincroniza** com a conta (`sync_service` não tem a chave). Reinstalar com login: o exercício some dos treinos e volta na Progressão como ativo. Não mexi: exige aviso (Firestore = contrato §6). Registrado em PENDENCIAS P6.
- Sem teste nenhum do arquivamento antes desta versão → `app/test/arquivados_test.dart` (14 testes).

**Não mudou:** `treinos.md`, Firestore e o formato do plano da Muse (contrato §6 intacto).

**Gotcha:** `removerExercicioPorNome` agora devolve record `({Exercicio def, String treinoId})?` (antes `Exercicio?`).

**Validação:** `analyze --no-fatal-infos` = 4 infos antigos, 0 novos; `flutter test -j 1` = 190 verdes (176 + 14).

## 2026-12-02 — v0.121.1: teste-guarda de versão publicado (sem mudança visível)

- Sobe `app/test/versao_test.dart` (pubspec = `kVersao`), as citações de `INICIO.md` trocadas por `AGENTS.md` em `app/README.md` e `app/lib/util/versao.dart` (só comentário/README). **Nenhuma mudança de comportamento nem de contrato da Muse**; a versão foi subida só porque o push em `app/**` recompila o APK e o CI sobrescreveria o `v0.121.0` em silêncio.

## 2026-12-02 — Padronização de AGENTS/CLAUDE/PROTOCOLO_VPS/skills — sem versão nova

**Pedido:** padronizar pelo molde do Primeiras Palavras (`/root/PROMPT_PADRAO_PROJETOS.md`), mantendo "fechar o ciclo sem perguntar".
**Feito:** `AGENTS.md` em §0–§8 (regras de ouro, convenções, verificação, release, DoD, §6 = contrato da Muse, §7 estado, §8
referência); `INICIO.md` **fundido** (estado → §7, mapa/glossário/técnico → §8) e removido (`git rm`; o antigo segue em
`_arquivo/`); `CLAUDE.md` (≤15 linhas), `PROTOCOLO_VPS.md` (Flutter: `free -h`, `-j 1`, APK só no CI), `README.md` na raiz
(o repo público não tinha); skills **no repo** — `publicar-calis` (movida de `/root/.claude/skills/`, que agora é atalho) e
`contrato-muse` (nova: aviso/OK → código → `CONTRATO_MUSE.md` → regravar golden → lado Python); `app/test/versao_test.dart`
(pubspec = `kVersao`, com caso ruim).
**Gotcha:** `app/**` dispara o CI e o CI **sobrescreve os APKs do release atual** quando a versão não sobe — por isso o teste e as
2 correções de `INICIO.md` em `app/` ficaram num commit local, sem push, até a próxima versão. Doc na raiz não dispara build.
**Validação:** `analyze --no-fatal-infos` = 4 infos antigos; `flutter test -j 1` = 176 verdes (174 + 2 novos); links dos docs conferidos.

## 2026-11-30 — Auditoria de estrutura (docs, contrato da Muse, CI, arquivo morto) — sem versão nova

**Pedido:** auditar e limpar a ESTRUTURA (sem refatorar código). Play Store fica PARADA.

**Feito:**
- `AGENTS.md` virou a fonte única das regras fixas (ciclo, versão em 2 lugares, link latest,
  rollback para frente, contrato da Muse, Lab, Play parada). `INICIO.md` reescrito (estado,
  mapa, glossário); o antigo (parado em v0.47, dizia "sem nuvem" e "repo privado") foi para
  `_arquivo/`.
- Novos: `OPERACAO.md` (testar/publicar/conferir/rollback/segredos), `CONTRATO_MUSE.md`,
  `DECISOES.md`, `PENDENCIAS.md`. Skill `publicar-calis` (= `OPERACAO.md` §2).
- **Teste de contrato** `app/test/treinos_md_contrato_test.dart`: monta o `treinos.md` completo
  pelo serviço real (Drive falso, data fixa) e compara byte a byte com
  `app/test/fixtures/treinos_md_contrato.md`. Regravar só com OK do usuário:
  `ATUALIZAR_CONTRATO=1 flutter test test/treinos_md_contrato_test.dart`.
- **CI** (`build-apk.yml`) agora roda `flutter analyze --no-fatal-infos` + `flutter test` ANTES
  do build: vermelho = nenhum APK publicado.
- Limpeza (tudo com `git mv`, nada apagado): imagens da raiz, `cards/` duplicado,
  `tools/gerar_icone.py` → `_arquivo/`; `APRENDIZADOS` dividido (jul–set →
  `_arquivo/APRENDIZADOS_2026-07a09.md`).

**Gotchas descobertos:**
- **Dois contratos com a Muse:** o coach do Taskix (`/opt/taskix-chat/calis_resumo.py`) lê o
  **Firestore** `users/{uid}`, não o `treinos.md`. Renomear campo de modelo quebra o coach em
  silêncio (`safe_summary` devolve `''`). Tabela de campos em `CONTRATO_MUSE.md` §2.
- `flutter analyze` sai com código 1 por causa de 4 **infos** antigos → no CI usar
  `--no-fatal-infos`. "analyze limpo" = sem warning/erro.
- `treinos.md` duplica após reinstalar sem backup (id do arquivo só nas prefs;
  `acharArquivoId` nunca chamado) → `PENDENCIAS.md` P1.
- `docs/` é servido pelo GitHub Pages (`/docs` da `main`): não mover.
- A Fase 5 do `ANIMACOES.md` estava marcada "próxima", mas o plug foi feito na v0.80.0 (doc velho).

## 2026-11-22 — Configurações em lista agrupada (v0.121.0)

**Pedido:** lista única por grupos (Aparência, Treino, Conta, Dados), 1 linha curta
por item, seta p/ abrir, chave p/ liga/desliga, sem repetir "Gerenciar horários".

**Feito (só `config_screen.dart` + textos Config em `l10n/strings.dart`; lógica
intacta):** `_GrupoTitulo` + `_Cartao`/`_Div` + `_ItemExpansivel` (Conta, Backup,
Resumo) e chaves no cartão Treino (Som, Gamificação, Card, Lembrar c/ gerenciar
dentro); Tema/Idioma e Lab reaproveitados no cartão. Textos PT/EN/ES encurtados
(ex.: som "Bips no fim do treino."). Sem 2ª tela de Lembrar no código — valia só
dentro do item. Toggle rows mantidos com chave (pergunta feita ao usuário no fim).
`maxLines: 1` + ellipsis em todos os cabeçalhos (360dp). Versão `0.121.0+180`.

**Testes:** `analyze` = 4 infos preexistentes (fora dos tocados);
`flutter test` = 173 passed.

## 2026-11-21 — Novo treino sem sobrepor a barra (v0.120.0)

**Causa:** `extendBody: true` do RootScreen (v0.118.0) fez o body ocupar a tela
toda; o `FloatingActionButton.extended` da Home (Scaffold aninhado, `endFloat`)
ancora no fundo da tela = mesmas coordenadas do terço direito da barra. Antes,
sem extendBody, o body terminava acima da barra opaca. A barra translúcida
(85%) deixou o laranja vazar atrás do Progressão. A barra em si é inocente
(Row de 3 Expanded, sem Stack/Positioned/FAB dentro).

**Feito (só layout, sem lógica/Drive/`treinos.md`):** `home_screen.dart` — FAB
embrulhado em `Padding(bottom: 96)` (ação separada acima da barra, sem tocar
nos itens; nomes/ordem/destaque/transparência iguais). Versão `0.120.0+179`.

**Testes:** `analyze` = 4 infos preexistentes; `flutter test` = 173 passed.

## 2026-11-21 — Destaque suave na navegação (v0.119.0)

**Respostas do usuário:** contêiner = semitransparente (sem desfoque, sem mudança);
destaque = laranja suave (mudança).

**Feito (`widgets/barra_navegacao.dart`):** pílula do selecionado
`accent 20%` + ícone/texto em `accent` (antes: pílula sólida + `onAccent`).
Repouso segue `dim`. Versão `0.119.0+178`.

**Testes:** `analyze` = 4 infos preexistentes; `flutter test` = 173 passed.

## 2026-11-21 — Navegação flutuante em pílula (v0.118.0)

**Mapeamento prévio:** 3 itens, só no `RootScreen` (`features/root/root_screen.dart`):
Treinos (`fitness_center`, `s.treinos`), Check-in (`calendar_month`, `s.checkIn`),
Progressão (`trending_up`, `s.progressao`). O outro `bottomNavigationBar` do app
(`treino_editor_screen.dart`) é o botão "Iniciar treino" — não mexido.

**Feito (só visual + espaço inferior; sem lógica/Drive/`treinos.md`):**
- Novo `widgets/barra_navegacao.dart` (`BarraNavegacaoFlutuante`): pílula única
  (`radius 99`, `surface` 85% + sombra `black 25%/blur 16`, borda `line`);
  item = ícone 24 em cima + texto 11.5 embaixo; selecionado = pílula `accent`
  atrás + conteúdo `onAccent`; repouso = `dim` (contraste 5.8/8.8 no âmbar).
- `RootScreen`: `extendBody: true` + `SafeArea(16,0,16,12)` na barra (flutua das
  bordas e respeita gestos); mesma ordem/ícones/rótulos e o restart do Rating.
- Espaço inferior 24/96 → 112 nas listas (home/checkin/progressão) + `bottom: 104`
  no scroll do calendário (última linha acima da barra; conteúdo passa por trás).

**Testes:** `analyze` = 4 infos preexistentes (fora dos tocados);
`flutter test` = 173 passed.

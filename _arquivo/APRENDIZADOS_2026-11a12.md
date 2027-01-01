# Aprendizados do Calis Timer — 21/11 a 21/12/2026 (arquivo)

Texto intacto, movido de `APRENDIZADOS.md` em 2026-12-21, 2026-12-31 e 2027-01-01. O que ainda vale está no `AGENTS.md` §2.

---

## 2026-12-21 — v0.124.2: ponte atualiza o treinos.md e respeita a versão; revisão de documentos

- **Bug da v0.124.0:** medida vinda da ponte ia para o app e a conta, mas `sincronizarPonte` não marcava `drive_resumo_medidas_pendente_v1` nem chamava `enviarAposMedida`: o `treinos.md` só mudava no treino ou na medição seguinte. Agora marca o pendente ao aplicar e a folha envia na hora; se a folha fechar, a home reenvia ao abrir. Formato do arquivo igual (o contrato não mudou). Teste de ponta a ponta com servidor falso: `ponte_folha_test.dart`.
- **Versão:** o app manda `X-App-Versao`; cada comando leva `min` (`MIN` em `calis.py`) e o servidor segura o que o app instalado não conhece e os seguintes (modelo do Nestwallet v0.15.1).
- **Permissão:** `/var/lib/calis-ponte` estava 755 (as outras pontes, 750): qualquer usuário da VPS lia a foto das medidas. Agora 750.
- **Documentos:** o AGENTS falava em 2 skills (são 3) e a ponte não estava no `README`, no `OPERACAO` nem nas decisões; o manual dizia que o código de conexão fica fora de todo backup (o backup do Android pode levá-lo). Saíram do §8 as listas de pastas, que envelhecem. Guarda novo: `tools/guarda_docs.py`.

## 2026-12-21 — ponte: hora da foto no fuso de Brasília (só servidor)

- `ponte/consulta.py` mostrava a hora da última puxada em UTC (3 h adiantada). Fixado `America/Sao_Paulo` no script e copiado para `/opt`. Sem versão nova do app.

## 2026-12-21 — v0.124.1: ponte, gatilho confiável

- `RefreshIndicator` dentro de `DraggableScrollableSheet` (folha de Medidas) não dispara: o arrasto para baixo no topo move a folha e a lista não faz overscroll. Gatilho principal agora = `IconButton` ⟳ no cabeçalho; o puxar fica como extra. Sem código de conexão, `sincronizarPonte` devolve null e a folha mostra aviso (antes ficava muda). Lição: gesto de puxar não serve em folha arrastável.

## 2026-12-21 — v0.124.0: ponte chat → Calis Timer (peso e medidas)

- Mesmo molde do CarLog/Nestwallet: caixa na VPS (`ponte/`, serviço `calis-ponte`, 127.0.0.1:8095, Caddy `/calis/*`), app busca só ao puxar a folha de Medidas. `app/lib/services/ponte.dart` aplica `med_add|med_edit|med_del` numa cópia da lista e grava o diff por `medidasProvider.notifier.salvar/remover` (sync e backup acompanham; **nenhuma mudança em modelo, sync ou treinos.md**, logo fora do aviso do contrato da Muse). Ids `ponte-<id>` tornam repetir comando inócuo. Edição monta uma `Medida` nova (o `copyWith` não consegue limpar campo). Código de conexão em `ponte_codigo_v1` (fora do backup). Manual: `ponte/LEIA-ME.md`; skill `ponte-calis`.

## 2026-12-20 — v0.123.0: lembrete desligável por dia

- `LembretesConfig.sem` (dias sem lembrete) em `lembretes_v1`: campo opcional no JSON (`sem`), config antiga = todos ligados; o backup já inclui a chave, e app antigo ignora o campo novo. `reagendar` pula esses dias (os 7 slots são zerados antes, então desligar cancela a notificação). Escolher um horário religa o dia. Fora do contrato da Muse (não vai para Firestore/treinos.md). Teste em `lembretes_test.dart`.

## 2026-12-09 — v0.122.0: revisão (Opus) do arquivamento — bugs corrigidos; arquivar vira pausa com volta exata e motivo

**Pedido:** o dono trocou para um modelo mais forte e pediu para revisar e refazer as melhorias do dia (v0.121.2 e
v0.121.3, ambas já publicadas quando a revisão começou).

**Bugs achados na revisão (todos corrigidos, com teste):**
- **v0.121.3: formato só-nome sumia no sync.** `mesclarArquivados` pulava tudo que não era `Map`. Arquivados gravados
  como texto (formato da v0.108.1 até a troca para definição; continua assim no aparelho se o usuário não arquivou nem
  desarquivou depois) **sumiam na 1ª união ao abrir o app logado**. Agora a união lê os 4 formatos (`lerArquivados`) e
  grava no atual.
- **v0.121.2: desarquivar pelo editor sem configuração guardada não punha nada no treino.** Antes da v0.121.2 voltava
  com valores padrão e o mesmo nome (o nome é o que liga o histórico). Voltou a fazer isso, com aviso "ajuste séries e tempos".
- **v0.121.2: a Progressão podia perder a configuração.** Lia `treinosProvider.value` (pode estar vazio); sem treino nenhum,
  desarquivava e descartava a configuração; e tirava do arquivo ANTES de salvar no treino. Agora lê `.future`, mantém
  arquivado quando não há treino, e só tira do arquivo depois de salvo.
- **D7 da v0.121.3 ficou pela metade:** o layout compacto (`_TreinoLinha`) ainda mostrava "0 exercícios · 0s". Agora um
  helper `_resumoTreino` serve os dois layouts ("Nenhum exercício ativo").
- Pré-existente: arquivar exercício **sem nome** removia TODOS os sem-nome de todos os treinos (a remoção é por nome).
  O menu não oferece mais "Arquivar" para exercício sem nome (+ trava no método).
- Pré-existente / sync: nome arquivado E presente num treino (recriado à mão, ou união do sync entre aparelhos) aparecia
  como "Arquivado" sendo ativo. `arquivadosVisiveis` (util) só conta como arquivado o que está fora de todos os treinos;
  Progressão e editor usam.
- `build()` do repositório: um `catch` na lista inteira devolvia `[]` se UMA entrada fosse ruim, e o próximo `arquivar`
  gravava por cima de tudo. Agora pula só a entrada ruim.

**Melhoria (D6, "não posso fazer agora"):** em vez de um conceito novo de pausa (mexeria no player, no plano e no contrato
da Muse), o arquivar ficou reversível de verdade:
- `ArquivadoRec.origens`: TODOS os treinos de onde saiu, com a **posição** e a definição de cada um. Antes: só o 1º treino,
  sem posição, e desarquivar devolvia a um treino só, no fim.
- `motivo` opcional (chips: Lesão ou dor / Sem equipamento / Não quero fazer / Outro) e `desde` (data), mostrados na
  Progressão ("Lesão ou dor · desde 09/12/26") e no menu "N arquivado" do editor. Não vão para a Muse.
- Diálogo único `widgets/arquivar_dialog.dart` para editor e Progressão (eram 2 textos diferentes).
- Ordem segura: grava o registro com as origens ANTES de tirar dos treinos (se o app morrer no meio, fica arquivado e ainda
  no treino, aparecendo como ativo); desarquivar salva no treino ANTES de tirar do arquivo.
- Progressão "Desarquivar": volta a todos os treinos de origem que ainda existem, na mesma posição. Sem origem: o usuário
  escolhe o treino ou "Só desarquivar". Sem treino nenhum: continua arquivado.
- Editor "N arquivado": traz para ESTE treino (na posição original se saiu dele; senão no fim).
- Lógica pura em `util/arquivamento.dart` (`origensDe`, `decidirRestauro`, `devolverAsOrigens`, `colocarNoFim`,
  `arquivadosVisiveis`, `detalheArquivado`, `lerArquivados`, `mesclarArquivados`).

**Formato** de `prog_arquivados_v1` e do campo `arquivados`: `{nome, def, treinoId, origens?, motivo?, desde?}`. `def` e
`treinoId` espelham a 1ª origem, então um aparelho com a v0.121.3 continua lendo. Lê os 4 formatos já gravados.

**Conferido na revisão:** `firestore.rules` libera qualquer campo em `users/{uid}` (o campo novo não é recusado);
`calis_resumo.py` lê só campos nomeados (`arr("treinos")` etc.) e ignora `arquivados`, então nada muda para a Muse.
O check-in manual só oferece exercícios de treinos (`_exerciciosDisponiveis`), então o arquivado fica fora dele.

**Gotchas:**
- O lint `use_null_aware_elements` está ativo (o projeto aceita Dart ≥3.8): `?x` em coleção, não `if (x case final v?) v`.
- Teste de widget: a fonte de teste (cada letra = um quadrado) deixa o diálogo mais alto que 360×640, e o conteúdo rola.
  Tocar sem `ensureVisible` "acerta" outra coisa **em silêncio** (fechou o diálogo pelo fundo). Por isso
  `WidgetController.hitTestWarningShouldBeFatal = true` no teste.
- `_mergeChave` (sync) DESCARTA item sem `id`: nunca usar para arquivados.
- Pré-existente NÃO corrigido (PENDENCIAS P7): no 1º snapshot, o `_push` que "grava o resultado da união" é no-op
  (`_ultimoSync` é igualado antes). A união só sobe na próxima mudança local.

- `versao_test.dart` usava `0.122.0` cravado como exemplo de "versão diferente da do app" e quebrou quando o app chegou
  nela. Agora usa `0.0.0`. Exemplo de "valor errado" num teste nunca pode ser um valor que o app possa vir a ter.

**Validação:** `analyze --no-fatal-infos` = 4 infos antigos, 0 novos; `arquivados_test.dart` 34 + `arquivar_dialog_test.dart`
4; suíte inteira `flutter test -j 1` = **214 verdes** (~1 min).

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

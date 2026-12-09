# Aprendizados (diário técnico + lições)

Diário técnico do projeto. Cada bloco de trabalho anexa aqui: o que foi feito, decisões
e **gotchas** (para não repetir). Ler antes de mexer em build/assinatura/plugins.

---

> Entradas de **jul–set/2026** (v0.1 → v0.86) foram para `_arquivo/APRENDIZADOS_2026-07a09.md` em 2026-11-30 (texto intacto). Este arquivo: out/2026 em diante, mais recente no topo.

---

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

## 2026-11-20 — Check-in sem badges de contagem (v0.117.0)

**Pedido:** remover os círculos laranja com 2/1 dos ícones de medidas e notas no topo do
Check-in (pareciam notificação). Verificar antes o que o número era; se útil, manter dentro
da tela. Resposta do usuário ao final: remoção COMPLETA (nem no topo, nem dentro).

**Verificação:** era o total de registros (`medidasProvider.value.length` e
`notasProvider.value.length`), não pendência nem não-lido. Já existia dentro das folhas
(`s.medicoesQtd` / `s.notasQtd` no cabeçalho) — removido também por decisão final.

**Feito (sem mexer em lógica/sync/Drive/`treinos.md`/calendário/abas/tema):**
- `lib/widgets/medidas_bloco.dart`: `MedidasButton` (Stack+Positioned badge) → `IconButton`
  puro (mesmo tooltip/ícone/`abrirMedidas`); removido `Text(s.medicoesQtd)` do header da sheet.
- `lib/widgets/notas_bloco.dart`: `NotasButton` idem; removido `Text(s.notasQtd)` do header.
- `test/medidas_sheet_test.dart`: `'2 medições'` agora `findsNothing`.
- Versão `0.117.0+176` (`pubspec.yaml` + `util/versao.dart`).

**Testes:** `flutter analyze` = 4 infos preexistentes (fora dos arquivos tocados);
`flutter test` = 173 passed.

## 2026-11-19 — Medidas: Histórico em cartões + SegmentedButton + sheet arrastável (v0.116.0)

**Pedido (análise prévia aprovada):** cards por data (não tabela), data sem ano,
`SegmentedButton` de 5 métricas, header fixo. Sem mexer em gravação/Drive/
`treinos.md`, tema, 48dp de toque, 360/411dp.

**Feito (só `lib/widgets/medidas_bloco.dart` + 3 strings pt/en/es em `l10n/strings.dart`):**
- `_TabelaHistorico` (Row de largura fixa 406dp, Coxa cortada em 360dp) → `_CartoesHistorico`:
  um `_CartaoMedicao` por data (grade 3 col, só métricas preenchidas, rótulo com unidade,
  seta vs. anterior com a MESMA regra de delta da tabela, `minHeight: 48`, chevron de affordance).
  Grade com altura de célula constante via `LayoutBuilder` (`chipW/76`).
- Chips roláveis → `SegmentedButton` com `expandedInsets: EdgeInsets.zero` (5 partes iguais,
  `showSelectedIcon: false`, fonte 12 + ellipsis de segurança no rótulo).
- Sheet: `DraggableScrollableSheet` (0.92/0.40/0.95, `expand: false`), header (alça+título+
  contador+`SubAbas`) e botão "+ Nova medição" fixos, miolo num `ListView` único com o
  controller da sheet (sem `ListView` aninhados); contador virou `s.medicoesQtd(n)`;
  legenda "…num cartão…"; vazio do gráfico ganhou a dica `s.toqueNovaMedicao`.
- `_ChipMetrica` removido (morto → evita `unused_element`).

**Gotchas:**
- `SegmentedButton` SEM `expandedInsets` dimensiona pelo conteúdo (estouraria em 360dp);
  COM `expandedInsets` divide igualmente — rótulo vai em `Flexible`, então ellipsis no
  `Text` é o disjuntor (o teste `find.text('Cintura')` exato detecta corte).
- `_MiniMetrica` estourou 5.9px na 1ª versão (`childAspectRatio: 1.4` fixo): célula de grade
  tem altura rígida — usar `LayoutBuilder` p/ altura constante (76dp) em qualquer largura.
- Teste novo `test/medidas_sheet_test.dart` (4 casos: gráfico 360/411 sem corte, histórico em
  cards + edição, métrica vazia com dica). Idioma fixado em pt via mock (`idioma_v1`), senão
  o locale en_US do ambiente de teste resolve EN.
- `flutter analyze` = 4 infos preexistentes (fora de `medidas_bloco.dart`/`strings.dart`).

## 2026-11-18 — Plano semanal ignora treino sem exercício ativo (v0.115.0)

**Bug:** o treino "Bike" (dia Dom marcado) ficou com `exercicios == []` porque o único
exercício foi **arquivado** — e arquivar REMOVE o exercício de `treino.exercicios`
(`treino_editor_screen.dart:120-123`: `arquivar(e)` + `exercicios.removeWhere`). O
`blocoPlanoSemanal` tinha `if (t.exercicios.isEmpty) return nome;` → imprimia só "Bike", então
o plano mostrava "Domingo: Bike" enquanto a home já dizia "0 exercícios".

**Fix (decisão do usuário):** `blocoPlanoSemanal` passa a filtrar
`treinos.where((t) => t.exercicios.isNotEmpty)` ANTES de montar; dia sem treino vira
"— descanso —" (comportamento que já existia); se nenhum treino tiver exercício, a seção é
omitida (`''`). Reflete a tela inicial (mesma fonte: `treinosProvider`).

**Perguntas respondidas:** (1) `blocoPlanoSemanal` usa a MESMA fonte da home, `treinosProvider`
(passado por parâmetro pelos chamadores do `drive_resumo_service`). (2) Não existe "treino
arquivado" — só exercícios se arquivam (saem da lista). (3) A **sequência** (`sequencia` +
`diasTreinados`) conta check-in/conclusão REAIS, não o plano; treino vazio não dá para iniciar
(`habilitado: exercicios.isNotEmpty`), então nunca vira check-in/conclusão → é ignorado na
sequência (não conta nem quebra). **Essa regra NÃO foi tocada.**

## 2026-11-18 — Medidas do corpo no treinos.md + peso 2 casas (v0.114.0)

**Decisão do usuário (SUBSTITUI a regra antiga "o arquivo NUNCA recebe medidas"):** o
`treinos.md` do Drive passa a incluir a seção `## Medidas do corpo (histórico)` (tabela
Data | Peso (kg) | Cintura | Braço | Peito | Coxa) para a IA de conversa acompanhar a
evolução. Continua PROIBIDO notas/uid/e-mail/tokens/chaves. Documentado no docstring de
`services/drive_resumo_service.dart`.

**Como encaixou na arquitetura existente (sem refatorar):** a seção é tratada como mais um
pedaço do PREÂMBULO reconstruído a cada gravação — igual ao plano semanal. `montarArquivo`
ganhou `String medidas` (entre o plano e os blocos diários). Como o preâmbulo é sempre
remontado do estado atual, saem de graça: **não duplica**, **editar/apagar reescreve**, e a
**poda de 4 meses não toca** (ela só remove blocos `## YYYY-MM-DD`). Fonte da verdade = as
prefs do `medidasProvider` (`chaveMedidas`), lidas direto pelo serviço (`_lerMedidas`).

**Gatilho/offline:** `enviarAposMedida` (disparado pela UI em `medidas_bloco.dart` ao
salvar/editar/apagar/desfazer — mesmo padrão dos treinos, a tela dispara) regrava via
`_regravarComMedidas`. Se offline, marca `chaveDriveResumoMedidasPendente`; o retry do
arranque (`tentarPendentes`) reescreve na próxima oportunidade. Toda `enviarAposConclusao`
também já inclui a tabela (as 3 chamadas de `montarArquivo` em `_enviarPendente`).

**Gotcha:** o caso "Novo" de `_enviarPendente` tinha indentação diferente (12 vs 14 espaços),
então o `replace_all` não o pegou e ele re-salvava SEM medidas (apagava a seção que o
`criar` tinha posto). Lição: ao propagar um parâmetro por várias chamadas, conferir TODAS
(teste "medidas convivem com treino" pegou isso).

**Peso 2 casas:** `_fmtNum` (medidas_bloco) usava `toStringAsFixed(1)` → 56,75 virava 56,8 só
na EXIBIÇÃO (o `_parse` com `double.tryParse` sempre preservou o dado). Passou a até 2 casas
sem zero à toa; corrige também o campo ao reeditar. Na tabela do Drive, `_fmtMedidaCelula` usa
a mesma regra.

## 2026-11-16 — Plano semanal no resumo (v0.113.0)

**Pedido:** o Claude só via a ordem de execução e chutava o treino do dia
("palpite"); a grade fixa (`Treino.dias` 0=seg..6=dom) não ia em nenhum
export. Pedido extra: treino sem dia em linha própria + seção sempre presente.

**Feito:** `ResumoClaude.blocoPlanoSemanal` (puro, compartilhado): dias por
extenso (`nomesDiasLongos`), `;;` entre treinos do mesmo dia, `resumoCurto`
por exercício, "— descanso —" e "Sem dia definido"; vazio omite. No Drive vai
no preâmbulo (após Totais, reescrito a cada envio, fora da poda e sem
marcador); no arquivo de 15 dias vai após a frase do dia. Envios passam a
receber `treinos` (player + retry da home). Testes: +2 em cada arquivo de
resumo (posição, duplicação, poda, vazio, sem-dia, proibidos). Suite: 160.

## 2026-11-16 — Resumo automático no Drive (v0.112.0)

**Pedido:** ao concluir o treino, gravar sozinho um resumo curto num `treinos.md`
do Drive (sem Cloud Function, sem conta de serviço — conta de serviço não cria
arquivo em Drive pessoal, 403 `storageQuotaExceeded` confirmado na doc oficial).

**Feito:** `drive_resumo_service.dart` — gatilho após `registrar()` no player
(completo e tentativa) + retry silencioso no arranque da home. Escopo
`drive.file` via `authorizationClient` do google_sign_in v7 (silencioso;
interativo só na 1ª vez, recusa = nunca mais pergunta). Idempotência por
marcador `<!-- conclusao:id:c|t -->` + mapa `contados` nas prefs; totais
incrementais com carga inicial única do histórico; poda > 4 meses (SP) sem
tocar totais; recriação a partir das prefs se arquivo/fileId sumirem; upgrade
tentativa→completo troca o bloco e move a contagem. Arquivo nunca recebe
medidas, notas, uid, e-mail, tokens. Pacotes novos: `googleapis`, `http`.
Testes: `drive_resumo_test.dart` (9: bloco, carga única, sem duplicar,
upgrade, poda, offline→reenvio, recriação, sem login). Suite: 155 passando.

## 2026-11-16 — Arquivo da Muse com medidas e notas (v0.111.0)

**Pedido:** incluir no `treino-AAAA-MM-DD.md` as medidas corporais e as notas
livres (existiam no app mas não iam no resumo).

**Feito:** `arquivoQuinzena` ganhou `## Medidas corporais` (últimas 5 +
evolução 1ª→última por métrica com valor nos dois extremos; `_fmtCm` local
para "70" em vez de "70,0" — peso usa o `fmtPeso` existente) e `## Notas`
(reusa `notasParaTexto()`); ambas omitidas quando vazias. Só no `.md` — o
texto do clipboard segue <1 KB. Fiação em `_gerarArquivo` via
`medidasProvider`/`notasProvider`. Testes: +2 em `resumo_claude_test.dart`
(9 passando). Posturas: confirmado que não existe no app (sem model/campo).

## 2026-11-16 — Resumo do treino para a Muse: 2 botões nas Configurações (v0.110.0)

**Pedidos:** (1) botão que copia o desempenho de hoje + últimos 15 dias, já com a
frase pronta ("Completei o treino hoje, agora são N dias consecutivos…" + resuminho
para o Claude); (2) botão que gera um ARQUIVO (`treino-AAAA-MM-DD.md`) com o
histórico de 15 dias (séries×reps, tempo, descanso, check-ins, progressão 3 meses,
dias treinados/não, prêmios, rating) para anexar no chat.

**O que cada botão faz:**
- **"Copiar treino de hoje"** (`_SecaoResumoClaude._copiarHoje`): monta
  `ResumoClaude.textoHoje()` e põe no clipboard + snackbar "Copiado!". Conteúdo:
  frase da sequência (3 casos: completo hoje / treinou sem completar / nada hoje),
  sessão de hoje (treino + estado, estrutura do plano, check-ins feitos, números de
  progressão de hoje) e linha do rating. <1 KB, entra no chat como texto.
- **"Gerar arquivo de 15 dias"** (`_gerarArquivo`): monta
  `ResumoClaude.arquivoQuinzena()`, grava em `treino-AAAA-MM-DD.md` no diretório
  temporário e abre o share sheet (`SharePlus`, `mime text/markdown`). Conteúdo:
  frase do dia + aviso de honestidade, 15 linhas dia a dia (conclusão, estrutura
  do plano, check-ins, feito), progressão 3 meses por exercício (1º→último,
  nº de registros, "último recorde há Nd", `[ativo]`/`[fora dos treinos]`),
  totais (15d treinados×não, 90d, check-ins, conclusões, conquistas, insígnias,
  escudos) e seção Rating (atual + extrato das últimas pontuações).

**Porquês (decisões que parecem detalhe e não são):**
- **Por que nas Configurações e não no player/home:** os dois são fluxos de
  *exportação eventual* (1×/dia, fora do treino), não parte do treino; Config
  já abriga o outro exportador (Backup) com o mesmo molde de botões/estado
  `_ocupado`/snack — consistência e zero interferência no fluxo de treino.
- **Por que manual (copiar/compartilhar) e não envio automático:** o app é
  local-first e o Claude não tem API de entrada; o usuário cola/anexa quando
  quer (controle + privacidade: nada sai sozinho). O proxy do Taskix continua
  sendo o caminho automático da Muse do app.
- **Por que `ResumoClaude` é puro e separado da UI:** mesma lógica serve aos 2
  botões e é 100% testável sem widget (`test/resumo_claude_test.dart`, 7 testes:
  3 casos da frase, plano/feito/números/rating, arquivo com 15 dias/totais/
  progressão). Regras de contagem **espelham o proxy** (`calis_resumo.py`):
  sequência conta hoje senão ontem; gap do último completo pré-calculado
  (LLM erra aritmética de data — mesma lição do proxy); "dias treinados" =
  check-in OU conclusão; recorde/platô por exercício com flags ativo/aposentado.
- **Por que tempo/descanso vêm "do plano":** `Conclusao` não guarda tempo
  executado — só `duracaoTotalSeg` (estimativa do plano) e `resumoCurto`
  (séries×reps·descanso) existem. O arquivo **rotula** ("tempo/descanso do
  plano") em vez de fingir medição. Registrar tempo real exigiria gravar
  início/fim da sessão — backlog, não desta versão.
- **Por que o rating entrou:** existe de verdade (`ratingForma` 0–1000 +
  bônus, `ratingDoDia` = ganho do dia, `extratoRating` = últimas pontuações em
  `util/`). Linha compacta no texto + seção própria no arquivo. Não confundir
  com "nota de esforço" (inexistente — se um dia houver RPE por treino, entra
  como campo novo em `Conclusao`, não aqui).
- **Por que l10n trilingue só no chrome:** títulos/desc/botões/snacks da seção
  vão em `strings.dart` (pt/en/es, padrão do repo); o **conteúdo** gerado é
  pt-BR fixo — é dado pessoal para a IA dele, não texto de interface.
- **Por que `.md` + share (e não upload direto ao Drive):** o app não tem
  credencial Google do usuário para o Drive; o share sheet usa o app que ele
  já tem (Drive/WhatsApp/etc.). Subir sozinho exigiria OAuth novo — fora do
  escopo.
- **Gotcha do teste:** minha 1ª expectativa da sequência estava errada
  (dias 15→14→13 = 3, não 2) — o código espelhava o proxy corretamente;
  corrigi o TESTE, não o código. Sequência conta dias com treino, não "ontem".

**Feito:** `services/resumo_claude_service.dart` (novo) + `_SecaoResumoClaude`
em `config_screen.dart` (após Backup) + 6 strings em `l10n/strings.dart` +
`test/resumo_claude_test.dart` (7). 144/144 testes, analyze sem erros/warnings.

## 2026-11-14 — Cronômetro minimizado (foreground service) + escudo no hoje (v0.109.0)

**Pedidos:** (1) minimizar no bike e ver o tempo na "ilha dinâmica"; (2) escudo cobrindo hoje.

**Feito:**
- Foreground: nova dep `flutter_foreground_task: ^11.0.3` (Kotlin 2.3.20 + Gradle 9.1.0
  do projeto já atendem o requisito Kotlin 2.2.20+/Gradle 8.11.1+; Flutter 3.44.7 OK).
  Novo `services/treino_foreground_service.dart` (canal `calis_treino_v1`, importância
  LOW + `onlyAlertOnce`, tipo `health` = exercise tracker, `stopWithTask: true`,
  `TaskHandler` mínimo sem `onRepeatEvent` — a UI empurra o texto 1×/s).
- `main.dart`: `FlutterForegroundTask.initCommunicationPort()` antes do runApp.
- `AndroidManifest`: `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_HEALTH` + `WAKE_LOCK` e
  o `<service ...ForegroundService android:foregroundServiceType="health">`.
- `player_screen.dart`: `didChangeAppLifecycleState` **não pausa mais** ao minimizar
  (só garante o service + one-shot do longo); `_iniciar` sobe a notificação (pede
  permissão 1×), `_tick` espelha 1×/s (`_fgSincronizar`), `_pausar` mantém "pausado",
  `_finalizar/dispose` derrubam. Sem permissão, o cronômetro segue sem notificação.
- Escudo: `ultimaFaltaCobrivel` (gamificacao.dart) agora retorna **hoje agendado
  pendente** com prioridade sobre faltas passadas (era só `completo.containsKey`);
  sheet (`checkin_screen.dart`) mostra "Cobrir hoje (dd/mm)" nesse caso; backup passa
  a incluir `escudos_v1` (+ invalidate no import).
- Testes: `escudo_test.dart` +3 (hoje pendente, prioridade sobre passada, hoje
  completo/não-agendado → null). 137/137 testes, analyze só com infos pré-existentes.

**Gotchas:**
- Android não tem "ilha dinâmica" padrão: a pílula é a notificação persistente
  renderizada por cada marca (Samsung/Xiaomi/Motorola). Não prometer pixel igual.
- `flutter_foreground_task` exige o nome exato do service no manifest; `health`
  evita a declaração de `specialUse` na Play. `dataSync` teria limite de 6h no
  Android 15 — `health` é o tipo correto p/ exercise tracker.
- Notificação em LOW + `onlyAlertOnce`: atualizar 1×/s não vibra/toca a cada update.

---

## 2026-11-02 — Desarquivar no editor + arquivo guarda a DEFINIÇÃO (v0.108.2)

**Pedido:** no editor do treino, uma linha "N arquivado" (abaixo de "Adicionar de exercícios já
salvos") com ⋮ para **desarquivar** ali — mais intuitivo que na Progressão.

**Feito:**
- `arquivados_repository.dart`: o store passou de `Set<String>` (só nomes) para
  **`List<Exercicio>`** (a DEFINIÇÃO inteira) — assim desarquivar **restaura** o exercício ao
  treino com os mesmos tempos/séries. `build()` é compat (aceita o formato antigo só-nome).
  Helper `nomesArquivados(lista)` p/ a UI; `pegar(nome)` devolve a def.
- `treinos_repository.removerExercicioPorNome` agora **devolve o `Exercicio?` removido** (p/ o
  arquivo guardar).
- `progressao_screen`: deriva o set de nomes via `nomesArquivados`; `_arquivar` = remove do
  treino (pega a def) + `arquivar(def ?? Exercicio(nome:...))`.
- `treino_editor_screen`: linha **"N arquivado(s)" + PopupMenu** (desarquivar cada) →
  `_desarquivarDoEditor(nome)` = `pegar(nome)` + `desarquivar` + re-adiciona a def ao `_t` + salvar.
  `_arquivarExercicio` passa a def (`arquivar(e)`).
- Backup: `chaveArquivados` segue (agora JSON de Exercicio; backup copia a string igual).

134/134 testes, analyze limpo.

---

## 2026-11-02 — Arquivar no editor do treino (v0.108.1)

Além da aba Progressão, o **editor do treino** (`treino_editor_screen.dart`) ganhou "Arquivar":
o `_ExercicioRow` trocou o X por **PopupMenuButton** (Arquivar/Excluir) + handler
`_arquivarExercicio(e)` = `arquivadosProvider.arquivar(e.nome)` + remove do `_t` local por nome
(setState) + `salvar(_t)` + `removerExercicioPorNome(e.nome)` (os outros treinos). Mesmo efeito
da Progressão. analyze limpo.

---

## 2026-11-02 — Arquivar exercício (progressão por dificuldade) (v0.108.0)

**Pedido:** ao subir a dificuldade de um movimento (ex.: flexão declinada +5,5cm), aposentar a
versão antiga sem perder o histórico; o exercício arquivado vai pro FIM da Progressão com aviso;
documentar + avisar a Muse.

**Feito (app):**
- `services/arquivados_repository.dart`: `arquivadosProvider` (AsyncNotifier<Set<String>>, chave
  `prog_arquivados_v1`, JSON lista de nomes). **Local + backup; NÃO sincroniza** (é organização da
  visão; e o arquivado já sai dos treinos sincronizados — o sync usa união-por-id, que não casa
  com set-de-strings).
- `services/treinos_repository.dart`: `removerExercicioPorNome(nome)` — tira o exercício (por nome)
  de TODOS os treinos (fora do cronômetro e do check-in); preserva a progressão (que é por nome).
- `features/progressao/progressao_screen.dart`: `_desenvolvimento` põe os arquivados no FIM
  (ordem relativa preservada); `_ExercicioProgressoCard` ganhou `arquivado` (opacidade 0.6 + chip
  "Arquivado") e trocou o IconButton de limpar por **PopupMenuButton** (Arquivar/Desarquivar +
  Limpar progressão). Arquivar = `arquivadosProvider.arquivar` + `removerExercicioPorNome`
  (com confirmação + snackbar). Desarquivar só tira do set (re-treinar = re-adicionar a um treino).
- `services/backup_service.dart`: `chaveArquivados` em `_chavesDados` + invalidate.

**Muse (coordenação, `/opt/taskix-chat`, já deployado antes):** o coach agora entende VARIAÇÕES/
NÍVEIS (mesmo nome-base + sufixo de dificuldade = mesma movimentação; queda de reps na versão
difícil = nova linha de base, não regressão) e só cobra platô de exercício `[ativo]` (em treino
atual); o arquivado sai dos treinos → vira `[fora dos treinos]` → a Muse ignora o platô dele.
`calis_resumo.py` marca `[ativo]`/`[fora dos treinos]` por exercício.

**Decisão de produto (reutilizável):** progressão por dificuldade = **criar exercício novo** p/ a
variação dura (gráfico zerado honesto) + **arquivar** o antigo. **NÃO renomear** (renomear migra/
funde o histórico → falsa regressão). Progressão é por NOME; gráfico vem dos registros, não dos
treinos → remover do treino não apaga o histórico.

**Gotcha:** o Write anexou `</content>` no fim do arquivo novo de novo; conferir o tail.

---

## 2026-10-30 — Medidas: histórico guarda TODAS as medições (v0.107.1)

**Sintoma (usuário):** "no histórico só aparece a última medição que eu fiz" — ele quer
ver todas, nas datas que fez, medida por medida.

**Causa:** o fluxo de "Nova medição" fazia **upsert por dia**. `_novaMedicao` abria o editor
com `inicial: doDia(hoje)` e o `_salvar` usava `id: (widget.inicial ?? doDia(_data))?.id`.
Ou seja: se já havia uma medição no dia, cada "Nova medição" REAPROVEITAVA aquele id →
sobrescrevia a anterior. Com testes feitos no mesmo dia, sobrava exatamente 1 registro (o
último). Pior: ao trocar a data no editor, o `?? doDia` podia sequestrar o id de outro dia.

**Fix (só UI, `widgets/medidas_bloco.dart`):**
- `_novaMedicao` → `_abrirEditor(inicial: null, ...)` SEMPRE (registro em branco novo).
- `_salvar` → `id: widget.inicial?.id` (reaproveita id só ao EDITAR uma linha do Histórico).
- Removido `MedidasNotifier.doDia` (`medidas_repository.dart`), que virou código morto.
  `salvar` segue upsert por id; ids diferentes convivem no mesmo dia.

**Lição:** "dedupe por dia" brigou com o modelo mental do usuário (cada medição = 1 item do
histórico). Quando o recurso é um DIÁRIO/histórico, o default é append, não merge.

---

## 2026-10-30 — Medidas: ícone de régua + aba Histórico/comparação (v0.107.0)

**Feedback do usuário:** (1) ícone de medidas (`monitor_weight_outlined`) parecido demais
com o de notas → trocar por uma **régua**; (2) poder acompanhar o **histórico** e comparar a
evolução de cada medida ao longo do tempo.

**Feito (`widgets/medidas_bloco.dart`):**
- Ícone único `_iconeMedidas = Icons.straighten` (régua), usado no botão da AppBar, no
  cabeçalho e no estado vazio.
- `_MedidasSheet` ganhou sub-abas via `SubAbas` (mesmo componente da Progressão/Check-in):
  **Gráfico** (chips de métrica + `_PainelMetrica`, o que já existia) e **Histórico**
  (`_TabelaHistorico`).
- `_TabelaHistorico`: tabela rolável na horizontal, linhas = medições (recente em cima),
  colunas = Data + 5 métricas. Cada valor traz uma setinha de evolução vs. o **valor
  anterior cronológico daquela métrica** (pulando medições sem ela): verde subiu
  (`AppColors.prep`), vermelho desceu (`AppColors.danger`). Delta pré-computado por
  `(id, métrica)`. Tocar numa linha → editor.
- Excluir saiu dos cards de lista (removidos) e foi p/ o **editor** (`IconButton` de lixeira
  no cabeçalho quando editando → confirma → `remover` → `pop('excluiu')`). O editor agora
  devolve `'salvou'`/`'excluiu'`/`null`; o pai mostra o snackbar (salvo / desfazer da
  exclusão, com snapshot capturado ANTES de abrir o editor).
- i18n: `grafico`, `salvo`, `semDadosMetrica`, `medidasLegenda` (pt/en/es); `historico` já
  existia.

**Nota:** nenhuma mudança de dados/model/sync — só UI. O store `medidas_v1` segue igual.

---

## 2026-10-30 — Medidas do corpo (peso + circunferências) com gráfico (v0.106.0)

**Pedido:** botão ao lado das notas no Check-in; abre data + peso; gráfico
inteligente de aumento/diminuição; também medidas: peso, cintura, braço, peito, coxa.

**Feito (seguindo o molde do bloco de notas):**
- `models/medida.dart`: `Medida` (`id`/`data`/`peso`/`cintura`/`braco`/`peito`/`coxa`
  + `atualizadoEm`). `data` normalizada p/ meia-noite. Valores opcionais (`double?`);
  `toJson` OMITE campos nulos (não vira 0 no round-trip). Enum `MetricaCorporal`
  (ordem = ordem de exibição) + extension `.unidade` (peso=kg, resto=cm) + `valorDe`.
- `services/medidas_repository.dart`: `medidasProvider` (AsyncNotifier, chave
  `medidas_v1`), ordenado por data desc. `salvar` = upsert por id (ignora vazio);
  `doDia(dia)` acha a medição do dia p/ editar no lugar de duplicar; `remover`;
  `restaurar` (desfazer). Mesmo padrão/segurança do notas_repository.
- `widgets/medidas_bloco.dart`: `MedidasButton` (AppBar, à ESQUERDA do `NotasButton`)
  + folha com seletor de métrica (chips), painel (valor atual + variação desde a 1ª e
  vs. anterior em pílulas verde/vermelha) e **gráfico por CustomPainter**
  (`_GraficoMedidaPainter`) — linha com segmentos coloridos pela direção (sobe=verde
  `AppColors.prep`, desce=vermelho `AppColors.danger`, igual=cinza), último ponto no
  accent, rótulos de min/máx e datas das pontas. Editor (`_EditorMedicaoSheet`) com
  date picker + 5 campos numéricos (aceita vírgula ou ponto). Excluir tem desfazer via
  snackbar. **Sem pacote de chart** (como a Progressão).
- Plugado no `checkin_screen.dart` (`actions: [MedidasButton(), NotasButton(), MoedasBadge()]`).
- **Sync** (`sync_service.dart`): novo store `medidas` em TODOS os pontos (import,
  `_mergeChave`/`_aplicarChave`, `_push`, `_estado`/`_estadoDe` com novo param `mm`,
  `_invalidar`, `ref.listen`). **Backup em arquivo** (`backup_service.dart`): `chaveMedidas`
  em `_chavesDados` + invalidate. União por id como os outros.
- i18n: entradas em `l10n/strings.dart` (pt/en/es).
- Teste: `test/medida_test.dart` (round-trip, normalização de data, `temAlgo`, `valorDe`,
  unidade, omissão de nulos). 6/6 verdes.

**Gotcha do harness (anotado):** a ferramenta de escrita anexou `</content>`/`</invoke>`
literais no fim de alguns arquivos gerados; o `flutter analyze` apontou "expected
executable" na última linha. Fix = remover as linhas de tag. Conferir o tail de arquivo
recém-criado quando o analyze reclamar da última linha.

---

## 2026-10-30 — Card pré-treino não abria no 1º treino (v0.105.1)

**Sintoma (usuário):** "não está abrindo card sempre que eu começo um treino".

**Causa:** `iniciarTreinoComCard` (`features/cards/card_pretreino.dart`) decidia mostrar o
card lendo o VALOR SÍNCRONO dos providers:
`ref.read(cardsProvider).value ?? const <String>[]`. O `cardsProvider` é um
`AsyncNotifierProvider` (carrega do SharedPreferences) e **não é observado em nenhum lugar
da home** — só na aba Progressão→Cards. Logo, na 1ª abertura do app, a primeira leitura
acontecia no próprio toque em ▶, quando o `build()` async ainda não terminou → `.value` era
`null` → caía no default **lista vazia** → `possuidos.isNotEmpty == false` → **card pulado**.
Depois que o provider carregava (ou se o usuário tivesse aberto a aba Cards antes), aparecia.
Daí o "não aparece *sempre*": sumia no 1º treino pós-abertura, voltava nos seguintes.

**Fix:** awaitar o `.future` em vez de ler `.value` — resolve na hora se já carregado, espera
o load se não:
```dart
final ligado = await ref.read(cardsPreTreinoProvider.future);
final possuidos = await ref.read(cardsProvider.future);
```
Envolto em `try/catch` para que uma falha de carregamento NUNCA trave o início do treino
(apenas pula o card). As guardas `context.mounted` já existentes cobrem o gap assíncrono.

**Gotcha p/ lembrar:** ao decidir fluxo com base em `AsyncNotifierProvider` que o usuário
pode disparar antes de você observar em algum lugar, use `.future` (await), não `.value`
(síncrono) — senão você lê `AsyncLoading`/`null` e cai no default silenciosamente.

---

## 2026-10-18 — Bloco de notas no Check-in (v0.105.0)

**Pedido:** ícone de notas à esquerda das moedas na aba Check-in; ao clicar, bloco com
ferramentas desfazer/editar/limpar/copiar/fechar; suportar várias notas (não só uma).

**Feito:**
- Novo model `models/nota.dart` (`id`/`texto`/`atualizadoEm` + `notasParaTexto()` pura)
  e `services/notas_repository.dart` (`notas_v1`, CRUD + `restaurar()` p/ o desfazer).
- Nova UI `widgets/notas_bloco.dart`: `NotasButton` (com badge da qtd) + `_BlocoNotasSheet`
  (toolbar com os 5 botões + lista de cards + "Nova nota"). Editores com debounce 500ms,
  histórico de snapshots (máx 30) p/ o desfazer, confirmação ao limpar tudo.
- `checkin_screen.dart`: `actions: [NotasButton(), MoedasBadge()]`.
- `l10n/strings.dart`: strings pt/en/es do bloco. Backup (`_chavesDados` + invalidate) e
  sync (`notas`, `_estado`, merge, listen) incluídos. Teste `notas_test.dart` (4 casos).

- **Gotcha:** `ConsumerState.build` recebe SÓ `BuildContext` (o `ref` vem de `this.ref`);
  assinar `(context, ref)` dá `invalid_override`. E `AppColors` estático exige
  `ref.watch(temaProvider)` nos widgets persistentes p/ repintar (padrão já documentado).

## 2026-10-14 — v0.104.0: renomear exercício migra o histórico (progressão + check-ins)

Caso real: "Agachamento com peso" → "Agachamento com halteres" orfanou o histórico (o
gráfico agrupa por nome exato) e o `garantirBaseline` ainda criou um gráfico fantasma
novo. Migrei os dados na nuvem na hora (2 progressões + 6 check-ins) e o app ganhou a
migração automática: `ProgressaoNotifier.renomear` + `CheckinNotifier.renomear` (com
dedupe de mesmo dia, sem apagar nada), chamados no `_salvar` do editor ANTES do baseline
(que então não duplica). Se o nome novo já tem histórico, confirma a junção ("Juntar
históricos?"); senão move em silêncio com snackbar de confirmação. 7 testes novos em
`renomear_exercicio_test.dart`. `analyze` limpo nos arquivos novos, `flutter test`
**124/124**. Versão `0.104.0+159`.
## 2026-10-11 — Progressão travava ao trocar reps por carga (v0.103.0)

**Sintoma (usuário):** fazia 21 reps de Rosca direta (plano 3x21@10kg), mas a Progressão
mostrava 15. O histórico real: 22/25/27 reps SEM carga (ago–set) e depois 15 reps × 10kg
(24/09). Nenhum registro novo depois, mesmo concluindo o treino que tem Rosca direta.

**Causa-raiz:** `_registrarRecordes()` em `player_screen.dart` comparava reps e carga
**separadamente e de forma GLOBAL**: só gravava se `repeticoes > maxRepsDeTodosOsTempos`
(=27, do peso corporal) **ou** `pesoKg > maxPesoDeTodosOsTempos` (=10). Logo, 21 reps × 10kg
não passava (21 ≤ 27 e 10 ≤ 10) → progressão com carga **travava** assim que o usuário já
tivesse feito mais reps numa carga menor/zero.

**Fix:** função pura `ehNovoRecorde(anteriores, reps, peso)` em `progressao_repository.dart`,
critério **"não dominado"**: é recorde quando NENHUM registro anterior tem, ao mesmo tempo,
`valor ≥ reps` E `peso ≥ peso`. Assim 21×10kg conta (nenhum registro tem ≥21 reps E ≥10kg),
e repetir/regredir não conta. Usada no player (substitui a comparação global); só "celebra"
recorde quando já havia base (não no 1º registro). Testes: 7 casos em `peso_progressao_test.dart`
(inclui o caso real 21×10kg). **Auto-cura:** o registro certo entra na PRÓXIMA conclusão do
treino; dados antigos não são reescritos.

- **Gotcha:** recordes em exercícios com carga precisam ser avaliados por PAR (reps, carga),
  não por máximos independentes — senão trocar reps por carga "esconde" o avanço.

## 2026-10-11 — Bug da troca de tema (cores estáticas não repintavam) + ajustes no player (v0.102.0)

**Sintoma (relatado):** ao trocar de tema, os quadrados dos dias no Check-in, o contador de
moedas (`MoedasBadge`) e a barra inferior ficavam com as cores do tema ANTERIOR — "como se
não tivesse carregado o tema" (ex.: pôr tema Claro e os quadros continuarem escuros).

**Causa-raiz:** `AppColors` é uma **paleta estática global mutável** (`_pal`, trocada por
`AppColors.aplicarTema` dentro de `buildAppTheme`). Widgets que leem `AppColors.surface`/
`estrela`/`surface2` **direto** (não via `Theme.of`) só mudam de cor quando são
**reconstruídos**. Os culpados eram widgets **persistentes e `const`**: as 3 abas do
`IndexedStack` (`const HomeScreen()`/`const CheckinScreen()`) e o `const [MoedasBadge()]` das
appbars. Ao trocar o tema, só o `MaterialApp` reconstrói; o Flutter **curto-circuita o rebuild
de instâncias `const` idênticas**, então essas subárvores mantinham a paleta velha. O
`context.accent` (via `Theme.of`, InheritedWidget) atualizava — por isso só PARTE da tela
trocava, reforçando a sensação de "meio carregado".

**Fix:** fazer esses widgets persistentes **observarem o tema** — `ref.watch(temaProvider)` em
`RootScreen` (barra inferior), `HomeScreen`, `CheckinScreen`, `ProgressaoScreen` e
`MoedasBadge`. Riverpod reconstrói o **Element** quando o provider muda, **mesmo o widget sendo
`const`** (a identidade `const` não bloqueia rebuild por dependência de provider). Assim as
leituras estáticas de `AppColors` são relidas com a paleta nova, na hora.

- **Gotcha p/ o futuro:** qualquer widget **`const` persistente** que leia cor ESTÁTICA de
  `AppColors` fica stale na troca de tema. Ou ele observa `temaProvider`, ou lê a cor via
  `Theme.of(context)` (que já tem `surface`/`onSurface`/`primary` no `ColorScheme`).
- **Regressão coberta:** `test/tema_troca_repinta_test.dart` reproduz o bug (const + cor
  estática não repinta) e prova o fix (observando o tema, repinta mesmo const).

**Player (mesma release):**
- `~HH:MM` (previsão de término) **saiu de cima da barra** (`_progressoGeral`) e foi para a
  **mesma linha do nome do treino** (`_barraTopo`, à direita, fonte 12 dim; branco no Madeira).
- Com isso o `_progressoGeral` voltou a ter só a barra → **o anel/cronômetro recuperou o
  espaço vertical** (o nº segue `fontSize 244` em `FittedBox` numa `SizedBox(270)` dentro do
  anel 292; nunca foi reduzido no código — o aperto da linha extra é que o fazia parecer menor).

## 2026-10-10 — Previsão de término no player + contraste das moedas no Madeira (v0.101.0)

- **Mostrador `~HH:MM` acima da barra** (`_progressoGeral` em `player_screen.dart`): `Row`
  alinhada à direita com `access_time size 13` + `fmtHora(DateTime.now() + restante)`, estilo
  `dim 12` idêntico ao regressivo de baixo; `SizedBox 6` espelhando o gap inferior. Novo helper
  `_horaFimTreino()` reutilizando `_restanteTreinoSeg()` (sem novo estado). Player já faz
  `setState` a cada 100ms no `_tick`, então `DateTime.now()` se atualiza sozinho — sem precisar
  do `relogioProvider`. Na pausa o tick para (tela congela) e ao retomar a previsão escorrega
  corretamente. Anel/tarjas/controles intocados. `LAYOUT_CRONOMETRO.md` atualizado.
- **Contraste das moedas no Madeira** (`_MoedasGanhasPill`): texto/borda usavam o amarelo fixo
  `estrela #FFC93C`, que some no fundo bege `#D8C7AC`. Pílula agora sensível ao tema via
  `AppColors.brilho == Brightness.light` → ouro escurecido `#8A5A00` (texto + borda) e fundo
  `estrela 18%`; temas escuros mantêm o amarelo. Bege-claro no texto sobre bege seria ainda pior
  (pedido inicial do usuário) — documentado na entrega. `MoedasBadge` e carteira dos Cards já
  usam cores do tema (OK, fora do escopo).
- `analyze` limpo, `flutter test` 108/108. Versão `0.101.0+156`.

---

## 2026-10-08 — Rating: extrato das últimas pontuações (derivado, sem persistência) (v0.100.0)

Pedido do usuário: no fim da aba Rating, um "extrato de tudo que pontuou" — "misto", guardando só as
**últimas 10 pontuações**. Decisão: **derivar dos dados** (sem guardar histórico) — mais simples e
honesto; mostra o que PONTUOU (positivos). Quedas passivas ("−X por não treinar") exigiriam snapshot
diário (ficou de fora; combinado com o usuário).
- **Novo `util/extrato_rating.dart`** (puro, testável):
  - `extratoRating(...)`: para cada dia com conclusão completa OU recorde (janela 60d), o valor é
    quanto aquele dia somou à nota de HOJE — **mesma conta do `ratingDoDia`**: `ratingForma(dados ≤
    dia).total − ratingForma(dados ≤ véspera).total`, com `hoje` FIXO (não mexer na janela, senão dá
    "ganho fantasma"). Rotula "Recorde · <nome>" (PR de reps/peso naquele dia) ou "Treino concluído".
    Insígnia (+10) e escudo (+20) entram como pontuações próprias. Ordena desc, corta em `max`.
  - `ganhoSeTreinarHoje(...)`: `ratingForma(concs + conclusão sintética de hoje) − atual`. Dá positivo
    porque concluir hoje tira "hoje" do neutro na consistência (`_consistencia` linha "k==0 && peso==0
    → neutro") e soma na frequência. 0 se já concluiu hoje.
- **UI** (`_rating()` em `progressao_screen`): seção "Últimas pontuações" (cartão com data DD/MM +
  emoji + motivo + +pts verde) + cartão "Concluir o treino de hoje → +N" (só se >0).
- Testes: `extrato_rating_test.dart` (treino>0, insígnia 10, escudo 20, recorde rotulado, cap 10,
  ganhoHoje >0/0).
- **Reaproveitamento-chave:** o app já tinha `ratingDoDia`/`recompensasDoDia` (ganho-do-dia) — o
  extrato usa a MESMA decomposição, então o número bate com o que o app já mostra no fim do treino.

## 2026-10-08 — Preparação NUNCA depois de descanso (inclui troca de exercícios) (v0.99.2)

Retorno do usuário: a regra "prep só na troca de lado, nunca após descanso" (v0.98.0) valia só
DENTRO do exercício; na **troca de exercícios** o 2º ainda abria com preparação (logo após o
descanso final do 1º). Regra unificada: **preparação só (1) no COMEÇO DO TREINO (1º exercício) e
(2) na TROCA DE LADO; nunca depois de um descanso** (entre séries NEM entre exercícios).
- `montarLinhaDoTempoDe` (`fase.dart`): a prep de abertura do exercício passou a ser gated em
  **`ei == 0`** (bilateral: `if (ei==0) addPrep(0,0)`; unilateral: `if (s==1 && ei==0) addPrep(s,1)`).
  A prep da troca de lado (`addPrep(s,2)`) segue em todo exercício unilateral.
- `treino.duracaoTotalSeg`: loop indexado; `prepInicial = ei==0 ? 1 : 0`; unilateral soma
  `preparacaoSeg * (series + prepInicial)`, bilateral `preparacaoSeg * prepInicial`.
- Testes: os de 1 exercício seguem válidos (ei==0, prep mantida); **novo** teste multi-exercício
  (`widget_test`): 2 bilaterais → só 1 prep no treino, 2º exercício começa em EXECUÇÃO logo após o
  descanso do 1º. Testes de duração single-exercício (280/285) intactos.

## 2026-10-08 — Coach: "Seu momento (14 dias)" = consistência + progressão recentes (v0.99.1)

Refinamento do pedido (v0.99.0): a consistência "do mês" tinha o MESMO vício de janela curta no
começo (poucos dias). O usuário quer **últimos 14 dias** (rolante) = "seu momento / desempenho
atual", e que **combine consistência + progressão** (a de 14 dias já existente, o "em alta").
- `montarResumo`: janela da consistência mudou de `DateTime(ano,mês,1)→hoje` para **rolante**
  `inicio14 = hj - 13 dias` (14 dias incl. hoje). Campos renomeados `consistenciaMes*` → `consistencia*`.
- UI (`_ResumoView`): novo título **"Seu momento (14 dias)"** agrupando **Consistência (14 dias)** +
  **Em alta (14 dias)** (progressão). Projeção ("No seu ritmo") ficou num bloco separado abaixo.
- Teste atualizado: treino seg/qua, janela 04–17/06 → 4 agendados, 3 feitos = **75%** (seg 1 e qua 3
  caem fora da janela).
- **Lição (reforço de v0.99.0):** métrica de "forma/momentum" deve usar **janela rolante** (não
  calendário mês/semana) p/ não distorcer no início do período; e ganha significado quando une
  aderência (consistência) + evolução (progressão) no MESMO horizonte (14d aqui).

## 2026-10-08 — Coach: consistência do mês substitui o "ranking"; aba renomeada (v0.99.0)

Feedback do usuário sobre o "Resumo inteligente" (v0.97.x): o **"melhor ritmo/semana do ano até
aqui" soava FALSO** — com ranking no mesmo ponto da semana, no começo da semana quase toda semana
empata e fica trivialmente em 1º (segunda treinada = "melhor do ano"). Lição: **ranking de janela
muito curta/parcial é hollow** — vira elogio vazio. Substituído por métrica de aderência real.
- **Removido:** `rankingPos`/`rankingTotal`/`temRanking` + bloco de cálculo (mapa por semana no ano)
  + cartão "Ranking do ano" + 2 linhas da frase. Nada em `lib/` referencia mais ranking.
- **Adicionado — consistência do mês:** `consistenciaMesPct/Feitos/Total` em `ResumoSemana`;
  em `montarResumo`, varre do **dia 1 do mês até hoje** os dias AGENDADOS (`agendados` = `diasAgendados`),
  conta quantos foram concluídos (conclusão `completo` OU coberto por escudo) → %. Cartão
  "Consistência do mês" (`📅`, verde ≥80% / âmbar ≥50%). Getter `temConsistencia = total > 0`.
- **Aba renomeada:** `['Evolução','Rating','Cards','Resumo']` → `[...,'Coach']` (`progressao_screen`).
  O card da voz segue "Treinador"; o header interno segue "Resumo da semana".
- Teste de ranking → teste de consistência (`treinador_test.dart`: treino seg/qua, 6 agendados no mês,
  3 feitos → 50%).

## 2026-10-08 — Unilateral: prep na troca de lado, mas exec direta após descanso (v0.98.0)

Pedido do usuário: em exercício de dois lados, QUERER preparação **na troca de lado**, mas **após o
descanso ir direto para a execução** (sem prep). Inverte parcialmente a v0.94.0 (que tirou toda prep
da troca de lado). Regra nova em `montarLinhaDoTempoDe` (`models/fase.dart`):
```
for s in 1..series:
  if s == 1: addPrep(s, 1)   // prep SÓ no começo do exercício
  addExec(s, 1)
  addPrep(s, 2)              // prep na TROCA de lado (antes do lado 2), toda série
  addExec(s, 2)
  addDescanso(s)             // após o descanso, próxima série começa em addExec(lado1)
```
- Preparações no unilateral = **series + 1** (1 no começo + 1 por série na troca). `preparacaoSeg<=0`
  → `addPrep` pula (sem fase) → 0, consistente.
- `treino.duracaoTotalSeg`: unilateral agora soma `preparacaoSeg * (series + 1)` (era 1×). O player
  (`player_screen`) já deriva a duração da lista de fases → não precisou mexer.
- "A seguir" durante o lado 1 agora aponta a PREP (lado 2) — correto (há prep vindo); `descricaoEtapa`
  intacto.
- Testes atualizados: `player_logic_test.dart` (prox após lado1 = preparacao; 3 preps; exec direta pós
  descanso) e `widget_test.dart` (12 fases, 3 preps, duração 174, lado2 1º aparece como prep).
- ⚠️ A v0.94.0 tinha o comportamento oposto ("troca de lado SEM prep"); isto o substitui — não
  reintroduzir a versão sem-prep sem rever este pedido.

## 2026-10-08 — Resumo justo: comparação no mesmo ponto da semana + recordes 14d (v0.97.1)

Feedback do usuário sobre a v0.97.0: comparar a semana ATUAL (parcial) contra a semana passada
CHEIA é injusto ("−2 vs. a passada", "9ª de 10"); e os recordes deviam ser de **14 dias** (não 7).
- **Delta justo (mesmo ponto):** novo campo `completosAteHojeAnterior` = conclusões da semana passada
  **só até o mesmo dia-da-semana de hoje** (`limiteAnterior = inicioAnterior + (hj.weekday-1) dias`).
  `deltaCompletos` passou a usá-lo (placar + frase, "vs. a passada até <dia>"; empate = "mesmo ritmo").
- **Ranking no mesmo ponto:** no loop do ranking, conta cada semana só enquanto `dd.weekday <= hj.weekday`.
  E `temRanking` agora exige **pódio** (`rankingPos <= 3`) — ranking é reforço positivo, não "vergonha";
  textos "até agora"/"até aqui" (é ritmo parcial, honesto).
- **Recordes 14 dias:** `if (dias <= 14)` (era 7) + rótulo "Recordes dos últimos 14 dias".
- `completosAnterior` (semana cheia) foi **mantido** no modelo; só o delta/ranking viraram "mesmo ponto".
- Testes novos em `treinador_test.dart`: delta justo (parcial×parcial → 0, não −2 nem comparar com cheia),
  recorde de 10 dias atrás aparece (janela 14d). Os testes antigos de delta/ranking seguem válidos
  (no exemplo de quarta-feira, "até quarta" = semana cheia).
- **Lição:** métrica de período em app de hábito deve comparar **janelas equivalentes** (mesmo ponto),
  senão o meio da semana sempre "perde" contra a semana cheia e desmotiva. Reutilizável p/ outros apps.

## 2026-10-08 — Resumo "mais IA": frase natural + projeção + ranking + sparkline (v0.97.0)

Pedido: deixar o Resumo com **mais informação** e **"mais cara de IA"**, **tudo grátis e offline**
(sem LLM). Tudo on-device em `treinador.dart` (lógica pura, testável) + UI em
`features/progressao/progressao_screen.dart` (`_ResumoView`):

- **Exercício em alta (14 dias):** maior ganho **relativo** de reps na janela (`agruparPorExercicio`,
  registros com `data >= hoje-14`; `de` = mais antigo na janela, `para` = melhor na janela; só se
  `para > de`). Campos `altaNome/altaDe/altaPara` + getters `temAlta/altaPct`.
- **Projeção ("No seu ritmo"):** dias CONCLUÍDOS distintos nos últimos 28 / dia = ritmo; estima dias
  até o próximo tier de `tiersPremios` acima de `nivelInfo().atual` (clamp 1..120). Honesto: ignora
  possíveis quedas de nível (otimista, por isso "no seu ritmo"). Campos `projDias/projRotulo/projPorSemana`.
- **Ranking pessoal:** posição da semana atual entre as semanas (início seg) com conclusões no
  último ano; `rankingPos=1` = melhor. `temRanking` exige `rankingTotal >= 3` (evita "1º de 1").
- **Micro-gráfico:** `completosPorSemana` = completos por semana nas últimas 8 (antiga→recente);
  widget `_Sparkline8` (barras, última em `accent`).
- **Frase-resumo:** `_montarFrase(...)` monta 1-2 frases **determinísticas** dos números (completos+delta,
  sequência, em alta/recorde, ranking, pior/melhor dia). Card `_FraseTreinador` com `Icons.auto_awesome`.
- Novos campos em `ResumoSemana` com **defaults** (não quebram construções via `montarResumo`).
- Testes novos em `treinador_test.dart` (sparkline 8 células, frase cita treinos, em-alta dentro/fora
  da janela de 14d, projeção > 0, ranking 1º de 3).
- **Decisão (honesta, registrada p/ não re-perguntar):** "cara de IA" = apresentação + inferência; a
  frase templada on-device entrega ~90% da sensação **sem LLM/backend**, mantendo o diferencial do
  app (**offline, privado, grátis**). LLM (ex.: gateway Zen do Cread) ficou como "talvez depois",
  opt-in — quebraria offline/privacidade/custo.

## 2026-10-06 — Duração em minutos + versão na Config + moeda→Cards (v0.96.0)

Três pedidos:
- **Duração em minutos (longo):** `_TempoLinha` ganhou `emMinutos`+`maximo`; ± anda 60s e a
  digitação é em minutos (×60). No editor, a linha de execução vira "Duração (min)" quando
  `_longo` (teto 7200s = 2h); ao ligar `_longo`, `_exec` sobe p/ ≥60 (campo não mostra "3s").
- **Versão na Config:** tirei o `v$kVersao` (e o `_mostrarDebug` dev, com datas Ago/2026
  hardcoded) de perto do "Calis Timer" na home; a versão agora é um rodapé em `config_screen`.
- **Moeda → Cards:** `services/navegacao.dart` com `abaSolicitada` + `progressaoVistaInicial`
  (ValueNotifier). `MoedasBadge` tocável seta os dois; `RootScreen` escuta `abaSolicitada`
  (troca aba) e `ProgressaoScreen` escuta `progressaoVistaInicial` (troca segmento p/ Cards).
  IndexedStack constrói todas as telas → os listeners já estão ativos ao tocar.
- UI apenas; 95 testes seguem.

---

## 2026-10-06 — Exercício "longo" (bicicleta): min:seg + segue minimizado (v0.95.0)

Pedido: exercício longo (bicicleta, 15min) deve mostrar **min:seg** (número crú fica enorme) e
**não pausar com o app minimizado**, com **notificação no fim**. Decisão: 1 interruptor por
exercício faz as 3 coisas.
- `Exercicio.longo` (novo bool; migração default false; copy/duplicar/toJson/fromJson).
- Editor: switch "Exercício longo (bicicleta)"; ao ligar, pede permissão de notificação.
- Player: `_faseAtualLonga` (olha `widget.exercicios[fase.exercicioIndex].longo`). `_anel` passou a
  receber `String numero`; `_mmss(ms)` formata "m:ss" quando longo (senão '$segundos').
- **Segundo plano (robusto, sem foreground service):** `didChangeAppLifecycleState` NÃO pausa se
  longo — agenda a notificação do fim (`LembretesService.agendarFimExercicio`, one-shot id 4400) e
  segue; o `Stopwatch` anda pelo relógio. No `_tick`, teto do delta é "solto" p/ longo (24h) → ao
  voltar, SE ACERTA pelo relógio (catch-up). Em bilateral/normal continua pausando (teto 1000ms).
  Cancela a notif em resume/_iniciar/_pausar/dispose. ⚠️ Timer Dart não tica de verdade em 2º
  plano no Android — o certo é catch-up + notificação agendada (foreground service = evitado).
- Testes: round-trip JSON de `longo`. 95 testes.

---

## 2026-10-06 — Unilateral: preparação só no começo do exercício (v0.94.0)

Pedido: exercício que troca de lado não deve ter preparação na troca — só **entre
exercícios diferentes**. Antes, `montarLinhaDoTempoDe` (unilateral) fazia
`prep(l1) exec(l1) prep(l2) exec(l2) desc` **por série** (prep antes de cada lado, toda série).
- Novo (`models/fase.dart`): `addPrep(1,1)` **UMA vez** no começo do exercício; depois
  `for série: exec(l1) exec(l2) desc` (sem prep na troca de lado nem entre séries).
- ⚠️ **2 fontes modelam o tempo** — alinhei as duas: `Treino.duracaoTotalSeg` (estimativa)
  também passou de `preparacaoSeg*2*series` → `preparacaoSeg` (1×) no unilateral.
- Testes atualizados (mudança de comportamento, não bug): `player_logic_test` (próxima etapa
  do lado 2 = execução, não prep; 1 prep) e `widget_test` (10 fases, 1 prep, dur 154).

---

## 2026-10-06 — Moedas no topo + placar do Resumo em 1 linha (v0.93.1)

- `widgets/moedas_badge.dart` (`MoedasBadge`): pílula "🪙 \$N" (some com gami off). Adicionada
  nas AppBars: Home (antes do botão Config, "ao lado de configurações") e `actions` do Check-in
  e da Progressão (canto superior direito).
- Resumo: os 2×2 `_StatTile` (altos) viraram `_PlacarCompacto` — 1 linha com 4 células
  (Completos±/ Sequência+rec / Dias / Rating±) separadas por divisórias. `_StatTile` removido.
- UI apenas (sem lógica). 94 testes seguem verdes.

---

## 2026-10-04 — Rating por categoria + gargalo + i18n documentado (v0.93.0)

Rodada de sugestões (outra IA). Decisões do usuário: escudo NÃO proativo; i18n só pré-Play-Store.
- **Gráficos por categoria:** `seriesRating()` novo em `gamificacao.dart` → `SeriesRating{total,
  consistencia,frequencia,progressao}` (recalcula cada componente por semana). `_GraficoLinha`
  ganhou `altura`+`cor`. `_rating()` rotula "Tendência · Geral" e adiciona 3 `_CategoriaRating`
  (Consistência=rest, Frequência=prep, Progressão=exec) com valor atual x/máx + mini-gráfico.
- **Gargalo do Rating** (`treinador.dart`): componente mais fraco por **fração do teto**
  (cons/400, freq/200, prog/400); dica direcionada. **Dedup:** se o fraco é progressão e já há
  platô, não repete. `rf` (RatingForma) agora é capturado p/ reusar os componentes.
- **Risco + escudo:** `montarResumo(temEscudoReserva)` → texto menciona o 🛡️ de reserva (honesto:
  "se faltar", pois o escudo cobre a falta DEPOIS; **não** proativo — decisão do usuário).
- **Cap de dicas 3→4** (o ponto fraco não some tão fácil).
- **i18n:** DOCUMENTADO como pendência pré-Play-Store em `LANCAMENTO.md` (áreas PT-inline: player,
  check-in, escudo, cards, treinador/sub-abas). NÃO implementado (PT-first até decidir en/es).
- Testes `treinador_test`: +risco-com-escudo, +gargalo-progressão. Total do app: 94.

---

## 2026-10-04 — Sub-abas "sublinhado" + revisão do Resumo (v0.92.0)

Usuário escolheu o estilo **Sublinhado** (da galeria de 12 estilos de sub-aba) e passou uma
review de outra IA. Veredito e ações:
- **Sub-abas:** novo `widgets/sub_abas.dart` (`SubAbas`: texto + traço animado sob o ativo,
  `Expanded` por aba). Substitui o `SegmentedButton` na **Progressão** e no **Check-in**.
  Resolve o aperto de 4 segmentos.
- **#2 "Ver conquistas" ia pro calendário:** deep-link via `checkinVistaInicial`
  (`ValueNotifier<int?>` em `checkin_repository`; ⚠️ **StateProvider não está exportado** nesta
  versão do Riverpod → usei ValueNotifier + listener no `initState/dispose` do CheckinScreen).
  Resumo seta `checkinVistaInicial.value=1` e troca de aba.
- **#3 "Completos" contava dias:** virou contagem de SESSÕES (`.length`, sem dedup por dia).
- **#5:** documentei a aproximação do `ratingAnterior` (agenda atual). Gami OFF: Resumo é
  inalcançável (segmentos só com gami on) — sem ação.
- **Bônus "risco de hoje"** (dica mais agêntica): hoje agendado + não concluído + `sequencia>0`
  → "sua chama está em risco" (ação `treinos`). Prioridade máxima entre os insights.
- **i18n (#1):** NÃO feito — é APP-WIDE (check-in/escudo/cards/config também são PT inline), não
  só o Treinador. Fica como tarefa dedicada se o alvo for en/es. (App usa `Strings(idioma)` com
  `_t(pt,en,es)`.)
- Testes `treinador_test`: +sessões, +risco-de-hoje, +sem-risco-quando-concluído. 92/92.

---

## 2026-10-04 — Resumo/Treinador on-device + fix modo Desempenho (v0.90.3 / v0.91.0)

**v0.90.3 (fix):** `HomeLayout.desempenho` não tinha `_SeletorDias` e a lista era fixa em
`diaDeHoje` → só dava pra ver hoje. Agora mostra o seletor e usa `_dia` (rótulo: hoje = nome+data,
senão só o nome do dia).

**v0.91.0 (feature — "algo mais agêntico"):** TREINADOR on-device. Usuário escolheu: **regras no
aparelho** (offline/privado, sem LLM) e **placar + dicas** juntos; e colocar **dentro da Progressão**
(sub-aba) "por enquanto", não aba nova.
- `util/treinador.dart` (PURO, testável): `montarResumo(concs,treinos,prog,diasCheckin,{hoje,diasEscudo})`
  → `ResumoSemana` (completos vs semana passada, sequência+recorde, dias, rating vs 7d, recordes 7d,
  e até 3 `Insight`s priorizados). Insights: **platô** (exercício ativo há mais tempo sem recorde ≥10d
  → ação `progressao`), **meta próxima** (recorde de sequência ou próxima conquista → `conquistas`),
  **ponto fraco** (dia da semana que mais falha no mês → `treinos`), **reforço** (dia 100%) + fallback
  boas-vindas. `Insight` carrega `InsightAcao` (enum) + label; a UI mapeia a ação p/ navegação.
- Progressão ganhou o 4º segmento **Resumo** (`_ResumoView` + `_StatTile` + `_InsightCard`). 4
  segmentos → reduzi a fonte do SegmentedButton p/ 11 + `visualDensity.compact`.
- **Navegação das ações:** `ProgressaoScreen.onIrParaAba` (passado pelo `RootScreen` =
  `setState(_aba=i)`); dentro da Progressão, "Ver progressão" troca o segmento local (`_vista=0`).
- Testes: `test/treinador_test.dart` (placar/delta/sequência, platô, recorde recente, fallback,
  exercício fora do treino não gera platô). **Escopo:** só leitura/sugestão; nenhuma ação edita dados
  ainda (as ações são navegacionais). Camada "Treinador IA" (LLM, opt-in) fica p/ depois.

---

## 2026-10-03 — Cards motivacionais: pré-treino + coleção + economia (v0.90.0)

Pedido: recompensa ANTES do treino (hoje só há depois). Cards com mensagens, com
coleção + economia. Usuário aprovou minhas 4 sugestões (1 card grátis inicial;
moeda por dias de sequência; card em TODO início; moedas acumulam na coleção cheia).

**Recorte das artes:** 2 imagens-mosaico (4×2) → 16 PNGs em `cards/` (root) via PIL
(detecção de bandas por brilho médio + bbox exato por célula; os gaps de COLUNA
têm glow — threshold 28 sem merge). Copiados p/ `app/assets/cards/` (+ pubspec).

**Catálogo/economia (`util/cards_catalog.dart`):** 16 `CardMotivacao{id,asset,titulo,
selo,cor}`; `kCustoCard=50`, `kMoedasPorMarco=10`, `kMarcoDias=3`, `kCardInicial='meta'`.

**Estado (local, NÃO sincroniza — como som/tema):**
- `services/moedas_repository.dart` — `moedasProvider` (int). `moedasGanhasPorStreak(streak,
  creditado)` = `(floor(streak/3)-floor(base/3))*10`, `base=0 se streak<creditado` (reset).
  `creditarPorStreak` (idempotente; persiste `moedas_cred_streak_v1`) + `gastar`.
- `services/cards_repository.dart` — `cardsProvider` (List<String> ids; 1ª vez dá o starter);
  `comprar()` sorteia um card não possuído (NÃO mexe em moedas — UI gasta antes);
  `cardsPreTreinoProvider` (bool, toggle do card pré-treino). Helpers `cardsFaltando`/`colecaoCompleta`.

**UI:**
- `features/cards/card_pretreino.dart` — `iniciarTreinoComCard(ctx,ref,...)`: se treino inteiro +
  toggle on + possui cards, mostra 1 card aleatório (evita repetir o último) e então abre o player.
  **Os 3 pontos de "iniciar treino" (home `_rodar`, play-circle, editor) passaram a usar esse helper.**
- Progressão ganhou a sub-aba **Cards** (`_Colecao`): carteira 🪙 + "Comprar \$50" + grade 3-col
  (frente = `Image.asset`; faltando = `_CardBack`); compra = `gastar`→`comprar`→`_RevelarCardDialog`
  (flip em Y: começa de costas e vira). Segmento "Desenvolvimento" renomeado p/ "Evolução" (caber 3).
- Player credita moedas no `_marcarCompleto` e mostra `_MoedasGanhasPill` ("🪙 +\$N") no sucesso.
- Config: switch "Card antes do treino" (`cardsPreTreinoProvider`), texto PT inline.

**Testes:** `test/cards_test.dart` (lógica de moedas 3-dias/idempotente/reset + catálogo +
repos com `SharedPreferences.setMockInitialValues`). Pendências anotadas: cards/moedas NÃO
sincronizam (v1 local); i18n do toggle em PT inline.

---

## 2026-10-03 — Novo troféu: ESCUDO (v0.89.0)

Troféu raro que PROTEGE a sequência. Pedido detalhado do usuário (3 decisões via
AskUserQuestion: usar=cobre a última falta · sorteio=garantido · máx 1 guardado).

**Arquitetura (espelha as insígnias):**
- `models/escudo.dart` — Escudo{ganhoEm, usadoEm?}; `usado` = usadoEm!=null; id=chaveDia(ganhoEm).
- `services/escudo_repository.dart` — `escudoProvider`; `ganhar(dia)` (só se não há guardado =
  máx 1), `usar(diaCoberto)`; helpers `temEscudoDisponivel`/`diasCobertosPorEscudo`/
  `diasEscudoGanho`/`escudosDoMes`. Chave `escudos_v1`.
- `util/insignias.dart` — sorteio: `candidatosEscudo` = 13..26 **sem o 20** (marco de fogo);
  `alvoEscudo(semente, inicioSeq)` = _hashDia determinístico → 1 dia-alvo na janela.
- `util/gamificacao.dart` — `diasEscudo` threadado em `_completoPorDia`/`sequenciaIninterrupta`/
  `sequenciaRecorde` (dia coberto = COMPLETO → mantém a corrente). `inicioSequenciaAtual` (âncora
  do sorteio) e `ultimaFaltaCobrivel` (dia que o escudo cobre = a quebra da corrente; ⚠️ limitado
  ao 1º treino p/ não cobrir PRÉ-história). `_bonusEscudos` (+20/escudo do mês, como o de estrela)
  em `RatingForma.bonusEscudos`/`totalComBonus`. `PremioTipo.escudo` + `recompensasDoDia(ganhouEscudo)`.

**Ganho (player `_marcarCompleto`):** streak de hoje (com cobertos) em [13,26]\{20} + `!temEscudo`
+ `alvoEscudo(semente, inicioSeq)==streak` → `escudoProvider.ganhar(hoje)`. **Conflito:** se escudo E
insígnia caem hoje, escudo tem prioridade e a insígnia é registrada p/ `hoje+1` (só calendário, sem
baú). Cerimônia: `ChestItem.escudo` (escudo voa do baú + pill +20) via `_bauEscudo`.

**UI check-in:** `_Celula` ganha estado `escudo` (🛡️ no lugar de estrela/pontinhos no dia coberto);
banner `_EscudoDisponivel` + folha `_UsarEscudoSheet` (cobre a `ultimaFaltaCobrivel`); `_QuadroInsignias`
mostra 🛡️ do mês junto das ⭐. Home (stat de sequência) e Progressão (Rating +20 + gráfico) threadam
o escudo. **Sync:** `escudos` entra no `sync_service` (merge/apply/push/fingerprint/invalidate/listen).

**Escopo deliberado:** escudo afeta a SEQUÊNCIA (chama) e o Rating, **não** os níveis de conquista
(medalha/troféu têm orçamento de falhas próprio). Cor `AppColors.escudo` (ciano #34D1C9).
Testes: `test/escudo_test.dart` (janela/skip-20/repair/rating) + caso escudo no `chest_conteudo_test`.

---

## 2026-10-03 — Insígnias logo após a última semana (v0.88.1)

Fix do v0.88.0: o `_QuadroInsignias` tinha sido posto **depois** de um `Expanded(GridView)`
no Column → o Expanded comia todo o espaço vertical e **empurrava** o quadro p/ o **rodapé**
da tela (longe da última semana). 🧠 **Regra:** num `Column`, um filho depois de um
`Expanded` fica colado embaixo. Fix: `GridView` com **`shrinkWrap:true` +
`NeverScrollableScrollPhysics`** (encolhe p/ a altura das semanas) e o Column inteiro dentro
de um `SingleChildScrollView` (rola se não couber). Aí o `_QuadroInsignias` vem **logo após**
a última semana. Bônus: bottom-padding do grid 16→8 p/ não afastar.

---

## 2026-10-03 — Sequência no Check-in, insígnias abaixo, logo ajustado (v0.88.0)

Dois ajustes de uso real:

**1) Reorg do Check-in (`checkin_screen.dart`).** A sequência (chama) estava na aba
**Galeria** (`_GaleriaConquistas` → `_StreakCard`, card grande com "dias no total").
Pedido: trazer p/ o **Check-in**, em **linha curta** no topo (acima do calendário), SEM o
total; e descer as **insígnias do mês** (`_QuadroInsignias`) p/ **baixo do calendário**.
- Novo widget `_SequenciaLinha` (ConsumerWidget): lê `sequenciaIninterrupta` +
  `sequenciaRecorde` e renderiza uma linha *"🔥 Sequência: X dias • Recorde: Y dias"* com o
  mesmo esqueleto visual do `_QuadroInsignias` (container surface/line, radius 12, padding
  h14/v8). `maxLines:1 + ellipsis`.
- No `_calendario`: `_SequenciaLinha` entra onde estava o `_QuadroInsignias` (acima de
  `_LinhaDias`); o `_QuadroInsignias` foi movido p/ **depois** do `Expanded(GridView)` → fica
  no rodapé, abaixo do calendário.
- `_StreakCard` **removido** (e as vars `sequencia`/`total`/`totalDiasConcluidos` que só ele
  usava). A Galeria agora começa direto nas conquistas → medalhas/troféus sobem.

**2) Logo da home grande demais (fix do v0.87.0).** Inset 10.8% (110/1024) cortava a COROA
do cronômetro (topo ~y78) e o botão lateral. 🧠 **Geometria (perfis de brilho do
`icon_full`):** moldura neon acaba em ~x/y64; a coroa começa em ~y78; o círculo em ~x112.
Logo o inset ideal = **~6.4% (65/1024)**: tira a moldura mas mantém coroa + botão inteiros com
margem. Confirmado por preview PNG **com máscara arredondada** (ClipRRect radius 8 em 34px ≈
23,5% do lado) — importante simular o arredondamento p/ ver o que a home realmente corta.
`tools/logo_para_icone.py` atualizado (0.108 → 0.064). `icon_full.png`/launcher inalterados.

---

## 2026-10-03 — Logo s/ moldura, insígnia só no baú, estrela no Check-in, confirmar saída (v0.87.0)

Quatro pedidos do uso real (feedback do usuário):

**1) Logo da home sem o quadrado neon.** O logo ao lado de "Calis Timer" era o badge
rounded-square CHEIO (`assets/icon/logo.png`). O usuário quer **só o cronômetro**, maior,
sem a moldura quadrada. Fix: `logo.png` (home) agora é um **recorte** do `icon_full.png`
com **inset de ~10,8%** (110/1024) por lado → a arte do cronômetro preenche o quadro; o
glow residual dos cantos some no `ClipRRect(8)` da home. **`icon_full.png`/ícone do launcher
NÃO mudaram** (o pedido era só o logo interno). O `tools/logo_para_icone.py` foi ajustado p/
gerar `logo.png` já recortado em regens futuras (icon_full continua o badge cheio).

**2) Insígnia (estrela) só DEPOIS de abrir o baú.** Em `player_screen.dart` a `_telaSucesso`
mostrava uma **estrela 2D** (`_InsigniaGanha`) assim que o usuário tocava "Sim, completei".
Removi esse bloco (e o widget `_InsigniaGanha` + o campo `_ganhouInsignia`, que virou morto —
a estrela já é revelada pela cerimônia do **baú da estrela** no "Voltar", via `_premios`/
`_bauEstrela`).

**3) "Dois sublinhados" embaixo/ao lado do baú = sublinhado-duplo-amarelo de debug do
Flutter.** 🧠 **GOTCHA:** `Text` renderizado **sem um ancestral `Material`** (ou `DefaultTextStyle`
"de verdade") sai com o **double-underline amarelo** — mesmo com `color:` explícito, porque o
`decoration` vem do fallback e o merge (`inherit:true`) não o apaga. A cerimônia do baú usa
`showGeneralDialog` (`_cena`) e os reveals usam `Overlay` (`_RewardHost`) — **nenhum traz
Material**. Fix: envolver os dois em `Material(type: MaterialType.transparency)`. (Confirmado
por render headless: sem Material = traços amarelos no texto; com Material = limpo.)

**4) Estrelas sumidas no calendário do Check-in (o bug da v0.85.4).** 🐛 **Mismatch de chave:**
`estrelaPorDia` montava o set com `i.id` = `chaveDia(data)` → **ZERO-PADDED** (`2026-10-02`),
mas a grade busca com `chave = '$ano-$mes-$dia'` → **SEM padding** (`2026-10-2`). Nunca casava
em dia/mês de um dígito → a estrela não aparecia ("ganhei 6 e só vejo os pontinhos"). As
conquistas funcionavam porque usam o MESMO formato (sem padding) nos dois lados. Fix: montar
`estrelaPorDia` com `'${i.data.year}-${i.data.month}-${i.data.day}'` (sem padding), casando a
grade. **Lição:** chave de dicionário de dia DEVE ser idêntica dos dois lados — `Insignia.id`
(padded, p/ dedup do sync) ≠ chave da UI (não-padded).

**5) Confirmar antes de sair do treino.** O `✕` do `_barraTopo` dava `Navigator.pop` direto.
Agora chama `_confirmarSaida()` (AlertDialog "Sair mesmo? / Você não concluiu o treino.",
botões "Continuar"/"Sair"). Também envolvi o Scaffold do timer ativo em `PopScope(canPop:false,
onPopInvokedWithResult: …)` p/ o **voltar do Android** ter a mesma proteção. Só na tela ativa
(as telas de fim têm seus próprios "Voltar"/cerimônia e continuam livres).

---


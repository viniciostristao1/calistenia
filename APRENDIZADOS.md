# Aprendizados (diário técnico + lições)

Diário técnico do projeto. Cada bloco de trabalho anexa aqui: o que foi feito, decisões
e **gotchas** (para não repetir). Ler antes de mexer em build/assinatura/plugins.

---

> Leia as ~5 do topo. Entradas antigas, com o texto intacto, em `_arquivo/`: `APRENDIZADOS_2026-07a09.md` (v0.1 → v0.86), `APRENDIZADOS_2026-10a11.md` (v0.87 → v0.117) e `APRENDIZADOS_2026-11a12.md` (v0.118 → v0.121.1). Passando de ~10 entradas, as mais velhas vão para lá; as armadilhas que ainda valem ficam no `AGENTS.md` §2.

---

## 2026-12-31 — v0.128.0: modo Movimento (o corpo que acende)

- **Pedido:** telas com pouca informação, mais ícone e imagem, animadas, que mostrem o que o treino move e o que evolui. Das 21 ideias, o dono escolheu 1A (início), 3A (fim), 5A (progressão, "desde que apareça a quantidade que faço e evolui"), 6A (quadro do mês, com imagem escolhível) e 7A, 7B e 7C (transições). "Não remova tudo atual": virou um **segundo modo**; o cronômetro não muda.
- **O modo é o `HomeLayout`** (chave local `home_layout_v1`), que ganhou `movimento`; `movimentoProvider` liga o resto do app. Os três layouts antigos saíram da escolha, mas valem para quem está neles.
- **Tudo em `features/movimento/`:** `corpo` (músculos), `boneco` (15 movimentos por juntas), `efeitos`, `botoes`, `transicoes`, `inicio`, `fim`, `corpo_view`, `quadro_mes`, `exercicio_tela`. O músculo sai do **nome** do exercício (`util/musculos.dart`, regras em ordem: a primeira que casa vale); o que o nome não diz, a pessoa escolhe e fica em `musculos_exercicio_v1`.
- **Traços do corpo:** `react-native-body-highlighter` (MIT; licença em `assets/licencas/`). `tools/corpo/gerar.js` converte para `corpo_dados.dart`: não editar o gerado.
- **Níveis do corpo só somam** (dias × quanto o músculo trabalha). A lista só comenta o que subiu; o que ficou igual aparece sem comentário.
- **Sem portas neste modo:** `receber(comPorta: false)` deixa a porta guardada; ela aparece para abrir se a pessoa voltar ao Carrossel.
- **Foto da pessoa no quadro:** cópia de 800 px em PNG, no máximo 8 guardadas, porque a pasta entra no backup do Android (25 MB por app).
- **Gotcha:** o `IndexedStack` mantém as animações das abas escondidas rodando. Neste modo cada aba fica num `TickerMode`, e a virada do dia no quadro usa o mesmo sinal para esperar a aba aparecer.
- **Gotcha:** desenho em laço nunca "assenta": teste deste modo usa `pump` com tempo, nunca `pumpAndSettle`.

## 2026-12-31 — v0.127.1: menos texto na Subida, no treino leve e no Coach

- **Pedido (prints do aparelho):** "111 desde agosto de 2026" no lugar das duas linhas; tirar a frase embaixo do "Hoje vou de leve" e o "Calculado no seu aparelho…" do Coach. **Regra:** botão e número que já se explicam não levam legenda.
- **Portas:** o dono achou que facilitam demais (as moedas já compram cards). Conta de quem pratica todo dia, em 25 dias: $80 da chama + $50 dos baús = 2,6 cards, e a porta dava mais 1 de graça. Proposta à espera da resposta dele em `IDEIAS.md`; até lá a regra não mudou.

## 2026-12-31 — v0.127.0: a Subida (degraus, baús, portas), treino leve, folgas e volta

- **Pedido:** o app precisa dar prazer ao longo do tempo, com prêmio e sem cobrança. No platô a nota só cai, e quem treina 5× por semana sem recorde novo tira no máximo 600 de 1000. O dono aprovou a proposta "A subida" (5 telas) em duas versões; a 2ª está em `IDEIAS.md`.
- **Degrau** (`util/subida.dart`): 1 por dia praticado (check-in ou conclusão, completa, leve ou tentativa); 2 na volta de 2+ dias parado. É **derivado** dos dados, nada fica guardado: vale para trás, sincroniza sozinho e preencher um dia no meio nunca diminui (há teste). A volta em dobro só vale desde 31/12/2026; o histórico conta 1 por dia.
- **Prêmios** (`services/subida_repository.dart`, chave `subida_premios_v1`): só o que já foi **pago** fica guardado, no aparelho, junto das moedas (fora do backup e do sync, como elas). Baú a cada 5 (+$10); porta a cada 25 (card novo; com a coleção completa, $50). No 1º uso, os baús antigos não pagam atrasado, e as portas antigas ficam para abrir na aba.
- **Folgas** (`calcularCorrente` em `util/gamificacao.dart`, uma passada só no lugar de três funções): 2 faltas por semana (seg a dom) não apagam a chama nem baixam medalha; tentativa passou a ser neutra (antes zerava, ou seja, tentar valia menos que descansar). O escudo só cobre falta além das folgas.
- **Treino leve** (`util/treino_leve.dart`): cópia com o mesmo `id`, 1 série e o descanso da última série; o que já é 1 série cai pela metade. Não vira recorde. O contrato **não mudou**: a conclusão é normal e o bloco do dia no `treinos.md` sai "plano 1×R", o que foi feito.
- **Cena viva:** a escada tem 25 degraus e o corredor é imagem à parte (`tools/fundos_telas/`: `subida_*`, `corredor_*`). `CenaSubida` desenha tudo em coordenadas da arte (390×776) dentro de um `FittedBox`; a geometria está nos dois lugares (`SUB` no JS e `_x0…_dy` no Dart).
- **Gotcha:** `IntrinsicHeight` (tela de fim) não aceita `LayoutBuilder` dentro. E o check-in do último exercício grava sem esperar: `_fecharDia` aguarda `_checkins`, senão o exercício avulso perdia o degrau.

## 2026-12-24 — v0.126.0: desenhos no fundo das abas; temas Âmbar e Colheita

- **Pedido:** fundo motivacional nas telas do app (não no cronômetro), no traço das capas do Cread. Dos 7 desenhos, o dono escolheu estrada → Treinos, farol → Check-in, escadaria → Progressão. Temas: só Âmbar e Colheita.
- `widgets/fundo_tela.dart`: `FundoTela` põe a cena atrás e, por um `Theme` local, deixa Scaffold/AppBar transparentes e os `Card` com `AppColors.cartao` (90%). Rotas, folhas e o cronômetro não mudam. Texto solto sobre o desenho = `SobreDesenho`.
- Cenas: `tools/fundos_telas/` (SVG em JS) → `gerar.sh` → 6 WebP (~120 KB no total), noite e dia. Recortadas em y=776: a imagem termina na barra de baixo; com os 844 inteiros a cena subia 70dp e o farol caía em cima do calendário.
- **Tema claro:** cor de fase, estrela e escudo são claras e somem no branco quando viram LETRA → `AppColors.legivel(cor)`. Preenchimento (barra, ponto, anel) segue com a cor original.
- Colheita usa Fraunces nos títulos (`AppColors.fonteTitulo`, um peso só, declarado como 800); título em `AppBar` herda a serifa, por isso a data do início repõe o estilo comum.
- `TEMA=colheita` no `layout_telas_test.dart` roda e fotografa todas as telas no claro. No teste, sombra vira contorno preto (só ali).

## 2026-12-23 — v0.125.2: letra do app 5% menor

- **Pedido:** "diminua as fontes, o mínimo possível"; a v0.125.0 tinha subido quase tudo em 1 ponto. Um lugar só: `kEscalaTexto` em `widgets/escala_texto.dart`, aplicado no `builder` do `MaterialApp` (vale para telas, folhas e diálogos) por cima da letra do celular. Ajuste novo = mudar esse número.
- **Cronômetro fora:** é lido de longe; `TamanhoCheio` em volta do `PlayerScreen` (`card_pretreino.dart`).
- Barra de baixo 50 → 47, ícones 24 → 22,5, ▶ 34 → 31, barras da Evolução 62 → 58.

## 2026-12-22 — v0.125.1: dia e data no meio; respiro nas abas de Medidas

- Início: logo virou `leading` e o título usa `centerTitle`, então dia e data ficam no centro da TELA (não do espaço entre logo e menu). `layout_telas_test.dart` confere.
- Medidas: as `SubAbas` novas têm fundo próprio e encostavam no primeiro cartão (as antigas eram só um traço). 12dp entre elas. Lição: ao trocar o visual de um widget compartilhado, olhar TODAS as telas que o usam; a folha de Medidas não estava na prévia (agora está).

## 2026-12-22 — v0.125.0: layout "Arrumado" com a barra de baixo da "Capa"

**Pedido:** entre os 7 layouts da galeria, o dono escolheu o 1 (Arrumado) e, do 2 (Capa), só o ESTILO da barra de baixo (a aba aberta em pílula cheia com o nome; as outras, só ícone). As cores continuam as do tema.
- **Início:** topo com o dia + data e **um menu** (moedas, modo de layout, configurações, compartilhar, sair) no lugar de 5 botões. O modo agora se escolhe numa lista (antes ciclava). O botão flutuante virou "Novo treino na segunda", tracejado, no fim da lista (`BotaoTracejado`). Linha do exercício sem ▶ próprio: tocar nela continua rodando só ele.
- **Cronômetro:** `anel.dart` desenha um arco por repetição (enche) ou anel único (esvazia) em preparação/descanso/tempo. O anel ocupa o espaço que sobra (`Expanded` + `LayoutBuilder`, até 322): não há mais Spacer nem tamanho fixo. Com foto de fundo, texto branco em qualquer tema; sem foto, a cor do tema (antes a Madeira usava branco até sem foto).
- **Editor do exercício:** linhas iguais (`_LinhaPasso`); etapa em 0 mostra "sem" e o + a religa. Saíram os ✕ e os "Adicionar…".
- **Rating:** as três categorias são barras; tocar abre o gráfico e a explicação (o parágrafo longo foi repartido ali). "na semana" = último ponto da série menos o de 7 dias antes.
- **Barra de baixo opaca:** saiu o `extendBody` e, com ele, os 112dp de folga no fim das listas.
- **Contrato da Muse intacto:** os textos novos ficam em `util/exercicio_texto.dart`; `Exercicio.resumoCurto` NÃO foi tocado porque entra no `treinos.md`.
- **Teste:** `layout_telas_test.dart` abre as telas em 360×640 (letra 1,0 e 1,3) e 411×914 com a fonte Roboto de verdade e grava PNG com `PREVIA=/pasta`. Lições: sem carregar a fonte, o teste mede com quadrados; animação precisa de vários `pump`; o player no teste exige simular os canais de áudio, avisos, tela ligada e caminho temporário (`_semPlugins`).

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

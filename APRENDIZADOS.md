# Aprendizados (diário técnico + lições)

Diário técnico do projeto. Cada bloco de trabalho anexa aqui: o que foi feito, decisões
e **gotchas** (para não repetir). Ler antes de mexer em build/assinatura/plugins.

---

> Leia as ~5 do topo. Entradas antigas, com o texto intacto, em `_arquivo/`: `APRENDIZADOS_2026-07a09.md` (v0.1 → v0.86), `APRENDIZADOS_2026-10a11.md` (v0.87 → v0.117) e `APRENDIZADOS_2026-11a12.md` (v0.118 → v0.124.2). Passando de ~10 entradas, as mais velhas vão para lá; as armadilhas que ainda valem ficam no `AGENTS.md` §2.

---

## 2027-01-01 — v0.131.0: o Calendário do Movimento vira a foto inteira

- **Pedido:** o dono não gostou do quadro do mês (6A, a foto aberta em pedaços). Das quatro ideias, escolheu a **11A**.
- **Foto** (`quadro_mes.dart`): inteira, com a noite por cima e a luz se abrindo do meio. A noite é um degradê em `BlendMode.modulate` sobre a foto, sem `ShaderMask` nem `ColorFiltered`, que custariam uma camada por quadro. Poucos dias = borda bem suave; com borda dura, parecia uma bola recortada.
- **Quanto acende** (`metaDoMes`): dias praticados sobre os dias do plano no mês, nunca mais que o mês menos 2 folgas por semana (22 em dezembro). Assim quem descansa também chega à foto inteira. Não grava nada e não muda prêmio.
- **Dia sem completar:** aparece claro, com contorno, e com "praticado sem completar" para o leitor de tela. Antes ele abria o quadro igual aos outros, mas não somava na chama, e parecia erro de conta. Quem decide é `diasCompletos`, a mesma conta da chama; antes da 1ª conclusão da pessoa só existia check-in, e esses dias valem cheios.
- **Menos cartões:** saíram do Movimento a barra, os três números, o cartão do baú e a linha "Insígnias do mês". Tocar em "17 dias" mostra chama, recorde e folgas; tocar no baú diz quanto falta. O escudo guardado continua aparecendo quando existe, porque só ali dá para usá-lo.
- **Animação:** só os dias novos acendem (`_novos`). Com a aba escondida o relógio fica parado, então o treino de hoje acende quando a pessoa chega. A chave `quadro_visto_v1` ficou sem uso.
- **Gotcha:** no teste, mês com mais de 4 dias parado abre a tela da volta por cima. Pôr um treino de hoje nos dados.

## 2027-01-01 — v0.130.0: a Galeria vira uma roda de luz (só no Movimento)

- **Pedido:** "A galeria temos que modernizar. Animações, menos informação e mais ícones". Das três ideias, o dono escolheu a **10C**.
- **Roda** (`roda_premios.dart`): 21 pedaços = o nível de `nivelInfo`, com os prêmios em 4, 8, 15 e 21 (`limiarSequencia`). Quem está aceso vem de `conquistasAtuais`, igual à Galeria do Carrossel: nenhuma regra mudou, nada novo é gravado.
- **Prêmio** (`premio.dart`): medalha e taça desenhadas, com giro e metal que sobe (`cheio`). Só chega a 1 quem foi ganho; o Ouro com os 21 dias e sem os recordes para em 93% e a pílula diz "Recorde em N exercícios".
- **Data do prêmio:** é a da 1ª vez (`quandoConquistou`). Conquista sem data guardada aparece só com o nome.
- `Raios` saiu da parede de cards e foi para `efeitos.dart`, porque agora as duas telas usam.
- **Gotcha:** `dart format` no `checkin_screen.dart` mexe em linhas antigas sem relação com a mudança. Nesse arquivo, editar à mão.

## 2026-12-31 — v0.129.1: a sub-aba Subida saiu, e as portas com ela

- **Pedido:** "Pode remover essa sub aba subida. Não gostei", em resposta à pergunta sobre as portas do Carrossel, que só existiam nela.
- **Saiu:** a sub-aba, as portas (o card de graça a cada 25 degraus) e o aviso delas no cartão do baú. A Progressão do Carrossel abre na Evolução, e tocar no baú leva aos Cards. O arquivo antigo está em `_arquivo/codigo/`.
- **Fica:** o degrau por dia, o baú a cada 5 (moedas), o treino leve, as 2 folgas, a volta valendo 2 e a escada no fim do treino.
- **Dados:** os cards que saíram das portas continuam da pessoa. A lista antiga de portas segue guardada em `subida_premios_v1`, sem uso.

## 2026-12-31 — v0.129.0: a parede de cards, um degrau por vez e a moeda de banco

- **Pedido:** 8C e 9C da galeria de Cards e Coach, "apenas para o modo Movimento"; e a moeda "de banco" nos dois modos, sem seta.
- **Moeda:** `assets/icon/moeda.png` (Noto, licença em `assets/licencas/`), sempre por `IconeMoeda`. Em imagem ela é igual em todo aparelho; o emoji mudava com a fonte.
- **Parede** (`parede_cards.dart`): a compra grava **antes** da animação; fechar o app no meio não perde nada. `CardArte` recorta cada arte na própria moldura (medidas por programa, sem o canto preto); as sombras são imagens prontas de 56×96, porque desfocar 16 fotos ao vivo pesa.
- **Passo** (`util/passo.dart` + `passo_repository.dart`, chave local `passo_v1`): um combinado por vez, uma mudança só. Entra no treino em `iniciarTreinoComCard` (nunca no leve) e só muda o plano salvo quando a pessoa diz que conseguiu. Desmarcado no fim, recorde e conclusão usam o plano de antes. Para a Muse é uma edição comum do treino: o contrato não mudou.
- **Escada:** só valores registrados de verdade, com a mesma carga. Sem registro, o degrau fica apagado e sem número.
- **Coach do Carrossel:** o resumo da semana e as dicas continuam só lá.
- **Gotcha:** `late final x = AnimationController(vsync: this)` só nasce no 1º uso. Se a tela fecha sem usar, ele nasce dentro do `dispose` e dá erro. Quem não aparece já no `build` é criado no `initState`.
- **Gotcha:** depois do treino a ordem dos exercícios muda (o que bateu recorde vai para o fim). A tela abre no passo vencido já no 1º quadro; antes, a escada de outro exercício piscava.

## 2026-12-31 — v0.128.1: a preparação é a tela de cor

- **Pedido (prints do aparelho):** faltava a hora em que o treino termina; as moedas tinham dois desenhos na mesma tela; a contagem 3-2-1 vinha antes da preparação, ou seja, duas esperas seguidas.
- **Preparação:** a contagem própria saiu. O `PlayerScreen` recebe `capa`, que cobre a 1ª fase quando ela é preparação (`CapaPreparacao`), e o `CobreEAbre` abre o furo ao virar execução. Quem conta é o cronômetro: som, notificação e hora do fim continuam certos. No Carrossel `capa` é null.
- **Preparação em 0:** não há tela de cor; o card do dia aparece na janela de sempre.
- **Moeda:** `IconeMoeda` (em `moedas_badge.dart`) decide o desenho pelo modo. Não escrever o emoji direto na tela.
- **Gotcha:** o cronômetro usa `Stopwatch` (relógio de verdade). No teste, `pump` sozinho não faz o tempo passar: usar `runAsync` com espera curta.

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

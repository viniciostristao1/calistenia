# Atualizações (para o usuário)

Uma linha por melhoria visível / release. Topo = mais recente. É o "o que mudou / o que
re-testar".

- **2026-12-21 — v0.124.1 (ponte: botão de atualizar):** na folha de **Medidas** há agora um botão de **atualizar (⟳)** ao lado do título, que busca o que o chat deixou; o puxar-para-baixo nem sempre disparava porque a folha também arrasta. Sem código de conexão, o app avisa em vez de ficar mudo. Para testar: toque no ⟳ e veja a mensagem.
- **2026-12-21 — v0.124.0 (ponte com o chat: peso e medidas):** agora você pode pedir no chat "pesei 79,8 hoje" ou "cintura 88 ontem" e o Claude lança, corrige ou apaga a medição. Para ligar: **Configurações → Dados → Ponte com o chat**, cole o código de conexão. Depois de pedir, abra **Medidas** (régua na aba Check-in) e **puxe a folha para baixo**: é só nesse momento que o app busca (nada roda sozinho). Para testar: peça uma medição fictícia, puxe, confira e peça para apagar.
- **2026-12-20 — v0.123.0 (lembrete por dia):** em **Configurações → Lembrar de treinar → Gerenciar horários**, cada dia ganhou uma **chave**. Desligada, aquele dia fica **sem lembrete** (o horário que você tinha fica guardado e volta ao religar). Para testar: desligue um dia, confira que aparece "Sem lembrete" e que a notificação desse dia não toca; religue e veja o horário de volta.
- **2026-12-09 — v0.122.0 (arquivar com motivo e volta exata; correções):**
  - Ao **arquivar**, dá para dizer o **motivo** (opcional): Lesão ou dor, Sem equipamento, Não quero fazer ou Outro. A aba Progressão mostra o motivo e a data ("Lesão ou dor · desde 09/12/26").
  - **Desarquivar devolve o exercício exatamente como estava:** em **todos** os treinos de onde ele saiu, na **mesma posição**, com a mesma configuração. Serve como pausa (lesão, falta de equipamento).
  - Se o treino de origem foi apagado, o app pergunta para qual treino ele vai (ou "Só desarquivar"). Sem nenhum treino, ele continua arquivado: nada se perde.
  - Correção: arquivados antigos (de novembro) não somem mais ao abrir o app com a conta.
  - Correção: desarquivar pelo editor um exercício sem configuração guardada volta com valores padrão (antes não voltava).
  - Correção: o cartão compacto da home também mostra "Nenhum exercício ativo" (antes: "0 exercícios").
  - Exercício sem nome não tem mais a opção "Arquivar" (ela apagaria todos os exercícios sem nome).
  - Re-testar: arquivar, escolhendo um motivo, um exercício que está em 2 treinos → ele aparece no fim da Progressão com o motivo → Desarquivar → volta aos 2 treinos, no mesmo lugar.

- **2026-12-09 — v0.121.3 (arquivados sincronizam e treino vazio explica):**
  - Exercícios **arquivados** agora vão para a **conta** (com login Google): ao reinstalar ou usar outro aparelho, continuam arquivados em vez de voltarem como ativos.
  - Quando um treino fica **sem exercício ativo**, o cartão mostra "Sem exercícios ativos · abra o treino para adicionar" (antes: "0 exercícios").
  - Re-testar: arquivar um exercício, sair e entrar de novo na conta (ou outro aparelho): ele segue na aba Progressão como "Arquivado". Treino com todos os exercícios arquivados mostra a dica.

- **2026-12-09 — v0.121.2 (desarquivar devolve o exercício com a configuração):**
  - Desarquivar pela aba **Progressão** agora **devolve o exercício ao treino de onde saiu**, com as mesmas séries, tempos, peso e cor. Antes, essa configuração era descartada e era preciso recriar o exercício do zero.
  - Se o treino de origem não existe mais, o app pergunta em qual treino colocar. Cancelar mantém o exercício arquivado.
  - Se o exercício já está em algum treino, não é duplicado.
  - Arquivado continua **fora** do cronômetro, do check-in e do plano da Muse (nada mudou nisso).
  - Re-testar: arquivar um exercício pela Progressão e desarquivar (volta com os mesmos valores); arquivar pelo editor do treino e desarquivar pelo "N arquivado".

- **2026-11-22 — v0.121.0 (Configurações em lista agrupada):**
  - A tela Config virou **lista única por grupos** (Aparência, Treino, Conta, Dados): cada item tem **título + 1 linha curta + seta**, e o que liga/desliga mantém a **chave**.
  - Textos encurtados ("Bips no fim do treino.", "Segunda via em arquivo .json." etc.); "Gerenciar horários" aparece **uma vez só**, dentro de Lembrar de treinar.
  - Re-testar: abrir cada seta, ligar/desligar cada chave, 360/411dp sem corte.

- **2026-11-21 — v0.120.0 (Novo treino sem sobrepor a barra):**
  - O botão **"+ Novo treino"** agora fica **acima da barra flutuante**, como ação separada — não aparece mais atrás do item Progressão.
  - Barra segue igual (pílula, 3 itens, destaque e transparência).
  - Re-testar: aba Treinos em 360/411dp (sem sobreposição), tocar nos 3 itens + Novo treino.

- **2026-11-21 — v0.119.0 (destaque suave na navegação):**
  - O item selecionado da pílula agora é **laranja suave** (fundo translúcido + ícone/texto em laranja), a pedido. Contêiner segue **semitransparente sem desfoque**.
  - Re-testar: trocar de aba e conferir o destaque.

- **2026-11-21 — v0.118.0 (navegação flutuante em pílula):**
  - A barra inferior virou uma **pílula flutuante** (suspensa, cantos arredondados, sombra suave). Mesmos itens, nomes, ícones e ordem.
  - Cada item tem **ícone em cima + texto embaixo**; o selecionado ganha destaque em **laranja** com ícone/texto em contraste.
  - As listas agora passam por trás da barra e a última linha fica visível acima dela ao rolar.
  - Re-testar: trocar de aba (destaque acompanha), rolar até o fim nas 3 abas, conferir com gestos do sistema.

- **2026-11-20 — v0.117.0 (Check-in sem badges de contagem):**
  - Os ícones de **medidas (régua)** e **notas** no topo do Check-in **não mostram mais número** (antes: círculos laranja com o total). Mesmos ícones, mesmo tamanho, mesma ação ao tocar.
  - A contagem também saiu do cabeçalho de dentro de cada folha (a pedido: remoção completa).
  - Re-testar: abrir Check-in (sem números nos ícones), tocar nos dois ícones (telas abrem normal).

- **2026-11-19 — v0.116.0 (Medidas: Histórico em cartões + seletor cheio):**
  - Na folha **Medidas do corpo**, a aba **Histórico** virou **um cartão por data** (data + grade com as medidas preenchidas, cada uma com **rótulo e unidade**, ex. "Cintura (cm)", e seta de evolução). Toque no cartão para editar. Nada fica cortado em telas de 360dp.
  - Na aba **Gráfico**, o seletor virou **5 botões lado a lado** (Peso · Cintura · Braço · Peito · Coxa), todos visíveis sem rolar. O cabeçalho mostra **"N medições"** e a folha abre quase cheia, com cabeçalho e botão "+ Nova medição" fixos.
  - Re-testar: abrir Medidas, trocar de métrica, ver o Histórico em telas estreitas e tocar num cartão para editar.

- **2026-11-18 — v0.115.0 (plano semanal reflete o estado real):**
  - No resumo do Drive (`treinos.md`), um treino **sem exercícios ativos** (ex.: "Bike", quando o único exercício foi **arquivado**) **não aparece mais** no Plano semanal — o dia fica como **"— descanso —"**. Volta a aparecer quando tiver ao menos um exercício ativo.
  - A **tela inicial**, a **edição de treinos** e a **sequência (dias seguidos)** continuam iguais.

- **2026-11-18 — v0.114.0 (medidas do corpo no resumo do Drive + peso com 2 casas):**
  - O arquivo **`treinos.md`** (pasta "Calis Timer" do seu Drive) agora traz a seção **"Medidas do corpo (histórico)"** — tabela com **Data · Peso (kg) · Cintura · Braço · Peito · Coxa** — para a Muse/IA acompanhar sua evolução **junto dos treinos, sem você exportar nada**.
  - Atualiza **sozinho** ao salvar/editar/apagar uma medida (em até ~1 min). Sem internet, sobe na próxima oportunidade. Campos em branco ficam vazios (não viram 0). A tabela **nunca é apagada** (a poda de 4 meses vale só para os blocos de treino).
  - O **peso agora aceita e mostra 2 casas decimais** (ex.: **56,75** não vira mais 56,8), na tela de Medidas e no arquivo.
  - Re-testar: salve uma pesagem e, em ~1 min, veja a linha nova no `treinos.md`.

- **2026-11-16 — v0.113.0 (plano semanal no resumo):**
  - O `treinos.md` do Drive e o arquivo de 15 dias ganharam a seção **Plano
  semanal** (segunda a domingo por extenso, treinos separados por `;;`,
  exercício com séries×reps·tempo·descanso/carga; dia sem treino = "—
  descanso —"; treino sem dia = linha "Sem dia definido").
  - Re-testar: concluir um treino → `treinos.md` com a seção logo após os
  totais; gerar o arquivo de 15 dias → seção após a frase do dia.

- **2026-11-16 — v0.112.0 (resumo automático no Drive):**
  - Ao concluir um treino, o app acrescenta sozinho um bloco do dia no
  `treinos.md` (pasta "Calis Timer" do seu Drive): data, treino, por exercício
  (plano + feito) e check-ins do dia. No topo, bloco "Totais acumulados"
  (primeiro treino, concluídos, dias, check-ins); blocos com +4 meses são
  podados sem mexer nos totais. Funciona offline (tenta de novo ao abrir o
  app). **Antes de usar:** autorize o acesso ao Drive no login e publique a
  tela de consentimento (ver FIREBASE.md) — sem isso, nada é enviado.
  - Re-testar: concluir treino com internet → bloco no Drive em segundos;
  concluir offline → abrir com internet → bloco aparece.

- **2026-11-16 — v0.111.0 (arquivo da Muse com medidas e notas):**
  - O **"Gerar arquivo de 15 dias"** (Configurações → "Resumo para a Muse") ganhou duas seções: **Medidas corporais** (últimas 5 medições + evolução primeira→última por métrica) e **Notas** (texto livre do bloco de notas). Vazias, as seções somem sem quebrar o arquivo.
  - Re-testar: gerar o arquivo com medidas/notas e abrir o .md.

- **2026-11-16 — v0.110.0 (resumo do treino para a Muse):**
  - Em **Configurações → "Resumo para a Muse"**, dois botões novos: **"Copiar treino de hoje"** (copia um textinho com a frase do dia — ex.: "Completei o treino hoje, agora são 3 dias seguidos." — mais sessão, números e rating) e **"Gerar arquivo de 15 dias"** (gera um `treino-AAAA-MM-DD.md` e abre o compartilhar: dia a dia com séries×reps, progressão de 3 meses por exercício, totais, prêmios e rating). É o que você cola/anexa no chat do Claude para ele comentar seu desempenho.
  - Re-testar: Configurações → copiar com e sem treino hoje; gerar o arquivo e abrir o .md.

- **2026-11-14 — v0.109.0 (cronômetro minimizado + escudo no hoje):**
  - **Cronômetro continua minimizado:** ao sair do app (ex.: bike) o tempo **não pausa mais** — fica uma **notificação persistente** com o tempo ("Execução 12 • Bike"), visível na barra de status, tela de bloqueio e como pílula/"ilha dinâmica" nos aparelhos que têm. Pausar/retomar segue no app.
  - **Escudo cobre hoje:** no Check-in → "Escudo guardado" → "Usar escudo" agora oferece **"Cobrir hoje"** quando hoje é dia agendado e ainda não treinou (hoje vira 🛡️ completo na hora, mantendo a sequência). Sem falta passada, ele já aparece hoje.
  - Re-testar: iniciar bike → minimizar → conferir a notificação com o tempo; Check-in → usar escudo hoje.

- **2026-11-02 — v0.108.2 (desarquivar fácil no editor + restaura o exercício):**
  - No **editor do treino**, abaixo de "Adicionar de exercícios já salvos", aparece **"N arquivado(s)"** com um **⋮** — toque e escolha **"Desarquivar"** direto ali (mais intuitivo que pela Progressão).
  - Agora **desarquivar devolve o exercício ao treino** com os mesmos tempos/séries (o app guarda a definição ao arquivar), pronto para treinar de novo.
- **2026-11-02 — v0.108.1 (arquivar também no editor do treino):**
  - Agora dá para **arquivar** um exercício direto **no editor do treino** (menu ⋮ na linha do exercício → "Arquivar exercício"), além da aba Progressão. Mesmo efeito: sai dos treinos e vai pro fim da Progressão, com histórico guardado.
- **2026-11-02 — v0.108.0 (arquivar exercício):**
  - Na **Progressão**, cada exercício tem um menu (⋮) com **"Arquivar exercício"**: útil quando você **sobe a dificuldade** de um movimento (ex.: declinada +5,5cm) e quer aposentar a versão antiga **sem perder o histórico**.
  - Arquivar: o exercício **sai dos seus treinos** (fora do cronômetro e do check-in) e vai para o **fim da lista de Progressão**, com o aviso **"Arquivado"** e um pouco apagado. O **gráfico/histórico fica guardado**. Dá para **desarquivar** depois (aí é só re-adicionar a um treino para voltar a treinar).
  - **Como fazer a adaptação (recomendado):** crie um **exercício novo** para a versão mais difícil (ex.: "Flexão declinada +5,5cm") — começa um gráfico zerado, honesto no nível novo — e **arquive** o antigo. Não renomeie o antigo para o nome novo (isso fundiria os históricos e pareceria regressão).
  - A **Muse** já entende: trata variações do mesmo movimento como níveis (a queda de reps na versão difícil é esperada, não regressão) e **não cobra platô** de exercício aposentado.
  - Re-testar: Progressão → ⋮ num exercício → Arquivar → conferir que saiu do treino e foi pro fim com "Arquivado"; depois Desarquivar.
- **2026-10-30 — v0.107.1 (correção: o histórico guarda TODAS as medições):**
  - **Corrigido:** "Nova medição" estava **sobrescrevendo** a medição anterior do mesmo dia, então sobrava só a última. Agora **cada medição que você faz vira um registro próprio** no histórico — todas aparecem, nas datas que você fez. (Para alterar uma já feita, toque na linha dela no Histórico.)
  - Obs.: medições anteriores que já tinham sido sobrescritas não têm como voltar; daqui pra frente fica tudo guardado.
- **2026-10-30 — v0.107.0 (medidas: ícone de régua + histórico/comparação):**
  - O botão de medidas agora é uma **régua** (antes estava parecido demais com o de notas).
  - Dentro das medidas, duas abas: **Gráfico** (a evolução de uma medida que já existia) e **Histórico** — uma **tabela com todas as datas × todas as medidas**, cada valor com uma **setinha** mostrando se **subiu (verde) ou desceu (vermelho)** em relação à medição anterior. Assim dá pra olhar o passado e comparar a evolução de qualquer medida.
  - Tocar numa linha do histórico **abre a medição pra editar**; dentro do editor há um botão de **excluir** (com desfazer).
  - Re-testar: Check-in → ícone de régua → aba **Histórico** (registre 2+ datas antes) → conferir a tabela e as setinhas.
- **2026-10-30 — v0.106.0 (medidas do corpo: peso + circunferências com gráfico):**
  - No **Check-in**, à **esquerda do bloco de notas**, um botão de **medidas do corpo** (ícone de balança).
  - Abre um painel onde você registra, por **data**: **peso, cintura, braço, peito e coxa** (todos opcionais — dá pra anotar só o peso, por exemplo). A data vem como hoje por padrão e dá pra escolher outra.
  - **Gráfico inteligente de aumento/diminuição**: escolha a métrica (peso, cintura…) e veja a linha ao longo do tempo — cada trecho **verde = subiu, vermelho = desceu**. Mostra também o valor **atual** e quanto variou **desde a 1ª medição** e **vs. a anterior**.
  - Uma medição por dia (se registrar de novo no mesmo dia, ela é atualizada). As medições **entram no backup e na sincronização** da conta, como o resto.
  - Re-testar: Check-in → ícone de balança → Nova medição → preencher peso/medidas → salvar; registrar em dois dias diferentes e conferir o gráfico subindo/descendo.
- **2026-10-30 — v0.105.1 (card pré-treino aparece sempre):**
  - **Corrigido:** o card motivacional de antes do treino às vezes **não abria no 1º treino depois de abrir o app** (abria só a partir do 2º, ou se você tivesse passado pela aba Cards antes). Era uma corrida de carregamento da coleção de cards. Agora o app **espera a coleção carregar** antes de decidir, então o card aparece **sempre** que deveria.
  - Re-testar: feche o app completamente, reabra e toque em ▶ num treino inteiro logo de cara — o card deve aparecer já nesse primeiro.
- **2026-10-18 — v0.105.0 (bloco de notas no Check-in):**
  - No **Check-in**, à **esquerda das moedas 🪙**, um **ícone de notas**: abre o **bloco de notas** — dá pra criar **quantas notas quiser** (“Nova nota”).
  - Barra de ferramentas com **desfazer, editar, limpar, copiar e fechar** (além de copiar/limpar/excluir por nota).
  - As notas **ficam salvas no aparelho** e entram no **backup e na sincronização** da conta.
  - Re-testar: Check-in → ícone de notas → Nova nota → escrever → fechar e reabrir (tem que estar lá).
- **2026-10-11 — v0.103.0 (progressão reconhece ganho de reps numa carga maior):**
  - **Corrigido:** ao concluir o treino, a Progressão não registrava, por exemplo, "21 reps × 10kg" se você já tivesse feito mais repetições SEM carga (ex.: 27 sem peso). Resultado: a progressão de exercícios com carga ficava "travada". Agora conta como recorde quando é uma melhora real (mais reps na mesma carga, ou mais carga) — então progredir em repetições numa carga maior é reconhecido.
  - Re-testar: num exercício com carga, faça mais reps que o último registro NAQUELA carga e conclua o treino → deve entrar um novo registro na Progressão.
- **2026-10-11 — v0.102.0 (troca de tema instantânea + horário de término na linha do nome):**
  - **Corrigido o bug da troca de tema:** os quadrados dos dias no Check-in, o contador de moedas e a barra inferior ficavam com as cores do tema ANTERIOR ("como se não tivesse carregado"). Agora repintam na hora ao trocar de tema (claro ↔ escuro).
  - No player, o **`~HH:MM` (previsão de término)** saiu de cima da linha do tempo e foi para a **mesma linha do nome do treino** (à direita, fonte pequena).
  - O **cronômetro voltou ao tamanho grande** de antes (a linha extra que apertava o layout saiu).
- **2026-10-10 — v0.101.0 (horário de término no player + moedas legíveis no Madeira):**
  - No player, acima da barra de progresso, um **mostrador `~HH:MM` com a previsão de término do treino** (mesmo tamanho do regressivo de baixo, à direita). Dinâmico: pausa empurra para frente, pular etapa antecipa.
  - No tema **Madeira**, a pílula **"+$N moedas"** do fim do treino agora usa ouro escurecido (antes o amarelo sumia no fundo bege).

- **2026-10-08 — v0.100.0 (Rating: extrato das últimas pontuações + "+N ao treinar hoje"):**
  - No fim da aba **Rating**, um **extrato das últimas 10 pontuações**: de onde vieram seus últimos pontos — *Treino concluído +N*, *Recorde · Flexão +N*, *Insígnia +10*, *Escudo +20* — em ordem do mais recente.
  - E um **"Concluir o treino de hoje → +N"** (calculado de verdade), pra você ver quanto ganha ao treinar.
  - Tudo calculado no aparelho, derivado dos seus dados (nada é guardado).
- **2026-10-08 — v0.99.2 (sem preparação na troca de exercícios):**
  - Agora a **preparação só acontece no começo do treino** (1º exercício) e **na troca de lado** (exercício de dois lados). Na **troca de um exercício para outro** não vem mais preparação — como já houve o descanso ao fim do exercício anterior, o próximo começa **direto na execução**.
- **2026-10-08 — v0.99.1 (Coach: "Seu momento (14 dias)" = consistência + progressão recentes):**
  - A consistência passou de "do mês" para **últimos 14 dias** (janela rolante) — representa o **seu momento / desempenho atual** e não fica fraca nos primeiros dias do mês.
  - Agrupada com o **"Em alta (14 dias)"** sob o título **"Seu momento (14 dias)"** — consistência + progressão recentes juntas.
- **2026-10-08 — v0.99.0 (Coach: consistência do mês no lugar do "ranking"; aba renomeada):**
  - A sub-aba **"Resumo" virou "Coach"**.
  - Saiu o "melhor semana/ritmo do ano" (soava falso — no começo da semana quase sempre ficava em 1º). No lugar entrou **"Consistência do mês"**: a % dos treinos **agendados do mês** (do dia 1 até hoje) que você concluiu — com o número (ex.: *"85% · 11 de 13 treinos"*). Métrica honesta de aderência.
- **2026-10-08 — v0.98.0 (unilateral: preparação na troca de lado, mas execução direta após o descanso):**
  - Em exercícios de **dois lados**, agora há **preparação ao trocar do lado 1 para o lado 2** (tempo para se posicionar).
  - **Depois do descanso** (início da próxima série) o cronômetro vai **direto para a execução** — sem preparação. (A preparação do começo do exercício continua.) A previsão de duração do treino acompanha.
- **2026-10-08 — v0.97.1 (Resumo mais justo: comparação no mesmo ponto da semana + recordes em 14 dias):**
  - **Comparações justas:** o "vs. semana passada" (no placar e na frase do Treinador) e o **ranking** agora comparam **no mesmo ponto da semana** — se hoje é quinta, compara com **até a quinta** da semana passada (e não a sua semana parcial contra a semana cheia). Acaba o "−2" injusto no meio da semana.
  - **Ranking só quando é bom:** o cartão de ranking só aparece quando você está no **pódio** do ano (1º/2º/3º no mesmo ritmo) — não mostra mais "9ª de 10".
  - **Recordes agora são dos últimos 14 dias** (era 7).
- **2026-10-08 — v0.97.0 (Resumo mais inteligente: frase do Treinador + mini-gráfico + destaques):**
  - **Frase do Treinador** no topo do Resumo (Progressão › Resumo): um texto em **linguagem natural** que resume sua semana — treinos, sequência, destaque e ponto a cuidar. Calculado **no seu aparelho**, nada sai do celular.
  - **Mini-gráfico** "treinos por semana" (últimas 8 semanas).
  - **Em alta (14 dias):** o exercício que mais subiu em repetições.
  - **No seu ritmo:** projeção de quantos dias faltam até a próxima conquista.
  - **Ranking do ano:** diz se esta é a sua melhor semana (ou 2ª, 3ª…).
- **2026-10-06 — v0.96.0 (duração em minutos, versão na Config, toque na moeda):**
  - **Exercício longo:** a **duração** agora é digitada/ajustada em **minutos** no editor (não precisa mais converter pra segundos).
  - **Moeda 🪙:** tocar no saldo (na aba Treinos ou Check-in) **leva direto aos Cards** (Progressão › Cards).
  - **Versão do app:** saiu de perto do "Calis Timer" e foi para o **rodapé das Configurações**.
- **2026-10-06 — v0.95.0 (exercício longo / bicicleta):** no editor do exercício há um novo interruptor **"Exercício longo (bicicleta)"**. Ligado, nele o cronômetro **mostra o tempo em minutos (14:59)** em vez de só segundos (os outros continuam em segundos) **e continua contando com o app minimizado** — ao voltar, ele se acerta pelo relógio, e você recebe uma **notificação quando terminar** mesmo com o celular no bolso.
- **2026-10-06 — v0.94.0 (unilateral: sem preparação na troca de lado):** em exercícios de **um lado por vez**, a **preparação agora acontece só no começo do exercício** — na troca do lado 1 para o lado 2 (e entre as séries) não tem mais preparação. A preparação fica só **entre exercícios diferentes**. (A previsão de duração do treino também acompanha.)
- **2026-10-06 — v0.93.1 (moedas no topo + placar do Resumo em uma linha):**
  - O **saldo de moedas 🪙** agora aparece no **topo**: na Home (ao lado de Configurações) e no **canto superior direito** do Check-in e da Progressão.
  - No **Resumo**, o placar da semana virou **uma linha só** (Completos · Sequência+recorde · Dias · Rating±) — a caixinha ficou bem mais baixa.
- **2026-10-04 — v0.93.0 (Rating por categoria + dica de gargalo):**
  - **Progressão › Rating:** abaixo do gráfico **Geral** agora há **um gráfico por categoria** — **Consistência**, **Frequência** e **Progressão** — cada um com o valor atual (x/máx) e a tendência. Dá pra ver qual parte está puxando (ou segurando) o seu Rating.
  - **Resumo:** nova dica **"gargalo do Rating"** — aponta o componente mais fraco e o que fazer. A dica de **risco** avisa, quando você tem um **escudo guardado**, que ele é sua reserva. E o Resumo agora mostra **até 4 dicas**.
- **2026-10-04 — v0.92.0 (sub-abas sublinhadas + melhorias do Resumo):**
  - **Sub-abas no estilo "sublinhado"** (abas clássicas, só texto com um traço embaixo do ativo) na **Progressão** e no **Check-in** — mais leve e cabe melhor as 4 abas.
  - **Resumo:** o botão **"Ver conquistas"** agora abre direto a **Galeria** (não o calendário); **"Completos"** passou a contar **treinos** (sessões), não dias; e entrou a dica **⚠️ "sua chama está em risco"** quando você tem treino hoje e ainda não concluiu.
- **2026-10-04 — v0.91.0 (Resumo / Treinador na Progressão):** nova sub-aba **Resumo** na Progressão (Evolução · Rating · Cards · **Resumo**). Mostra o **placar da semana** (treinos completos com ↑/↓ vs semana passada, sequência 🔥 + recorde, dias treinados, rating, recordes dos últimos 7 dias) e **dicas inteligentes** personalizadas (platô de um exercício, perto de uma conquista, seu dia mais fraco/forte) — cada uma com um botão que leva direto ao lugar certo. **Tudo calculado no seu aparelho** (offline, privado).
- **2026-10-04 — v0.90.3 (modo Desempenho: ver os outros dias):** no modo **Desempenho** da tela Treinos faltava o seletor de dias — só dava pra ver o treino de hoje. Agora o seletor Seg–Dom aparece também nele, e a lista acompanha o dia escolhido.
- **2026-10-04 — v0.90.2 (card pré-treino ainda menor):** reduzi mais o card que aparece antes do treino (de ~220 p/ ~170 de largura) — fica mais discreto e nítido.
- **2026-10-03 — v0.90.1 (card pré-treino menor e mais nítido):** o card que aparece antes do treino estava **grande e borrado** (a arte era ampliada demais). Agora ele aparece **menor**, perto do tamanho real da imagem, ficando **mais nítido**.
- **2026-10-03 — v0.90.0 (Cards motivacionais: card antes do treino + coleção + moedas):**
  - **Card antes do treino:** ao tocar **"Iniciar treino"**, aparece um **card motivacional** (dos que você tem) — um empurrãozinho antes de começar. Dá pra **ligar/desligar** em **Configurações › "Card antes do treino"**. Você já começa com **1 card grátis** (META).
  - **Moedas 🪙:** a cada **3 dias de sequência** consecutiva você ganha **$10** (aparece na tela de "Treino completo"). As moedas **acumulam**.
  - **Coleção (Progressão › Cards):** nova sub-aba com os **16 cards**. Os que você tem ficam de frente (toque para ampliar); os que faltam ficam **de costas**. Toque em **"Comprar $50"** para comprar um **card surpresa** — ele vem de costas e **vira** revelando qual é. Junte as moedas e **complete a coleção**!
- **2026-10-03 — v0.89.0 (novo troféu: 🛡️ ESCUDO):** um troféu raro que **protege a sua sequência**.
  - **Como ganha:** ao concluir o treino, num dia sorteado (por sorte) **entre o 13º e o 26º dia** de uma sequência consecutiva. Sai **do baú**, como a estrela e o fogo. **Vale +20 no Rating** e aparece nas **Insígnias** (e na linha do mês, junto das estrelas ⭐).
  - **Como usa:** no **Check-in**, quando você tem um escudo guardado, aparece a faixa **"🛡️ Escudo guardado · tocar para usar"**. Se você faltar/não conseguir um dia, toque nela e **"Usar escudo"** — aquele dia vira **completo** e a sua sequência continua. O dia coberto mostra um **🛡️** no calendário.
  - Só dá pra ter **1 escudo guardado** por vez; usar gasta. (Se escudo e estrela caíssem no mesmo dia, o escudo tem prioridade e a estrela vai pro dia seguinte.)
- **2026-10-03 — v0.88.1 (insígnias logo após a última semana):** o quadrinho de ⭐ do mês estava **muito lá embaixo** (colado no rodapé da tela). Agora ele aparece **logo após a última semana** do calendário. O Check-in inteiro rola junto se precisar.
- **2026-10-03 — v0.88.0 (sequência no Check-in, insígnias abaixo do calendário, logo ajustado):**
  - **Sequência (🔥) agora no Check-in:** saiu da Galeria e virou uma **linha curta no topo** do Check-in, acima do calendário: *"🔥 Sequência: X dias • Recorde: Y dias"*. Sem o "dias no total".
  - **Insígnias do mês desceram:** o quadrinho de ⭐ do mês agora fica **abaixo do calendário** (antes era acima).
  - **Galeria mais limpa:** sem a sequência lá, as **medalhas e troféus sobem** e ficam em destaque.
  - **Logo da home ajustado:** na v0.87.0 o cronômetro tinha ficado **grande demais e cortava** a coroa/botão; agora está **um pouco menor**, inteiro e com margem.
- **2026-10-03 — v0.87.0 (logo sem moldura, estrela só no baú, estrelas no Check-in, confirmar saída):**
  - **Logo da home sem o quadrado:** o logo ao lado de "Calis Timer" perdeu a **moldura quadrada neon** — agora é **só o cronômetro**, maior, preenchendo o espaço. (O ícone do app na gaveta segue igual.)
  - **Insígnia só depois de abrir o baú:** ao tocar em **"Sim, completei"** não aparece mais a **estrela 2D** antecipada; a estrela agora é **revelada só ao abrir o baú** (no "Voltar").
  - **Sem os "sublinhados" no baú:** sumiram os **traços amarelos** que apareciam embaixo do baú e ao lado da pontuação.
  - **Estrelas no calendário do Check-in:** os dias em que você **ganhou insígnia** agora **realmente mostram a estrela ⭐** (antes, por um detalhe de data, ela sumia na maioria dos dias).
  - **Confirmar antes de sair do treino:** tocar no **✕** (ou no voltar do Android) **durante o treino** agora pergunta **"Sair mesmo? Você não concluiu o treino."** — evita perder o treino por um toque sem querer.
- **2026-09-27 — v0.86.1 (ícone corrigido):** no ícone do app o logo estava **pequeno, no meio, com preto em volta**. Agora o **cronômetro neon preenche o ícone** — a borda neon é a própria beirada. Re-testar: instale por cima e veja o ícone na gaveta de apps.
- **2026-09-27 — v0.86.0 (logo novo):** o app ganhou um **logo novo** — um **cronômetro neon com um atleta** treinando. Ele aparece tanto no **ícone do app** (na gaveta de apps) quanto **ao lado do título "Calis Timer"** na tela inicial. Re-testar: instale por cima e confira o ícone novo na tela do celular e o logo no topo da home.

- **2026-09-22 — v0.85.5 (botão "Salvar exercício" flutuante):**
  - No **editor de exercício**, o **Salvar exercício** agora é **flutuante**: ele fica escondido e **surge na parte de baixo** da tela (na cor do tema) assim que você **altera qualquer coisa** — o nome, um tempo, séries, cor… Se voltar tudo ao original, ele some de novo.
  - Assim você **não precisa mais rolar até o fim** da folha para salvar.

- **2026-09-20 — v0.85.4 (estrela no lugar dos pontinhos no Check-in):**
  - No **calendário do Check-in**, os dias em que você ganhou **insígnia** agora mostram a **estrela ⭐** em vez dos pontinhos das cores dos exercícios (a estrela já diz que o dia foi treinado).
  - Se no mesmo dia cair **conquista + insígnia**, aparecem as **duas**: a medalha/troféu e, ao lado, a estrela.

- **2026-09-20 — v0.85.3 (ícone do app menor, agora dentro da área segura):**
  - Diminuí de novo o logo do **ícone do aplicativo** (agora no tamanho da **área segura** do Android) — não sobra mais nenhuma parte para fora da máscara do launcher, em nenhum formato. O fundo segue com o brilho da arte original.

- **2026-09-20 — v0.85.2 (ícone do app inteiro dentro da área visível):**
  - O logo do **ícone do aplicativo** agora **cabe inteiro** na área que o launcher mostra — antes ele passava da máscara (a coroa e o botão do cronômetro ficavam "para fora"/cortados). O fundo continua com o brilho da arte original.
  - O logo **de dentro do app** (ao lado de "Calis Timer") segue **igual** — aquele ficou certo.

- **2026-09-20 — v0.85.1 (logo do app maior e com a cara da imagem original):**
  - O **ícone do aplicativo** ficou **maior e vivo**: agora usa a **própria arte** (com o brilho azul/laranja do fundo) em vez de um fundo azul chapado com o logo pequeno no meio. O logo ocupa o ícone inteiro e não é cortado pela máscara do launcher.
  - No **cabeçalho da aba Treinos**, o logo ao lado de "Calis Timer" ficou **maior** (quase 1/3 a mais) e com a **imagem completa** (quadradinho arredondado), não mais o recorte apagado.

- **2026-09-20 — v0.85.0 (novo logo do Calis Timer):**
  - **Logo novo** (o cronômetro 3D com a figura na prancha) no **ícone do aplicativo** (launcher) e **dentro do app**, ao lado do nome "Calis Timer" na aba Treinos.
  - O ícone do app agora é o **adaptativo** (fundo azul-escuro + logo na zona de segurança, sem corte nas bordas) e o **ícone da loja** (feature graphic do Play) também foi atualizado com o logo novo.
  - A imagem original ficou guardada na raiz do repositório (`file_0000000035a4820e98b238802d68146c.png`) e foi **removida do repositório errado** (carlog_app).

- **2026-09-19 — v0.84.7 (correção: o "Desfazer" não sumia mais sozinho):**
  - Corrigido: ao **excluir um exercício** (ou um treino) no editor, a faixa **"Exercício excluído · Desfazer"** ficava **presa na tela** para sempre. Agora ela some sozinha depois de **3 segundos**, como sempre foi — e o **Desfazer** continua funcionando se você tocar a tempo.

- **2026-09-19 — v0.84.6 (topo do Cronômetro com todos os exercícios; ajustes na série):**
  - No topo do Cronômetro agora aparecem **todos os exercícios do treino**, na ordem, ligados por " • " (ex.: "Flexão Declinada • Flexão PPP • Argola Pronada") — antes mostrava só "Exercício 1/3" ou o nome do atual. O **contador regressivo** segue no canto direito.
  - Saiu a **"Série 1/3"** que ficava ao lado do nome do exercício (no topo).
  - A **"Série 1/3" embaixo do número** ficou um pouquinho maior (15 → 16).

- **2026-09-19 — v0.84.5 (a cerimônia vem DEPOIS da mensagem de treino concluído):**
  - Ao tocar **Voltar**, a tela de fim ("Treino completo!" + cards) **sai de cena** e só então a animação começa — o **baú da conquista**, o **da estrela**, o **da sequência** e as **setas do Rating** não aparecem mais por cima da mensagem. A sequência ficou: pergunta → mensagem de concluído → animação → home.

- **2026-09-19 — v0.84.4 (Madeira com título/X brancos e "Série 1/3" maior):**
  - **Tema Madeira:** o **título do treino** e o **X de fechar** no Cronômetro agora ficam **brancos** (a foto escurecida atrás pede texto claro).
  - A **"Série 1/3"** ficou um pouco **maior** — tanto no topo (ao lado do nome do exercício) quanto na pílula azul embaixo do número.

- **2026-09-19 — v0.84.3 (pílula da série igual em todos os temas + ajustes no tema Madeira):**
  - A **"Série 1/3" embaixo do número** agora é **azul com letra branca em TODOS os temas** — antes ela pegava a cor do tema (âmbar, marrom…). É o mesmo azul do carimbo que pisca no fim da série.
  - **Tema Madeira (o claro):** o **número da contagem** ficou **branco** (antes saía escuro e sumia sobre a foto) e o **título do treino no topo** ficou **preto**.

- **2026-09-18 — v0.84.2 (Série 1/3 em destaque e "A SEGUIR" em maiúsculas):**
  - A **"Série 1/3"** agora aparece como uma **pílula azul com letra branca** — o mesmo estilo do carimbo que pisca quando você fecha a série ("Série 2/3 ✓"). Vale no **topo** (depois do nome do exercício) e **embaixo do número** (ex.: "Lado 1/2 · Série 1/3").
  - O **"A seguir: Descanso • 1 min"** ficou todo em **MAIÚSCULAS** ("A SEGUIR: DESCANSO • 1 MIN"), com a fonte/cor da fase que você já tinha pedido.

- **2026-09-18 — v0.84.1 (o "A seguir" do cronômetro no mesmo estilo da fase):**
  - O **"A seguir: Descanso • 1 min"** abaixo do anel agora usa a **mesma tipografia do rótulo da fase** ("EXECUÇÃO", "DESCANSO"…): mesma cor (a cor da fase atual), tamanho, peso e espaçamento. Antes era um cinza menor e mais apagado.

- **2026-09-17 — v0.84.0 (idioma segue o aparelho na 1ª vez):** ao abrir o app pela primeira vez, ele já vem no **idioma do seu celular** (inglês → English, espanhol → Español, o resto → Português) em vez de sempre começar em Português. Você continua podendo trocar em **Config → Idioma**. *(Preparação para a Play Store, onde chega gente de vários idiomas.)*

- **2026-09-16 — v0.83.0 (chama ininterrupta + baú da conquista com as 4):**
  - **A sequência virou coisa séria:** a chama agora só conta **treino COMPLETO**. Se você **faltar** ou responder **"não consegui"** num dia agendado, ela **zera** — o marco de 10/20/30 dias é só para quem emendou tudo. Dia de descanso não quebra, e o dia de hoje só conta quando você treina.
  - **As conquistas continuam generosas** (nada mudou na regra): 1 falta ou 2 treinos incompletos ainda não derrubam — o que existe é o **nível** delas, e por isso as legendas ficaram **"Nível 8/15"** e **"Nível ok · falta progressão"**.
  - **Saíram os avisos de risco:** o banner vermelho do Check-in e a notificação das 20h ("sequência em risco"). O app também **cancela** o aviso antigo se ainda estiver agendado.
  - No fim do treino, o texto do "não consegui" não promete mais manter a sequência (conta metade da consistência no Rating).
  - **Laboratório:** o **"Baú da conquista"** agora mostra as **quatro conquistas** (🥈 medalha prata, 🥇 medalha ouro, 🏆 troféu prata, 🏆 troféu ouro) — e no app o prêmio sai do baú com o **mesmo desenho da galeria** (troféu prateado/dourado).

- **2026-09-16 — v0.82.0 (Laboratório enxuto: só o que o app usa):**
  - O 🧪 Laboratório agora lista **só as animações que o app usa de verdade**: **Baú da estrela**, **Baú da conquista** (medalha/troféu), **Baú da sequência** (chama) e **Subiu de nível**.
  - Saíram da lista **e do projeto** os protótipos que não entravam em nenhum fluxo: Baú 1, Baú 3, Baú rápido, estrela solta, +XP, medalha/troféu soltos, confete de recompensa e o placeholder (tudo continua no histórico do Git, se precisar voltar).
  - **No app o fluxo não muda:** estrela sorteada → baú da estrela; conquistas (4/8/15/21 dias) → baú da conquista (🥈 medalha prata, 🥇 medalha ouro, 🏆 troféus); marcos de sequência (10/20/30…) → baú da sequência (chama com os dias); dias comuns → subiu de nível com o Rating.

- **2026-09-16 — v0.81.0 (o que está dentro do baú agora sai de dentro dele):**
  - **Conquistas e marcos de sequência:** o baú agora abre **de verdade** (toque → tampa aberta) e o **conteúdo sai de dentro dele** — a **medalha/troféu** (com o nome embaixo: "Medalha de Ouro", "Troféu de Prata"…) ou a **chama da sequência** (com os dias: "12 dias"). Antes o baú só abria um pouco e a imagem do prêmio entrava no lugar.
  - **Dentro do baú é o mesmo prêmio:** o **monte** que aparece quando a tampa abre muda com o baú — estrelas no baú da estrela, **números** no Baú 3, **medalhas** no baú de conquista e **chamas** no de sequência.
  - **Baú 3 (Lab):** o monte agora é de **números** (combina com a pontuação que sobe).
  - Correção de bastidor: a chama da sequência podia dar erro ao sair da tela em um caso raro (controller criado na hora de descartar).

- **2026-09-15 — v0.80.2 (baú + revelação juntos no Laboratório):**
  - Agora dá pra testar o **par completo** no 🧪 Laboratório: novos tipos **“Baú conquista”** (toque no baú → medalha) e **“Baú sequência”** (toque → chama com o número). Antes o “Baú rápido” mostrava só a abertura — a revelação ficava só no fluxo real.
  - No app o fluxo segue igual (o baú é só a introdução e a medalha/troféu/chama entra no lugar), agora com o mesmo componente dos dois lados.

- **2026-09-15 — v0.80.1 (baú rápido com o MESMO desenho dos outros):**
  - O **baú rápido** (conquistas e marcos de sequência) agora é **o mesmo baú** 3/4 dos demais — a única diferença é que a **tampa abre só um pouco** e a animação termina ali; a medalha/troféu/chama entra no lugar em seguida. Nada de desenho simplificado.

- **2026-09-15 — v0.80.0 (recompensas de fim de treino: cada prêmio no seu lugar):**
  - **Estrela sorteada (7/mês, treino completo):** agora sai do **Baú 2** — ele aparece fechado e espera um **toque**; abre, a estrela sobe e aparecem os pontos (**⭐ +10** e o **ganho do dia**).
  - **Conquistas (4/8/15/21 dias) e marcos de sequência (a cada 10: 10/20/30…):** aparece um **baú rápido** — toca, a tampa abre só um pouco e a **medalha/troféu** (ou a **chama da sequência** com o número) entra no lugar, como já era. Vale todo mês, somando surpresas além das estrelas.
  - **Dias comuns (sem estrela/conquista/marco):** sem baú — ao tocar em **Voltar**, sobem as **3 setas com o Rating que você ganhou no dia** (~2 s) e o app volta pra home.
  - **Recordes:** comemoração de **confete + nº de repetições** na tela de fim. Quando há baú(s), eles entram **depois do "Voltar"**, com a **estrela por último** (se coincidir com conquista, são 2 baús).
  - Tudo testável no 🧪 Laboratório: novo tipo **"Baú rápido"**.

- **2026-09-15 — v0.79.1 (Baú 2: luz passando na estrela e nos pontos):**
  - No **Baú 2**, agora passa **luz** (um brilho diagonal em movimento) na **estrela que sobe** e nos **dois pills de pontuação** — três passadas em cada, para ficar vivo enquanto a recompensa está na tela.

- **2026-09-15 — v0.79.0 (Baú 3: a pontuação sobe com as 3 setas):**
  - Novo **Baú 3** no 🧪 Laboratório: é o baú cheio de estrelas abrindo como o Baú 2, mas em vez de a estrela saltar, **sobe a pontuação** — o número grande com as **três setas animadas** subindo em ciclo (o visual do "subiu de nível"). O valor vem do slider "Valor (+XP / ⭐)".

- **2026-09-15 — v0.78.0 (Baú 2: reflexo nos pontos + ícone de calendário):**
  - Os dois pills de pontuação ao lado da estrela agora recebem um **reflexo passando** (brilho diagonal) quando aparecem.
  - O pill de baixo (pontos do dia) trocou o velocímetro por um **ícone de calendário** — combina com a aba Check-in, que é de onde vem esse cumprimento (consistência/frequência).

- **2026-09-12 — v0.77.2 (fix: previsão "~hora" travada nos cartões):**
  - Corrigido: a **previsão "~hora"** de fim do treino nos cartões podia ficar **presa** (aparecia no passado depois de um treino longo, no **Modo Carrossel** e ao voltar do segundo plano). Agora existe um **relógio da UI**: o texto atualiza sozinho a cada 30 s, **recalcula ao voltar do treino** e também quando o app volta do fundo. Vale em todos os modos.

- **2026-09-12 — v0.77.1 (ajustes finos: título, 3 setas e pontos mais afastados):**
  - **Nome no topo:** as letras de "Calis"/"Timer" ganharam **espaçamento** (estavam muito grudadas).
  - **Subiu de nível:** agora são **3 setas** subindo (esquerda, centro e direita), em ritmos defasados.
  - **Baú 2:** os **pills de pontuação** (⭐ +N e Rating +M) ficaram **mais afastados da estrela** (antes encostavam nela).

- **2026-09-12 — v0.77.0 (nome completo no topo + pontos ao lado da estrela + nível sem “níveis”):**
  - O nome **Calis Timer** agora aparece **em duas linhas** ("Calis" em cima, "Timer" embaixo), com a versão ao lado — não corta mais para "Calis…".
  - **Baú 2 (Laboratório):** quando a tampa abre, a estrela salta e, **ao lado dela**, aparecem os pontos: **⭐ +N** (valor do slider "Valor") e **Rating +M** (novo slider "Rating (+)", sugerido 15). O pill da estrela entra primeiro e o do Rating **logo depois** — para você ver exatamente o que ganharia. Sem valores informados, os pills não aparecem.
  - **Subiu de nível:** removida a palavra "nível/níveis"; fica só o **+N** grande.

- **2026-09-12 — v0.76.0 (Rating em 0–1000: qualquer ganho aparece):**
  - Achamos por que um **recorde não mexia no Rating**: a nota era 0–100 e arredondada — um recorde pequeno valia ~0,3 ponto e sumia no arredondamento. Agora a escala é **0–1000**: **Consistência 0–400 + Frequência 0–200 + Progressão 0–400** (+ até **70** de bônus ⭐, fora do teto).
  - Seus números viram exatamente os que você sugeriu: **370/400 · 200/200 · 130/400 · +30 ⭐** = **730 (+30)**. Um recorde modesto agora soma **~10 pontos** na Progressão em vez de 0.
  - O texto explicativo e a barrinha foram atualizados; a lógica de pontuação continua a mesma (só com mais resolução).

- **2026-09-12 — v0.75.1 (modo Desempenho com dados reais):**
  - Os números do modo **Desempenho** agora são os de verdade: **🔥 sequência**, **Rating** (0–100, o mesmo da aba Progressão) e **dias treinados na semana** (x/y, contando check-in **ou** conclusão). Saíram os “vs. semana passada”, que pareciam aleatórios.
  - O modo **Desempenho** não mostra mais os 7 dias: aparece só **hoje**, com o número do dia (ex.: "Domingo, 13"), e abaixo os treinos de hoje.

- **2026-09-12 — v0.75.0 (modos de layout da página Treinos):**
  - Novo **botão ao lado da engrenagem**: cada toque troca o layout da página Treinos e avisa qual entrou. O **modo atual continua sendo o padrão** — nada muda se você não tocar nele.
  - Modos incluídos (das ideias 7, 8 e 9): **Desempenho** (faixa com sequência 🔥, treinos da semana e variação vs. semana passada, acima da lista de sempre), **Hoje/Semana** (duas visões internas: ação e planejamento) e **Carrossel** (um dia por tela, com setas, bolinhas e deslize lateral).
  - O modo escolhido fica salvo no aparelho.

- **2026-09-12 — v0.74.0 (troféu bem mais fiel à referência):**
  - Segunda passada no troféu: corpo **mais cheio** com o ombro mais alto, afinação mais reta até a cintura, **ganchos maiores** e alças que **descem abraçando o corpo** com folga pequena, e **pé mais largo** — bem mais perto do print da Champions que você mandou. (Sigo podando detalhes se quiser.)

- **2026-09-12 — v0.73.1 (troféu copiado da sua referência da Champions):**
  - Refiz os troféus usando o print que você mandou: corpo **esguio em urna** (ombro que abre e afina), **gargalo** com aro e anel, **pé em trombeta** com aro na base e as **alças finas em gancho** — sobem acima do aro, abrem, descem abraçando o corpo e fecham na cintura. Sem fundo, com o mesmo giro/reveal do Laboratório.

- **2026-09-12 — v0.73.0 (troféus com a cara da Liga dos Campeões + “subiu de nível” novo):**
  - **Troféus:** agora seguem a taça da **Liga dos Campeões** de verdade — copo em trombeta com a boca bem aberta, cintura estreita, **nó** embaixo, haste curta e base cilíndrica com a **faixa gravada dos nomes**; as **orelhas** são placas grandes presas no aro e no nó.
  - **Subiu de nível:** virou **duas setas subindo em ciclo** (aparecem, sobem e somem, uma defasada da outra) com a **pontuação no meio** — o número de níveis que subiu (ajuste pelo slider “Valor” no Laboratório).

- **2026-09-12 — v0.72.1 (troféus com cara de metal de verdade):**
  - Os troféus (ouro e prata) foram repintados: **bandas de reflexo** no copo, sombra rente ao aro e à base (oclusão), barra gravada, **brilhos especulares**, estrela em relevo e base em pedestal com entalhe. As **alças** ficaram com folga do copo, como alças de verdade.

- **2026-09-12 — v0.72.0 (chama de verdade na sequência + troféus “orelhuda”):**
  - **Sequência:** a recompensa agora é uma **chama desenhada**, animada como fogo de verdade — as pontas balançam em ritmos diferentes, o corpo pulsa e sobem faíscas (nada de ícone estático).
  - **Troféus (ouro e prata):** redesenhados no formato da taça da **Liga dos Campeões** ("a orelhuda"): copo alto em sino, **alças grandes**, haste com colar, base em pedestal e estrela gravada.

- **2026-09-12 — v0.71.0 (estrelas maiores no Baú 2 + medalhas do app no Laboratório):**
  - **Baú 2:** as estrelas de dentro ficaram um pouco **maiores**, enchendo melhor o baú.
  - **Medalhas:** o Laboratório agora mostra as **mesmas medalhas do app** — 🥇 (nº 1) e 🥈 (nº 2), com o cordão e o número, como na galeria de conquistas do Check-in (antes era um ícone genérico).

- **2026-09-12 — v0.70.0 (Baú 2 no Laboratório — Baú 1 preservado):**
  - O baú que você gostou ficou **congelado como “Baú 1”** (nada muda nele). Criei o **“Baú 2”**, uma cópia dele, para receber as melhorias sem risco — os dois aparecem no **🧪 Laboratório** para comparar.
  - Estreia do Baú 2: as **estrelas de dentro** ganharam o relevo da estrela que salta — **facetas iluminadas**, bisel, núcleo gravado e brilho — em vez do desenho liso com sombra.

- **2026-09-12 — v0.69.3 (baú sem o quadrado claro no overlay):**
  - Removido o **clarão** que acendia um quadrado claro atrás da animação quando o baú abria no overlay. Agora a abertura não pisca o fundo — ficam só o holofote, as partículas e a tampa.

- **2026-09-12 — v0.69.2 (baú fechado sem estrelas vazando):**
  - Corrigido: com a **tampa fechada**, algumas estrelas do canto direito apareciam antes de abrir. Agora a tampa cobre tudo enquanto está fechada (e vai liberando conforme abre).

- **2026-09-12 — v0.69.1 (estrelas todas dentro do baú):**
  - Corrigido: as estrelas de baixo da frente estavam aparecendo **na frente** do baú. Agora a parte da frente do baú **cobre** as estrelas que ficam atrás — o monte está todo dentro, com os topos aparecendo por cima da borda.

- **2026-09-12 — v0.69.0 (baú transbordando + salto com compressão):**
  - O baú agora fica **cheio até a boca**: o monte de estrelas cobre todo o fundo (inclusive o canto esquerdo da frente) — nada de assoalho aparecendo.
  - As estrelas ficaram com **brilho e núcleo gravado**, como a estrela que salta, empilhadas em camadas.
  - O baú **salta**: comprime a altura, sobe e volta a assentar — bem mais vivo no "tranco" da tampa.

- **2026-09-12 — v0.68.0 (baú cheio de estrelas, num monte de verdade):**
  - O baú agora está **cheio**: 15 estrelas cobrindo o fundo, empilhadas em camadas (um monte no meio, com as de baixo mais escurinhas e as de cima brilhando).
  - Cada estrela de dentro ficou **igual à que salta**: contorno gordinho e arredondado, brilho em degradê e a estrelinha gravada no meio — não é mais a estrela "chapada".

- **2026-09-12 — v0.67.0 (estrelinhas dentro do baú):**
  - Agora o baú tem um **montinho de 6 estrelas** dentro, encostadas no fundo — algumas apoiadas sobre as outras, cada uma com sombra no assoalho. Elas ficam atrás das paredes (aparecem conforme a tampa abre) e somem quando o baú está fechado.

- **2026-09-12 — v0.66.0 (baú mais cúbico):**
  - O baú ficou **mais quadrado/cúbico**: a frente é um pouco menor e o baú é bem mais fundo, então a lateral tem quase o mesmo tamanho da frente — como uma caixa de verdade. O fundo, a tampa côncava e a abertura continuam iguais.

- **2026-09-12 — v0.65.2 (lateral do fundo do baú fechada):**
  - A **parede do fundo** do baú (o lado esquerdo, atrás na perspectiva) estava faltando — o interior abria para o cenário. Agora tem madeira ali também, com o aro no topo e o filete dourado, então o baú fecha por todos os lados.

- **2026-09-12 — v0.65.1 (baú com fundo + tampa côncava de verdade):**
  - O baú agora **tem fundo**: dá pra ver o assoalho de madeira com tábuas dentro, o aro das paredes e o filete dourado na boca — antes o interior parecia um buraco.
  - A **parte de dentro da tampa** ficou **côncava de verdade**: a superfície curva para dentro e as tábuas acompanham a curva quando ela abre.

- **2026-09-12 — v0.65.0 (baú em 3/4 — frente + lateral):**
  - O baú do Laboratório agora aparece **de lado, em diagonal**: dá pra ver a **frente e a lateral direita**, com a faixa dourada, rebites e a fechadura contornando o volume. A tampa abre girando para trás na dobradiça, mostrando por dentro as tábuas e o fundo mais escuro (côncavo), e fecha com o "tranco" no fim.

- **2026-09-12 — v0.64.0 (novo logo/ícone do app):**
  - O app agora usa o **novo logo** (cronômetro com a pessoa se exercitando): ícone na tela inicial do celular (inclusive ícone adaptativo), ícone da web e o logo dentro da home.

- **2026-09-12 — v0.63.1 (baú: tampa girando certo):**
  - Corrigido o movimento da tampa: agora ela é um **painel inteiro que gira para trás na dobradiça**, como uma tampa de verdade — antes ela parecia se desmontar em fitas. Mantive a parte de dentro côncava (o bojo com as ripas de madeira) e a abertura com o "tranco" no fim.
  - Tempo da abertura levemente mais calmo para dar pra ver o giro.

- **2026-09-12 — v0.63.0 (tampa do baú côncava + troféus detalhados):**
  - **Baú:** a tampa virou uma **casca em arco** (baú clássico redondo) com a **parte de dentro côncava** — dá pra ver a curvatura e as nervuras por dentro quando abre. A abertura ficou mais física: o baú afunda de leve, a tampa solta rápido, freia, bate no batente e o baú dá um pulinho antes de assentar.
  - **Troféus (ouro e prata):** ganharam desenho próprio — copo bojudo com reflexos de metal, **alças grandes**, estrela gravada, haste com colar e base com placa metálica. Nada mais de ícone genérico.

- **2026-09-12 — v0.62.0 (estrela detalhada + baú com tampa real):**
  - A **estrela** do Laboratório ganhou **volume de verdade**: espessura nas costas, faces facetadas com luz, borda biselada, miolo em relevo com estrela gravada, brilho e faíscas — tudo desenhado à mão, girando no mesmo movimento de antes.
  - A **tampa do baú** agora abre de verdade: presa numa **dobradiça atrás**, gira com perspectiva (dá pra ver a parte de dentro escura, as cintas e as dobradiças), afunda de leve antes de abrir e bate/assenta no fim. Bem mais realista.

- **2026-09-12 — v0.61.0 (giros em 3D no Laboratório — estilo jogo):**
  - As recompensas do **🧪 Laboratório** agora giram em **3D de verdade, no próprio eixo** (como uma moeda girando de pé) — nada de giro "deitado" na tela. A **estrela** entra girando rápido (3 voltas) e pousa com impacto; **troféu/medalha/nível/sequência** fazem o mesmo com holofote de raios girando atrás; o item que salta do **baú** também gira no próprio eixo, e o próprio baú dá uma torção antes de abrir.
  - Extra de polimento: **raios de holofote girando** atrás das recompensas, **fio de luz na aresta** quando o item fica de perfil, partículas explodindo **no pouso** (não no início) e brilho deslizante no **+XP**.

- **2026-09-12 — v0.60.0 (Laboratório completo: baú, troféu, medalha, confete e mais):**
  - Agora **todas** as recompensas do 🧪 Laboratório têm animação real: **baú abrindo** (treme, a tampa levanta, sai luz e partículas, a recompensa salta), **troféu** e **medalha** (ouro/prata, com brilho passando + partículas), **subir de nível**, **sequência** (chama pulsante), **confete** e as já existentes Estrela e +XP. Nenhuma fica mais como placeholder.
  - Continua tudo só no laboratório — nada ligado ao seu progresso real ainda. A integração aos momentos reais (fim de treino, desbloqueios) é o próximo passo.

- **2026-09-12 — v0.59.0 (primeiros efeitos reais no Laboratório: Estrela e +XP):**
  - No **🧪 Laboratório de Animações** (Config), as recompensas **Estrela** e **+XP** já têm animação de verdade: a estrela nasce, cresce com "salto", gira, brilha e solta partículas; o **+XP** surge, sobe e some. Ajuste tudo pelos sliders (velocidade, intensidade, escala, nº de partículas, duração, valor…).
  - As demais recompensas seguem como placeholder por enquanto (troféu, medalha, baú vêm a seguir). Nada disso está ligado ao seu progresso real ainda — é só o laboratório.

- **2026-09-12 — v0.58.0 (base do sistema de animações + Laboratório):**
  - Nova área **🧪 Laboratório de Animações** em **Config** — ambiente isolado para testar as animações de recompensa (não altera XP, sequência, medalhas nem seu progresso). Por enquanto mostra **placeholders**; os efeitos reais (baú, estrela, troféu, +XP…) chegam nas próximas versões.
  - Fundação técnica da camada de efeitos (`fx/`) — nada mais muda visualmente no resto do app.

- **2026-09-10 — v0.57.9 (fix: insígnias 3 dias seguidos + calendário):**
  - Corrigidas as insígnias de **8, 9 e 10/09** que vieram em bloco — o sorteio mensal sorteava dias **consecutivos** por bug no hash; agora o sorteio é distribuído (cache do mês renovado).
  - Corrigido o quadro **Insígnias do mês** em **Check-in > Calendário**: mostrava sempre as do mês atual ao navegar; agora mostra as do mês exibido.

- **2026-08-29 — v0.57.6 (editor sem rótulo):**
  - Removido o rótulo `Nome do treino` e `Nome do exercício` das caixinhas de nome (lápis) — fica só o hint `Ex.: ...`, mais limpo.

- **2026-08-29 — v0.57.5 (Desenvolvimento anima ao voltar de outras abas):**
  - `Desenvolvimento` agora também anima ao voltar de `Treinos`/`Check-in` (antes só de `Rating` → `Desenvolvimento`), com o mesmo `KeyedSubtree` do `Rating`.

- **2026-08-29 — v0.57.4 (troféu de prata com brilho):**
  - `Troféu de prata` agora tem **brilho diagonal no copo e filete na base** (mesmo contorno e **mesmo tamanho** de antes) — sensação de metal polido, como nas medalhas.

- **2026-08-29 — v0.57.3 (Desenvolvimento — barras um pouco mais lentas):**
  - Barras de `Desenvolvimento` agora sobem `700ms + 85ms` por barra (antes `620ms + 75ms`) — minimamente mais lentas, mais suaves.

- **2026-08-29 — v0.57.2 (Rating anima ao voltar de outras abas):**
  - `Rating`/`Tendência` agora animam também ao voltar de `Treinos`/`Check-in` para `Progressão` (antes só de `Desenvolvimento` → `Rating`), com `KeyedSubtree` e `GlobalKey`.

- **2026-08-29 — v0.57.1 (Progressão mais lenta + barras animadas):**
  - `Rating` e `Tendência` um pouco mais lentos (`850ms` números, `900ms` barra, `1100ms` gráfico) e **barras de Progressão crescem em cascata** (`620ms + 75ms` por barra) — mais vivo sem poluir.

- **2026-08-29 — v0.57.0 (idioma):**
  - Em **Configurações → Idioma** (atrás de seta para baixo) escolha **Português / English / Español** — a troca é instantânea e fica salva. Base para versão completa em 3 línguas.

- **2026-08-29 — v0.56.0 (Progressão com vida):**
  - `Rating` agora conta de `0` até seu valor (`650ms`) e a barra preenche suave (`700ms`); o **gráfico de tendência desenha da esquerda para a direita** (`850ms`), como um vídeo — dá vida ao progresso sem poluir.

- **2026-08-29 — v0.55.0 (conclusão com fluxo animado):**
  - Ao concluir um treino a janela não surge seca — agora entra em **fluxo limpo**: ícone com halo que salta, título/frase/recordes/conquistas/insígnia surgem em cascata (fade + deslize), e quando há celebração cai um **confete sutil** (estrelas/corações) por trás, como um vídeo curto.

- **2026-08-29 — v0.55.1 (fluxo mais lento):**
  - Deixado um pouco mais lento e vivo: halo `900ms`, cascata `560ms + 110ms` por item e confete `2400ms` — mais cara de vídeo móvel.

- **2026-08-28 — v0.54.2 (fix: ouro em 17 sem o dia 16):**
  - `nivel`/`conquistas` agora ignoram conclusões sem `check-in` do dia — excluir o último pontinho do calendário remove a conclusão órfã mesmo com sincronização, então a sequência recalcula certo (ouro de 17/08 migra para o próximo dia treinado).

- **2026-08-28 — v0.54.3 (fix: ouro ainda em 17 após 0.54.2):**
  - Corrige caso onde a órfã de `16/08` voltava via sync e `Check-in` não reconciliava automaticamente — agora `nivelInfo` filtra órfãs em tempo real e `Check-in` reconcilia sozinho ao abrir (sem precisar trocar de aba).

- **2026-08-28 — v0.54.4 (debug sequência):**
  - Long-press no `v0.54.4` da Home abre diagnóstico de 10-20/08 (agendados, check-ins, conclusões, nível e conquistas por dia) para investigar ouro em 17 com prata em 13.

- **2026-08-28 — v0.54.5 (fix: ouro 17 com 16 sem pontinho):**
  - Remove pontualmente a conclusão órfã de `16/08/2026` que ficou do teste de domingo — mesmo sem pontinho ela contava na sequência; agora ao abrir o app a ouro de `17` migra para o próximo dia treinado e o calendário fica sem pontinho em 16.

- **2026-08-28 — v0.54.1 (fix: título mostrava 0.52.3):**
  - Corrige `kVersao` que ficou em `0.52.3` na `v0.54.0` — agora o título na Home mostra `v0.54.1` correto.

- **2026-08-28 — v0.54.0 (mês perfeito + lembrete de risco):**
  - **Mês perfeito:** ao fechar **7/7 estrelas** no mês o quadro `Insígnias do mês` vira dourado com "Mês perfeito! ✨" e a janela de insígnia mostra "7 de 7 — você brilhou o mês inteiro!"; no `Histórico` o mês com 7 também fica dourado.
  - **Lembrete de risco:** se você está a 1 dia de perder o nível, surge um banner "Sequência em risco — treine hoje para não perder seu nível!" no `Check-in` e uma notificação às **20:00** do dia (só quando em risco, não todo dia).

- **2026-08-28 — v0.53.0 (insígnias congeladas + sequência fiel ao check-in):**
  - **Insígnias:** sorteio de até 7 dias/mês agora é **congelado** na 1ª conclusão do mês (sem rolling se mudar a agenda) e só vale na **conclusão** do treino completo — ao ganhar abre a janela "Insígnia do dia!" junto aos recordes.
  - **Sequência/medalhas:** excluir o último check-in de um dia agora **apaga a conclusão** do dia — a sequência e o rating realinham retroativamente na próxima abertura (ex.: ouro de 17/08 sem o dia 16 passa para o próximo dia treinado, 18/08).

- **2026-08-26 — v0.52.3 (config: temas só com nome):**
  - Em **Configurações → Tema**, removidas as descrições ("Âmbar sobre navy", "Bege claro amadeirado" etc.) — agora cada opção mostra só o **nome** (Âmbar, Azul, Expresso, Madeira).

- **2026-08-26 — v0.52.2 (config: remove frase solta dos lembretes):**
  - Em **Configurações**, removida a frase solta "Lembretes de treino — Uma notificação motivacional..." que ficava acima de "Lembrar de treinar". Agora só aparece a chave **"Lembrar de treinar"** com os dias/horários (sem duplicação).

- **2026-08-26 — v0.52.1 (config: temas atrás de flechinha):**
  - Em **Configurações → Tema**, as 4 opções agora ficam **escondidas atrás de uma flechinha para baixo** — toque na linha "Tema" para expandir/recolher (continuam lado a lado quando abertas).

- **2026-08-26 — v0.52.0 (config: temas lado a lado + lembretes com botão):**
  - Em **Configurações → Tema**, as 4 opções agora ficam **lado a lado** (2 por linha) — não mais uma abaixo da outra.
  - Em **Configurações → Lembrar de treinar**, quando ligado não mostra mais todos os dias direto — aparece um botão **"Gerenciar horários · N dias"**; só ao tocar o botão a lista de horários por dia aparece (e dá para ocultar de novo).

- **2026-08-26 — v0.51.1 (galeria: troféus maiores e títulos alinhados):**
  - Os **troféus** (Prata e Ouro) ficaram **maiores** — na **galeria** e também no **ícone do
    calendário** (o ícone rendia menor que os emojis das medalhas).
  - Na galeria, **todos os títulos** ("Medalha de Prata/Ouro" e "Troféu de Prata/Ouro") agora
    ficam **na mesma altura** (antes os dos troféus subiam por causa da legenda maior).

- **2026-08-25 — v0.51.0 (aumentar PESO também é progressão):**
  - Agora cada exercício progride por **duas vias**: **repetições** OU **peso**. Bater um **peso
    maior** (ex.: 40 → 42,5 kg) vira **recorde** (comemora no fim do treino) e **sobe o Rating** —
    mesmo que as repetições caiam (dupla progressão). O peso é pego **automático** do campo do
    exercício ao concluir; no gráfico da aba Desenvolvimento aparece o kg abaixo de cada barra.
  - **Não muda nada pra quem treina só peso do corpo:** sem carga, a progressão segue medindo as
    **repetições**, igual antes. É "o **melhor dos dois**", sem converter kg em reps.
  - Re-testar: num exercício com peso, aumente a carga no editor e conclua o treino → deve aparecer
    "🎉 Novo recorde: Xkg" e o Rating/Progressão subir.

- **2026-08-25 — v0.50.0 (cronômetro do treino todo + galeria alinhada):**
  - **Cronômetro:** na linha "Exercício X/N · Série Y/Z", agora há no **canto direito** um
    **⏱ tempo restante do treino inteiro** (contagem regressiva mm:ss até o fim), mesma fonte.
  - **Galeria de conquistas:** o **Troféu de Prata** (e o de Ouro) ficaram **um pouco maiores** e
    os títulos "Medalha de Prata/Ouro" e "Troféu de Prata/Ouro" agora **alinham na mesma altura**.
  - Re-testar: iniciar um treino e ver o relógio regressivo diminuindo; abrir Check-in → Galeria.

- **2026-08-24 — v0.49.1 (corrige o Exportar backup):** o **Exportar** dava erro
  ("bool is not a subtype of String?") e não gerava o arquivo. Corrigido — agora exporta e
  importa tudo (inclusive as preferências som/gamificação, que são true/false). Re-testar:
  Config → Backup em arquivo → Exportar e depois Importar.

- **2026-08-24 — v0.49.0 (lembretes de treino + backup em arquivo + status da sync):**
  - **Lembretes de treino (novo):** em **Configurações → Lembretes de treino**, ligue a chave e
    o app dispara uma **notificação motivacional** ("Bora, guerreiro(a)! …") nos dias em que você
    tem treino agendado. **Horário por dia da semana** (toque no dia para escolher a hora). Toca
    **sozinha toda semana**, offline, mesmo com o app fechado. *(Ao ligar, o Android pede permissão
    de notificação — aceite.)*
  - **Backup em arquivo (novo):** em **Configurações → Backup em arquivo**, **Exportar** gera um
    `.json` com tudo (treinos, progressão, check-ins, conquistas) para você guardar onde quiser
    (Drive, e-mail, WhatsApp…); **Importar** restaura de um desses arquivos. É a "segunda via",
    além do backup na sua conta Google.
  - **Sincronização com a conta (correção):** o texto antigo dizia "chega numa próxima versão" —
    **estava errado**: a sync com o Firebase **já funciona**. Agora a tela de **Conta** mostra o
    **status real** ("Sincronizado · agora", "Sincronizando…", ou um aviso se falhar).
  - **Re-testar:** ligar o lembrete e conferir se chega no horário/dia certo; exportar e importar
    um backup; logar com Google e ver o status "Sincronizado".

- **2026-08-17 — v0.48.0 (estrelas viram um bônus de verdade no Rating):**
  - As **estrelas ⭐ agora valem pontos**, como um **bônus à parte** no Rating: **cada estrela do
    mês = +1 ponto**, em dourado ao lado da nota (ex.: **72 +3⭐**). O bônus zera no dia 1º de cada
    mês, junto com o quadro de estrelas.
  - **Por que mudou:** antes a estrela pesava "por dentro" da consistência — mas quem já estava com
    a consistência cheia (40/40) **não ganhava nada**, o prêmio sumia. Agora é um extra limpo, **fora
    dos 100**, então **sempre** recompensa quem pega estrela. E ela deixou de poder "mascarar" faltas:
    a sua consistência volta a refletir exatamente os dias que você fez.
  - Nada muda em **como** se ganha a estrela (concluir um dia sorteado do mês).

- **2026-08-17 — v0.47.0 (insígnias + sequência mais justa + número da versão):**
  - **Insígnias ⭐ (novo):** todo mês, **7 estrelas** caem em dias sorteados (só em dias com
    treino agendado). Você **não sabe** quais — a estrela só é revelada ao **concluir** o treino
    ("Sim, completei"), **depois** dos parabéns. Se marcar "não consegui" ou faltar num dia
    sorteado, não ganha (e o app não avisa). Dia com insígnia **vale mais** no Rating (peso 1,5,
    vs. 1,0 do completo e 0,5 da tentativa). O **quadro das estrelas do mês** fica na aba
    **Check-in** (substituiu a faixa "🔥 dias seguidos" — a sequência segue na Galeria); no fim
    do mês ele zera e as ganhas vão para o **Histórico**. Sorteio determinístico: **igual nos
    dois celulares** e estável a cada abertura.
  - **Sequência mais justa:** faltar/tentar **1 dia** não derruba mais o prêmio. Agora:
    **"não consegui" 2 dias** seguidos ok (o 3º derruba um degrau); **faltar 1 dia** ok (o 2º
    derruba). Ao cair, perde só o **último** prêmio (ex.: Ouro→volta pra 4/Prata).
  - **Número da versão** aparece ao lado de "Calis Timer" na home — pra você confirmar num
    relance que está no build mais novo.
  - O tema **Espresso** passou a se chamar **Expresso**; removida a menção a "neumorphism" (os
    temas já são chapados desde a v0.46).

- **2026-08-15 — v0.46.0 (removida a profundidade — visual chapado de volta):**
  - Tirei o **relevo (neumorphism)** de **todos** os temas (âmbar, azul, espresso, madeira), no
    cronômetro e na home. Voltou o visual **chapado, com as linhas sutis** de antes. Os **4 temas
    continuam** — mudam só as cores, sem profundidade. (O contador do cronômetro voltou a ser amarelo.)
- **2026-08-15 — v0.45.0 (relevo na home — etapa 2 do neumorphism):**
  - A **home** ganhou profundidade: os **cards de treino** e as **pílulas de dia** agora têm
    **relevo** (parecem elevados do fundo). As outras telas (editor, check-in, progressão) recebem o
    relevo nas próximas versões.
- **2026-08-14 — v0.44.0 (crédito parcial pra quem tenta):**
  - Marcar **"Não consegui hoje"** agora **conta**: vale **metade da consistência** e **mantém a
    sua sequência** (antes zerava e ainda podia quebrar a corrente). Recompensa quem apareceu e
    tentou — ex.: foi atrás de um recorde e não fechou. **Completar continua valendo mais**
    (consistência cheia + chance de recorde). Se você repetir e completar no mesmo dia, vira completo.
- **2026-08-14 — v0.43.0 (removido o tema Grafite):**
  - Tirei o tema **Grafite** (a seu pedido). Ficam **4 temas**: Âmbar, Azul, Espresso e Madeira.
    (Se você estava usando o Grafite, o app volta pro Âmbar.)
- **2026-08-13 — v0.42.0 (3 temas novos: Grafite, Espresso e Madeira — neumorphism):**
  - **3 temas novos** em Config (além de Azul e Âmbar): **Grafite** (escuro grafite), **Espresso**
    (escuro amadeirado) e **Madeira** (bege claro amadeirado) — no estilo **neumorphism** (relevo
    por luz e sombra). O seletor mostra um mini-preview de cada.
  - O **cronômetro** ganhou o **relevo neumórfico**: o anel, o placar (nome + contagem) e os botões
    parecem esculpidos/elevados. O contador agora segue a **cor do tema**.
  - O tema muda as **cores do app inteiro** (fundo, texto, cards). **Madeira é um tema claro.**
  - Azul e Âmbar continuam como estavam. As **outras telas** ainda vão ganhar o relevo completo nas
    próximas versões (por ora já adotam as cores novas).
- **2026-08-13 — v0.41.0 (compartilhar a semana toda):**
  - O botão de compartilhar (topo da home) agora tem **duas opções**: **"Compartilhar o dia"** e
    **"Compartilhar a semana toda"**. A semana sai **separada por dia** (Segunda→Domingo, com
    "(descanso)" nos dias livres), no mesmo formato detalhado.
- **2026-08-12 — v0.40.0 (nome do exercício em 1 linha + placar colado):**
  - **Nome do exercício sempre em UMA linha** no cronômetro: nomes longos **encolhem a fonte
    automaticamente** em vez de quebrar em duas linhas.
  - A **tarja amarela da contagem** agora vem **colada** logo abaixo do nome (sem espaço) — um
    placar só.
- **2026-08-12 — v0.39.0 (copiar nome do exercício + editor uniforme + compartilhar detalhado):**
  - **Editar exercício:** botão de **copiar o nome** no canto superior direito — pra mandar rápido
    pra alguém.
  - **Editor mais uniforme:** todos os rótulos (séries, repetições, um lado por vez, preparação…)
    ficaram com a **mesma fonte**; tirei o "(por série)" de Repetições.
  - **Compartilhar treino** ficou **detalhado**: por exercício mostra séries×reps, execução/rep,
    descanso/série e (preparação), além da duração total.
- **2026-08-12 — v0.38.0 (progressão automática + placar no cronômetro + novos fundos):**
  - **Progressão sem fricção:** ao responder **"Sim, completei"**, se você fez mais reps que o seu
    recorde (porque subiu o plano), o app **registra o novo recorde sozinho** — com uma comemoração
    "🎉 Novo recorde". Acabou o botão manual "Adicionar à progressão".
  - **Comemoração no fim do treino:** o ícone de concluído **salta** (com ou sem recorde) e aparece
    uma **frase de incentivo aleatória** — como já existia no "não consegui hoje".
  - **Cronômetro:** o nome do exercício e a contagem **"5/12"** viraram **duas tarjas empilhadas**
    (um placar), com a **mesma largura e a mesma fonte**.
  - **Novos fundos:** troquei todas as imagens motivacionais pelas **12 novas** (soldados em treino)
    que você subiu.
- **2026-08-11 — v0.37.0 (anel do cronômetro fluido de novo):**
  - O anel voltou a **drenar suave** durante a contagem (na v0.35 ele tinha passado a "saltar" a
    cada segundo). O travamento que a gente corrigiu era do **áudio**, não do anel — então dá pra
    manter a fluidez sem risco.
- **2026-08-11 — v0.36.0 (interno: relatório de crashes + testes do cronômetro):**
  - **Sem mudança visível.** Internamente, o app agora **reporta erros automaticamente** (com
    detalhes técnicos) — se algo travar/fechar, a correção fica muito mais rápida, sem depender de
    você lembrar o que aconteceu. E adicionei **testes automáticos do cronômetro** (inclusive o
    caso de 22×4 que travava) pra pegar regressões antes de chegar no seu celular.
- **2026-08-11 — v0.35.0 (correção do travamento + "A seguir" por etapa + nome em tarja):**
  - **Correção importante do travamento:** o cronômetro travava/fechava em exercícios de **muitas
    repetições** (ex.: 22 reps × 4 séries) — o som era **recarregado a cada repetição**, vazando até
    o app fechar. Agora o som é pré-carregado uma vez, e a tela reconstrói ~10× menos por segundo.
  - **"A seguir" agora mostra a próxima ETAPA**, não a próxima repetição: durante a série diz
    **"A seguir: Descanso · 1min 30s"**; no descanso diz **"A seguir: Flexão declinada · 12 reps"**.
  - **Nome do exercício** virou uma **tarja larga** no topo (logo abaixo de "Exercício X · Série Y"),
    **fonte maior**, branco, centralizado, em MAIÚSCULAS.
  - **Contador de reps "5/12" maior** (fonte 46).
  - **Home:** a linha entre o título do treino e a lista de exercícios ficou **mais neutra/fraca**
    (igual à cor dos "6 pontinhos").
- **2026-08-10 — v0.34.0 (cronômetro repaginado — nome em caixa + amarelo maior):**
  - **Nome do exercício** agora dentro de uma **caixa cinza-escuro arredondada**; removido o
    texto "X repetições" abaixo do nome (redundante).
  - **Contador de reps maior** e em formato **pílula** (bordas bem arredondadas), com o número
    centralizado e sem sobra de espaço em cima/baixo.
- **2026-08-10 — v0.33.0 (contagem começa em 0 + mais respiro):**
  - O **contador de reps conta as concluídas**: começa em **0** e vai até 11 (numa série de 12).
    Ao fechar a última a série encerra — o "12" não fica girando na tela.
  - **Mais espaço** entre o contador amarelo e o círculo do cronômetro.
- **2026-08-10 — v0.32.0 (ajuste fino do cronômetro):**
  - **"EXECUÇÃO/DESCANSO" e "Série X/Y" recolhidos para DENTRO** do círculo (não vazam mais por
    cima/baixo); contador amarelo um pouco maior; nome e contador um pouco mais pra cima.
- **2026-08-09 — v0.31.0 (ajustes do cronômetro + correção do "travado"):**
  - **Card do treino:** ponto antes do relógio ("3 exercícios · 14 min · 🕐 ~14:35").
  - **Cronômetro:** nome do exercício em **MAIÚSCULAS**; abaixo, **"X repetições"** em negrito;
    novo **contador "5/22" numa caixa amarela** acima do número (sobe a cada repetição); e o
    **número do cronômetro ficou maior**.
  - **Correção do bug:** pausar → minimizar → voltar **não trava mais** (o app auto-pausa ao ir
    para segundo plano e volta respondendo).
- **2026-08-08 — v0.30.0 (Rating repensado + feedback no cronômetro):**
  - **Rating vira nota 0–100** ("nota de desempenho", estilo Elo): **Consistência (0–40)** +
    **Frequência (0–20)** + **Progressão (0–40)**. A Consistência agora tem **"hoje neutro"**
    (não cai de manhã antes de você treinar). A **Progressão mede a melhora REAL dos recordes**
    (quanto você subiu), não só "bateu ou não". A Frequência premia volume sem punir quem treina
    menos.
  - **No cronômetro:** aparece **"última vez: X reps"** no exercício (a referência a bater) e um
    **carimbo "Série 2/3 ✓"** a cada série concluída.
  - *(Inclui também as novidades da v0.29.0 — pontinhos de repetição e progressão automática —
    que não chegaram a virar APK por causa de um apagão do GitHub Actions.)*
- **2026-08-06 — v0.29.0 (cronômetro com pontos de rep + progressão automática):**
  - **Cronômetro:** na execução, o anel agora mostra **pontinhos das repetições** (as feitas
    acesas) — você vê o tempo E quantas reps faltam de uma vez.
  - **Progressão automática:** todo exercício **já entra na Progressão** ao salvar (linha de
    base = repetições), como um **alvo a bater**. Exercícios antigos também entram. Removido o
    botão "Adicionar à progressão" do editor (fim da edição sem treinar). O registro do
    desempenho segue no **fim do treino**.
- **2026-08-06 — v0.28.0 (fix do cronômetro + Rating na Progressão com gráfico):**
  - **Correção do cronômetro:** se o app era suspenso (tela apagada / economia de bateria)
    numa série longa, ele "pulava" as fases e podia fechar sozinho. Agora o avanço por tick é
    limitado — não pula mais.
  - **"Nível de forma" → "Rating"** e **movido para a aba Progressão**.
  - A **Progressão** ganhou duas sub-abas: **Desenvolvimento** (as barras de sempre) e
    **Rating** (o valor + um **gráfico de linha** com a tendência das últimas semanas).
- **2026-08-06 — v0.27.0 (perda escalonada + barra "Nível de forma"):**
  - **Perda escalonada:** pular um dia agendado tira **só o último prêmio** (cai um degrau),
    não zera tudo. Ex.: perde o 🥇 e volta para 🥈; perde o 🏆 Ouro e fica com o de Prata. Cada
    dia agendado pulado desce um degrau.
  - A **"Sequência atual"** passou a ser esse **nível** (com a aterrissagem suave); **Recorde**
    = melhor nível de todos os tempos.
  - Nova barra **"Nível de forma"** no topo da Galeria: **Assiduidade** recente (0–100) +
    **Evolução** por recordes (0–40). Decai se você parar e **só passa do platô com progressão**
    — assim você não fica preso ao Troféu de Ouro.
- **2026-08-06 — v0.26.0 (ícone sem moldura + selo de recorde + editar exercício):**
  - **Ícone sem o quadrado preto** em volta — agora é âmbar full-bleed com a arte.
  - **Selo de recorde** (🏅) na barra do maior valor de cada exercício na Progressão (sem
    aumentar a altura dos cards).
  - **Editar exercício** não encosta mais no topo (relógio/bateria): abre com folga.
- **2026-08-05 — v0.25.0 (novo ícone + histórico + barras + botão voltar):**
  - **Novo ícone do app** (o cronômetro âmbar com a flexão).
  - **Barrinha de progresso** em cada medalha/troféu na Galeria: cinza enquanto não bate,
    colorida (prata/ouro) quando conquista.
  - Nova sub-aba **Histórico**: as conquistas **perdidas** ficam guardadas por **mês** (mais
    recente em cima), em miniatura. Uma conquista ativa não aparece no histórico (não duplica).
  - **Botão de voltar** dentro de "Editar exercício".
  - **Troféu de Ouro:** confirmado — só aparece com **todas as anteriores ativas** (21 dias
    seguidos) **e** progressão em ≥50% nesses 21 dias; some se pular um dia agendado ou ficar
    21 dias sem progredir.
- **2026-08-05 — v0.24.0 (conquistas por sequência + recorde + número maior):**
  - **Regra unificada:** TODAS as conquistas são por **sequência** de dias agendados —
    🥈 4 · 🥇 8 · 🏆 Prata 15 · 🏆 Ouro 21 seguidos (o Ouro pede também **progressão em
    ≥50%** dos exercícios nesses 21 dias). **Pulou um dia agendado → todas caem.** O Ouro
    cai também se ficar 21 dias sem recorde novo.
  - **Adeus coroa:** o Ouro agora é um **troféu dourado** (e o de Prata, prateado), com as
    cores certas.
  - **Recorde:** no lugar de "Melhor sequência", a Galeria mostra **"Sequência atual"** (a que
    dá prêmio) + **"🏅 Recorde"** (sua melhor sequência de todos os tempos, que fica mesmo
    zerando — um alvo a bater).
  - **Cada regra** mostra o progresso da sua sequência ("Sequência: X/N").
  - **Número do cronômetro** um pouco **maior**.
- **2026-08-04 — v0.23.0 (ajustes da gamificação: galeria, conquistas no calendário):**
  - **Cor do tema** no seletor Calendário/Galeria (era azul fixo; agora segue âmbar/azul).
  - **Conquistas no calendário:** no dia em que você ganhou uma medalha/troféu, o calendário
    mostra a **medalha/troféu no lugar das bolinhas** dos exercícios (sem mudar o tamanho).
  - Sub-aba renomeada para **Galeria**. No topo, caixa **"Conquistas atuais"** (o que você
    sustenta agora): as **medalhas caem** se a sequência quebrar, o **Troféu de Prata**
    (acúmulo de 15 dias) **permanece**, e a **Coroa** cai se você ficar >21 dias sem recorde
    novo. Abaixo, as regras com "quanto falta".
  - **Troféu de Prata** agora aparece **prateado** (ícone), combinando com o nome.
- **2026-08-04 — v0.22.0 (gamificação + "um lado por vez" + "treino completo?"):**
  - **Exercício "um lado por vez"** (unilateral): no editor do exercício, ligue "Um lado por
    vez" (ex.: flexão de um braço). Cada série roda **prep → lado 1 → prep → lado 2 →
    descanso**, e o cronômetro mostra "Lado 1/2".
  - **Pergunta no fim do treino:** "Você completou o treino?". **Sim** conta para a
    gamificação; **Não** mostra uma frase de incentivo (o dia ainda entra no check-in). Só
    aparece ao rodar um treino inteiro (não em exercício avulso).
  - **Medalhas e troféus:** 🥈 4 dias seguidos · 🥇 8 dias seguidos · 🏆 15 dias concluídos ·
    👑 troféu-surpresa (oculto até desbloquear). Sequência conta **dias agendados** —
    descanso não quebra a corrente.
  - **Galeria de Conquistas:** na aba **Check-in**, alterne no topo entre **Calendário** e
    **Conquistas**; abaixo do calendário, uma faixa mostra sua sequência atual.
  - **Ligar/desligar** tudo isso em **Config → Gamificação**.
  - Conclusões e conquistas **sincronizam** na conta (como treinos/check-ins).
- **2026-08-04 — v0.21.0 (fundo por exercício + relógio + correção de sync/undo):**
  - **Imagem de fundo agora é POR EXERCÍCIO** (não por treino): a escolha está no editor do
    exercício, antes de "Salvar exercício". No cronômetro, o fundo muda conforme o exercício.
    **3 novas imagens** (8 no total).
  - **Card do treino:** no lugar de "termina", um **ícone de relógio** + "~HH:MM".
  - **Correção de bug (sync):** a sincronização entrava num **loop** (cada mudança gerava
    outra), gastando bateria/rede e podendo prender notificações. Corrigido.
  - **Desfazer exclusão:** notificação agora com messenger estável (aparece e some em 3s).
- **2026-08-04 — v0.20.0 (imagem de fundo + horário de término + som + progressão):**
  - **Imagem de fundo motivacional** no cronômetro: no editor do treino, escolha uma das
    fotos (miniaturas) — ela aparece atrás do contador daquele treino. "Nenhuma" também é
    opção.
  - **Horário de término** no card do treino (aba Treinos): a que horas termina se começar
    agora (ex.: "termina ~14:35").
  - **Som (4ª abordagem):** um **pool de players** — cada bip usa um player livre, pra tocar
    **em cada repetição** (o reuso do mesmo player falhava nas trocas rápidas).
  - **Progressão** mais compacta (menos espaço vazio nas caixinhas).
- **2026-08-03 — v0.19.0 (som de novo + Desfazer visível + fonte):**
  - **Som (2ª tentativa):** troquei o motor de áudio por um feito para efeitos rápidos, pra
    o bip tocar **em cada repetição** (na versão anterior só o som de fim de série tocava).
  - **"Desfazer"** agora aparece na **cor de destaque** (antes ficava escuro e quase
    invisível) — dá pra ver e tocar para reverter a exclusão.
  - **Números do cronômetro** ainda maiores.
- **2026-08-03 — v0.18.0 (som corrigido + fim de série + desfazer):**
  - **Som corrigido:** o bip agora toca **em cada repetição** durante o treino (antes falhava
    nas trocas automáticas). E o **fim de cada série** toca um **som diferente** (o mesmo do
    fim do treino) — pra diferenciar "vai executar" de "terminou".
  - **Desfazer exclusão:** ao excluir um treino ou exercício, aparece **"Desfazer"** por
    3 segundos.
  - **Números do cronômetro** um pouco maiores.
- **2026-08-03 — v0.17.0 (sincronização na conta):**
  - Com você **logado**, seus **treinos, check-ins e progressão** ficam salvos na sua
    conta Google e **voltam ao reinstalar ou trocar de celular**. Funciona offline (envia
    quando reconecta).
  - No 1º login, o app **une** o que está no aparelho com o que já está na conta (não perde
    nada). Depois, o que você edita se reflete nos outros aparelhos.
  - Requer o banco Firestore criado no console (ver `FIREBASE.md`).
- **2026-08-03 — v0.16.0 (login com Google):**
  - Em **Configurações → Conta**, o **"Entrar com Google"** agora **funciona** de verdade:
    entra com sua conta, mostra seu nome/e-mail e permite **Sair**.
  - Por ora o login apenas **identifica** você (prepara o terreno). A **sincronização** dos
    treinos na conta chega numa próxima versão.
  - Requer Android 6.0+ (a biblioteca do Google exige).
- **2026-08-03 — v0.15.0 (novo nome: Calis Timer):**
  - O app agora se chama **Calis Timer** (nome de exibição, na tela inicial e sob o ícone).
    O identificador interno (`com.vinyapps.calistenia`) segue igual — nada de dados/instalação
    muda, e o Firebase continua compatível.
- **2026-08-02 — v0.14.0 (som de verdade + vários ajustes):**
  - **Som agora funciona:** bip próprio (não mais o som do sistema, que não tocava) nas
    transições e um som no fim do treino. Liga/desliga em Configurações → Som.
  - **Números do cronômetro** ainda maiores.
  - **"Adicionar à progressão"** também no **fim do treino** (entre "Repetir treino" e
    "Voltar"), pedindo quantas repetições você fez de cada exercício.
  - **Reusar exercícios:** no editor de treino, "Adicionar de exercícios já salvos" —
    toque num exercício de outro treino para adicioná-lo aqui.
  - **Ícones** ao lado dos títulos das abas **Check-in** e **Progressão**.
  - Placeholders (**"Ex.:…"** e **"Novo treino"**) agora em cor **neutra/fraca**.
  - Botões **−/+** mais **próximos** dos números.
  - **Barras da progressão** com **metade da largura** (cabem mais).
- **2026-08-02 — v0.13.0 (ajustes de layout, som, tema e ícone):**
  - **Dias da semana** cabem todos no topo da aba Treinos (sem precisar arrastar).
  - **Troca de tema corrigida:** agora muda **na hora**, sem o delay/atualização parcial.
  - **Som:** liga/desliga em **Configurações → Som**; e um som leve marca o **fim** do treino.
  - **"Check-in concluído"** na tela final (era "Treino concluído").
  - **Números do cronômetro maiores** (mais fáceis de ler de longe).
  - **Progressão:** barras mais perto do título do exercício.
  - **Check-in:** meses com a **primeira letra maiúscula**.
  - **Ícone** do app com o âmbar um pouco mais escuro (mais perto do lista_app).
- **2026-08-02 — v0.12.0 (tela de login preparada):**
  - Em **Configurações → Conta**, o botão **"Entrar com Google"** já aparece (visual). A
    conexão real é ativada quando configurarmos o Firebase — por ora ele avisa "em breve".
- **2026-08-02 — v0.11.0 (ícone âmbar + tema padrão âmbar + limpezas):**
  - **Novo ícone** no estilo do lista_app: cronômetro **preto** sobre **fundo âmbar**;
    desenho um pouco menor e mais para baixo.
  - **Âmbar** virou a **cor oficial** do app (tema padrão). Dá pra trocar para **azul** em
    Configurações.
  - **Troca de tema instantânea** (sumiu o "delay" ao alternar azul/âmbar).
  - **Progressão** mais limpa: removido o texto "de X → Y reps" (fica o nome + a variação).
- **2026-08-01 — v0.10.0 (aba Check-in / calendário de assiduidade):**
  - Nova aba **Check-in** 📅 com um **calendário mensal**. Cada dia mostra **pontinhos com
    as cores dos exercícios** que você fez — dá pra ver a constância do mês de relance.
  - **Automático:** ao terminar o cronômetro de um exercício, ele já é **marcado no dia de
    hoje** (mesmo que você pare o treino no meio, os exercícios feitos contam).
  - **Manual:** toque num dia do calendário para **marcar/desmarcar** exercícios (corrigir
    ou registrar dias sem cronômetro).
- **2026-08-01 — v0.9.0 (novo ícone + ajustes):**
  - **Novo ícone** do app: cronômetro azul com o botão lateral, ponteiro afilado (segue a
    arte que você enviou).
  - **Progressão:** altura dos gráficos de barras **reduzida pela metade**.
  - **Aba Treinos:** removida a **linha** abaixo dos dias da semana.
- **2026-08-01 — v0.8.0 (barra superior, tema, compartilhar, peso, cores):**
  - **Barra de cima** com **⚙️ configurações**, **compartilhar** e **sair**.
  - **Configurações → tema:** escolha entre **azul** (atual) e **âmbar** para os destaques.
  - **Compartilhar:** gera o treino do dia em **texto** (exercícios, séries, tempos, peso…)
    para **copiar** e colar onde quiser (WhatsApp etc.).
  - **Peso por exercício:** novo campo no editor (ex.: 10kg, 2,5kg) — aparece no resumo e
    no texto compartilhado.
  - **Cor por exercício:** um **pontinho colorido** antes do nome; escolha entre **10
    cores** no editor do exercício.
  - **Progressão:** as barras agora ficam **alinhadas embaixo** (só a altura muda).
- **2026-07-31 — v0.7.0 (dica de edição no card + ícone menor):**
  - No card do treino, um **ícone de 6 pontinhos** ao lado do nome (ex.: "Peitoral")
    indica que ali se **toca para editar** os exercícios.
  - **Ícone do app** com o cronômetro um pouco menor (mais margem).
- **2026-07-31 — v0.6.0 (aba Progressão com gráfico de barras):**
  - Nova aba embaixo, **Progressão** 📈. Para cada exercício, um **gráfico de barras** com
    a evolução das repetições ao longo das datas (mostra "de X → Y reps" e a variação).
  - No editor de um exercício, botão **"Adicionar à progressão"**: digite quantas
    repetições você fez hoje (já vem sugerido o valor do exercício) e vira uma barra.
  - Toque numa barra para remover aquele registro; a lixeira limpa a progressão do
    exercício. Tudo salvo no aparelho (sem login).
- **2026-07-31 — v0.5.0 (novo nome + logo na tela + ícone menor):**
  - O app agora se chama **Calis Cronômetro** (nome sob o ícone no celular).
  - Na tela inicial, o **logo do cronômetro** aparece ao lado do nome (no lugar do texto
    antigo "Calistenia").
  - **Ícone do app um pouco menor** (mais margem).
  - **1ª atualização instalada POR CIMA** (sobre a v0.4.0) — se seus treinos continuarem lá,
    a correção de assinatura funcionou. 🎯
- **2026-07-31 — v0.4.0 (atualização por cima sem perder treinos + ícone ajustado):**
  - **⚠️ Instale esta versão UMA vez desinstalando a anterior** (a assinatura do app
    mudou). **A partir desta**, as próximas você instala **por cima**, sem "conflito" e
    **sem perder os treinos** — era isso que apagava seus dados.
  - **Backup automático do Google** ligado: ao trocar de aparelho ou reinstalar, o Android
    pode restaurar seus treinos (sem login, sem Firebase).
  - **Ícone menor**, com **botão de cronômetro** no topo e **marcadores 12/3/6/9h**.
- **2026-07-31 — v0.3.0 (cores, etapas opcionais, descanso por série e ícone):**
  - **Cores das fases trocadas:** preparação agora é **verde claro** e execução é
    **laranja** (o descanso segue azul).
  - **Execução opcional:** dá pra **remover o tempo de execução** (fica só "+ adicionar
    execução"), igual já era com preparação e descanso.
  - **Descanso diferente por série:** no editor, toque em **"Descanso diferente por
    série"** e defina um tempo para cada série (ex.: 1min na 1ª, 1min30 na 2ª…). O botão
    "Um só" volta ao descanso único.
  - **Ícone do app:** cronômetro minimalista, azul claro degradê sobre fundo azul escuro.
- **2026-07-30 — v0.2.0 (séries, novo visual e exercício avulso):**
  - **Séries + ritmo por repetição:** agora cada exercício tem **séries** (quantas
    rodadas) e **repetições** (quantas por série), e a **execução é o tempo de UMA
    repetição** com ajuste fino de 1 em 1 segundo (2s, 3s, 4s por flexão…). O
    cronômetro conta rep a rep e descansa **entre séries**. Isométrico (prancha) =
    repetições 1. Seus treinos antigos são convertidos automaticamente (o antigo
    "repetições" vira "séries").
  - **Visual novo:** paleta **azul-escura (navy)** com destaque azul, cards e botões
    repaginados — cara própria, menos genérica.
  - **Home mostra os exercícios:** o card do treino lista os exercícios; **toque em um
    para executá-lo sozinho** (ex.: só o agachamento). O ▶ grande roda o treino todo.
- **2026-07-30 — v0.1.0 (primeira versão):** app de cronômetros de calistenia. Crie
  treinos por dia da semana, escreva os exercícios, ajuste preparação/execução/descanso
  e repetições, exclua qualquer etapa. Toque ▶ e os cronômetros rodam sozinhos com
  pausar/pular/voltar, vibração nas trocas e tela sempre ligada. Dados salvos no
  aparelho (sem login). Abre com um "Treino exemplo" que você pode editar ou excluir.

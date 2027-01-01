# Ideias & planos futuros

Fila pós-MVP. Melhorar aos poucos, guiado pelo uso real. Cada item com status.

## 🎨 Telas novas com movimento — `[FEITO v0.128.0]` (2026-12-31)
Foram 21 desenhos (1A a 7C). Escolhidos: 1A, 3A, 5A, 6A, 7A, 7B e 7C, num segundo modo do app (Movimento). Não escolhidos:
1B, 1C, 2A a 2C (o cronômetro fica como está "por enquanto"), 3B, 3C, 5B, 5C, 6B e 6C. Os desenhos estão em
`/root/backups/mockups_calis_2026-12-31/`.

## 📅 Calendário do Check-in (modo Movimento) — `[À ESPERA DA ESCOLHA]` (2027-01-01)
O dono não gostou do quadro do mês (6A) e pediu 4 sugestões; não disse o motivo (minha leitura: foto cortada em pedaços e
cartões demais embaixo). Quatro desenhos enviados: 11A (a foto inteira), 11B (a corrente de luz, que eu indiquei), 11C (o céu do mês) e 11D (a árvore do mês). Ao aplicar: mostrar
diferente o dia praticado **sem completar** (hoje ele abre o quadro mas não soma na chama, e parece erro) e alinhar a linha
"Insígnias do mês", que está mais larga que os outros cartões. Material em `/root/backups/mockups_calis_2026-12-31/calendario/`.

## 🏅 Galeria do Check-in animada (modo Movimento) — `[FEITO v0.130.0]` (2027-01-01)
O dono escolheu 10C (a roda de luz). Ficaram de fora 10A (a estante acesa) e 10B (um prêmio por vez). Desenhos em
`/root/backups/mockups_calis_2026-12-31/galeria/`.

## 🃏 Cards e Coach animados (modo Movimento) — `[FEITO v0.129.0]` (2026-12-31)
O dono escolheu 8C (a parede acende) e 9C (um degrau por vez), só no Movimento. Ficaram de fora 8A (o baralho gira), 8B (o
pacote), 9A (histórias) e 9B (o treinador em cena). Desenhos em `/root/backups/mockups_calis_2026-12-31/cards_coach/`.

## 🚪 Portas — `[REJEITADAS PELO DONO]` (2026-12-31)
Nem abrindo lugares ("Portas de lugares não"), nem dando um card ("facilitam demais"). Saíram na v0.129.1 com a sub-aba Subida
("não gostei"). Não re-propor.

## 🪜 A Subida, 2ª parte — `[APROVADA, A FAZER]` (2026-12-31)
Segunda metade da proposta aprovada (a 1ª saiu na v0.127.0):
- **Missões do platô:** no Movimento, já feitas pelo Coach (v0.129.0): +1 rep, mais lento ou +1 kg; conseguiu, $5; não conseguiu, não perde nada. Falta decidir se o Carrossel ganha algo parecido.
- **Força mantida:** reconhecer as semanas no melhor nível ("6 semanas com 12 reps").
- **"Fez mais reps?"** no fim do treino: Fiz o plano / +1 / +2.
- **Rating:** pesos novos e etiqueta discreta ("Forma: firme"), sem o número vermelho em destaque.
- De olho: se o leve virar o padrão, dar moedas também ao treino completo. E ter cards novos antes de a coleção (16) acabar.

## 💰 Monetização — Premium (desbloqueio único) — `[FUTURO]` decidido 2026-09-17
Modelo escolhido pelo usuário: **freemium com desbloqueio ÚNICO vitalício ~R$ 19,90** (não
assinatura), igual ao Save List. Lança **grátis**; Premium entra em atualização (sem refazer o
teste de 14 dias; Play Billing só testa após o app numa trilha). Grátis generoso; Premium
**adiciona** valor: **temas extras**, **estatísticas avançadas de progressão**, **treinos/pastas
ilimitados**, **backup automático**. Impl. sugerida = RevenueCat + `PremiumGate` (Riverpod) +
produto no Console; ao ativar, atualizar Data Safety p/ "contém compras no app".

## 🏋️ Peso como progressão (dupla progressão) — `[FEITO v0.51.0]` (2026-08-25)
Aumentar o **peso** conta como progressão junto com as reps. Modelo: por exercício, **max(%melhora
reps, %melhora peso)** sobre a própria base — sem converter kg↔reps, sem somar (dupla progressão).
Bodyweight (peso 0) segue idêntico (só reps). Recorde de peso comemora + entra no Rating e no Troféu
de Ouro. Detalhe em `_arquivo/APRENDIZADOS_2026-07a09.md § v0.51.0`.

## 🔔 Lembretes de treino — `[FEITO v0.49.0]` (2026-08-24)
Notificação motivacional **recorrente** nos dias com treino agendado, **horário por dia da semana**
(Config → Lembretes de treino). Toca sozinha toda semana, offline (`flutter_local_notifications`).
Detalhe técnico em `_arquivo/APRENDIZADOS_2026-07a09.md § v0.49.0`.
- **[A DISCUTIR] Lembrete de risco de sequência:** "você está a 1 dia de perder a corrente". Parado: soa como
  cobrança, e o dono pediu incentivo (2026-12-31). Só retomar se ele pedir.
- **[A DISCUTIR] Frase por progresso:** puxar a frase do lembrete pelo Rating/recorde recente
  ("faltam 2 flexões pro seu recorde") em vez de sorteio.

## 💾 Backup em arquivo (.json) — `[FEITO v0.49.0]` (2026-08-24)
Exportar/importar tudo num `.json` (Config → Backup em arquivo) como segunda via, além do
Firebase. Envelope `{app, formato, versao, exportadoEm, stores}`.

## 🥇 Sequência conta dia NÃO agendado? — `[DECIDIDO: manter]` (2026-08-24)
Usuário notou que a medalha de ouro (8) de 17/08 contou um treino em dia de folga. `nivelInfo` soma
+1 por qualquer dia concluído (não só agendado). **Decisão do usuário: MANTER** (qualquer treino
conta). Registrado caso reabra. NÃO mexer em `gamificacao.dart` sem novo aval.

## ⭐ Estrelas (insígnias) no Rating — `[FEITO v0.48.0]` (2026-08-17)
Debate de design sobre como as estrelas entram no Rating. **Decidido e shipado na v0.48.0:** a
estrela saiu de dentro da consistência (onde era diluída pelo teto e podia mascarar faltas) e virou
um **bônus LINEAR, fora dos 100** — cada estrela do mês-calendário = **+1** (capado em 7), exibido
em dourado ao lado da nota ("72 +3⭐"). Detalhe técnico em `_arquivo/APRENDIZADOS_2026-07a09.md § v0.48.0`. Números
travados: **7 estrelas/mês**, **+1 cada** — o usuário cogita **aumentar** no futuro (é só esticar o
band, sem tocar no núcleo consistência→progressão).
- **[A DISCUTIR] Mês perfeito (7/7):** celebrar capturar as 7 estrelas do mês com um **selo/animação
  especial** — mas **NÃO** como ponto extra (manteria a linearidade honesta do bônus).
- **[A DISCUTIR] Coleção que desbloqueia:** estrelas acumuladas destravarem cosmético (tema / skin do
  cronômetro / selo na home) — motivador não-numérico que escala sem inflar o Rating.

## ⭐ Motivação / desempenho — A DISCUTIR (pedido do usuário 2026-08-04)
O usuário perguntou que ideias aumentariam a motivação/desempenho. Ele já tem os 2 pilares:
**assiduidade** (Check-in) e **evolução** (Progressão) + fundos motivacionais. Quer discutir
e ser lembrado destas. Ordem de recomendação do Claude:
1. **🔥 Sequência de dias ("streak")** — `[FEITO v0.22.0]` streak por dias agendados no topo
   do Check-in (teaser) e na galeria de Conquistas.
2. **🏆 Recorde pessoal na Progressão** — ao registrar valor maior que todos, celebrar
   ("Novo recorde! 15 flexões"). Desafio de superação. `[A DISCUTIR]` (o dado de recorde já é
   usado no Troféu de Ouro; falta a celebração dedicada.)
3. **🎯 Meta semanal** — "treinar N dias/semana" + barra de progresso da semana. `[A DISCUTIR]`
4. **📊 Estatísticas de conquista** — total de treinos, tempo total treinado, dias ativos.
   Senso de investimento acumulado. `[A DISCUTIR]` (total de dias concluídos já aparece na galeria.)
5. **🎖️ Frase motivacional** — `[FEITO v0.22.0]` 15 frases no fim de treino não concluído.
6. **🏅 Medalhas/conquistas** — `[FEITO v0.22.0]` 🥈/🥇 (sequência) + 🏆/👑 (marcos), galeria
   na aba Check-in.

## 🎮 Gamificação + conclusão de treino + modo unilateral — `[FEITO v0.22.0→v0.23.0]` (2026-08-04)
Implementado conforme o plano abaixo (mantido como registro do desenho). Detalhe técnico em
`_arquivo/APRENDIZADOS_2026-07a09.md § v0.22.0` e `§ v0.23.0`. Decisões travadas: streak = **dias agendados**;
Ouro = **21 dias + recorde em ≥50% (ceil) dos exercícios distintos**, oculto/surpresa;
gamificação = toggle global em Config (ligado por padrão).
**Refino v0.24.0 (final do modelo):** TODAS as conquistas são por **sequência de dias
agendados** — 🥈4 · 🥇8 · 🏆Prata15 · 🏆Ouro21 seguidos; pular um dia agendado derruba todas.
O Ouro exige ainda progressão em ≥50% dos exercícios nos últimos 21 dias (cai por estagnação).
Sem coroa (dois troféus prata/ouro, ícone tintado) e sem "surpresa"/oculto. Galeria: "Sequência
atual" (dá prêmio) + "🏅 Recorde" (melhor sequência de todos os tempos, permanente) + regras
com "Sequência: X/N". `conquistas_v1` guarda a 1ª obtenção (calendário/celebração) + `perdidaEm`;
"atuais" recalcula ao vivo (`conquistasAtuais`). **v0.25.0:** barras de progresso nos cards;
sub-aba **Histórico** (perdidas por mês da perda, via `perdidaEm`+`reconciliar`); novo ícone do
app; botão voltar no editor. **Ouro = dinâmico confirmado** pelo usuário (reaparece ao voltar a
progredir; só aparece com todas as anteriores ativas + progressão nos 21 dias).
Evoluções possíveis: animação/confete ao desbloquear; recorde pessoal (PR) por exercício como
conquista própria; meta semanal; estatísticas de tempo total; lembrete "você está a 1 dia de
perder a sequência".

**✅ FEITO v0.30.0 — Rating repensado (0–100, "nota de desempenho"):** número único =
Consistência(40)+Frequência(20)+Progressão(40). Consertou os 4 furos do usuário: agendar-pouco-
grátis (Frequência = volume real), escala 140 confusa (agora 0–100), progressão sem magnitude
(agora mede melhora real do recorde em 42d), "hoje pune" (hoje neutro). Constantes tunáveis
(janelas 28d/42d, pesos 40/20/40). Player: "última vez: X" + carimbo "Série X/Y ✓".

**✅ FEITO v0.27.0 — perda escalonada + rating "Nível de forma" (ponto 4):**
- **Perda escalonada** (ratchet `nivelInfo`, tiers [4,8,15,21]): pular um dia agendado tira só o
  último prêmio (8→4, 15→8, 21→15). `conquistasAtuais` usa `nivel`.
- **Rating "Nível de forma"** (Opção A, resolve o infinito): assiduidade recente 0–100 (decai) +
  evolução 0–40 (recordes recentes, retorno decrescente). Sem progressão → platô; só passa com
  recordes. Barra no topo da Galeria. Constantes tunáveis por feedback (janelas 28d/56d, teto 40).

### A. Modo unilateral (um braço/perna por vez) — `[FEITO]`
Alguns exercícios são por LADO (flexão um braço, agachamento uma perna). Sequência por
**série**: **preparação → execução (lado 1) → preparação → execução (lado 2) → descanso**
(dois prep+exec seguidos; UM descanso só no fim da série).
- Modelo: `bool unilateral` no `Exercicio` (default `false`); toggle no editor do exercício
  ("Um lado por vez").
- `montarLinhaDoTempoDe` (`models/fase.dart`): quando `unilateral`, expande cada série em
  lado 1 e lado 2 (cada lado = prep + execução×reps); descanso só no fim. Reusa
  `preparacaoSeg` como "troca de lado" (sem campo novo).
- `Fase` ganha `lado` (0=n/a, 1, 2) → player mostra "Lado 1 de 2". Sem descanso entre lados.

### B. Conclusão de treino (portão da gamificação) — `[FEITO]`
No fim do player ("Treino concluído"), perguntar **"Você completou o treino?"** (todas as
reps). Separa DOIS conceitos que hoje são um só:
- **Check-in (assiduidade)** = continua automático por exercício → SEMPRE marca o dia
  (apareceu conta). Treino incompleto ainda é pontinho no calendário.
- **Conclusão (gamificação)** = só o "sim" avança streak/medalhas/troféus. Registro NOVO a
  nível de treino (distinto do check-in por exercício).
- "Não" → frase motivacional aleatória (lista C), sem punição.
- Toggle global "Gamificação on/off" em Config. (Gamificar por-exercício não mapeia nas
  medalhas; futuro: marcar exercício como "não conta p/ conclusão" — aquecimento.)

### C. Frases motivacionais (treino NÃO completo) — sortear aleatório
1. "Faz parte do processo. O importante é não parar!"
2. "Cada tentativa te deixa mais perto da meta. Siga firme!"
3. "Falhar hoje significa que você se desafiou de verdade."
4. "Não deu hoje, mas o progresso continua acumulando."
5. "Guerreiros também têm dias difíceis. Levante a cabeça!"
6. "Amanhã você estará mais forte do que hoje. Pode apostar!"
7. "A consistência é feita de dias bons e dias difíceis. Continue!"
8. "Hoje você construiu base. Amanhã você supera."
9. "Sem pressa, mas sem pausa. O resultado vem!"
10. "O único treino ruim é aquele que não acontece. Parabéns pela tentativa!"
11. "A queda de hoje é a base da sua evolução de amanhã."
12. "Orgulhe-se de ter tentado. Poucos têm essa coragem!"
13. "Dias cinzas também fazem parte da jornada. Foco no objetivo!"
14. "Seu corpo aprendeu algo novo hoje, mesmo sem você perceber."
15. "Ajuste o foco, até a próxima melhor sessão!"

### D. Medalhas & troféus — regras DEFINIDAS (2026-08-04)
Dois eixos: **medalhas = constância seguida (streak)**; **troféus = marcos permanentes**.
- **Streak = DIAS AGENDADOS completados** (decidido): a corrente conta os dias em que há
  treino marcado (`Treino.dias`); completar o treino agendado mantém a corrente, e um dia
  SEM treino agendado NÃO quebra. Vale p/ as medalhas 4/8 também.
- 🥈 Medalha de Prata — 4 dias agendados completados seguidos.
- 🥇 Medalha de Ouro — 8 dias agendados completados seguidos.
- 🏆 Troféu de Prata — 15 dias de treino (frequência ACUMULADA, não precisa ser seguida).
  Mostra progresso ("faltam X dias").
- 🏆 Troféu de Ouro — **difícil + SURPRESA**: **21 dias agendados completados (acumulado) +
  progressão (recorde pessoal) em ≥ 50% dos exercícios**. O peso da dificuldade está no 50%
  com recorde (não no 21, que herda do Prata). **Regra OCULTA na galeria** (card bloqueado
  "🏆 ???", SEM barra de progresso); revelada só ao conquistar.
  - Defaults a confirmar na implementação: "exercícios" = exercícios DISTINTOS que aparecem
    nos treinos; "progressão" = novo recorde de reps em `RegistroProgressao` (supera o melhor
    anterior daquele exercício, lifetime); **50% arredonda p/ CIMA (ceil)**.

### E. Onde colocar (sala de troféus) — recomendação: HÍBRIDO
Aba **Check-in** com segmented control no topo: **[Calendário] [Conquistas]**.
- Calendário: calendário atual + faixa compacta das últimas conquistas abaixo (teaser).
- Conquistas: galeria completa (medalhas + troféus do ano).
- Mantém a Progressão limpa (barras já são altas). Última opção = abaixo da Progressão.

## Curto prazo (prováveis próximas)
- ~~**Ligar os baús ao ganho REAL (Fase 5 do `fx/`).**~~ `[FEITO v0.80.0]` — cerimônia de
  fim de treino decidida com o usuário: **Baú 2 na estrela** (7/mês, com toque; pills
  ⭐ +10 e 📅 ganho do dia), **baú rápido** para conquistas (4/8/15/21) e marcos de
  sequência **a cada 10** (10/20/30…, com a chama), **estrela por último** quando coincidem
  (2 baús), **dias comuns** só com as 3 setas + Rating do dia (~2 s) e **recordes** com
  confete + nº de reps na tela de fim. A fila toca no **"Voltar"** (fica pendente se
  "Repetir treino"). Regras puras em `marcoSequencia`/`ratingDoDia`/`recompensasDoDia`.
  Detalhes no `_arquivo/APRENDIZADOS_2026-07a09.md § v0.80.0`.
- ~~**Som/bip nas transições e no fim.**~~ `[FEITO v0.14→v0.20]` — `audioplayers` +
  WAV próprios (`assets/sounds/`); modo baixa latência + **pool de 5 players** (o reuso de 1
  player falhava nas repetições rápidas). Fim de série toca som diferente. On/off em Config.
  ⚠️ **áudio só validável no aparelho** — se ainda falhar, plano B = `flutter_soloud`.
- **Descanso entre exercícios** como etapa própria (hoje o descanso do exercício cobre o
  intervalo). Avaliar se vale separar. `[EM DISCUSSÃO]`
- **Duplicar treino / duplicar exercício** (montar variações rápido). `[A FAZER]`
- ~~**Ícone do app** (logo próprio via `flutter_launcher_icons`).~~ `[FEITO v0.3.0]` —
  cronômetro minimalista azul, arte em `tools/gerar_icone.py`.
- **Ajustes finos do player:** confirmar antes de sair no meio do treino; botão de
  "adicionar +10s" na fase atual; manter a tela na horizontal opcional. `[A FAZER]`

## Feito recentemente
- ~~**Login com Google + sincronização (Firestore).**~~ `[FEITO v0.16→v0.21]` — projeto
  `calis-timer`; `firebase_auth`/`google_sign_in`/`cloud_firestore`; `sync_service.dart`
  (união por id no 1º sync + LWW; guard `_ultimoSync` corrigiu um LOOP na v0.21). Ver
  `FIREBASE.md`. Possível evolução: indicador de "sincronizado"; conflito 2-devices-offline.
- ~~**Imagem de fundo motivacional** no cronômetro.~~ `[FEITO v0.20→v0.21]` — **por
  exercício**; 8 fotos em `assets/fundos/`; seletor no editor do exercício.
- ~~**Aba "Check-in"** (calendário de assiduidade).~~ `[FEITO v0.10.0]` — automático ao
  terminar cada exercício + edição manual no dia. Possíveis evoluções: sequência
  ("streak") de dias seguidos, metas semanais, ver a assiduidade na Progressão.
- ~~**Aba "Progressão"** com gráfico de barras da evolução por exercício.~~
  `[FEITO v0.6.0]` — métrica = repetições feitas (digitável), registro no editor do
  exercício. Possíveis evoluções: registrar ao concluir o treino; escolher métrica
  (tempo/séries); "sugestões" (ex.: "tente +1 na próxima").

## Médio prazo
- **Tempo total decorrido / estimado restante** do treino inteiro no player.
- **Histórico**: registrar treinos concluídos (data, duração). `[IDEIA]`
- **Reordenar treinos** na home e/ou agrupar por dia com "hoje" no topo.
- **Modelos prontos** (templates) de treinos de calistenia para começar rápido.
- **i18n (inglês)** para a Play Store internacional.

## Longo prazo / Play Store
- **Publicar na Play Store** (seguir o padrão do `lista_app`: conta de desenvolvedor,
  keystore de upload via secrets, AAB, ficha, política de privacidade, teste fechado).
- **Backup/sync opcional na nuvem** (só se o usuário pedir; hoje é local por design).
- **Nome/branding definitivo** ("Calistenia" é provisório).
- **Monetização:** decidir (provável: grátis, sem anúncios).

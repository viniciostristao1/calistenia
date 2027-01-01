# AGENTS.md — Calis Timer (porta de entrada: regras + estado + referência)

**Este é o ÚNICO arquivo de entrada do projeto** (o antigo `INICIO.md` foi fundido aqui em 2026-12-02 —
entradas do `APRENDIZADOS.md`/`_arquivo/` que citam `INICIO.md` falam deste arquivo). O `CLAUDE.md` da raiz só
aponta para cá. Estas regras valem sempre; o usuário não precisa repeti-las no pedido.

App **Flutter** de cronômetros de treino de calistenia (nome visível "Calis Timer"), dados locais primeiro.
Mapa deste arquivo: §0 ordem de leitura · §1 regras de ouro · §2 convenções · §3 verificação · §4 versão/release ·
§5 Definition of Done · §6 contrato com a Muse · **§7 estado atual** · **§8 o app (referência)**.

## 0. Ordem de leitura (sempre)
1. **Este `AGENTS.md` inteiro** (§0–§8) — regras, estado atual (§7) e o que é o app (§8).
2. `git pull` e as ~5 entradas do topo do [`APRENDIZADOS.md`](APRENDIZADOS.md) (diário técnico).
3. [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md) — antes de rodar `analyze`/`test`: a VPS é fraca, um comando por vez,
   APK só na nuvem.
4. [`.claude/skills/`](.claude/skills/) — as 3 skills do projeto (tabela abaixo). Pedido sobre **peso e medidas do dono** não é mexer no código: vá
   direto à `ponte-calis`.
5. O doc do assunto: [`OPERACAO.md`](OPERACAO.md) (testar/publicar/rollback/segredos),
   [`CONTRATO_MUSE.md`](CONTRATO_MUSE.md) (§6), [`LAYOUT_CRONOMETRO.md`](LAYOUT_CRONOMETRO.md) (player),
   [`ANIMACOES.md`](ANIMACOES.md) (fx/Lab), [`FIREBASE.md`](FIREBASE.md), [`DECISOES.md`](DECISOES.md),
   [`PENDENCIAS.md`](PENDENCIAS.md).

**Papéis dos docs:** `AGENTS.md` (regras + estado + referência) · `OPERACAO` (publicar/rollback/segredos) ·
`CONTRATO_MUSE` (formato e leitores dos dados: Muse e coach) · `DECISOES`/`PENDENCIAS` (decidido / em aberto) · `APRENDIZADOS`
(técnico, topo = mais recente) · `ATUALIZACOES` (changelog para o usuário) · `IDEIAS` (futuro) ·
`LAYOUT_CRONOMETRO`/`ANIMACOES`/`FIREBASE`/`LANCAMENTO` (assunto específico) · `PROTOCOLO_VPS` (como rodar na VPS).

**Skills do projeto** (use-as — não refaça à mão; se uma skill divergir deste arquivo, **vale este arquivo** e a
skill deve ser corrigida na hora; a fonte fica no repo e `/root/.claude/skills/` aponta para ela por atalho):

| Skill | Por que existe | Quando usar | Como operar (resumo) | Fonte da verdade |
|---|---|---|---|---|
| [`publicar-calis`](.claude/skills/publicar-calis/SKILL.md) | A ordem importa e o CI sobrescreve APK em silêncio se a versão não subir | Mudança no app pronta ("publica", "manda o link") | 1) contrato da Muse 2) analyze + test 3) versão nos 2 lugares 4) docs 5) commit + push 6) CI + conferir release 7) link fixo | §4, `OPERACAO.md` §2 |
| [`ponte-calis`](.claude/skills/ponte-calis/SKILL.md) | O dono pede peso/medidas no chat e a IA lança pela ponte da VPS | Pedido de registrar, corrigir, apagar ou consultar peso/medidas | `cd /opt/calis-ponte`; `consulta.py` → `calis.py medida add\|edit\|del` → pedir para puxar Medidas → `resultados` | §6, `ponte/LEIA-ME.md` |
| [`contrato-muse`](.claude/skills/contrato-muse/SKILL.md) | Mudar o `treinos.md`/Firestore quebra os leitores (Muse do Taskix e coach do usuário) **em silêncio** (P3) | Qualquer mudança que toque o contrato (§6) | 1) avisar e esperar OK 2) mudar código + `CONTRATO_MUSE.md` 3) regravar a referência 4) se for Firestore, ajustar/reiniciar o lado Python e conferir o script do coach | §6, `CONTRATO_MUSE.md` |

## 1. Regras de ouro (NÃO violar)
- **Projeto isolado** em `/root/calistenia_app/`. **Nunca** tocar em `/root/trading*`, outros apps nem no auto-trader.
  (Exceções já previstas: o lado Python da Muse em `/opt/taskix-chat/` e rodar, só leitura, o script do coach do usuário,
  os dois só pela skill `contrato-muse` e com OK; e a linha do app em `/opt/taskix-chat/conhecimento/projetos.md` ao
  publicar.)
- **VPS fraca e sem tela:** sem sub-agentes; `analyze`/`test` um de cada vez conforme o
  [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md); **APK só na nuvem (CI)**. Não dá para abrir o app aqui: preview de UI = PNG
  em teste headless; quem testa de verdade é o usuário, no celular.
- **Fechar o ciclo sem perguntar** (autorizado pelo usuário, reconfirmado em 2026-12-02): versão nos 2 lugares → docs →
  commit + push na `main` → CI → conferir release → entregar link + número. **Só segurar e perguntar** quando: o usuário
  pediu para esperar; algo irreversível (apagar release/dados, mexer na keystore); ou mudança no **contrato da Muse** (§6).
- **Repo PÚBLICO — nenhum segredo no git** (`.jks`, `key.properties`, `google-services.json`, `firebase_options.dart`):
  conferir `git status` antes do commit. Sem dados pessoais em texto, teste ou captura.
- **Nunca mudar** o pacote `com.vinyapps.calistenia` nem o pacote Dart `calistenia`.
- **Link para o usuário = SEMPRE o fixo "latest"** (nunca versionado nem temporário) — ver §4.
- **Rollback = sempre para frente** (revert + versão maior). Nunca pedir para desinstalar nem mandar APK antigo
  (`OPERACAO.md` §3).
- **Play Store PARADA** (decisão 2026-11-30): não rodar `build-aab.yml` nem mexer em `LANCAMENTO.md`/`store/` sem pedido;
  publicar na loja é sempre passo manual do usuário no Console.
- **Arquivo morto:** o que sai do uso vai para `_arquivo/` (nunca apagar sem OK).
- **Usar as skills** da tabela do §0.
- Pedido pequeno e claro: pode ir direto. Refatoração ou redesenho grande = **mostrar antes** (preview) e esperar OK.

## 2. Convenções de código
- **Flutter/Dart** (`app/`), estado com **Riverpod**, persistência em `shared_preferences` por repositórios
  (`app/lib/services/*_repository.dart`, um por store, chaves `*_v1`); **lógica pura em `app/lib/util/`** (é o que se testa
  sem tela).
- **Textos de UI em português**; `app/lib/l10n/strings.dart` tem pt/en/es (`_t(pt, en, es)`), mas muita UI recente é só PT
  (pendência D2).
- **Flag do Laboratório de Animações (`LAB`):** o Lab (Config → "Laboratório de Animações", `app/lib/features/lab/`) fica atrás
  de `kMostrarLab` (`app/lib/util/flags.dart` = `bool.fromEnvironment('LAB')`). `build-apk.yml` (canal de TESTE) passa
  `--dart-define=LAB=true`; `build-aab.yml` (Play) não passa. Ao mexer em `config_screen.dart`/`fx/`/`lab/`: manter o
  item do Lab dentro de `if (kMostrarLab)` e **não** remover o `--dart-define=LAB=true` (ver `ANIMACOES.md`).
- **Lints:** `flutter_lints`; `flutter analyze` sai com 4 infos antigos (P4) — usar `--no-fatal-infos`; **aviso novo seu
  não entra**.
- **Temas:** só Âmbar e Colheita (decisão do dono). Cor de fase/estrela/escudo usada como letra passa por `AppColors.legivel`; texto solto sobre o desenho das abas vai em `SobreDesenho` (`widgets/fundo_tela.dart`). Conferir mudança visual nos dois: `TEMA=colheita PREVIA=…`.
- **Tamanho da letra:** `kEscalaTexto` (`app/lib/widgets/escala_texto.dart`) encolhe o app todo, menos o cronômetro; mexer ali, não em cada `fontSize`.
- **Valores do cronômetro** (player): consultar `LAYOUT_CRONOMETRO.md` antes de mexer.
- **Hora:** a VPS está em UTC e o dono em Brasília (3 h a menos). Data em documento, lançamento ou script = a de Brasília.
- Testes em `app/test/`; formato do `treinos.md` guardado por `treinos_md_contrato_test.dart` (§6); versão guardada por
  `versao_test.dart` (§4).
- **Armadilhas que valem hoje** (cada uma já custou uma versão; o detalhe está na entrada da versão, no `APRENDIZADOS.md`
  ou em `_arquivo/APRENDIZADOS_2026-10a11.md`). Deixou de valer? Sai daqui e fica no diário.
  - O sync une os stores por `id` (`_mergeChave`) e descarta item sem `id`. Arquivado não tem `id`: ele se une pelo nome
    em `mesclarArquivados` (`app/lib/util/arquivamento.dart`) (v0.121.3).
  - Recorde de exercício com carga se avalia pelo par (reps, carga), não por máximos separados; senão trocar reps por carga
    esconde o avanço (v0.103.0; `peso_progressao_test.dart`).
  - Widget `const` que lê cor estática de `AppColors` não repinta ao trocar o tema: ele observa o `temaProvider` ou lê a cor
    por `Theme.of(context)` (v0.102.0; `tema_troca_repinta_test.dart`).
  - Modo Movimento: os desenhos rodam em laço, então teste usa `pump` com tempo, nunca `pumpAndSettle`, e animação nova
    entra por `Laco`, que para na aba escondida (v0.128.0).
  - Preparação nunca vem depois de um descanso, nem na troca de exercício; no unilateral, vem no começo e na troca de lado
    (v0.99.2 e v0.98.0; `widget_test.dart`; linha do tempo em `app/lib/models/fase.dart`).
  - Renomear exercício migra o histórico (progressão e check-ins) para o nome novo (v0.104.0; `renomear_exercicio_test.dart`).
  - Cada medição do corpo é um item: medições diferentes convivem no mesmo dia, sem deduplicar por dia (v0.107.1).
  - O Resumo compara janelas justas: o mesmo ponto da semana (v0.97.1) e os últimos 14 dias, em janela rolante (v0.99.1)
    (`app/lib/util/treinador.dart`).
  - Medida que não passa pela folha (ponte, importação) precisa marcar `drive_resumo_medidas_pendente_v1`; senão o
    `treinos.md` fica velho em silêncio (v0.124.2; `ponte_folha_test.dart`).
  - `RefreshIndicator` dentro de `DraggableScrollableSheet` não dispara: a folha se move. Usar botão (v0.124.1).
  - Teste de widget que procura texto fixa o idioma pt no mock (`'idioma_v1'`, como em `medidas_sheet_test.dart`); sem
    isso, o ambiente de teste resolve EN (v0.116.0).
  - Cronômetro minimizado: o service do `flutter_foreground_task` vai no manifest com o nome exato e
    `foregroundServiceType="health"`; `dataSync` teria limite de 6 h no Android 15 (v0.109.0).

## 3. Verificação local (obrigatória — ver [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md))
Um de cada vez, em `app/`:
```bash
free -h                                                   # ~2 GB livres antes de começar
cd /root/calistenia_app/app
/root/flutter/bin/flutter analyze --no-fatal-infos        # warning/erro = parar (4 infos antigos são esperados)
/root/flutter/bin/flutter test -j 1                       # suíte inteira, em segundo plano com log (tempo: §7)
```
- Teste avulso: `/root/flutter/bin/flutter test test/<arquivo>_test.dart -j 1`.
- Ver as telas (a VPS não tem tela): `PREVIA=/pasta /root/flutter/bin/flutter test test/layout_telas_test.dart -j 1` grava um PNG de cada uma; abrir e olhar antes de publicar mudança visual.
- **Nunca** `flutter build apk` local — o APK só sai pelo CI (`.github/workflows/build-apk.yml`: analyze → test → build → Release).
- Falta de memória/OOM: **parar e relatar**, não tentar de novo.
- Mexeu em documento, skill, ponte ou versão: `python3 tools/guarda_docs.py` na raiz (só lê; esperado `ok`). Confere versão do
  §7, links, tabela de skills, comandos da ponte no manual, cópia em `/opt` e se o endereço da ponte vazou para o repo.

## 4. Fluxo de versão/release
- **Versão em 2 lugares, iguais:** `app/pubspec.yaml` (`X.Y.Z+N`, `+N` = anterior + 1) **e** `app/lib/util/versao.dart`
  (`kVersao = 'X.Y.Z'`, aparece na home). `app/test/versao_test.dart` trava a igualdade. Correção = patch; recurso/layout = minor.
- **Docs a cada versão:** `APRENDIZADOS.md` (técnico, topo) + 1 entrada em `ATUALIZACOES.md` (topo) se for visível ao
  usuário + `LAYOUT_CRONOMETRO.md` se mexeu no player + `PENDENCIAS.md`/`DECISOES.md` se algo foi resolvido/decidido +
  **§7 deste arquivo** (versão e último bloco).
- **Ordem** (comandos: [`OPERACAO.md`](OPERACAO.md) §2 ou a skill `publicar-calis`): contrato da Muse (§6) → §3 verde →
  versão nos 2 lugares → docs → `git commit` + `git push origin main` → CI (`gh run watch <id> --exit-status`, ~13-15 min) →
  `gh release view` (tag `vX.Y.Z` com `app-arm64-v8a-release.apk`) → entregar.
- **Entrega ao usuário:** "saiu a **vX.Y.Z**, atualize a página" + o link FIXO
  `https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk` + 1–3 itens do que
  re-testar; atualizar a linha em `/opt/taskix-chat/conhecimento/projetos.md` quando visível ao usuário.
- **Surpresas do CI:** commit que só mexe em `.md` da raiz/`docs/`/`store/` **não** gera build (docs = só commit + push);
  push em `app/**` **sem subir a versão** sobrescreve em silêncio os APKs do release atual; teste vermelho no CI = nenhum
  APK publicado.
- **Rollback:** `OPERACAO.md` §3 (sempre para frente).

## 5. Definition of Done (checklist)
- [ ] Pedido atendido; refatoração/redesenho grande foi mostrado antes.
- [ ] `analyze --no-fatal-infos` sem aviso novo; `test -j 1` inteiro verde (§3).
- [ ] Mexeu em algo do contrato da Muse? Teve aviso/OK e a skill `contrato-muse` foi seguida (§6).
- [ ] Versão nos 2 lugares (se for entrega) e `versao_test` verde.
- [ ] `APRENDIZADOS` (+ `ATUALIZACOES` se visível) e demais docs do §4 atualizados.
- [ ] **§7 Estado atual atualizado** (data, versão, nº de testes, publicado) e o que a mudança tornou falso no §6, no §8, no
      `README.md` e no `ponte/LEIA-ME.md`; `python3 tools/guarda_docs.py` → `ok`.
- [ ] Nenhum segredo no diff (`git status` sem `.jks`/`key.properties`/`google-services.json`/`firebase_options.dart`).
- [ ] CI verde e release conferido; link fixo + número entregues ao usuário.
- [ ] `git status` limpo; nada rodando em segundo plano.

## 6. Canal externo — contrato com a Muse (⚠️ avisar ANTES)
O `treinos.md` no Drive e os campos JSON no Firestore têm dois leitores (o nome "Muse" do contrato ficou por história):
o **coach do usuário** no Claude Code (desde 2026-12-09) lê os dois, e a **Muse do Taskix** lê o Firestore. Os dois leem o
Firestore pelo mesmo `/opt/taskix-chat/calis_resumo.py`. Formato e leitores em **[`CONTRATO_MUSE.md`](CONTRATO_MUSE.md)**.
Qualquer mudança que altere o que
está lá — inclusive em `drive_resumo_service.dart`, `resumo_claude_service.dart` (plano semanal), `sync_service.dart` ou
`toJson`/`fromJson` de `app/lib/models/` — **só com aviso e OK prévio do usuário** (mesmo mudança aditiva). O teste
`app/test/treinos_md_contrato_test.dart` falha se o formato do `treinos.md` mudar; **não** regravar a referência sem esse OK.
Passo a passo: skill [`contrato-muse`](.claude/skills/contrato-muse/SKILL.md). Não há ponte de sessões com a Muse (como no
Primeiras Palavras): a "memória" entre sessões é o `git log` + `APRENDIZADOS.md`.

**Ponte do chat (v0.124.0) — peso e medidas, FORA do contrato:** o chat lança/edita/apaga medições do corpo por uma caixa na VPS (`ponte/`, `/opt/calis-ponte`, serviço `calis-ponte`; skill [`ponte-calis`](.claude/skills/ponte-calis/SKILL.md), manual `ponte/LEIA-ME.md`). O app só busca quando o dono toca no ⟳ da folha de Medidas e grava pelo `medidasProvider`; depois atualiza a tabela do `treinos.md` como numa medição feita à mão (o **formato** do contrato não muda). O servidor segura comando que a versão instalada não conhece; op nova precisa da versão em `MIN` (`ponte/calis.py`). Endereço e chave só em `/opt/calis-ponte/.env` e no aparelho, nunca no repo, porque ele é público.

## 7. Estado atual (atualizar a cada versão — item do §5)
_Só fatos conferidos._
- **Data:** 2027-01-01.
- **Versão publicada:** v0.131.0 (+200) — `pubspec` = `versao.dart`. Dois modos (Carrossel e Movimento); a 2ª parte da Subida está em `IDEIAS.md`. O que mudou em cada versão: `ATUALIZACOES.md`. Canal único = APK do GitHub Releases (link fixo "latest").
- **Testes:** 318 em `app/test/`, todos verdes, mais 2 prévias de tema que só rodam com `PREVIA` (`flutter test -j 1`, 2027-01-01, ~2min30 com a VPS livre); `analyze --no-fatal-infos`: 4 infos antigos, 0 avisos novos. O CI também roda analyze + test.
- **Ponte no ar:** serviço `calis-ponte` ativo; `/opt/calis-ponte` igual a `ponte/`.
- **Não conferido no aparelho:** o modo Movimento inteiro, com uma foto da pessoa no Calendário (v0.128.0), as telas Cards e Coach (v0.129.0), a Galeria (v0.130.0) e o Calendário (v0.131.0), vistos só em imagem de teste; o fim de um treino leve e a tela de volta (v0.127.0, vistos só em imagem de teste) e o envio ao Drive depois de uma medida do chat (v0.124.2; testado só com servidor falso).
- **Fase:** uso real pelo usuário → iterar pelo feedback. **Play Store: PARADA.**
- **Pendências e decisões:** só em [`PENDENCIAS.md`](PENDENCIAS.md) e [`DECISOES.md`](DECISOES.md) (não repetir aqui).

## 8. O app — referência
### 8.1 O que é
App Flutter de **cronômetros de treino de calistenia**. O usuário monta treinos por dia da
semana; ao iniciar, o app roda `preparação → [execução × repetições → descanso] × séries`
para cada exercício, com som, vibração e tela ligada. Em volta disso: check-in de presença,
progressão (recordes), gamificação (sequência, medalhas, troféus, insígnias, escudos, rating,
moedas, cards), medidas do corpo, notas, lembretes e resumo para a Muse.

**Princípios:** (1) dados **locais primeiro** — tudo funciona sem conta; login Google é
opcional e liga sincronização (Firestore) + resumo no Drive; (2) tudo editável; (3) abrir e
treinar em poucos toques.

### 8.2 O que o repositório não mostra sozinho
- `docs/` é o **GitHub Pages** (`viniciostristao1.github.io/calistenia/`): não mover nem pôr `.md` interno lá.
- `_arquivo/` não é usado pelo app, com uma exceção: `tools/logo_para_icone.py` lê a arte do logo em `_arquivo/arte_fontes/`.
- `tools_venv/` (Python do gerador de ícone) fica fora do git.
- `firestore.rules` é a cópia das regras; elas só valem depois de publicadas à mão no console do Firebase (`FIREBASE.md`).
- `LANCAMENTO.md` e `store/` são da Play Store (parada). `build-aab.yml` é manual.
- `ponte/` é a fonte do servidor e dos comandos da ponte; a cópia em uso está em `/opt/calis-ponte` (§6).

### 8.3 Onde a lógica engana
- Um repositório por store em `app/lib/services/`; a regra de negócio testável fica em `app/lib/util/`.
- `app/test/fixtures/treinos_md_contrato.md` é a referência do contrato (§6), não um exemplo qualquer.
- Quem muda uma medida também precisa avisar o Drive (`enviarAposMedida`): o repositório de medidas não faz isso sozinho.

### 8.4 Onde ficam os dados do usuário
- **No celular** (`shared_preferences`, chaves `*_v1`): treinos, check-ins, progressão,
  conclusões, conquistas, insígnias, escudos, notas, medidas, arquivados + preferências.
- **Cópias:** Firestore `users/{uid}` (se logado; união por id no 1º sync, depois o mais
  recente vence) · Backup automático do Android (manifest) · Backup manual `.json`
  (Config → Dados).
- **Atualizar por cima:** nada se perde (assinatura fixa). **Desinstalar:** apaga o local;
  volta pelo Firestore (precisa login) e/ou backup do Android (pode trazer estado antigo).
  Moedas e cards não sincronizam (os degraus sim: são contados dos dados).

### 8.5 Glossário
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
| **Sequência / chama** | Treinos completos seguidos; 2 folgas por semana e tentativas não apagam (`calcularCorrente`) |
| **Degrau / Subida** | 1 por dia praticado (2 na volta de 2+ dias parado); nenhum se perde. Baú a cada 5 (`util/subida.dart`). A escada aparece no fim do treino do Carrossel |
| **Modo** | Carrossel (o de sempre) ou Movimento (o corpo que acende; `features/movimento/`). É o `HomeLayout`; o cronômetro é o mesmo nos dois |
| **Passo** | O próximo degrau combinado no Coach do Movimento (+1 rep, mais lento, +1 kg). Vale um por vez e vira plano quando a pessoa consegue (`util/passo.dart`) |
| **Treino leve** | O mesmo treino com 1 série de cada; vale o dia, não vira recorde (`util/treino_leve.dart`) |
| **Progressão / recorde** | Melhor marca (reps × carga) por exercício |
| **Arquivado** | Exercício aposentado: sai dos treinos, mantém o histórico |
| **Conquista** | Medalha/troféu por sequência (prata/ouro) |
| **Insígnia** | Estrela mensal: até 7 dias sorteados, revelada ao concluir |
| **Escudo** | Troféu raro: cobre uma falta além das folgas |
| **Rating** | Nota 0–1000 de forma/consistência |
| **Moedas / cards** | Moedas dos baús, dos marcos de sequência e do passo vencido; compram cards |
| **Lab** | Laboratório de Animações (ferramenta de dev, só no APK de teste) |
| **Muse** | A IA do chat do Taskix; lê o Firestore pelo `calis_resumo.py`. O contrato (§6) tem o nome dela, mas vale para os dois leitores |
| **Coach** | O assistente pessoal do usuário no Claude Code (desde 2026-12-09); lê o `treinos.md` e o Firestore (ver `CONTRATO_MUSE.md`) |

### 8.6 Técnico
- Flutter **3.44.7** / Dart **3.12.2** em `/root/flutter`. Riverpod, shared_preferences,
  Firebase (auth, firestore, crashlytics), googleapis (Drive), audioplayers,
  flutter_local_notifications, flutter_foreground_task.
- Pacote `com.vinyapps.calistenia` (**nunca mudar**), nome visível "Calis Timer", `minSdk` 23 (conferido em `android/app/build.gradle.kts`).
- Repo `viniciostristao1/calistenia` **PÚBLICO**, commit direto na `main`.
- VPS fraca e sem tela: build só na nuvem; aqui só `analyze`/`test`.

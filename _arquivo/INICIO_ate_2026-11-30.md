> 📦 **ARQUIVADO em 2026-11-30.** Versão antiga do INICIO.md (estado parado em v0.47.0 + changelog v0.1–v0.14). Substituído pelo novo `INICIO.md` + `AGENTS.md` + `OPERACAO.md`. Mantido só como histórico.

# Calistenia — INÍCIO (ler primeiro em toda tarefa)

App **Flutter** de **cronômetros de treino de calistenia**. O usuário monta treinos
(por dia da semana, com nomes de exercícios que ele mesmo escreve) e, ao iniciar, o
app roda uma sequência de cronômetros: **preparação → execução → descanso**, repetida
pelo número de repetições. Design escuro, simples. Meta futura: **Play Store**.

> ⚠️ Projeto isolado. Vive **só** em `/root/calistenia_app/`.
> NUNCA tocar em `/root/trading/`, `/root/trading_acoes/`, `/root/trading_opcoes/`,
> `/root/lista_app/`.

> 📓 **Fluxo fixo (harness):** ao fim de cada bloco significativo →
> 1. `flutter analyze` (e `flutter test` se tocou lógica) limpo;
> 2. **subir a versão** em `app/pubspec.yaml` (`X.Y.Z+N` → o `+N` é o versionCode, tem de
>    crescer; a tag do release = `vX.Y.Z`) **E** em `app/lib/util/versao.dart` (`kVersao` =
>    o mesmo `X.Y.Z` — ele aparece ao lado do título "Calis Timer" na home; DEVE casar);
> 3. registrar no [`APRENDIZADOS.md`](APRENDIZADOS.md) (técnico) e, se for visível ao usuário,
>    UMA LINHA em [`ATUALIZACOES.md`](ATUALIZACOES.md) (topo = mais recente);
> 4. se mexeu no layout do cronômetro, atualizar [`LAYOUT_CRONOMETRO.md`](LAYOUT_CRONOMETRO.md);
> 5. **commit + push na `main`** → o CI compila e publica o Release sozinho (ver "Entrega");
> 6. **escrever o nome da versão no terminal** ao terminar (ex.: "saiu a **v0.47.0**"), para o
>    usuário confirmar que está rodando o build mais novo (o número também aparece na home).
>
> Papéis dos docs: referência (`INICIO`) · técnico (`APRENDIZADOS`) · changelog do usuário
> (`ATUALIZACOES`) · futuro (`IDEIAS`) · layout do player (`LAYOUT_CRONOMETRO`) · camada de
> animações/recompensas (`ANIMACOES` — arquitetura de `fx/` + Laboratório).

## ⭐ ESTADO ATUAL (2026-08-17) — ler primeiro pós-/clear

### 🚀 LANÇAMENTO PLAY STORE — em preparação (2026-09-17, v0.84.0)
Pacote de loja pronto (colável em [`LANCAMENTO.md`](LANCAMENTO.md)):
- **AAB assinado:** novo workflow **`build-aab.yml`** (workflow_dispatch, só AAB) → anexa o AAB
  ao Release da versão (latest): `…/calistenia/releases/latest/download/app-release.aab` (repo
  PÚBLICO → baixa sem login). Assinado c/ upload key SHA-1 `6B:33:…:92:6A`.
- **🧪 Laboratório escondido no build da loja:** flag `kMostrarLab` (`util/flags.dart`).
  `build-apk.yml` (teste) passa `--dart-define=LAB=true` (Lab visível); `build-aab.yml` (Play)
  não → Lab oculto pro usuário final. Ver `ANIMACOES.md` + `APRENDIZADOS.md`.
- **Idioma segue o aparelho** na 1ª abertura (v0.84.0, `idioma_repository.dart`): en/es/senão pt.
- **Política + Termos** no ar: https://viniciostristao1.github.io/calistenia-privacidade/ (+ `/termos.html`),
  repo público `calistenia-privacidade`.
- **store/**: `icon_512.png` + `feature_graphic.png` (gerado) + **6 screenshots** formatados (inclui
  `02-cronometro.png` = o cronômetro rodando; crus em `originais/`). Play aceita até 8.
- **Ficha** (nome `Calis Timer: treino calistenia`), **Data Safety**, **classificação**, **alarmes
  exatos** e roteiro do Console → `LANCAMENTO.md`.
- **Keystore** entregue ao usuário COM a senha (estava no `key.properties` local).
- **Falta = só o usuário no Console.** Conta dev = a mesma (aprovada) dos outros apps.

**Publicado no GitHub** (repo `viniciostristao1/calistenia`, CI verde). Versão
atual = **v0.47.0** (fase de iteração pelo feedback real; último bloco = **insígnias ⭐
mensais** — 7 estrelas/mês em dias sorteados, só reveladas ao concluir o treino, quadro na
aba Check-in; **sequência mais justa** com "orçamento de falhas" (1 falha/falta não derruba);
**número da versão na home**; ver [`ATUALIZACOES.md`](ATUALIZACOES.md)).

> ⚠️ **Repo virou PÚBLICO em 2026-08-17.** Motivo: Actions em repo privado travou por
> billing (pagamento/limite da conta falhou) e barrou o build da v0.47.0; público = CI grátis
> e ilimitado + `releases/latest` baixa sem estar logado. **Nenhum segredo no git** (keystore,
> `key.properties`, `google-services.json`, `firebase_options.dart` gitignored; secrets no
> cofre do GitHub; `firestore.rules` restringe cada user ao próprio `users/{uid}`). Voltar a
> privado no futuro = regularizar o billing e flipar o MESMO repo — **NÃO migrar** p/ repo
> novo (quebraria o link `latest` e o histórico de releases; e migrar não desfaz clones já
> feitos, então só faz sentido se houvesse segredo/IP — não é o caso).

**Nome de exibição = "Calis
Timer"** (pacote/applicationId segue `com.vinyapps.calistenia`, pacote Dart `calistenia`;
NÃO mudar — Firebase/Play Store se registram pelo package). **Cor oficial = âmbar** (azul
é opção). **Firebase LIGADO** (projeto `calis-timer`): **login com Google funciona**
(Config → Conta). `minSdk` agora **23**. Secrets `GOOGLE_SERVICES_JSON`/`FIREBASE_OPTIONS_DART`
no CI; arquivos gitignored. Detalhe em [`APRENDIZADOS.md`](APRENDIZADOS.md) e [`FIREBASE.md`](FIREBASE.md).
**Sincronização (v0.17.0):** treinos/check-ins/progressão sincronizam no Firestore
(`users/{uid}`, JSON = shared_preferences) quando logado; `sync_service.dart`
(`syncProvider`), união por id no 1º sync + LWW depois, offline via cache. **Requer o banco
criado + `firestore.rules` publicadas** (ver `FIREBASE.md`).
Fase = **usuário instalar e usar** → iterar pelo feedback real ([`IDEIAS.md`](IDEIAS.md)).

**Novidades da v0.14.0:** **som real** (`audioplayers` + WAV próprios em `assets/sounds/`;
`SystemSound` não tocava no Android); "Adicionar à progressão" também no fim do treino
(`_AddProgressaoSheet`); **reusar exercício salvo** no editor (`Exercicio.duplicar()`);
ícones nos títulos Check-in/Progressão; placeholders em cor fraca; steppers −/+ mais
próximos; barras da progressão com metade da largura; contador 128.

**Base (v0.13.0):** tema corrigido na raiz (`context.accent` via `Theme.of`); dias cabem
todos; **som** on/off (`somProvider`); "Check-in concluído"; meses Capitalizados; ícone
âmbar mais escuro.

**Base (v0.12.0):** tela de **login com Google preparada** (Config → Conta, "em breve"; sem
Firebase). SHA-1 da keystore no APRENDIZADOS p/ o setup futuro.

**Base (v0.11.0):** ícone **preto sobre âmbar** (estilo lista_app, menor/mais p/ baixo);
**âmbar = tema padrão** (`AppColors` default + `temaProvider` default); troca de tema
**instantânea** (`themeAnimationDuration: Duration.zero`); Progressão sem "de X→Y reps".

**Base (v0.10.0):** aba **Check-in** (3ª aba) — calendário mensal de assiduidade com
pontinhos das cores dos exercícios; **check-in automático** ao terminar cada exercício no
player + edição manual tocando no dia.

**Base (v0.9.0):** novo ícone (cronômetro azul com botão lateral, `gerar_icone.py`);
gráficos da Progressão com metade da altura; removida a linha abaixo dos dias na home.

**Base (v0.8.0):** barra superior (⚙️ config / compartilhar / sair); **tema azul/âmbar**
(`AppColors.accent` virou getter mutável + `temaProvider`); **compartilhar** treino como
texto (`Clipboard`); **peso** por exercício (`Exercicio.pesoKg`); **cor** por exercício
(pontinho, 10 cores, `corIndex`); barras da Progressão alinhadas na base.

**Base (v0.7.0):** ícone "6 pontinhos" (`drag_indicator`) ao lado do nome do treino no
card (dica de "toque p/ editar"); ícone do app menor.

**Base (v0.6.0):** aba **Progressão** (bottom nav via `RootScreen`) — gráfico de barras da
evolução das **repetições** por exercício; botão "Adicionar à progressão" no editor (digita
quantas fez). Modelo `RegistroProgressao` (liga por nome) + `progressaoProvider`
(`progressao_v1`). Gráfico com widgets puros (sem pacote de chart).

**Base (v0.5.0):** rename → **Calis Cronômetro**; **logo na home** (`assets/icon/logo.png`);
ícone menor. 1ª versão instalada **por cima** (teste da assinatura fixa da v0.4.0).

**Base (v0.4.0):** **assinatura FIXA** (keystore de upload via secrets — `build.gradle.kts`
+ workflow, padrão do lista_app) → fim do "conflito ao instalar" e da perda de treinos;
**Auto Backup** do Android (manifest). **A keystore (`app/android/app/upload-keystore.jks`,
gitignored) é crítica — não perder.**

**Base (v0.3.0):** cores de fase invertidas (prep=verde claro, exec=laranja); **execução
opcional** (pode remover, como prep/descanso); **descanso variável por série**
(`Exercicio.descansos`); **ícone do app** (cronômetro azul, `tools/gerar_icone.py`).

**Base (v0.2.0):** **séries + ritmo por repetição** (execução = tempo de UMA rep, ajuste
fino 1s, descanso entre séries; isométrico = `repeticoes: 1`; dados v0.1.0 migram
sozinhos); **visual navy** com `accent` azul separado das cores de fase; **home lista os
exercícios** e cada um roda avulso (`PlayerScreen` recebe `titulo` + `List<Exercicio>`).
Detalhes no [`APRENDIZADOS.md`](APRENDIZADOS.md).

> Releases: https://github.com/viniciostristao1/calistenia/releases

**O que existe e funciona (v0.1.0):**
- **Home** com seletor de **dias da semana** (Seg–Dom, hoje destacado; ponto verde nos
  dias que têm treino) e a lista de treinos do dia. FAB "Novo treino".
- **Editor de treino:** nome, dias em que aparece (multi-seleção), lista de exercícios
  **reordenável** (arrastar), adicionar/excluir exercício, excluir o treino. Salva ao
  vivo (nada se perde ao voltar). Botão "Iniciar treino".
- **Editor de exercício** (folha): nome + **repetições** + tempos de **preparação /
  execução / descanso** em segundos (± de 5 em 5 ou toque p/ digitar). Preparação e
  descanso são **removíveis** ("excluir alguma etapa"); execução é o núcleo.
- **Player (cronômetro):** roda a sequência com anel de progresso colorido por fase
  (preparação=âmbar, execução=verde, descanso=azul), número grande em contagem
  regressiva, contador de repetição, **pausar/retomar**, **pular** e **voltar** etapa,
  progresso geral ("Etapa X de N"), "A seguir: …", vibração nas transições e nos
  últimos 3s, e **mantém a tela ligada** (wakelock). Tela de "Treino concluído".
- **Dados 100% locais** (`shared_preferences`) — **sem login, sem nuvem**. No 1º uso
  semeia um "Treino exemplo" (editável/excluível).

**O que falta (próximo passo):**
1. ✅ ~~Gerar o APK na nuvem e publicar~~ — **feito** (release `v0.1.0`, CI verde).
2. **Usuário instalar o `app-arm64-v8a-release.apk` no celular** e usar de verdade.
3. Iterar pelo feedback do uso real (ver [`IDEIAS.md`](IDEIAS.md)). Próximos candidatos:
   bip de áudio nas transições (item [TOP]) e ícone próprio.

## O que o app faz (MVP)
1. Usuário cria um **treino**, dá um nome e marca os **dias da semana**.
2. Adiciona **exercícios** (escreve o nome) e ajusta, para cada um:
   **preparação** (segundos p/ se posicionar), **execução** (segundos fazendo o
   movimento), **descanso** (segundos) e **repetições**.
3. Na home, seleciona o dia, toca ▶ no treino → os **cronômetros começam** e avançam
   sozinhos pela sequência, com opção de pausar/pular/voltar.

### Modelo mental dos cronômetros (v0.2.0 — "ritmo por repetição")
Para cada exercício: `preparação (1×) → [ execução×repetições → descanso ] × séries`.
- **execução** = tempo de UMA repetição (ex.: uma flexão de 3s; ajuste fino de 1s);
- **repetições** = quantas por série (ex.: 10 flexões);
- **séries** = quantas rodadas (ex.: 3);
- **descanso** = entre séries (não há descanso entre repetições).

Um tempo em **0 = etapa ausente** (ex.: descanso 0 = sem descanso). O descanso no fim
absoluto do treino é omitido. **Isométrico** (prancha) = `repetições 1`, execução = tempo
da série. Migração v0.1.0→v0.2.0: o antigo "repetições" (rodadas) vira **séries**.

## Princípios (não violar)
1. **Sem conta / sem nuvem** (por ora) — é um cronômetro pessoal; dados locais.
2. **Tudo editável** — todos os tempos e repetições, e excluir qualquer etapa.
3. **Simples** — abrir e treinar em poucos toques.

## Técnico
- Flutter **3.44.7** / Dart **3.12.2** em `/root/flutter`.
- Estado: **Riverpod** (`flutter_riverpod`), persistência: **shared_preferences**,
  tela ligada no treino: **wakelock_plus**.
- Arquitetura feature-based: `app/lib/features/<feature>/`.
- Pacote Android: **com.vinyapps.calistenia** (applicationId — NÃO mudar). Nome de exibição:
  **Calis Timer**.
- **Build de release: na nuvem (GitHub Actions)** — a VPS é fraca p/ compilar Android.

## Estrutura do código (`app/lib/`)
- `models/` — `exercicio.dart`, `treino.dart`, `fase.dart` (+ `montarLinhaDoTempo`).
- `services/treinos_repository.dart` — carrega/salva treinos (Riverpod AsyncNotifier).
- `features/home/` — tela inicial (dias + treinos).
- `features/treino/` — editor de treino + folha de edição de exercício.
- `features/player/` — o cronômetro em execução.
- `theme/` — cores e tema escuro. `util/` — dias, formatação de tempo, ids.

## Entrega & Release (como o app chega no celular)
A VPS não compila Android bem → o build sai na **nuvem** (GitHub Actions,
`.github/workflows/build-apk.yml`). Ciclo por mudança:
1. Editar o código; `flutter analyze`/`test` limpos.
2. **Subir a versão** em `app/pubspec.yaml` (`X.Y.Z+N`, versionCode `+N` crescente). A tag do
   release = `vX.Y.Z`, lida do pubspec pelo workflow.
3. `git commit` + `git push origin main`. Push em `app/**` dispara o CI → assina com a
   **keystore de upload FIXA** (secrets; desde v0.4.0 ⇒ instala por cima sem "conflito"),
   compila os 3 APKs por arquitetura e **cria/atualiza o Release** direto (`gh release`, assets
   de release não contam na cota de artefatos). ~12–13 min.

### 🔗 Link "latest" perene (o jeito que o usuário quer receber)
O usuário **não quer copiar link novo a cada versão** — ele favorita UM link e só **atualiza a
página** pra baixar a mais nova. O GitHub serve isso via `/releases/latest` (repo privado ⇒ ele
precisa estar logado no GitHub no navegador, o que já é o caso):

- **Página:** `https://github.com/viniciostristao1/calistenia/releases/latest`
- **APK arm64 direto (o do celular dele):**
  `https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk`

Esses links **sempre** resolvem pra release mais recente (o `gh release create` marca a nova como
"latest"). Ao publicar, **avisar** que saiu a `vX.Y.0` e mandar ele atualizar a página — **não**
mandar link versionado (`.../tag/vX.Y.0` ou `.../download/vX.Y.0/...`), que "envelhece".

> **Assinatura (v0.4.0+):** keystore própria em `app/android/app/upload-keystore.jks` +
> `app/android/key.properties` (**gitignored**, presentes na VPS); secrets no GitHub
> `KEYSTORE_BASE64` (base64 do .jks) e `KEYSTORE_PASSWORD`, alias `upload`. **Guardar
> backup da keystore** (perdê-la trava updates e a Play Store). Mesmo padrão do `lista_app`.

## Ambiente
VPS: ~1 vCPU, pouca RAM. OK para codar/`flutter analyze`/`flutter test`/`build web`;
build de APK sai na nuvem.

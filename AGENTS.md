# AGENTS — regras fixas do Calis Timer (ler PRIMEIRO, em toda tarefa)

Estas regras valem sempre; o usuário não precisa repeti-las no pedido.
Ordem de leitura: **este arquivo** → `INICIO.md` (estado + mapa + glossário) →
o doc do assunto (`OPERACAO.md`, `CONTRATO_MUSE.md`, `LAYOUT_CRONOMETRO.md`, `ANIMACOES.md`…).

## 1. Escopo
- Projeto isolado em `/root/calistenia_app/`. **Nunca** tocar em `/root/trading*`, outros apps,
  nem no auto-trader.
- A VPS é fraca e sem tela: **sem sub-agentes**; `analyze`/`test` um de cada vez; build de
  APK **só na nuvem** (CI). Não dá para abrir o app aqui: preview de UI = PNG em teste headless.

## 2. Ciclo de trabalho
1. **Plano curto** (o que muda, arquivos, risco) → o usuário aprova. Pedido pequeno e claro:
   pode ir direto.
2. **Implementar** só o pedido. Refatoração ou redesenho grande = mostrar antes (preview).
3. **Testar:** `flutter analyze --no-fatal-infos` + `flutter test -j 1` (ver `OPERACAO.md` §1).
4. **Fechar o ciclo sem perguntar** (autorizado pelo usuário): versão nos 2 lugares →
   docs → commit + push na `main` → CI → conferir release → entregar link + número.
   Use a skill **`publicar-calis`** (= `OPERACAO.md` §2).
5. Só **segurar e perguntar** quando: o usuário pediu para esperar; algo irreversível
   (apagar release/dados, mexer na keystore); ou mudança no **contrato da Muse** (§4).

## 3. Regras de entrega (não violar)
- **Versão em 2 lugares, iguais:** `app/pubspec.yaml` (`X.Y.Z+N`, `+N` sempre maior) **e**
  `app/lib/util/versao.dart` (`kVersao = 'X.Y.Z'`, aparece na home).
- **Link para o usuário = SEMPRE o fixo "latest"**, nunca versionado nem temporário:
  `https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk`
  e escrever "saiu a **vX.Y.Z**, atualize a página".
- **Docs a cada versão:** `APRENDIZADOS.md` (técnico, topo) + 1 entrada em `ATUALIZACOES.md`
  (topo) se for visível ao usuário + `LAYOUT_CRONOMETRO.md` se mexeu no player +
  `PENDENCIAS.md`/`DECISOES.md` se algo foi resolvido/decidido.
- **Rollback = sempre para frente** (revert + versão maior). Nunca pedir para desinstalar
  nem mandar APK antigo (`OPERACAO.md` §3).
- **Repo PÚBLICO:** nenhum segredo no git (`.jks`, `key.properties`, `google-services.json`,
  `firebase_options.dart`). Conferir `git status` antes do commit.
- **Nunca mudar** o pacote `com.vinyapps.calistenia` nem o pacote Dart `calistenia`.

## 4. Contrato com a Muse (⚠️ avisar ANTES)
O `treinos.md` no Drive e os campos JSON no Firestore são lidos pela Muse. Formato em
**`CONTRATO_MUSE.md`**. Qualquer mudança que altere o que está lá — inclusive em
`drive_resumo_service.dart`, `resumo_claude_service.dart` (plano semanal),
`sync_service.dart` ou `toJson`/`fromJson` de `app/lib/models/` — **só com aviso e OK
prévio do usuário**. O teste `app/test/treinos_md_contrato_test.dart` falha se o formato do
`treinos.md` mudar; **não** regravar a referência sem esse OK.

## 5. 🧪 Laboratório de Animações = ferramenta de DEV (flag `LAB`)
O Lab (Config → "Laboratório de Animações", `features/lab/`) fica atrás de `kMostrarLab`
(`app/lib/util/flags.dart` = `bool.fromEnvironment('LAB')`):
- `build-apk.yml` (canal de TESTE) passa `--dart-define=LAB=true` → Lab visível no APK do GitHub.
- `build-aab.yml` (Play Store) não passa → Lab oculto.
- Ao mexer em `config_screen.dart`/`fx/`/`lab/`: manter o item do Lab dentro de
  `if (kMostrarLab)` e **não** remover o `--dart-define=LAB=true`. Ver `ANIMACOES.md`.

## 6. Play Store — PARADO
Decisão do usuário (2026-11-30): não publicar na Play Store por enquanto. Não rodar
`build-aab.yml` nem mexer em `LANCAMENTO.md`/`store/` sem pedido. Publicar na loja é sempre
passo manual do usuário no Console.

## 7. Prompts curtos
O usuário pode pedir só "faz X" ou "pode executar": todo o resto vem deste arquivo.
Arquivo morto: o que sai do uso vai para `_arquivo/` (nunca apagar sem OK).

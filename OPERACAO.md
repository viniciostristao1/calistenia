# OPERAÇÃO — testar, publicar, conferir e desfazer

Manual passo a passo. As regras fixas estão no `AGENTS.md` (§1, §3, §4); a skill `publicar-calis`
(`.claude/skills/publicar-calis/SKILL.md`, no repo; `/root/.claude/skills/` aponta para ela) executa a §2 inteira.
**Se mudar um passo aqui, mudar igual na skill** no mesmo commit. Como rodar sem derrubar a VPS:
[`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md).

## 1. Testar (na VPS, um comando de cada vez — VPS fraca)
```bash
cd /root/calistenia_app/app
/root/flutter/bin/flutter analyze --no-fatal-infos   # warning/erro = parar
/root/flutter/bin/flutter test -j 1                  # suíte inteira; tempo e nº de testes: AGENTS §7
```
- `analyze` tem 4 avisos "info" antigos (ver `PENDENCIAS.md`). Info não bloqueia; **aviso novo
  seu não entra**.
- Não dá para rodar o app nem tirar print na VPS (sem tela). Preview de UI = PNG em teste
  headless. Quem testa de verdade é o usuário, no celular.

## 2. Publicar uma versão (ciclo normal)
1. `git status --short` — só o que deve entrar. `git pull` se necessário.
2. Testes da §1 verdes (`versao_test` trava pubspec = `versao.dart`). Mudança no contrato da Muse? Skill `contrato-muse`.
3. **Versão em 2 lugares, iguais:**
   - `app/pubspec.yaml` → `version: X.Y.Z+N` (o `+N` = versionCode, **sempre maior** que o anterior);
   - `app/lib/util/versao.dart` → `kVersao = 'X.Y.Z'`.
   - Correção = patch (0.121.1); recurso/layout = minor (0.122.0).
   - Conferir que a tag ainda não existe: `gh release list -L 3`.
4. Docs: `APRENDIZADOS.md` (técnico, topo), `ATUALIZACOES.md` (1 entrada para o usuário, topo),
   `LAYOUT_CRONOMETRO.md` se mexeu no player, `CONTRATO_MUSE.md` se mexeu no contrato
   (**com aviso prévio**), `ponte/LEIA-ME.md` e a cópia em `/opt/calis-ponte` se mexeu na ponte,
   `PENDENCIAS.md`/`DECISOES.md` se algo foi resolvido ou decidido. `python3 tools/guarda_docs.py` → `ok`.
5. `git add <arquivos do diff>` (nunca `-A`: levaria segredo, build ou mudança de outra sessão), `git commit` +
   `git push origin main`.
6. CI (`.github/workflows/build-apk.yml`) roda: analyze → test → build dos 3 APKs → Release `vX.Y.Z`.
   Acompanhar: `gh run list -L 1` e `gh run watch <id> --exit-status` (~13-15 min).
7. **Conferir o release:**
   ```bash
   gh release view --json tagName,assets --jq '.tagName, [.assets[].name]'
   ```
   tag = `vX.Y.Z` e tem `app-arm64-v8a-release.apk`.
8. Entregar ao usuário: "saiu a **vX.Y.Z**, atualize a página" + o link FIXO:
   `https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk`
   (nunca link versionado). O número aparece na home ao lado de "Calis Timer".
9. Atualizar `/opt/taskix-chat/conhecimento/projetos.md` (linha do Calis Timer) quando a
   mudança for visível ao usuário.

### Comportamentos do CI que pegam de surpresa
- Commit que **só** mexe em `.md` da raiz/`docs/`/`store/` **não** gera build (filtro `paths: app/**`
  + o próprio workflow). Documento = só commit + push.
- Push em `app/**` **sem subir a versão** recompila e **sobrescreve** os APKs do release
  atual (`--clobber`), em silêncio. Por isso a versão sobe sempre que o app muda.
- Teste vermelho no CI = **nenhum** APK publicado (o release anterior continua o latest).

## 3. Desfazer uma versão ruim (rollback)
O Android **não** instala APK com versionCode menor por cima, e **desinstalar apaga os dados
locais** (e o backup automático pode restaurar um estado ANTIGO). Então:

**Nunca** pedir ao usuário para desinstalar nem mandar baixar um APK antigo.
O rollback é sempre **para frente**:

1. Achar o commit ruim: `git log --oneline -10`.
2. `git revert <commit>` (um por commit ruim; nunca `reset`/`push --force` na `main`).
3. Subir a versão **para frente** (ex.: ruim = 0.122.0+181 → nova = 0.122.1+182) nos 2 lugares.
4. `ATUALIZACOES.md`: "vX.Y.Z — desfeita a mudança Y da vA.B.C". `APRENDIZADOS.md`: o porquê.
5. Push → CI → conferir (§2 passos 6-8) → avisar o usuário.

Se a versão ruim **mexeu em dados salvos** (formato de alguma chave `*_v1`), reverter o código
não desfaz dados já gravados no celular/Firestore: parar e analisar antes (pode precisar de
migração).

Release ruim ainda listado: pode ficar (o novo vira latest sozinho). Apagar só com OK do usuário:
`gh release delete vX.Y.Z --cleanup-tag`.

## 4. Segredos e chaves
| Item | Onde |
|---|---|
| Keystore de upload | `app/android/app/upload-keystore.jks` (VPS, gitignored) + secret `KEYSTORE_BASE64` + cópia com o usuário. **Perder = não dá mais para atualizar o app instalado.** |
| Senha da keystore | `app/android/key.properties` (VPS, gitignored) + secret `KEYSTORE_PASSWORD` |
| Firebase | `app/android/app/google-services.json`, `app/lib/firebase_options.dart` (gitignored) + secrets `GOOGLE_SERVICES_JSON`, `FIREBASE_OPTIONS_DART` (base64) |
| Ponte com o chat (chave e endereço) | `/opt/calis-ponte/.env` (modo 600) e o "código de conexão" no aparelho. Trocar: `ponte/LEIA-ME.md` |
| Conta de serviço do coach (Muse) | `/opt/taskix-chat/calis-timer-sa.json` (fora do repo) |

O repo é **PÚBLICO** (desde 2026-08-17): nada disso pode entrar no git. Antes do commit:
`git status --short` não pode listar `.jks`, `key.properties`, `google-services.json`,
`firebase_options.dart`.

## 5. Play Store (AAB) — PARADO
Decisão do usuário (2026-11-30): **não publicar na Play Store por enquanto.** Material pronto
em `LANCAMENTO.md` e `store/`; workflow manual `build-aab.yml`. Não rodar sem pedido.

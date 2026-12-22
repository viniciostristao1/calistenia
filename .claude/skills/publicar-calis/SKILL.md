---
name: publicar-calis
description: Publica uma versão nova do Calis Timer: contrato da Muse, analyze e testes, versão sincronizada, docs, push, CI e entrega do link fixo. Usar ao terminar uma mudança aprovada no app ("publica", "manda o link") ou quando o ciclo do AGENTS chegar na entrega. Não usar para mudança só de documentação ou skills (commit e push, sem versão), para mudar o contrato da Muse (contrato-muse) nem para a Play Store (parada).
---

# Publicar versão — Calis Timer

Fonte da verdade: `AGENTS.md` §1, §3, §4 e §6, `OPERACAO.md` §2 e `PROTOCOLO_VPS.md`. Se divergir do AGENTS, vale o AGENTS
(e conserte esta skill; mudou um passo aqui, mude igual no `OPERACAO.md` no mesmo commit).

## Portão
- O usuário **já autorizou fechar o ciclo sem perguntar** (commit + push + release + link; reconfirmado em 2026-12-02).
  **Segurar e perguntar** só se: ele pediu para esperar; algo irreversível (apagar release/dados, keystore); ou mudança no
  contrato da Muse (§6 → skill `contrato-muse`).
- **Nunca publicar com checagem vermelha.** Só documentação/skills? → commit + push, **sem** versão (o CI nem builda).
- **Play Store: PARADA** — não rodar `build-aab.yml`.

## Passos
1. **Pré-voo:** `cd /root/calistenia_app && git status --short` — só o que deve entrar; **parar** se aparecer `.jks`,
   `key.properties`, `google-services.json` ou `firebase_options.dart` (repo público). `git pull`. Última versão:
   `gh release list -L 1` e `grep '^version:' app/pubspec.yaml`.
2. **Contrato da Muse:** `git diff --name-only` tocou `app/lib/services/drive_resumo_service.dart`,
   `resumo_claude_service.dart`, `sync_service.dart`, `app/lib/models/*` ou `app/test/fixtures/treinos_md_contrato.md`?
   Se sim → skill `contrato-muse` (aviso + OK antes).
3. **Checagens** ([`PROTOCOLO_VPS.md`](../../../PROTOCOLO_VPS.md): `free -h`, um comando por vez), em `app/`:
   ```bash
   /root/flutter/bin/flutter analyze --no-fatal-infos     # warning/erro = parar (4 infos antigos são esperados)
   /root/flutter/bin/flutter test -j 1                    # suíte inteira, em segundo plano com log (tempo: AGENTS §7)
   ```
4. **Versão (2 lugares, iguais):** `app/pubspec.yaml` `version: X.Y.Z+N` (`+N` = anterior + 1; patch = correção, minor =
   recurso/layout) e `app/lib/util/versao.dart` `kVersao = 'X.Y.Z'`. `app/test/versao_test.dart` trava a igualdade.
5. **Docs:** `APRENDIZADOS.md` (topo; o quê, por quê, gotchas) · `ATUALIZACOES.md` (topo, se visível ao usuário: o que mudou +
   o que re-testar) · `LAYOUT_CRONOMETRO.md` se mexeu no player · `PENDENCIAS.md`/`DECISOES.md` se resolveu/decidiu algo ·
   **`AGENTS.md` §7** (versão, nº de testes) · mexeu na ponte: `ponte/LEIA-ME.md` e `cp ponte/*.py /opt/calis-ponte/`
   (`servidor.py` pede `systemctl restart calis-ponte`). `python3 tools/guarda_docs.py` tem de imprimir `ok`.
6. **Commit + push:** `git add <arquivos do diff>` (nunca `-A`: levaria segredo, build ou mudança de outra sessão), depois
   `git commit -m "vX.Y.Z: <resumo>"` (com a linha de atribuição do Claude) e `git push origin main`.
7. **CI:** `gh run list -L 1` (id do "Build APK") → `gh run watch <id> --exit-status` (~13-15 min: analyze → test → build →
   release). Falhou → `gh run view <id> --log-failed`, corrigir, nova versão patch.

## Conferência
```bash
gh release view --json tagName,assets --jq '.tagName, [.assets[].name]'
```
Tag `vX.Y.Z` e `app-arm64-v8a-release.apk` na lista. `git status -sb` limpo e sincronizado; nada de `flutter`/`dart` rodando.

## Entrega
- Linha do Calis Timer em `/opt/taskix-chat/conhecimento/projetos.md` (se visível ao usuário).
- Mensagem ao usuário: "saiu a **vX.Y.Z** — atualize a página" + o link FIXO
  `https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk` (nunca versionado) +
  1–3 itens do que re-testar.

## Nunca
- Subir mudança em `app/**` **sem subir a versão** (o CI sobrescreve em silêncio os APKs do release atual).
- Link versionado/temporário ao usuário; pedir para desinstalar ou mandar APK antigo (rollback = `OPERACAO.md` §3, para frente).
- `flutter build apk` local; segredos no git; mudar o pacote `com.vinyapps.calistenia`.

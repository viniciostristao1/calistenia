# CLAUDE.md — Calis Timer

Carregado automaticamente em toda sessão do Claude Code neste repo. Curto de propósito: as regras vivem em `AGENTS.md`
(não duplique aqui).

1. **Ler o `AGENTS.md` inteiro (§0 a §8) antes de agir** — único arquivo de entrada (regras, contrato da Muse §6, estado atual §7).
2. **Ao abrir a sessão:** `git pull` e as ~5 entradas do topo do `APRENDIZADOS.md`.
3. **Use as skills do projeto** (`.claude/skills/`): `publicar-calis`, `contrato-muse` e `ponte-calis` (peso/medidas pelo chat).
4. **Contrato com a Muse:** mudar `treinos.md`/Firestore **só com aviso e OK prévio** (skill `contrato-muse`).
5. **Fechar o ciclo sem perguntar** (commit + push + CI + link fixo); só segurar nos casos do AGENTS §1. **Play Store: PARADA.**
6. **Verificação = `PROTOCOLO_VPS.md`:** `analyze --no-fatal-infos` + `test -j 1`, um por vez; APK **só pelo CI**.
7. Repo **PÚBLICO**: nenhum segredo (`.jks`, `key.properties`, `google-services.json`, `firebase_options.dart`).

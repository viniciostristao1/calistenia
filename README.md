# Calis Timer

App **Flutter** (Android) de cronômetros de treino de calistenia: o usuário monta treinos por dia da semana e o app roda
preparação → execução × repetições → descanso × séries, com som, vibração e tela ligada. Em volta: check-in de presença,
progressão (recordes), gamificação, medidas do corpo, notas, lembretes, resumo para a Muse e uma ponte opcional para lançar peso e medidas pelo chat
([`ponte/LEIA-ME.md`](ponte/LEIA-ME.md)). Dados locais primeiro; login Google opcional liga a sincronização.

> **Comece por [`AGENTS.md`](AGENTS.md)** (único arquivo de entrada: regras, estado atual §7, mapa do app).
> [`CLAUDE.md`](CLAUDE.md) — resumo carregado sozinho pelo Claude Code · [`OPERACAO.md`](OPERACAO.md) — testar, publicar, rollback ·
> [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md) — como rodar na VPS fraca · [`CONTRATO_MUSE.md`](CONTRATO_MUSE.md) ·
> [`DECISOES.md`](DECISOES.md) · [`PENDENCIAS.md`](PENDENCIAS.md) · [`APRENDIZADOS.md`](APRENDIZADOS.md) · [`ATUALIZACOES.md`](ATUALIZACOES.md).
> Skills do projeto em `.claude/skills/`.

## Verificar (na pasta `app/`)
```bash
flutter analyze --no-fatal-infos
flutter test -j 1
```
O APK é gerado **só pelo CI** (`.github/workflows/build-apk.yml`); não se compila APK localmente.

## Instalar
Link fixo da última versão (APK arm64):
`https://github.com/viniciostristao1/calistenia/releases/latest/download/app-arm64-v8a-release.apk`
(instalar por cima mantém os dados; **não desinstalar** para atualizar).

Estado atual (versão, testes, pendências): `AGENTS.md` §7.

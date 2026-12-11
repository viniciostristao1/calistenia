# PROTOCOLO_VPS.md — como rodar verificação sem derrubar a VPS

A VPS tem **3,8 GB de RAM** (conferido com `free -h`) e roda o trader, outros apps e as sessões de IA juntos. Em
2026-11-25 um `flutter analyze` com várias sessões abertas provavelmente esgotou a memória e o `systemd-oomd` matou todos
os tmux (sessões perdidas) — causa provável, não confirmada. Este protocolo existe para isso não se repetir. Vale para
qualquer IA. Referências: [`AGENTS.md`](AGENTS.md) §1 e §3, [`OPERACAO.md`](OPERACAO.md) §1.

## 1. Antes de qualquer coisa pesada
```bash
free -h                                              # confirmar ~2 GB livres (estimativa) antes de analyze/test
ps aux | grep -Ei "dart|flutter|java|gradle" | grep -v grep   # nada rodando de sessão anterior
```
Só encerre processo **órfão do próprio projeto** (`kill <pid>`), um por vez, e relate o que foi encerrado. Nunca
`killall`, nunca mexa em processo alheio (trader, outros apps, outras sessões).

## 2. Regras de execução (sempre)
- **Um comando por vez, sem paralelismo e sem sub-agentes** — nunca dois `flutter` juntos.
- Testes sempre com **`-j 1`** (`flutter test -j 1`).
- `analyze` e a suíte inteira rodam **em segundo plano com log** quando a sessão for longa (tempo da suíte: `AGENTS.md` §7):
  ```bash
  cd /root/calistenia_app/app
  nohup bash -c '/root/flutter/bin/flutter analyze --no-fatal-infos; /root/flutter/bin/flutter test -j 1' > /tmp/calis-verifica.log 2>&1 &   # em SEQUÊNCIA, nunca os dois juntos
  ```
  Acompanhe por `tail` do log; se a sessão cair, o processo costuma sobreviver — mas o `systemd-oomd` pode matar o processo
  junto. Teste avulso: `/root/flutter/bin/flutter test test/<arquivo>_test.dart -j 1`.
- **NUNCA `flutter build apk` local** (memória/tempo) — o APK sai **só via CI** (`AGENTS.md` §4).
  `analyze` + `test` é a verificação local.
- Se qualquer passo falhar por memória (OOM, `dart` morto): **pare tudo e relate antes de tentar de novo**.

## 3. No fim da sessão
Nada de `flutter`/`dart` rodando, `git status` limpo, nenhum segredo no diff. (Quem vai reiniciar as sessões da VPS
precisa disso.)

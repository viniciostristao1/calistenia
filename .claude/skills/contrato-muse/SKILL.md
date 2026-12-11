---
name: contrato-muse
description: Conduz mudança nos dados que a Muse e o coach do dono leem do Calis Timer (treinos.md, campos do Firestore e resumo para colar), com aviso e OK prévio do dono e contrato e teste em dia. Usar quando o diff tocar drive_resumo_service, resumo_claude_service, sync_service ou app/lib/models/*, ou quando o dono pedir campo ou seção nova. Não usar para tela que não muda esses dados nem para publicar (publicar-calis).
---

# Contrato com a Muse — Calis Timer

Fonte da verdade: `AGENTS.md` §6 e `CONTRATO_MUSE.md`. Se divergir do AGENTS, vale o AGENTS (e conserte esta skill).

Leitores (desde 2026-12-09): o coach do usuário no Claude Code lê o `treinos.md` e o Firestore; a Muse do Taskix lê o
Firestore. Os dois leem o Firestore pelo mesmo `/opt/taskix-chat/calis_resumo.py`.

## Portão
- **Avisar ANTES e esperar o OK do usuário** — vale até para mudança só aditiva (seção nova no fim, campo novo no JSON).
  Sem OK: não editar, não regravar a referência, não publicar.
- Não há teste automático do lado Python: se o Firestore mudar e o `calis_resumo.py` não for ajustado, a Muse e o coach
  perdem os dados **em silêncio** (pendência P3). Por isso o passo 5 é obrigatório.

## Passos
1. **Dizer ao usuário o que muda**: qual saída (1 `treinos.md`, 2 Firestore, 3 resumo para colar — tabela do
   `CONTRATO_MUSE.md`), que campo/seção, e o efeito para cada leitor (coach e Muse). Se mudar um texto do `treinos.md`
   que o coach usa para ler o treino (por exemplo "feito (check-in)"), dizer também que o contexto do coach precisa de
   ajuste: ele fica fora deste repositório, e quem ajusta é o usuário. **Esperar o OK.**
2. Com OK: alterar o código (`drive_resumo_service.dart`, `resumo_claude_service.dart`, `sync_service.dart` ou
   `toJson`/`fromJson` em `app/lib/models/`).
3. Atualizar **`CONTRATO_MUSE.md`** (formato/campos) no mesmo ciclo.
4. Regravar a referência do golden **só se o formato do `treinos.md` mudou de propósito**
   ([`PROTOCOLO_VPS.md`](../../../PROTOCOLO_VPS.md): um comando por vez):
   ```bash
   cd /root/calistenia_app/app
   ATUALIZAR_CONTRATO=1 /root/flutter/bin/flutter test test/treinos_md_contrato_test.dart -j 1
   git diff test/fixtures/treinos_md_contrato.md          # só pode mostrar a mudança aprovada
   ```
5. **Se mudou o Firestore** (saída 2): ajustar `/opt/taskix-chat/calis_resumo.py` (fazer cópia antes), depois
   `systemctl restart taskix-chat` e `systemctl is-active taskix-chat`. Isso fica fora da pasta do projeto — só com o OK do passo 1.
   Depois, conferir o leitor do coach, só leitura e sem mostrar o texto (é dado pessoal):
   ```bash
   /opt/taskix-chat/venv/bin/python /root/contexto-pessoal/tools/calis_agora.py > /dev/null && echo OK || echo "FALHOU: resumo vazio ou erro"
   ```
6. Rodar a suíte inteira (`flutter test -j 1`) e seguir para a skill `publicar-calis`.

## Conferência
- `treinos_md_contrato_test.dart` verde **sem** `ATUALIZAR_CONTRATO` depois de regravar; o `git diff` da fixture é só o esperado.
- `CONTRATO_MUSE.md` descreve exatamente o que o código agora grava.
- Lado Python (se aplicável): serviço ativo; campos novos/renomeados lidos pelo `calis_resumo.py` (conferir lendo o código);
  script do coach com `OK` (passo 5).

## Entrega
Dizer ao usuário: o que mudou no contrato, o que foi regravado/ajustado (arquivos) e o que cada leitor (coach e Muse) passa a
ver. Mudou um texto que o coach usa? Lembrar que o contexto do coach precisa de ajuste.

## Nunca
- Regravar a referência para "fazer o teste passar" sem o OK do usuário; mudar nome de campo do Firestore sem ajustar o leitor.
- Tocar em `/opt/taskix-chat/` além do `calis_resumo.py` (e da linha em `projetos.md` ao publicar); reiniciar outro serviço;
  editar qualquer arquivo do coach (do lado dele, só se roda o script do passo 5).

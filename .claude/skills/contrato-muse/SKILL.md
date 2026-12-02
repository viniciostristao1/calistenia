---
name: contrato-muse
description: Conduz qualquer mudança no que a Muse lê do Calis Timer — o treinos.md do Drive, os campos JSON do Firestore (users/{uid}) e o resumo para colar — com aviso e OK prévio do usuário, atualização do CONTRATO_MUSE.md, regravação da referência do teste de contrato e ajuste do lado Python (/opt/taskix-chat/calis_resumo.py). Usar quando o diff tocar drive_resumo_service.dart, resumo_claude_service.dart, sync_service.dart, app/lib/models/* ou a fixture treinos_md_contrato.md, ou quando o usuário pedir campo/seção nova no treinos.md ou no Firestore. Não usar para mudança de UI que não altera esses dados nem para publicar (skill publicar-calis).
---

# Contrato com a Muse — Calis Timer

Fonte da verdade: `AGENTS.md` §6 e `CONTRATO_MUSE.md`. Se divergir do AGENTS, vale o AGENTS (e conserte esta skill).

## Portão
- **Avisar ANTES e esperar o OK do usuário** — vale até para mudança só aditiva (seção nova no fim, campo novo no JSON).
  Sem OK: não editar, não regravar a referência, não publicar.
- Não há teste automático do lado Python: se o Firestore mudar e o `calis_resumo.py` não for ajustado, a Muse perde os dados
  **em silêncio** (pendência P3). Por isso o passo 5 é obrigatório.

## Passos
1. **Dizer ao usuário o que muda**: qual saída (1 `treinos.md`, 2 Firestore, 3 resumo para colar — tabela do
   `CONTRATO_MUSE.md`), que campo/seção, e o efeito para a Muse. **Esperar o OK.**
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
6. Rodar a suíte inteira (`flutter test -j 1`) e seguir para a skill `publicar-calis`.

## Conferência
- `treinos_md_contrato_test.dart` verde **sem** `ATUALIZAR_CONTRATO` depois de regravar; o `git diff` da fixture é só o esperado.
- `CONTRATO_MUSE.md` descreve exatamente o que o código agora grava.
- Lado Python (se aplicável): serviço ativo; campos novos/renomeados lidos pelo `calis_resumo.py` (conferir lendo o código).

## Entrega
Dizer ao usuário: o que mudou no contrato, o que foi regravado/ajustado (arquivos) e o que a Muse passa a ver.

## Nunca
- Regravar a referência para "fazer o teste passar" sem o OK do usuário; mudar nome de campo do Firestore sem ajustar o leitor.
- Tocar em `/opt/taskix-chat/` além do `calis_resumo.py` (e da linha em `projetos.md` ao publicar); reiniciar outro serviço.

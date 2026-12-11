# Contrato com a Muse — o que o app entrega e em que formato

> **Regra:** qualquer mudança que altere o que está descrito aqui **só entra com aviso
> ao usuário ANTES** (ele confirma) e atualizando este arquivo + o lado que lê, no mesmo
> ciclo. Mudança aditiva (seção nova no fim, campo novo no JSON) ainda exige aviso.
> Guarda automática: `app/test/treinos_md_contrato_test.dart` compara o arquivo completo
> byte a byte com `app/test/fixtures/treinos_md_contrato.md`.

O app entrega dados por **três saídas**. Desde 2026-12-09 há dois leitores automáticos: o **coach do usuário** no
Claude Code (saídas 1 e 2) e a **Muse do Taskix** (saída 2). O nome "Muse" deste contrato ficou por história; a regra
acima vale para os dois.

| # | Saída | Quem lê | Onde está o código |
|---|---|---|---|
| 1 | `treinos.md` no Google Drive (pasta "Calis Timer") | O coach do usuário no Claude Code (conector do Drive) | `app/lib/services/drive_resumo_service.dart` |
| 2 | Documento `users/{uid}` no Firestore | A Muse do Taskix e o coach do usuário, os dois por `/opt/taskix-chat/calis_resumo.py` | `app/lib/services/sync_service.dart` + `models/*.toJson` |
| 3 | Botões "Resumo para a Muse" (Config): texto para colar + `.md` de 15 dias | O usuário cola no chat (manual) | `app/lib/services/resumo_claude_service.dart` |

---

## 1. `treinos.md` (Drive)

### Quando o app grava
- **Ao concluir um treino** no player (`player_screen.dart`, completo ou tentativa).
- **Ao salvar, editar ou apagar uma medida** (`widgets/medidas_bloco.dart`): só reescreve a tabela.
- **Ao abrir o app** (`home_screen.dart`): reenvia o que ficou pendente, sem perguntar nada.

Requer login Google + permissão `drive.file` (só arquivos criados pelo app). Configuração
no Google Cloud: `FIREBASE.md` § "Resumo automático no Drive".

### Formato (ordem fixa)
Exemplo real e completo = `app/test/fixtures/treinos_md_contrato.md`.

```
# Calis Timer — treinos

## Totais acumulados (atualizado em DD/MM/AAAA)
- Primeiro treino: DD/MM/AAAA            (ou "—")
- Treinos concluídos: N (C completos · T tentativas)
- Dias treinados: N                     (dia com check-in OU conclusão)
- Check-ins: N

## Plano semanal (atualizado em DD/MM/AAAA)          ← omitida se não há treino com exercício
- Segunda: Treino (Exercício S×R · Ns/rep · Xkg · desc Nmin | …) ;; OutroTreino (…)
- Terça: — descanso —
  … (Segunda → Domingo)
- Sem dia definido: …                    ← só se existir

## Medidas do corpo (histórico)                       ← omitida se não há medida

| Data | Peso (kg) | Cintura (cm) | Braço (cm) | Peito (cm) | Coxa (cm) |
|------|-----------|--------------|------------|------------|------------|
| AAAA-MM-DD | 82 | 88 | 38 | 102 | 58 |
| AAAA-MM-DD | 56,75 | 86,8 |  |  |  |

## AAAA-MM-DD — NomeDoTreino (completo|tentativa)
- Exercício: plano S×R · Xkg · feito N reps · Xkg
- Exercício: plano S×R · feito (check-in)
- Exercício: plano S×R · não feito
- Check-ins do dia: N
<!-- conclusao:<id>:c|t -->
## AAAA-MM-DD — …                                     ← próximo bloco, sem linha em branco
```

### Regras do conteúdo
- **Datas:** cabeçalhos de bloco e tabela em `AAAA-MM-DD`; "atualizado em" e "Primeiro treino" em `DD/MM/AAAA`. "Hoje" = Brasília fixo (UTC-3, `hojeChaveSP`).
- **Números:** vírgula decimal; inteiro sem casas; até 2 casas (peso de balança). Célula vazia = não medido (nunca "0").
- **Medidas:** ordem antiga → recente; a tabela é **reescrita inteira** do estado atual a cada gravação (editar/apagar no app reflete) e **nunca é podada**.
- **Blocos diários:** um por conclusão, na ordem de envio. Blocos com mais de **4 meses** (mês atual − 3) são **apagados**; os totais **não** mudam com a poda (vêm das preferências do app).
- **Idempotência:** o marcador `<!-- conclusao:<id>:c|t -->` impede contar o mesmo treino duas vezes. Uma tentativa que vira completo **substitui** o bloco (`t` → `c`).
- **Presença** = check-ins (por dia e total) e "Dias treinados". Não há campo "presença" separado.
- **Proibido no arquivo:** notas, uid, e-mail, tokens, chaves (decisão do usuário; medidas entraram em 2026-11-18).

### O que acontece se falhar
- Nada trava o app: o treino já está salvo antes do envio.
- Sem internet / erro do Drive → o bloco fica na fila (`drive_resumo_pendentes_v1`) e é reenviado ao abrir o app. Medida pendente → flag `drive_resumo_medidas_pendente_v1`.
- Usuário recusou a permissão do Drive → o app **nunca pergunta de novo** (`drive_resumo_recusado_v1`) e o resumo fica só pendente, **sem aviso visível**.
- Arquivo apagado no Drive → recriado a partir dos totais das preferências (sem os blocos antigos).
- ⚠️ **Risco conhecido:** o id do arquivo vive só nas preferências locais (`drive_resumo_fileid_v1`). Depois de limpar dados/reinstalar sem o backup do Android, o app **cria um segundo `treinos.md`** na mesma pasta (a busca `acharArquivoId` existe mas não é chamada). Ver `PENDENCIAS.md`.

---

## 2. Firestore `users/{uid}` (lido pelo `calis_resumo.py`: Muse do Taskix e coach do usuário)

O app grava cada store como **string JSON** (a mesma do `shared_preferences`) em campos do
documento. O `calis_resumo.py` faz `json.loads` de cada um. Se um campo some ou muda de
nome, o leitor **não dá erro**: só responde sem o resumo (`safe_summary` devolve `''`).

| Campo do documento | Campos internos que o `calis_resumo.py` lê |
|---|---|
| `treinos` | `nome`, `dias` (0=Seg…6=Dom), `exercicios[].nome`, `.series`, `.repeticoes`, `.pesoKg`, `.longo` |
| `progressao` | `exercicio`, `data`, `valor`, `peso` |
| `checkins` | `data`, `exercicio` |
| `conclusao` | `data`, `treino`, `completo` |
| `conquistas` | `tipo` (`medalhaPrata`/`medalhaOuro`/`trofeuPrata`/`trofeuOuro`), `perdidaEm` |
| `escudos` | `usadoEm` |
| `insignias` | lido, mas hoje não usado no texto |

Também sincronizados (não lidos pelo `calis_resumo.py`): `notas`, `medidas`, `arquivados` (desde v0.121.3: lista de
exercícios arquivados, `{nome, def, treinoId, origens?, motivo?, desde?}` desde v0.122.0; o leitor não usa —
exercício arquivado já sai de `treinos`, e o motivo não chega aos leitores). Campo aditivo: `calis_resumo.py` lê só os
campos listados acima e ignora o resto (conferido no código em 2026-12-09); `firestore.rules` não restringe campos.
`data` é aceita como milissegundos (int) ou ISO-8601; o `calis_resumo.py` converte para Brasília (UTC-3).

**Mudou um `toJson`/`fromJson` em `app/lib/models/` ou uma chave em `sync_service.dart`?**
→ conferir esta tabela, avisar o usuário e ajustar `/opt/taskix-chat/calis_resumo.py`
(reiniciar o serviço `taskix-chat` depois e conferir o script do coach: skill `contrato-muse`, passo 5).

---

## 3. Resumo manual (botões nas Configurações)
Texto montado por `ResumoClaude` (pt-BR, regras de contagem iguais às do `calis_resumo.py`).
Não é lido por máquina: o usuário copia ou compartilha. Mudanças aqui não exigem aviso,
mas a seção `## Plano semanal` é a **mesma função** do `treinos.md`
(`ResumoClaude.blocoPlanoSemanal`), então mexer nela muda o contrato 1.

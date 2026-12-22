# Ponte chat → Calis Timer (manual para qualquer IA)

O dono pede em português no chat ("pesei 79,8 hoje", "cintura 88 ontem", "apaga a medição de segunda") e a IA atende por aqui, **na VPS**. Escopo: **medidas do corpo** (peso em kg; cintura, braço, peito e coxa em cm). Treinos, check-in, lembretes e o resto ficam fora (o dono faz no app).
Ele é leigo: linguagem simples, faça o pedido e diga o que ele precisa fazer (quase sempre: **abrir Medidas, a régua da aba Check-in, e tocar no ⟳ ao lado do título**; puxar para baixo nem sempre funciona).

## Como funciona
```
chat (IA) ──calis.py──▶ caixa na VPS ◀──GET /pendentes── app (só quando o dono toca no ⟳ de Medidas)
                                      ◀──POST /feito ──── resultado de cada comando
chat (IA) ◀─consulta.py── extrato.json ◀──POST /extrato── app (a cada puxada, depois de aplicar)
```
Nada roda sozinho (sem polling, sem envio automático). O chat **não** escreve no celular: só enfileira. O app grava pelo repositório normal de medidas, então a conta (Firestore) e o backup seguem como sempre, e a tabela de medidas do `treinos.md` é refeita na hora (desde a v0.124.2; antes, só no treino ou medição seguinte). **Não muda modelo, sync nem o formato do contrato da Muse.**

**Versão do app:** o app diz a versão ao puxar (`./calis.py versao`). Cada comando leva a versão mínima (`MIN` em `calis.py`); o servidor entrega na ordem até o primeiro que o app instalado não conhece e guarda esse e os seguintes. App que não informa (até a v0.124.1) é tratado como v0.124.1.

**Datas:** "hoje" é o dia de Brasília; a VPS está em UTC e vira o dia às 21h do dono.

## Passo a passo de um pedido
1. `cd /opt/calis-ponte`
2. **Consulta:** `./consulta.py ultimos 10` / `evolucao peso` / `info` — **diga de quando é a foto** (o que mudou no app depois da última puxada não está nela).
3. **Alteração:** `./calis.py medida add DATA peso=79,8 cintura=88` · `medida edit REF campo=valor` · `medida del REF` (uso completo: `./calis.py` sem argumentos). `REF` = 6 letras que a consulta mostra. Pedido ambíguo (qual medição? que dia?) → pergunte.
4. Diga o que vai mudar e peça para **abrir Medidas e tocar no ⟳**.
5. Depois: `./calis.py resultados` (id impresso no passo 3; `ok` + `msg`). Só então afirme que foi feito. O que ainda está na fila: `./calis.py list`.

Comando enfileirado é **real** e vale na próxima puxada; não há "desfazer" pela caixa. Não enfileire teste no banco do dono. Medições diferentes convivem no mesmo dia (não deduplica). Campo vazio (`peso=`) apaga o valor; a medição não pode ficar vazia (aí use `del`). Faixas: peso 20–400 kg, medidas 5–300 cm; data não pode ser futura (+1 dia). Repetir comando já aplicado não duplica.

## Peças
- **App** (v0.124.0+): `app/lib/services/ponte.dart` (testes em `app/test/ponte_test.dart`), cartão em Configurações → Dados → "Ponte com o chat" (`features/config/ponte_card.dart`) e o ⟳ da folha de Medidas (`widgets/medidas_bloco.dart`; teste de ponta a ponta em `ponte_folha_test.dart`).
- **Servidor** (esta pasta é a fonte; `/opt/calis-ponte/` é a cópia em uso): `servidor.py` (stdlib), serviço systemd `calis-ponte` (`calis-ponte.service`; usuário `calisponte`, 127.0.0.1:8095, MemoryMax 64M), rota `/calis/*` no Caddy (o mesmo Caddy atende outros apps: não mexa nas outras rotas; backup `Caddyfile.bak-20261221-calis-ponte`). Rotas: `GET /saude`, `GET /pendentes`, `POST /feito`, `POST /extrato` (Bearer). Dados em `/var/lib/calis-ponte/` (pasta 750: é ela que impede outros usuários de ler as medidas).
- **Mudou o servidor?** edite aqui, `cp ponte/*.py /opt/calis-ponte/`, `systemctl restart calis-ponte`, confira `/saude`. Operação nova = `ponte.dart` + teste + `calis.py` (com a versão em `MIN`; sem ela não entra na fila) + este manual.

## Segredos (repo PÚBLICO)
- **Endereço e chave não estão no repo.** Ficam em `/opt/calis-ponte/.env` e, no celular, no "código de conexão" (`endereço|chave`) que o dono cola em Configurações. Fica no aparelho, fora do backup `.json` e do Firestore; o backup automático do Android (ligado no manifest) pode levá-lo para a conta Google do dono.
- `./calis.py codigo` imprime o código: **só se o dono pedir**; nunca em arquivo do repo, commit ou memória. Trocar a chave = mudar `PONTE_TOKEN` no `.env`, `systemctl restart calis-ponte` e colar o código novo.
- **Privacidade:** peso e medidas são dado pessoal: não copie valores para repo, commit ou memória. Testes usam dados fictícios.
- Desligar: "Desconectar" no app e/ou `systemctl disable --now calis-ponte`.

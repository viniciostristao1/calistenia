# Ponte chat → Calis Timer (manual para qualquer IA)

O dono pede em português no chat ("pesei 79,8 hoje", "cintura 88 ontem", "apaga a medição de segunda") e a IA atende por aqui, **na VPS**. Escopo: **medidas do corpo** (peso em kg; cintura, braço, peito e coxa em cm). Treinos, check-in, lembretes e o resto ficam fora (o dono faz no app).
Ele é leigo: linguagem simples, faça o pedido e diga o que ele precisa fazer (quase sempre: **abrir Medidas (régua, na aba Check-in) e tocar no botão ⟳ ao lado do título** (puxar para baixo nem sempre funciona)).

## Como funciona
```
chat (IA) ──calis.py──▶ caixa na VPS ◀──GET /pendentes── app (só quando o dono puxa a folha de Medidas)
                                      ◀──POST /feito ──── resultado de cada comando
chat (IA) ◀─consulta.py── extrato.json ◀──POST /extrato── app (a cada puxada, depois de aplicar)
```
Nada roda sozinho (sem polling, sem envio automático). O chat **não** escreve no celular: só enfileira. O app grava pelo repositório normal de medidas, então sync (Firestore), backup e `treinos.md` seguem como sempre. **Não muda modelo, sync nem contrato da Muse.**

## Passo a passo de um pedido
1. `cd /opt/calis-ponte`
2. **Consulta:** `./consulta.py ultimos 10` / `evolucao peso` / `info` — **diga de quando é a foto** (o que mudou no app depois da última puxada não está nela).
3. **Alteração:** `./calis.py medida add DATA peso=79,8 cintura=88` · `medida edit REF campo=valor` · `medida del REF` (uso completo: `./calis.py` sem argumentos). `REF` = 6 letras que a consulta mostra. Pedido ambíguo (qual medição? que dia?) → pergunte.
4. Diga o que vai mudar e peça para **abrir Medidas e tocar no ⟳**.
5. Depois: `./calis.py resultados` (id impresso no passo 3; `ok` + `msg`). Só então afirme que foi feito.

⚠️ Comando enfileirado é **real** e vale na próxima puxada; não há "desfazer" pela caixa. Não enfileire teste no banco do dono. Medições diferentes convivem no mesmo dia (não deduplica). Campo vazio (`peso=`) apaga o valor; a medição não pode ficar vazia (aí use `del`). Faixas: peso 20–400 kg, medidas 5–300 cm; data não pode ser futura (+1 dia). Repetir comando já aplicado não duplica.

## Peças
- **App** (v0.124.0+): `app/lib/services/ponte.dart` (testes em `app/test/ponte_test.dart`), cartão em Configurações → Dados → "Ponte com o chat" (`features/config/ponte_card.dart`) e puxar-para-baixo na folha de Medidas (`widgets/medidas_bloco.dart`).
- **Servidor** (esta pasta é a fonte; `/opt/calis-ponte/` é a cópia em uso): `servidor.py` (stdlib), serviço systemd `calis-ponte` (`calis-ponte.service`; usuário `calisponte`, 127.0.0.1:8095, MemoryMax 64M), rota `/calis/*` no Caddy (o mesmo Caddy atende outros apps: não mexa nas outras rotas; backup `Caddyfile.bak-20261221-calis-ponte`). Rotas: `GET /saude`, `GET /pendentes`, `POST /feito`, `POST /extrato` (Bearer). Dados em `/var/lib/calis-ponte/`.
- **Mudou o servidor?** edite aqui, `cp ponte/*.py /opt/calis-ponte/`, `systemctl restart calis-ponte`, confira `/saude`. Operação nova = `ponte.dart` + teste + `calis.py` + este manual (app antigo responde "comando desconhecido" e consome o comando).

## Segredos (repo PÚBLICO)
- **Endereço e chave não estão no repo.** Ficam em `/opt/calis-ponte/.env` e, no celular, no "código de conexão" (`endereço|chave`) que o dono cola em Configurações (só no aparelho; fora do backup e da nuvem).
- `./calis.py codigo` imprime o código: **só se o dono pedir**; nunca em arquivo do repo, commit ou memória. Trocar a chave = mudar `PONTE_TOKEN` no `.env`, `systemctl restart calis-ponte` e colar o código novo.
- **Privacidade:** peso e medidas são dado pessoal: não copie valores para repo, commit ou memória. Testes usam dados fictícios.
- Desligar: "Desconectar" no app e/ou `systemctl disable --now calis-ponte`.

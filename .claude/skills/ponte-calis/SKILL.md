---
name: ponte-calis
description: Lança, corrige, apaga ou consulta peso e medidas do corpo (cintura, braço, peito, coxa) do app Calis Timer pelo chat, usando a ponte com a VPS. Usar quando o dono pedir para registrar ou mexer em peso/medidas ("pesei 79,8", "cintura 88 hoje", "apaga a medição de segunda") ou perguntar como o peso evoluiu. Não usar para treinos, check-in, lembretes ou configurações (o dono faz no app), nem para mudar o código da ponte nem o contrato da Muse.
---

# Ponte do Calis Timer — pedidos do dono

Fonte da verdade: `/root/calistenia_app/ponte/LEIA-ME.md` e `AGENTS.md` §6. Se divergir, vale o AGENTS (e conserte esta skill).

**Portão:** comando enfileirado é **real** e vale na próxima puxada; não há "desfazer" pela caixa. Pedido ambíguo (qual medição? que dia?) → perguntar antes. Nunca mostrar o código de conexão/chave sem o dono pedir. Dado pessoal: não copiar valores para repo, commit ou memória.

1. `cd /opt/calis-ponte && ./consulta.py ultimos 10` (ou `evolucao peso`). A foto é da **última puxada**: dizer a data dela.
2. Um comando: `./calis.py medida add DATA peso=79,8 cintura=88` · `medida edit REF campo=valor` · `medida del REF` (uso: `./calis.py` sem argumentos). Alvo de edit/del = a **ref** de 6 letras da consulta.
3. Dizer o que vai mudar e pedir para **abrir Medidas (régua, aba Check-in) e tocar no ⟳ ao lado do título**.
4. Depois: `./calis.py resultados` (o id impresso no passo 2; `ok` + `msg`). Só então dizer "feito".

**Armadilhas:** sem o código de conexão no app nada é aplicado; se o `calis.py` disser ATENÇÃO, o app está velho e o pedido fica guardado até o dono atualizar (avisar, com o link do APK); "hoje" é o dia de Brasília (a VPS está em UTC); ref errada falha sem mexer; campo vazio apaga o valor; medição não pode ficar sem nenhum valor.

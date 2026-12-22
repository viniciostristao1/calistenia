#!/usr/bin/env python3
"""Guarda dos documentos e da ponte do Calis Timer. Só lê; "ok" (saída 0) ou a lista do que falhou (saída 1).

Fica fora de app/ de propósito: mudar este script não dispara o CI. Confere:
 1. AGENTS.md com §0 a §8; CLAUDE.md com até 15 linhas; diário com até 15 entradas.
 2. Versão do AGENTS §7 = app/pubspec.yaml = kVersao.
 3. Links e caminhos citados nos documentos vivos e nas skills existem.
 4. Cada skill: name = pasta, "Não usar" na description, até 700 caracteres, na tabela do §0 e no CLAUDE.md.
 5. Todo comando do calis.py e do consulta.py está no ponte/LEIA-ME.md, e o app conhece toda op do calis.py.
 6. /opt/calis-ponte igual a ponte/ (só na VPS).
 7. O repo é público: nada com cara de segredo, e o endereço e a chave da ponte (lidos do .env da VPS, nunca
    impressos) não aparecem em nenhum arquivo do git.

Uso: python3 tools/guarda_docs.py [raiz]"""
import os
import re
import subprocess
import sys

RAIZ = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OPT = '/opt/calis-ponte'
VIVOS = ['AGENTS.md', 'CLAUDE.md', 'README.md', 'PROTOCOLO_VPS.md', 'OPERACAO.md', 'CONTRATO_MUSE.md', 'PENDENCIAS.md',
         'DECISOES.md', 'FIREBASE.md', 'LAYOUT_CRONOMETRO.md', 'ANIMACOES.md', 'ponte/LEIA-ME.md']
HISTORIA = ['APRENDIZADOS.md', 'ATUALIZACOES.md']
# Segredos e gerados: existem na VPS ou no CI, não no git.
IGNORADOS = re.compile(r'key\.properties|\.jks|google-services|firebase_options|app/build')
erros = []


def ler(rel):
    with open(os.path.join(RAIZ, rel), encoding='utf-8') as f:
        return f.read()


def existe(rel):
    return os.path.exists(os.path.join(RAIZ, rel))


def arquivos(pasta, *fins):
    return sorted(os.path.relpath(os.path.join(p, a), RAIZ)
                  for p, _, nomes in os.walk(os.path.join(RAIZ, pasta)) for a in nomes if a.endswith(fins))


agents, claude, manual = ler('AGENTS.md'), ler('CLAUDE.md'), ler('ponte/LEIA-ME.md')
skills = sorted(d for d in os.listdir(os.path.join(RAIZ, '.claude/skills')) if existe(f'.claude/skills/{d}/SKILL.md'))
SKILL_MDS = [f'.claude/skills/{s}/SKILL.md' for s in skills]
secoes = dict(re.findall(r'^## (\d)\.(.*?)(?=^## |\Z)', agents, re.M | re.S))

# 1. Estrutura
for n in '012345678':
    if n not in secoes:
        erros.append(f'AGENTS.md: falta a seção "## {n}."')
if len(claude.splitlines()) > 15:
    erros.append('CLAUDE.md: mais de 15 linhas (ele entra em toda conversa)')
if len(re.findall(r'^## ', ler('APRENDIZADOS.md'), re.M)) > 15:
    erros.append('APRENDIZADOS.md: mais de 15 entradas; mover as mais velhas para _arquivo/')

# 2. Versão
v7 = re.search(r'Versão publicada:\*\* v([\d.]+ \(\+\d+\))', secoes.get('7', ''))
vp = re.search(r'^version:\s*(\S+)', ler('app/pubspec.yaml'), re.M)
vk = re.search(r"kVersao\s*=\s*'([^']+)'", ler('app/lib/util/versao.dart'))
if not (v7 and vp and vk):
    erros.append('versão: não achei no AGENTS §7, no pubspec ou no versao.dart')
elif not (v7[1].replace(' (', '').rstrip(')') == vp[1] and vp[1].split('+')[0] == vk[1]):
    erros.append(f'versão: AGENTS §7 {v7[1]}, pubspec {vp[1]}, kVersao {vk[1]}')

# 3. Links e caminhos (nos diários, só os links: a história pode citar o que já saiu)
for rel in VIVOS + HISTORIA + SKILL_MDS:
    t, base = ler(rel), os.path.dirname(rel)
    for alvo in re.findall(r'\]\(([^)\s#]+)', t):
        if not alvo.startswith(('http', 'mailto:')) and not existe(os.path.join(base, alvo)):
            erros.append(f'{rel}: link quebrado ({alvo})')
    if rel in HISTORIA:
        continue
    for cam in re.findall(r'`((?:app|tools|store|_arquivo|\.github|\.claude|ponte)/[\w./-]+)`', t):
        if not existe(cam) and not IGNORADOS.search(cam):
            erros.append(f'{rel}: caminho inexistente ({cam})')

# 4. Skills
for s, rel in zip(skills, SKILL_MDS):
    t = ler(rel)
    nome = re.search(r'^name:\s*(.+)$', t, re.M)
    desc = re.search(r'^description:\s*(.+)$', t, re.M)
    if not nome or nome[1].strip() != s:
        erros.append(f'{rel}: name diferente da pasta')
    if not desc or 'Não usar' not in desc[1] or len(desc[1]) > 700:
        erros.append(f'{rel}: description sem "Não usar" ou com mais de 700 caracteres')
    if rel not in secoes.get('0', ''):
        erros.append(f'{rel}: fora da tabela de skills do AGENTS §0')
    if f'`{s}`' not in claude:
        erros.append(f'{rel}: não citada no CLAUDE.md')
    if re.search(r'\$[0-9]', t):
        erros.append(f'{rel}: cifrão seguido de número vira argumento da skill')

# 5. Comandos da ponte
calis, consulta = ler('ponte/calis.py'), ler('ponte/consulta.py')
for arq, fonte in (('calis.py', calis), ('consulta.py', consulta)):
    for c in sorted(set(re.findall(r'^  ' + arq.replace('.', r'\.') + r' (\w+)', fonte, re.M))):
        if not re.search(r'(?<![\w-])' + c + r'(?![\w-])', manual):
            erros.append(f'ponte/LEIA-ME.md: não cita o comando "{c}" do {arq}')
dart = ''.join(ler(r) for r in arquivos('app/lib', '.dart'))
for op in re.findall(r"'(med_\w+)': '\d", calis):
    if f"'{op}'" not in dart:
        erros.append(f'ponte/calis.py: op "{op}" que o app não conhece')

# 6. Cópia em uso
if os.path.isdir(OPT):
    for arq in ('servidor.py', 'calis.py', 'consulta.py'):
        with open(os.path.join(OPT, arq), encoding='utf-8') as f:
            if f.read() != ler('ponte/' + arq):
                erros.append(f'{OPT}/{arq} diferente de ponte/{arq} (copiar; servidor.py pede restart)')

# 7. Repo público
SEGREDO = re.compile(r'ghp_[A-Za-z0-9]{20,}|github_pat_\w{20,}|sk-[\w-]{20,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY-----|oc_sk_\w{8,}')
proibidos = []
try:
    with open(os.path.join(OPT, '.env'), encoding='utf-8') as f:
        env = dict(x.strip().split('=', 1) for x in f if '=' in x)
    proibidos = [env.get('PONTE_TOKEN', ''), re.sub(r'^https?://([^/]+).*', r'\1', env.get('PONTE_URL', ''))]
except OSError:
    pass  # fora da VPS, ou sem permissão: só a checagem por formato
lista = subprocess.run(['git', '-C', RAIZ, 'ls-files', '-co', '--exclude-standard'], capture_output=True, text=True).stdout
for rel in lista.splitlines():
    if not rel.endswith(('.md', '.dart', '.py', '.yml', '.html', '.xml', '.kts', '.service', '.rules', '.json', '.yaml')) or not existe(rel):
        continue
    t = ler(rel)
    if SEGREDO.search(t) or any(len(x) > 5 and x in t for x in proibidos):
        erros.append(f'{rel}: chave, endereço da ponte ou texto com cara de segredo; tirar antes do commit')

for e in erros:
    print('ERRO:', e)
print(f'{len(erros)} problema(s).' if erros else 'ok')
sys.exit(1 if erros else 0)

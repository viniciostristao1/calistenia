#!/usr/bin/env python3
"""Consulta (só leitura) à foto das medidas que o app mandou na última puxada. Diga sempre DE QUANDO é a foto.
  consulta.py info
  consulta.py ultimos [N]      (medições, com a REF para editar/apagar)
  consulta.py evolucao [peso|cintura|braco|peito|coxa]   (primeira, última e variação)"""
import json, os, sys, time
os.environ['TZ'] = 'America/Sao_Paulo'; time.tzset()  # a VPS está em UTC
X = os.environ.get('PONTE_EXTRATO', '/var/lib/calis-ponte/extrato.json')
try: d = json.load(open(X))
except Exception: sys.exit('ainda não há foto: peça ao dono para puxar a tela de Medidas do app para baixo')
quando = time.strftime('%d/%m/%Y %H:%M', time.localtime(d.get('atualizado', 0)))
M = sorted(d['medidas'], key=lambda x: x['data'])
CAMPOS = ['peso', 'cintura', 'braco', 'peito', 'coxa']
UN = {'peso': 'kg'}


def br(x): return '—' if x is None else f'{x:.2f}'.rstrip('0').rstrip('.').replace('.', ',')


a = sys.argv[1:] or ['info']
if a[0] == 'info':
    print(f"foto de {quando}; {len(M)} medições" + (f"; de {M[0]['data'][:10]} a {M[-1]['data'][:10]}" if M else ''))
elif a[0] == 'ultimos':
    n = int(a[1]) if len(a) > 1 and a[1].isdigit() else 10
    for x in reversed(M[-n:]):
        partes = [f"{c} {br(x.get(c))} {UN.get(c, 'cm')}" for c in CAMPOS if x.get(c) is not None]
        print(f"{x['data'][:10]} ref {x['ref']}: " + ', '.join(partes))
elif a[0] == 'evolucao':
    c = a[1] if len(a) > 1 else 'peso'
    if c not in CAMPOS: sys.exit('use: ' + ' '.join(CAMPOS))
    v = [x for x in M if x.get(c) is not None]
    if len(v) < 1: print('sem valores')
    else:
        p, u = v[0], v[-1]
        print(f"{c}: {br(p[c])} em {p['data'][:10]} → {br(u[c])} em {u['data'][:10]} (variação {br(u[c] - p[c])} {UN.get(c, 'cm')}; {len(v)} medições)")
else: sys.exit(__doc__)
print(f'(foto de {quando})')

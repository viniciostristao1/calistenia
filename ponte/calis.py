#!/usr/bin/env python3
"""CLI local da ponte do Calis Timer (usado pelo Claude no chat). Datas AAAA-MM-DD; números 72,5 ou 72.5.
REF = referência de 6 letras do extrato (consulta.py ultimos) ou o id inteiro. Campo vazio ("peso=") apaga o valor.

  calis.py medida add DATA [peso=kg] [cintura=cm] [braco=cm] [peito=cm] [coxa=cm]
  calis.py medida edit REF campo=valor ...   (campos: data peso cintura braco peito coxa)
  calis.py medida del REF
  calis.py list | resultados | versao   (versao = a do app na última puxada)
  calis.py codigo     (imprime o código de conexão que o dono cola no app: SEGREDO, só se ele pedir)"""
import fcntl, json, os, shutil, sys, time, uuid
E = os.environ.get('PONTE_ESTADO', '/var/lib/calis-ponte/estado.json')


# Primeira versão do app que conhece cada op. Op nova sem linha aqui não entra na fila.
MIN = {'med_add': '0.124.0', 'med_edit': '0.124.0', 'med_del': '0.124.0'}


def trava(fn):
    with open(E + '.lock', 'a') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        try: est = json.load(open(E))
        except Exception: est = {}
        est.setdefault('cmds', []); est.setdefault('resultados', [])
        r = fn(est)
        json.dump(est, open(E + '.tmp', 'w'), ensure_ascii=False)
        os.replace(E + '.tmp', E); os.chmod(E, 0o640)
        try: shutil.chown(E, 'calisponte', 'calisponte')
        except Exception: pass
        return r


CAMPOS = {'data', 'peso', 'cintura', 'braco', 'peito', 'coxa'}
ALIAS = {'braço': 'braco'}


def valor(k, v):
    if v == '' or k == 'data': return v
    try: return float(v.replace(',', '.'))
    except ValueError: sys.exit(f'{k}: número inválido "{v}"')


def kv(lista):
    out = {}
    for x in lista:
        k, _, v = x.partition('=')
        k = ALIAS.get(k, k)
        if k not in CAMPOS: sys.exit(f'campo desconhecido "{k}" (use: {", ".join(sorted(CAMPOS))})')
        out[k] = valor(k, v)
    return out


a = sys.argv[1:]
if not a: sys.exit(__doc__)
if a[0] == 'codigo':
    env = dict(l.strip().split('=', 1) for l in open('/opt/calis-ponte/.env') if '=' in l)
    print(f"{env['PONTE_URL']}|{env['PONTE_TOKEN']}"); sys.exit()
if a[0] == 'versao':
    p = trava(lambda e: e.get('app')) or {}
    if not p: sys.exit('o app ainda não puxou desde que o servidor passou a anotar a versão')
    print(f"app v{p['versao']}" if p['versao'] else 'app sem informar a versão (v0.124.1 ou anterior)'); sys.exit()
if a[0] in ('list', 'resultados'):
    est = trava(lambda e: json.loads(json.dumps(e)))
    print(json.dumps(est['cmds' if a[0] == 'list' else 'resultados'], ensure_ascii=False, indent=1)); sys.exit()
if len(a) < 3 or a[0] != 'medida' or a[1] not in ('add', 'edit', 'del'): sys.exit(__doc__)
acao = a[1]
op = f'med_{acao}'
if acao == 'add':
    cmd = {'op': op, 'data': a[2], **kv(a[3:])}
elif acao == 'edit':
    novo = kv(a[3:])
    if not novo: sys.exit('faltou campo=valor')
    cmd = {'op': op, 'alvo': a[2], 'novo': novo}
else:
    cmd = {'op': op, 'alvo': a[2]}
if op not in MIN: sys.exit(f'op {op} sem versão mínima: acrescente em MIN (calis.py)')
cmd.update(id=uuid.uuid4().hex[:12], criado=time.time(), min=MIN[op])
if len(trava(lambda e: e['cmds'])) >= 200: sys.exit('caixa cheia')
trava(lambda e: e['cmds'].append(cmd))
print('na caixa:', cmd['id'])
app = trava(lambda e: (e.get('app') or {}).get('versao', ''))
if app and tuple(map(int, app.split('.')[:3])) < tuple(map(int, MIN[op].split('.'))):
    print(f'ATENÇÃO: o celular estava na v{app} na última puxada e este pedido precisa da v{MIN[op]}. Fica guardado até o dono atualizar.')

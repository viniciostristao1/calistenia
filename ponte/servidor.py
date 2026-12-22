"""Caixa de comandos do Calis Timer (ponte chat -> app). Só stdlib.
O app consulta (GET /pendentes), confirma (POST /feito) e envia a foto dos dados (POST /extrato).
Quem coloca comandos na caixa é o CLI local (calis.py), nunca a internet.
Limites: <=200 comandos, <=100 resultados, corpo <=64 KB, extrato <=2 MB (nada cresce sem fim).
Configuração só por ambiente: PONTE_TOKEN (chave), PONTE_ESTADO, PONTE_EXTRATO, PONTE_PORTA."""
import fcntl, hmac, json, os, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ESTADO = os.environ.get('PONTE_ESTADO', '/var/lib/calis-ponte/estado.json')
EXTRATO = os.environ.get('PONTE_EXTRATO', '/var/lib/calis-ponte/extrato.json')
TOKEN = os.environ.get('PONTE_TOKEN', '')
MAX_CMDS, MAX_RES, MAX_BODY, MAX_EXTRATO = 200, 100, 64 * 1024, 2 * 1024 * 1024
TTL = 30 * 86400
# App até a v0.124.1 não diz a versão, e essa já conhecia todos os comandos de então.
VERSAO_SEM_CABECALHO = '0.124.1'


def versao(s):
    try:
        return tuple(int(x) for x in str(s).split('.')[:3])
    except ValueError:
        return (0,)


def liberar(e, app):
    """Entrega na ordem até o primeiro comando que o app não conhece. Ele e os seguintes ficam
    na caixa, porque um pedido posterior pode depender dele."""
    e['app'] = {'versao': app or '', 'quando': time.time()}
    v = versao(app or VERSAO_SEM_CABECALHO)
    cmds = e['cmds']
    n = next((i for i, c in enumerate(cmds) if versao(c.get('min', '0')) > v), len(cmds))
    presos = cmds[n:]
    precisa = max((str(c.get('min', '0')) for c in presos), key=versao, default='')
    return {'cmds': cmds[:n], 'retidos': len(presos), 'precisa': precisa}


def com_trava(fn):
    with open(ESTADO + '.lock', 'a') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        try:
            try:
                est = json.load(open(ESTADO))
            except Exception:
                est = {}
            est.setdefault('cmds', []); est.setdefault('resultados', [])
            agora = time.time()
            est['cmds'] = [c for c in est['cmds'] if agora - c.get('criado', agora) < TTL][-MAX_CMDS:]
            r = fn(est)
            tmp = ESTADO + '.tmp'
            json.dump(est, open(tmp, 'w'), ensure_ascii=False)
            os.replace(tmp, ESTADO)
            return r
        finally:
            fcntl.flock(lk, fcntl.LOCK_UN)


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _json(self, code, obj):
        b = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def _ler_corpo(self, limite):
        """Content-Length OU chunked (o HttpClient do Dart manda chunked)."""
        if 'chunked' in self.headers.get('Transfer-Encoding', '').lower():
            out = b''
            while True:
                n = int(self.rfile.readline().split(b';')[0].strip() or b'0', 16)
                if n == 0:
                    self.rfile.readline()
                    return out
                if len(out) + n > limite:
                    raise ValueError
                out += self.rfile.read(n)
                self.rfile.readline()
        n = int(self.headers.get('Content-Length', '0') or 0)
        if n > limite:
            raise ValueError
        return self.rfile.read(n)

    def _auth(self):
        return bool(TOKEN) and hmac.compare_digest(self.headers.get('Authorization', ''), 'Bearer ' + TOKEN)

    def do_GET(self):
        if self.path == '/saude':
            return self._json(200, {'ok': True})
        if not self._auth():
            return self._json(401, {'erro': 'sem permissão'})
        if self.path == '/pendentes':
            app = self.headers.get('X-App-Versao', '')[:20]
            return self._json(200, com_trava(lambda e: liberar(e, app)))
        self._json(404, {'erro': 'não existe'})

    def do_POST(self):
        if not self._auth():
            return self._json(401, {'erro': 'sem permissão'})
        if self.path == '/extrato':  # foto das medidas (dado pessoal; fica só na VPS)
            try:
                corpo = json.loads(self._ler_corpo(MAX_EXTRATO) or b'{}')
                assert isinstance(corpo.get('medidas'), list)
            except ValueError:
                return self._json(413, {'erro': 'grande demais'})
            except Exception:
                return self._json(400, {'erro': 'json inválido'})
            corpo['atualizado'] = time.time()
            tmp = EXTRATO + '.tmp'
            json.dump(corpo, open(tmp, 'w'), ensure_ascii=False)
            os.replace(tmp, EXTRATO)
            return self._json(200, {'ok': True})
        if self.path != '/feito':
            return self._json(404, {'erro': 'não existe'})
        try:
            corpo = json.loads(self._ler_corpo(MAX_BODY) or b'{}')
        except ValueError:
            return self._json(413, {'erro': 'grande demais'})
        except Exception:
            return self._json(400, {'erro': 'json inválido'})
        res = [r for r in corpo.get('resultados', []) if isinstance(r, dict) and 'id' in r][:MAX_CMDS]

        def f(e):
            ids = {str(r['id']) for r in res}
            e['cmds'] = [c for c in e['cmds'] if str(c['id']) not in ids]
            for r in res:
                e['resultados'].append({'id': str(r['id']), 'ok': bool(r.get('ok')),
                                        'msg': str(r.get('msg', ''))[:300], 'quando': time.time()})
            e['resultados'] = e['resultados'][-MAX_RES:]
        com_trava(f)
        self._json(200, {'ok': True})


if __name__ == '__main__':
    ThreadingHTTPServer(('127.0.0.1', int(os.environ.get('PONTE_PORTA', '8095'))), H).serve_forever()

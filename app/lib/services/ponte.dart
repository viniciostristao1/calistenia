/// Ponte chat → Calis Timer: o Claude deixa comandos numa caixa na VPS; o app os
/// busca SÓ quando o usuário puxa a folha de Medidas para baixo (nada roda sozinho),
/// aplica nas MEDIDAS do corpo (peso e circunferências) pelo próprio repositório
/// (por isso o sync e o backup seguem normais) e confirma. Sobe também uma foto das
/// medidas para o chat consultar.
///
/// Escopo: SÓ medidas. Não muda modelo, sync nem o formato do treinos.md (contrato da Muse).
/// O endereço e a chave NÃO estão no código (repo público): o dono cola um "código de
/// conexão" `https://…|chave` em Configurações; fica só no aparelho (`ponte_codigo_v1`,
/// fora do backup e da nuvem). Manual: `ponte/LEIA-ME.md`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/medida.dart';
import '../util/versao.dart';
import 'drive_resumo_service.dart' show chaveDriveResumoMedidasPendente;
import 'medidas_repository.dart';

const _codigoKey = 'ponte_codigo_v1';
const _aplicadosKey = 'ponte_aplicados_v1';

typedef Resultado = ({bool ok, String msg});

/// Referência curta de um item (o fim do id: a parte aleatória, que difere).
String refDe(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

DateTime? _data(String s, DateTime hoje) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return null;
  final p = s.split('-').map(int.parse).toList();
  final d = DateTime(p[0], p[1], p[2]);
  if (d.year != p[0] || d.month != p[1] || d.day != p[2]) return null;
  if (d.isAfter(hoje.add(const Duration(days: 1)))) return null;
  return d;
}

/// Número opcional: ausente/''/null = sem valor; texto inválido = erro.
({bool erro, double? v}) _num(Object? x) {
  if (x == null) return (erro: false, v: null);
  if (x is num) return (erro: false, v: x.toDouble());
  final t = '$x'.trim();
  if (t.isEmpty) return (erro: false, v: null);
  final n = double.tryParse(t.replaceAll(',', '.'));
  return n == null ? (erro: true, v: null) : (erro: false, v: n);
}

const _campos = ['peso', 'cintura', 'braco', 'peito', 'coxa'];

/// Faixas aceitas (erro de digitação não entra): peso em kg, medidas em cm.
String? _validar(Map<String, double?> v) {
  for (final e in v.entries) {
    final x = e.value;
    if (x == null) continue;
    if (e.key == 'peso') {
      if (x < 20 || x > 400) return 'peso fora do normal (20 a 400 kg)';
    } else if (x < 5 || x > 300) {
      return '${e.key} fora do normal (5 a 300 cm)';
    }
  }
  return null;
}

String _nv(double? v) {
  if (v == null) return '—';
  var s = v.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  if (s.endsWith('0')) s = s.substring(0, s.length - 2);
  return s.replaceAll('.', ',');
}

String _dtxt(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String _resumo(Medida m) => [
      for (final c in _campos)
        if (m.valorDe(MetricaCorporal.values.byName(c)) != null)
          '$c ${_nv(m.valorDe(MetricaCorporal.values.byName(c)))}',
    ].join(', ');

Medida _montar(String id, DateTime data, Map<String, double?> v) => Medida(
      id: id,
      data: data,
      peso: v['peso'],
      cintura: v['cintura'],
      braco: v['braco'],
      peito: v['peito'],
      coxa: v['coxa'],
    );

/// Aplica UM comando em [medidas] (muta a lista). Nunca lança: devolve ok/msg.
Resultado aplicarComandoCalis(List<Medida> medidas, Map<String, dynamic> cmd, {DateTime? hoje}) {
  final agora = hoje ?? DateTime.now();
  final op = '${cmd['op']}';
  try {
    switch (op) {
      case 'med_add':
        return _add(medidas, cmd, agora);
      case 'med_edit':
        return _edit(medidas, cmd, agora);
      case 'med_del':
        return _del(medidas, cmd);
    }
  } catch (e) {
    return (ok: false, msg: 'não consegui aplicar: $e');
  }
  return (ok: false, msg: 'comando desconhecido "$op"');
}

Resultado _add(List<Medida> medidas, Map<String, dynamic> c, DateTime hoje) {
  final data = _data('${c['data'] ?? ''}', hoje);
  if (data == null) return (ok: false, msg: 'data inválida "${c['data']}"');
  final v = <String, double?>{};
  for (final k in _campos) {
    final x = _num(c[k]);
    if (x.erro) return (ok: false, msg: 'número inválido em $k');
    v[k] = x.v;
  }
  if (v.values.every((x) => x == null)) return (ok: false, msg: 'medição sem nenhum valor');
  final e = _validar(v);
  if (e != null) return (ok: false, msg: e);
  final id = 'ponte-${c['id']}';
  if (medidas.any((m) => m.id == id)) return (ok: true, msg: 'já estava lançada');
  medidas.add(_montar(id, data, v));
  return (ok: true, msg: 'medição lançada (ref ${refDe(id)}): ${_dtxt(data)}, ${_resumo(medidas.last)}');
}

({Medida? m, String? erro}) _achar(List<Medida> medidas, Object? q) {
  final r = '${q ?? ''}'.trim();
  if (r.length < 4) return (m: null, erro: 'diga o id ou a referência da medição (ver o extrato)');
  final exato = medidas.where((m) => m.id == r).toList();
  final achados = exato.isNotEmpty ? exato : medidas.where((m) => m.id.endsWith(r)).toList();
  if (achados.length == 1) return (m: achados.first, erro: null);
  return (m: null, erro: achados.isEmpty ? 'medição "$r" não existe' : 'mais de uma medição com "$r"');
}

Resultado _edit(List<Medida> medidas, Map<String, dynamic> c, DateTime hoje) {
  final r = _achar(medidas, c['alvo']);
  if (r.erro != null) return (ok: false, msg: r.erro!);
  final a = r.m!;
  final n = c['novo'];
  if (n is! Map || n.isEmpty) return (ok: false, msg: 'edição sem campos novos');
  final fora = n.keys.where((k) => k != 'data' && !_campos.contains(k)).toList();
  if (fora.isNotEmpty) return (ok: false, msg: 'campo desconhecido: ${fora.join(', ')}');
  var data = a.data;
  if (n.containsKey('data')) {
    final x = _data('${n['data']}', hoje);
    if (x == null) return (ok: false, msg: 'data inválida "${n['data']}"');
    data = x;
  }
  final v = <String, double?>{
    for (final k in _campos) k: a.valorDe(MetricaCorporal.values.byName(k)),
  };
  for (final k in _campos) {
    if (!n.containsKey(k)) continue;
    final x = _num(n[k]);
    if (x.erro) return (ok: false, msg: 'número inválido em $k');
    v[k] = x.v; // '' apaga o valor
  }
  if (v.values.every((x) => x == null)) {
    return (ok: false, msg: 'a medição ficaria vazia; para tirar, use apagar');
  }
  final e = _validar(v);
  if (e != null) return (ok: false, msg: e);
  final novo = _montar(a.id, data, v);
  medidas[medidas.indexWhere((m) => m.id == a.id)] = novo;
  return (ok: true, msg: 'medição ${refDe(a.id)} editada: ${_dtxt(data)}, ${_resumo(novo)}');
}

Resultado _del(List<Medida> medidas, Map<String, dynamic> c) {
  final r = _achar(medidas, c['alvo']);
  if (r.erro != null) return (ok: false, msg: r.erro!);
  final a = r.m!;
  medidas.removeWhere((m) => m.id == a.id);
  return (ok: true, msg: 'medição ${refDe(a.id)} apagada: ${_dtxt(a.data)}, ${_resumo(a)}');
}

// ───────────────────────────── rede ─────────────────────────────

/// Código de conexão `https://endereço|chave`; null se não houver ou estiver malformado.
({String url, String token})? lerCodigo(String? codigo) {
  if (codigo == null) return null;
  final i = codigo.indexOf('|');
  if (i <= 0) return null;
  final url = codigo.substring(0, i).trim().replaceAll(RegExp(r'/+$'), '');
  final token = codigo.substring(i + 1).trim();
  if (!url.startsWith('https://') || token.isEmpty) return null;
  return (url: url, token: token);
}

Future<String?> carregarCodigo() async => (await SharedPreferences.getInstance()).getString(_codigoKey);

Future<void> salvarCodigo(String c) async {
  final p = await SharedPreferences.getInstance();
  if (c.trim().isEmpty) {
    await p.remove(_codigoKey);
  } else {
    await p.setString(_codigoKey, c.trim());
  }
}

Future<Map<String, dynamic>> _http(String metodo, ({String url, String token}) cx, String caminho, [Object? corpo]) async {
  final cli = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final uri = Uri.parse('${cx.url}$caminho');
    final req = await (metodo == 'GET' ? cli.getUrl(uri) : cli.postUrl(uri)).timeout(const Duration(seconds: 10));
    req.headers.set('Authorization', 'Bearer ${cx.token}');
    req.headers.set('X-App-Versao', kVersao); // o servidor segura comando que esta versão não conhece
    if (corpo != null) {
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(corpo)));
    }
    final resp = await req.close().timeout(const Duration(seconds: 15));
    final txt = await resp.transform(utf8.decoder).join();
    if (resp.statusCode == 401) throw const HttpException('chave recusada');
    if (resp.statusCode != 200) throw HttpException('servidor respondeu ${resp.statusCode}');
    return jsonDecode(txt) as Map<String, dynamic>;
  } finally {
    cli.close(force: true);
  }
}

/// Foto para o chat consultar: as medições (data em AAAA-MM-DD).
Map<String, dynamic> fotoParaChat(List<Medida> medidas) => {
      'medidas': [
        for (final m in medidas)
          {
            'id': m.id,
            'ref': refDe(m.id),
            'data': '${m.data.year.toString().padLeft(4, '0')}-${m.data.month.toString().padLeft(2, '0')}-${m.data.day.toString().padLeft(2, '0')}',
            'peso': m.peso,
            'cintura': m.cintura,
            'braco': m.braco,
            'peito': m.peito,
            'coxa': m.coxa,
          },
      ],
    };

/// Grava no app só o que mudou (pelo repositório: sync e backup acompanham).
Future<void> _gravarDiff(List<Medida> antes, List<Medida> depois, MedidasNotifier n) async {
  final velho = {for (final m in antes) m.id: jsonEncode(m.toJson())};
  final ids = <String>{};
  for (final m in depois) {
    ids.add(m.id);
    if (velho[m.id] != jsonEncode(m.toJson())) await n.salvar(m);
  }
  for (final id in velho.keys) {
    if (!ids.contains(id)) await n.remover(id);
  }
}

/// Pedidos que o servidor segurou porque pedem um app mais novo; null = nenhum.
String? avisoRetidos(Map<String, dynamic> r) {
  final n = r['retidos'];
  if (n is! int || n <= 0) return null;
  return '$n ${n == 1 ? 'pedido do chat espera' : 'pedidos do chat esperam'} a versão ${r['precisa'] ?? 'nova'} do app: atualize e tente de novo.';
}

/// Busca e aplica os comandos pendentes. Devolve o texto para o usuário, ou null
/// se não há código de conexão (aí o puxar-para-baixo não faz nada).
Future<String?> sincronizarPonte(WidgetRef ref) async {
  final cx = lerCodigo(await carregarCodigo());
  if (cx == null) return null;
  try {
    final orig = await ref.read(medidasProvider.future);
    final medidas = List<Medida>.of(orig);
    final r = await _http('GET', cx, '/pendentes');
    final cmds = (r['cmds'] as List? ?? const []).cast<Map<String, dynamic>>();
    final retidos = avisoRetidos(r);
    var feitos = 0, falhas = 0;
    if (cmds.isNotEmpty) {
      final p = await SharedPreferences.getInstance();
      final aplicados = (p.getStringList(_aplicadosKey) ?? <String>[]).toList();
      final resultados = <Map<String, dynamic>>[];
      for (final c in cmds) {
        final id = '${c['id']}';
        if (aplicados.contains(id)) {
          resultados.add({'id': id, 'ok': true, 'msg': 'já aplicado antes'});
          continue;
        }
        final res = aplicarComandoCalis(medidas, c);
        res.ok ? feitos++ : falhas++;
        aplicados.add(id);
        resultados.add({'id': id, 'ok': res.ok, 'msg': res.msg});
      }
      await _gravarDiff(orig, medidas, ref.read(medidasProvider.notifier));
      // A tabela de medidas do treinos.md tem de ser refeita. Quem chama envia na
      // hora; se não der (folha fechada, sem rede), a home reenvia ao abrir o app.
      if (feitos > 0) await p.setBool(chaveDriveResumoMedidasPendente, true);
      await p.setStringList(_aplicadosKey, aplicados.length > 300 ? aplicados.sublist(aplicados.length - 300) : aplicados);
      await _http('POST', cx, '/feito', {'resultados': resultados});
    }
    await _http('POST', cx, '/extrato', fotoParaChat(medidas));
    if (cmds.isEmpty) return retidos ?? 'Nada novo do chat.';
    final msg = falhas == 0
        ? 'Chat: $feitos alteração(ões) aplicada(s).'
        : 'Chat: $feitos aplicada(s), $falhas não deu(ram) certo (o chat explica).';
    return retidos == null ? msg : '$msg $retidos';
  } on SocketException {
    return 'Sem conexão com a ponte. Tente de novo com internet.';
  } on HttpException catch (e) {
    return 'Ponte: ${e.message}';
  } catch (_) {
    return 'Não consegui falar com a ponte.';
  }
}

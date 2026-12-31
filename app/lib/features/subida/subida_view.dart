import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/subida_repository.dart';
import '../../theme/app_colors.dart';
import '../../util/cards_catalog.dart';
import '../../util/subida.dart';
import '../../widgets/fundo_tela.dart';
import '../cards/revelar_card.dart';
import 'cartao_bau.dart';

const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// Mostra o que saiu de uma porta: o card vira, ou a caixa das moedas.
Future<void> mostrarPorta(BuildContext context, (int, String) porta) {
  final (n, saiu) = porta;
  return showDialog<void>(
    context: context,
    builder: (ctx) => cardPorId(saiu) != null
        ? RevelarCardDialog(id: saiu, titulo: 'Porta $n aberta!')
        : AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text('Porta $n aberta!'),
            content: Text(
              'Você já tem todos os cards. Desta vez saíram '
              '\$$kMoedasPorPorta em moedas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Legal!'),
              ),
            ],
          ),
  );
}

/// Primeira vista da Progressão: quantos degraus já subiu, de onde veio e as portas.
/// A escadaria fica no fundo da aba (`ProgressaoScreen`), levantada em [painel].
class SubidaView extends ConsumerWidget {
  const SubidaView({super.key});

  /// Altura do cartão das portas com as margens: a cena sobe isto.
  static const painel = 172.0;

  /// Em tela baixa a escada passa atrás do número: some a etiqueta da porta e o texto
  /// ganha um véu.
  static bool telaBaixa(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 720;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(subidaProvider);
    if (s == null) return const Center(child: CircularProgressIndicator());
    final d = s.desde;
    final baixa = telaBaixa(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: baixa
                    ? const EdgeInsets.fromLTRB(10, 10, 10, 16)
                    : const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: _Veu(
                  ligado: baixa,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.degraus}',
                        style: TextStyle(
                          fontFamily: AppColors.fonteTitulo,
                          fontSize: 84,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.degraus == 0
                            ? 'O primeiro degrau é hoje'
                            : '${s.degraus == 1 ? 'degrau' : 'degraus'}, '
                                  'um por dia praticado',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d == null
                            ? 'Treino completo ou leve, tanto faz.'
                            : 'Desde ${d.day} de ${_meses[d.month - 1]}'
                                  '${d.year == DateTime.now().year ? '' : ' de ${d.year}'}. '
                                  'Só sobe.',
                        style: TextStyle(fontSize: 14.5, color: AppColors.dim),
                      ),
                    ],
                  ),
                ),
              ),
              _Portas(subida: s),
            ],
          ),
        ),
      ),
    );
  }
}

class _Veu extends StatelessWidget {
  const _Veu({required this.ligado, required this.child});

  final bool ligado;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ligado ? SobreDesenho(child: child) : child;
}

/// As portas: a próxima, as que esperam para abrir e o que saiu das já abertas.
class _Portas extends ConsumerWidget {
  const _Portas({required this.subida});

  final Subida subida;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = subida;
    final saiu = ref.watch(premiosSubidaProvider).value?.portas ?? const [];
    final esperando = s.portasAbertas - saiu.length;
    final faltam = s.diasParaPorta;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 0, 14),
        decoration: BoxDecoration(
          color: AppColors.cartao,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Suas portas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    esperando > 0
                        ? '$esperando para abrir'
                        : 'uma a cada $kDegrausPorPorta degraus',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: esperando > 0
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: esperando > 0 ? context.accent : AppColors.dim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 16),
                children: [
                  for (var n = saiu.length + 1; n <= s.portasAbertas; n++)
                    _Vaga(
                      dica: 'Abrir a porta $n',
                      cheia: true,
                      onTap: n == saiu.length + 1
                          ? () => _abrir(context, ref)
                          : () => _avisar(
                              context,
                              'Abra a porta ${saiu.length + 1} primeiro.',
                            ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.door_front_door_rounded,
                            size: 34,
                            color: context.onAccent,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Abrir',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: context.onAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  _Vaga(
                    dica:
                        'Porta ${s.proximaPorta}: '
                        '${faltam == 1 ? 'falta' : 'faltam'} '
                        '${diasTxt(faltam)}',
                    onTap: () => _avisar(
                      context,
                      '${faltam == 1 ? 'Falta' : 'Faltam'} ${diasTxt(faltam)} '
                      'para a porta ${s.proximaPorta}. Lá tem um card novo.',
                    ),
                    child: Center(
                      child: Text(
                        '${s.proximaPorta}',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dim,
                        ),
                      ),
                    ),
                  ),
                  for (var n = saiu.length; n >= 1; n--)
                    _Aberta(numero: n, saiu: saiu[n - 1]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _avisar(BuildContext context, String texto) =>
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _abrir(BuildContext context, WidgetRef ref) async {
    final porta = await ref
        .read(premiosSubidaProvider.notifier)
        .abrirPorta(subida);
    if (porta != null && context.mounted) await mostrarPorta(context, porta);
  }
}

/// Lugar de uma porta ainda fechada: cheio = pronta para abrir.
class _Vaga extends StatelessWidget {
  const _Vaga({
    required this.dica,
    required this.onTap,
    required this.child,
    this.cheia = false,
  });

  final String dica;
  final VoidCallback onTap;
  final Widget child;
  final bool cheia;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: Tooltip(
      message: dica,
      child: Material(
        color: cheia ? context.accent : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: cheia
              ? BorderSide.none
              : BorderSide(color: AppColors.lineStrong, width: 1.6),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(width: 56, child: child),
        ),
      ),
    ),
  );
}

class _Aberta extends StatelessWidget {
  const _Aberta({required this.numero, required this.saiu});

  final int numero;
  final String saiu;

  @override
  Widget build(BuildContext context) {
    final card = cardPorId(saiu);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Tooltip(
        message: 'Porta $numero',
        child: GestureDetector(
          onTap: card == null
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => VerCardDialog(card: card),
                ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 55,
              child: card == null
                  ? ColoredBox(
                      color: AppColors.surface2,
                      child: const Center(
                        child: Text('🪙', style: TextStyle(fontSize: 24)),
                      ),
                    )
                  : Image.asset(card.asset, fit: BoxFit.cover, cacheWidth: 220),
            ),
          ),
        ),
      ),
    );
  }
}

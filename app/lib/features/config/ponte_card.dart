import 'package:flutter/material.dart';

import '../../services/ponte.dart';
import '../../theme/app_colors.dart';

/// Configurações → "Ponte com o chat": onde o dono cola o código de conexão.
/// O código fica só neste aparelho (não vai para o backup nem para a nuvem).
class PonteCard extends StatefulWidget {
  const PonteCard({super.key});

  @override
  State<PonteCard> createState() => _PonteCardState();
}

class _PonteCardState extends State<PonteCard> {
  final _ctrl = TextEditingController();
  bool _conectado = false;

  @override
  void initState() {
    super.initState();
    carregarCodigo().then((c) {
      if (mounted) setState(() => _conectado = lerCodigo(c) != null);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final txt = _ctrl.text.trim();
    if (lerCodigo(txt) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Código inválido. Cole o código inteiro que o chat te passou.')),
      );
      return;
    }
    await salvarCodigo(txt);
    _ctrl.clear();
    if (!mounted) return;
    setState(() => _conectado = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Conectado. Abra as Medidas e puxe para baixo para atualizar.')),
    );
  }

  Future<void> _remover() async {
    await salvarCodigo('');
    if (mounted) setState(() => _conectado = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deixe o chat lançar e corrigir peso e medidas do corpo por você. '
              'Ele só age quando você puxa a folha de Medidas para baixo.',
              style: TextStyle(color: AppColors.dim, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            if (_conectado)
              Row(
                children: [
                  Icon(Icons.check_circle, color: context.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Conectado', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700)),
                  ),
                  TextButton(onPressed: _remover, child: const Text('Desconectar')),
                ],
              )
            else ...[
              TextField(
                controller: _ctrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'Código de conexão'),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(onPressed: _salvar, child: const Text('Conectar')),
              ),
            ],
          ],
        ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';

/// Ecrã de autenticação (ADM Aulas 6 e 9):
/// Login offline-first por Email + Palavra-passe (hash SHA-256 + salt em SQLite),
/// alinhado com os 3 perfis do portal web (Clínica, Direção/Admin, Técnico).
class PaginaLogin extends StatefulWidget {
  const PaginaLogin({super.key});

  @override
  State<PaginaLogin> createState() => _PaginaLoginState();
}

class _PaginaLoginState extends State<PaginaLogin> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  bool _aCarregar = false;
  String? _erro;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _preencherDemo(String email, String password) {
    setState(() {
      _emailCtrl.text = email;
      _passCtrl.text = password;
      _erro = null;
    });
  }

  Future<void> _submeter() async {
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final ok = await Basededados().validarUtilizador(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );

      if (!mounted) return;
      if (!ok) {
        setState(() => _erro = 'Credenciais inválidas.');
        return;
      }

      final ativo = await Basededados().obterUtilizadorAtivo();
      if (!mounted) return;
      final perfil = ((ativo?['perfil'] as String?) ?? 'CLIENTE').toUpperCase();
      if (perfil == 'ADMIN') {
        context.go('/administrador');
      } else if (perfil == 'COLABORADOR') {
        context.go('/colaborador');
      } else {
        context.go('/cliente');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Falha de ligação ao servidor: $e');
    } finally {
      if (mounted) {
        setState(() => _aCarregar = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aceder ao Portal'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: LabCdBrandLockup(markHeight: 42)),
            const SizedBox(height: 24),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email ou Utilizador',
                hintText: 'clinica@demo.pt',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Palavra-passe'),
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              Text(_erro!, style: const TextStyle(color: LcdColors.danger)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _aCarregar ? null : _submeter,
              child: _aCarregar
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Entrar no Portal'),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Credenciais de avaliação',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: LcdColors.gold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () =>
                          _preencherDemo('clinica@demo.pt', 'demo2025'),
                      child: const Text('Clínica · clinica@demo.pt'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          _preencherDemo('admin@demo.pt', 'admin2025'),
                      child: const Text('Direção / Admin · admin@demo.pt'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          _preencherDemo('tecnico@demo.pt', 'tecnico2025'),
                      child: const Text('Bancada Técnica · tecnico@demo.pt'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

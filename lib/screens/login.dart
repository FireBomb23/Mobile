import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';

/// Ecrã de autenticação (ADM Aulas 6 e 9):
/// Login offline-first por Email + Palavra-passe (hash SHA-256 + salt em SQLite)
/// e modo Cédula OMD + PIN para médicos dentistas.
class PaginaLogin extends StatefulWidget {
  const PaginaLogin({super.key});

  @override
  State<PaginaLogin> createState() => _PaginaLoginState();
}

class _PaginaLoginState extends State<PaginaLogin> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _omdCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();

  bool _modoOmd = false;
  bool _aCarregar = false;
  String? _erro;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _omdCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submeter() async {
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final bool ok;
      if (_modoOmd) {
        ok = await Basededados().validarUtilizadorOmd(
          _omdCtrl.text.trim(),
          _pinCtrl.text.trim(),
        );
      } else {
        ok = await Basededados().validarUtilizador(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
      }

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
        title: const Text('Iniciar Sessão'),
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
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Email'), icon: Icon(Icons.email)),
                ButtonSegment(value: true, label: Text('Cédula OMD'), icon: Icon(Icons.badge)),
              ],
              selected: {_modoOmd},
              onSelectionChanged: (s) => setState(() {
                _modoOmd = s.first;
                _erro = null;
              }),
            ),
            const SizedBox(height: 20),
            if (!_modoOmd) ...[
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email ou Utilizador',
                  hintText: 'tecnico@demo.pt',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Palavra-passe'),
              ),
            ] else ...[
              TextField(
                controller: _omdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Cédula OMD',
                  hintText: 'OMD 10482',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN'),
              ),
            ],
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
                  : const Text('Entrar'),
            ),
          ],
        ),
      ),
    );
  }
}

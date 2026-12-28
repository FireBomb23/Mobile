import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';

/// Página inicial (ADM Aula 9): verifica sessão local em SQLite com FutureBuilder
/// e direciona o utilizador autenticado ou apresenta a porta de entrada do LabCD.
class PaginaInicial extends StatefulWidget {
  const PaginaInicial({super.key});

  @override
  State<PaginaInicial> createState() => _PaginaInicialState();
}

class _PaginaInicialState extends State<PaginaInicial> {
  late Future<Map<String, dynamic>?> _futureUtilizador;

  @override
  void initState() {
    super.initState();
    _futureUtilizador = _carregarSessaoLocal();
  }

  Future<Map<String, dynamic>?> _carregarSessaoLocal() async {
    try {
      return await Basededados().obterUtilizadorAtivo();
    } catch (_) {
      return null;
    }
  }

  void _abrirAreaPorPerfil(String perfil) {
    final p = perfil.toUpperCase();
    if (p == 'ADMIN') {
      context.go('/administrador');
    } else if (p == 'COLABORADOR') {
      context.go('/colaborador');
    } else {
      context.go('/cliente');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _futureUtilizador,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final ativo = snapshot.data;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: LabCdBrandLockup(
                      markHeight: 54,
                      subtitle: 'Laboratório de Prótese Dentária',
                    ),
                  ),
                  const SizedBox(height: 32),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ativo != null
                                ? 'Sessão ativa: ${ativo['nome'] ?? ativo['login']}'
                                : 'Portal Móvel LabCD',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: LcdColors.cream,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Gestão offline-first de encomendas protéticas, '
                            'etapas CAD/CAM, ficheiros STL e fotografias clínicas.',
                            style: TextStyle(color: LcdColors.muted),
                          ),
                          const SizedBox(height: 20),
                          if (ativo != null) ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => _abrirAreaPorPerfil(
                                  (ativo['perfil'] as String?) ?? 'CLIENTE',
                                ),
                                icon: const Icon(Icons.dashboard),
                                label: const Text('Continuar para o Painel'),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go('/login'),
                              icon: const Icon(Icons.login),
                              label: Text(
                                ativo != null ? 'Trocar de Conta' : 'Iniciar Sessão',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => context.push('/privacidade'),
                        child: const Text('Privacidade'),
                      ),
                      const Text('·', style: TextStyle(color: LcdColors.muted)),
                      TextButton(
                        onPressed: () => context.push('/termos'),
                        child: const Text('Termos'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

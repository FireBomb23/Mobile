import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';

/// Ecrã do Administrador (ADM Aulas 5, 7 e 10):
/// NavigationBar + FutureBuilder + ListView.builder + RefreshIndicator + Timer.periodic.
class EcraAdministrador extends StatefulWidget {
  const EcraAdministrador({super.key});

  @override
  State<EcraAdministrador> createState() => _EcraAdministradorState();
}

class _EcraAdministradorState extends State<EcraAdministrador> {
  int _aba = 0;
  Timer? _timer;
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  late Future<List<Map<String, dynamic>>> _futureClientes;

  @override
  void initState() {
    super.initState();
    _recarregarLocal();
    _sincronizar();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sincronizar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _recarregarLocal() {
    _futureTrabalhos = Basededados().obterTrabalhosMap();
    _futureClientes = Basededados().obterClientes();
  }

  Future<void> _sincronizar() async {
    try {
      await Basededados().sincronizarComServidor();
    } catch (_) {
      // Offline: mantém dados SQLite locais
    }
    if (!mounted) return;
    setState(_recarregarLocal);
  }

  Future<void> _sair() async {
    await Basededados().terminarSessao();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LabCD · Administração'),
        actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: _sincronizar),
          IconButton(icon: const Icon(Icons.logout), onPressed: _sair),
        ],
      ),
      body: _aba == 0 ? _listaTrabalhos() : _listaClientes(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.work_outline), label: 'Trabalhos'),
          NavigationDestination(icon: Icon(Icons.local_hospital_outlined), label: 'Clínicas'),
        ],
      ),
    );
  }

  Widget _listaTrabalhos() {
    return RefreshIndicator(
      onRefresh: _sincronizar,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureTrabalhos,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final itens = snapshot.data ?? const [];
          if (itens.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 80),
                Center(child: Text('Sem trabalhos sincronizados.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: itens.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final t = itens[i];
              return ListTile(
                leading: const Icon(Icons.precision_manufacturing, color: LcdColors.gold),
                title: Text('${t['referencia']} · ${t['tipo_trabalho']}'),
                subtitle: Text('${t['clinica_nome']} · Paciente: ${t['paciente']}'),
                trailing: Chip(label: Text('${t['estado']}')),
              );
            },
          );
        },
      ),
    );
  }

  Widget _listaClientes() {
    return RefreshIndicator(
      onRefresh: _sincronizar,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureClientes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final itens = snapshot.data ?? const [];
          if (itens.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 80),
                Center(child: Text('Sem clínicas sincronizadas.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: itens.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = itens[i];
              return ListTile(
                leading: const Icon(Icons.business, color: LcdColors.gold),
                title: Text('${c['nome']}'),
                subtitle: Text('NIF: ${c['nif']} · ${c['email'] ?? ''}'),
              );
            },
          );
        },
      ),
    );
  }
}

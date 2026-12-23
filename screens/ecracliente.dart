import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../services/servidor.dart';
import '../theme.dart';
import '../widgets/odontogram.dart';

/// Ecrã do Cliente / Clínica (ADM Aulas 5, 6, 7 e 10):
/// NavigationBar com listagem de trabalhos (`FutureBuilder` + `RefreshIndicator`)
/// e formulário de Novo Pedido com Odontograma FDI interativo.
class EcraCliente extends StatefulWidget {
  const EcraCliente({super.key});

  @override
  State<EcraCliente> createState() => _EcraClienteState();
}

class _EcraClienteState extends State<EcraCliente> {
  int _aba = 0;
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;

  final TextEditingController _pacienteCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _notasCtrl = TextEditingController();
  List<String> _dentes = [];
  bool _aEnviar = false;

  @override
  void initState() {
    super.initState();
    _futureTrabalhos = Basededados().obterTrabalhosMap();
    _sincronizar();
  }

  @override
  void dispose() {
    _pacienteCtrl.dispose();
    _descCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _sincronizar() async {
    try {
      await Basededados().sincronizarComServidor();
    } catch (_) {
      // Offline
    }
    if (!mounted) return;
    setState(() {
      _futureTrabalhos = Basededados().obterTrabalhosMap();
    });
  }

  Future<void> _submeterPedido() async {
    if (_pacienteCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha paciente e descrição.')),
      );
      return;
    }
    setState(() => _aEnviar = true);
    try {
      final ativo = await Basededados().obterUtilizadorAtivo();
      if (ativo == null) return;
      final ok = await Servidor().criarPedido(
        ativo['token'] as String,
        paciente: _pacienteCtrl.text.trim(),
        descricao: _descCtrl.text.trim(),
        dentes: _dentes.map(int.parse).toList(),
        notas: _notasCtrl.text.trim(),
      );
      if (!mounted) return;
      if (ok) {
        _pacienteCtrl.clear();
        _descCtrl.clear();
        _notasCtrl.clear();
        setState(() {
          _dentes = [];
          _aba = 0;
        });
        await _sincronizar();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Pedido submetido.' : 'Erro ao enviar pedido.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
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
        title: const Text('LabCD · Portal Clínica'),
        actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: _sincronizar),
          IconButton(icon: const Icon(Icons.logout), onPressed: _sair),
        ],
      ),
      body: _aba == 0 ? _listaTrabalhos() : _formularioPedido(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Trabalhos'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Novo Pedido'),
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
                Center(child: Text('Sem trabalhos registados.')),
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
                leading: const Icon(Icons.medical_services, color: LcdColors.gold),
                title: Text('${t['referencia']} · ${t['tipo_trabalho']}'),
                subtitle: Text('Paciente: ${t['paciente']}'),
                trailing: Chip(label: Text('${t['estado']}')),
              );
            },
          );
        },
      ),
    );
  }

  Widget _formularioPedido() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _pacienteCtrl,
            decoration: const InputDecoration(labelText: 'Nome / Iniciais do Paciente'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: 'Descrição da Prótese / Material'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notasCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Notas Clínicas'),
          ),
          const SizedBox(height: 16),
          Odontogram(
            selected: _dentes,
            onToggle: (d) => setState(() {
              if (_dentes.contains(d)) {
                _dentes.remove(d);
              } else {
                _dentes.add(d);
              }
            }),
            onClear: () => setState(() => _dentes.clear()),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _aEnviar ? null : _submeterPedido,
            child: _aEnviar
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submeter Pedido'),
          ),
        ],
      ),
    );
  }
}

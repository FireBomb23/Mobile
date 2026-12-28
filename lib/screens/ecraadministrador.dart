import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../services/servidor.dart';
import '../theme.dart';
import '../widgets/odontogram.dart';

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
  bool _aSincronizar = false;
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  late Future<List<Map<String, dynamic>>> _futureClientes;
  late Future<Map<String, List<Map<String, dynamic>>>> _futureCatalogos;

  final TextEditingController _pacienteCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  int? _medicoId;
  int? _tipoId;
  List<String> _dentes = [];
  bool _aCriar = false;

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
    _pacienteCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _recarregarLocal() {
    final bd = Basededados();
    _futureTrabalhos = bd.obterTrabalhosMap();
    _futureClientes = bd.obterClientes();
    _futureCatalogos = _carregarCatalogos();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _carregarCatalogos() async {
    final bd = Basededados();
    return {
      'medicos': await bd.obterMedicos(),
      'tipos': await bd.obterTiposTrabalho(),
    };
  }

  bool _prazoProximo(String? dataLimite) {
    if (dataLimite == null || dataLimite.isEmpty) return false;
    final dt = DateTime.tryParse(dataLimite);
    if (dt == null) return false;
    return dt.difference(DateTime.now()).inDays <= 3;
  }

  Future<void> _criarTrabalhoAdmin() async {
    if (_pacienteCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty || _dentes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha paciente, descrição e selecione dentes.')),
      );
      return;
    }
    setState(() => _aCriar = true);
    try {
      final ativo = await Basededados().obterUtilizadorAtivo();
      if (ativo == null) return;
      final ok = await Servidor().criarPedido(
        ativo['token'] as String,
        paciente: _pacienteCtrl.text.trim(),
        descricao: _descCtrl.text.trim(),
        dentes: _dentes.map(int.parse).toList(),
        idMedico: _medicoId,
        idTipoTrabalho: _tipoId,
      );
      if (!mounted) return;
      if (ok) {
        _pacienteCtrl.clear();
        _descCtrl.clear();
        setState(() {
          _dentes = [];
          _aba = 0;
        });
        await _sincronizar();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Trabalho criado em nome do cliente.' : 'Erro ao criar trabalho.')),
      );
    } finally {
      if (mounted) setState(() => _aCriar = false);
    }
  }

  Future<void> _sincronizar() async {
    if (_aSincronizar) return;
    _aSincronizar = true;
    try {
      await Basededados().sincronizarComServidor();
    } catch (_) {
      // Offline: mantém dados SQLite locais
    } finally {
      _aSincronizar = false;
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
      body: _aba == 0
          ? _listaTrabalhos()
          : _aba == 1
              ? _listaClientes()
              : _formularioCriarAdmin(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.work_outline), label: 'Trabalhos'),
          NavigationDestination(icon: Icon(Icons.local_hospital_outlined), label: 'Clínicas'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Novo Trabalho'),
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
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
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
              final limite = (t['data_limite'] as String?) ?? '';
              final urgente = _prazoProximo(limite);
              return ListTile(
                leading: Icon(
                  urgente ? Icons.warning_amber : Icons.precision_manufacturing,
                  color: urgente ? LcdColors.danger : LcdColors.gold,
                ),
                title: Text('${t['referencia']} · ${t['tipo_trabalho']}'),
                subtitle: Text(
                  '${t['clinica_nome']} · Paciente: ${t['paciente']}'
                  '${limite.isNotEmpty ? ' · Prazo: $limite' : ''}',
                ),
                trailing: Chip(label: Text('${t['estado']}')),
                onTap: () => context.push('/trabalho/${t['id']}'),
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
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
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

  Widget _formularioCriarAdmin() {
    return FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
      future: _futureCatalogos,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erro: ${snapshot.error}'));
        }
        final cats = snapshot.data ?? const {};
        final medicos = cats['medicos'] ?? const [];
        final tipos = cats['tipos'] ?? const [];
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (medicos.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: medicos.any((m) => m['id'] == _medicoId) ? _medicoId : null,
                  decoration: const InputDecoration(labelText: 'Médico / Clínica'),
                  items: medicos
                      .map(
                        (m) => DropdownMenuItem<int>(
                          value: m['id'] as int,
                          child: Text('${m['nome']} (${m['clinica_nome']})'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _medicoId = v),
                ),
                const SizedBox(height: 12),
              ],
              if (tipos.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: tipos.any((t) => t['id'] == _tipoId) ? _tipoId : null,
                  decoration: const InputDecoration(labelText: 'Tipo de Trabalho'),
                  items: tipos
                      .map(
                        (t) => DropdownMenuItem<int>(
                          value: t['id'] as int,
                          child: Text('${t['designacao']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _tipoId = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _pacienteCtrl,
                decoration: const InputDecoration(labelText: 'Paciente *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descrição *'),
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
                onPressed: _aCriar ? null : _criarTrabalhoAdmin,
                child: _aCriar
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Criar Trabalho'),
              ),
            ],
          ),
        );
      },
    );
  }
}

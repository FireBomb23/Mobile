import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';

/// Ecrã do Colaborador / Técnico (ADM Aulas 5, 10, 11 e 12):
/// Mantém sincronização periódica em segundo plano (`Timer.periodic`), envia
/// alterações pendentes (Outbox) e fotos pendentes, e abre sub-rotas com `context.push`.
class EcraColaborador extends StatefulWidget {
  const EcraColaborador({super.key});

  @override
  State<EcraColaborador> createState() => _EcraColaboradorState();
}

class _EcraColaboradorState extends State<EcraColaborador> {
  Timer? _timerSync;
  bool _aSincronizar = false;
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  String _estadoSync = 'A sincronizar...';

  @override
  void initState() {
    super.initState();
    _futureTrabalhos = Basededados().obterTrabalhosMap();
    _sincronizarAgora();
    _timerSync = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _sincronizarAgora(),
    );
  }

  @override
  void dispose() {
    _timerSync?.cancel();
    super.dispose();
  }

  Future<void> _sincronizarAgora() async {
    if (_aSincronizar) return;
    _aSincronizar = true;
    try {
      await Basededados().sincronizarComServidor();
      if (!mounted) return;
      setState(() {
        _estadoSync = 'Sincronizado (${TimeOfDay.now().format(context)})';
        _futureTrabalhos = Basededados().obterTrabalhosMap();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estadoSync = 'Modo offline (SQLite local)';
        _futureTrabalhos = Basededados().obterTrabalhosMap();
      });
    } finally {
      _aSincronizar = false;
    }
  }

  bool _prazoProximo(String? dataLimite) {
    if (dataLimite == null || dataLimite.isEmpty) return false;
    final dt = DateTime.tryParse(dataLimite);
    if (dt == null) return false;
    return dt.difference(DateTime.now()).inDays <= 3;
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
        title: const Text('LabCD · Bancada Técnica'),
        actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: _sincronizarAgora),
          IconButton(icon: const Icon(Icons.logout), onPressed: _sair),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: LcdColors.surfaceAlt),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.biotech, color: LcdColors.gold, size: 36),
                  SizedBox(height: 8),
                  Text('Área Técnica', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('LabCD Offline-First', style: TextStyle(color: LcdColors.muted)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.checklist),
              title: const Text('Tarefas / Etapas (Outbox)'),
              onTap: () {
                Navigator.pop(context);
                context.push('/colaborador/tarefas');
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: const Text('Ficheiros STL'),
              onTap: () {
                Navigator.pop(context);
                context.push('/colaborador/ficheiros');
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Câmara Clínica'),
              onTap: () {
                Navigator.pop(context);
                context.push('/colaborador/camera');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: LcdColors.danger),
              title: const Text('Terminar Sessão'),
              onTap: _sair,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: LcdColors.surfaceAlt,
            child: Row(
              children: [
                const Icon(Icons.cloud_done, size: 16, color: LcdColors.gold),
                const SizedBox(width: 8),
                Expanded(child: Text(_estadoSync, style: const TextStyle(fontSize: 12))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/colaborador/tarefas'),
                    icon: const Icon(Icons.checklist, size: 18),
                    label: const Text('Tarefas'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/colaborador/ficheiros'),
                    icon: const Icon(Icons.folder, size: 18),
                    label: const Text('STL'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/colaborador/camera'),
                    icon: const Icon(Icons.camera_alt, size: 18),
                    label: const Text('Câmara'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _sincronizarAgora,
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
                        Center(child: Text('Sem trabalhos locais. Puxe para sincronizar.')),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                        title: Text('${t['referencia']} — ${t['tipo_trabalho']}'),
                        subtitle: Text(
                          '${t['paciente']} · ${t['clinica_nome']}'
                          '${limite.isNotEmpty ? ' · Prazo: $limite' : ''}',
                        ),
                        trailing: Chip(label: Text('${t['estado']}')),
                        onTap: () => context.push('/trabalho/${t['id']}'),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

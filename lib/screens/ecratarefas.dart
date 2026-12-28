import 'package:flutter/material.dart';

import '../services/basededados.dart';
import '../theme.dart';

/// Ecrã de Tarefas / Etapas com Padrão Outbox (ADM — Aula 10):
/// Marca etapas como concluídas localmente (`pendente_envio = 1`) e tenta
/// enviar logo para a API (`PATCH /api/etapas/<id>/`).
class EcraTarefas extends StatefulWidget {
  const EcraTarefas({super.key});

  @override
  State<EcraTarefas> createState() => _EcraTarefasState();
}

class _EcraTarefasState extends State<EcraTarefas> {
  late Future<List<Map<String, dynamic>>> _futureEtapas;

  @override
  void initState() {
    super.initState();
    _futureEtapas = Basededados().obterEtapasPorConcluir();
  }

  Future<void> _recarregarLocal() async {
    final lista = await Basededados().obterEtapasPorConcluir();
    if (!mounted) return;
    setState(() {
      _futureEtapas = Future.value(lista);
    });
  }

  Future<void> _concluirEtapa(Map<String, dynamic> etapa) async {
    final etapaId = etapa['id'] as int;
    // 1. Grava localmente com pendente_envio = 1 (Padrão Outbox)
    await Basededados().marcarEtapaConcluida(etapaId);
    await _recarregarLocal();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Etapa #$etapaId marcada localmente (Outbox).')),
    );

    // 2. Tenta envio imediato se houver sessão ativa e rede
    final ativo = await Basededados().obterUtilizadorAtivo();
    if (ativo != null) {
      await Basededados().enviarAlteracoesPendentes(ativo['token'] as String);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tarefas · Etapas (Outbox)')),
      body: RefreshIndicator(
        onRefresh: _recarregarLocal,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _futureEtapas,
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
                  Center(child: Text('Todas as etapas locais estão concluídas.')),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: itens.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final e = itens[i];
                return ListTile(
                  leading: const Icon(Icons.task_alt, color: LcdColors.gold),
                  title: Text('#${e['id']} — ${e['nome']}'),
                  subtitle: Text(
                    'Trabalho #${e['trabalho_id']} · ${e['estado']}',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () => _concluirEtapa(e),
                    child: const Text('Concluir'),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

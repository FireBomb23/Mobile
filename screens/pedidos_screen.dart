import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'criar_pedido.dart';
import 'screen_helpers.dart';
import 'trabalho_detail.dart';

// ==========================================
// 2. PEDIDOS SCREEN (PEDIDOS & SOLICITAÇÕES)
// ==========================================
class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key, required this.mode});
  final String mode;
  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pedidos de trabalho'),
            Tab(text: 'Solicitações especiais'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PedidosListView(mode: widget.mode),
          _SolicitacoesListView(mode: widget.mode),
        ],
      ),
    );
  }
}

class _PedidosListView extends StatelessWidget {
  const _PedidosListView({required this.mode});
  final String mode;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.session;
    final pedidos = app.db.pedidosTrabalho.where((p) {
      if (mode == 'clinica' && s != null) return p.clinicaId == s.utilizadorId;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PageHeading(
          title: 'Pedidos de entrada',
          subtitle: 'Prescrições clínicas submetidas com trabalhos e prazo de consulta.',
          action: FilledButton.icon(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => CriarPedidoScreen(mode: mode)));
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Novo pedido'),
          ),
        ),
        if (pedidos.isEmpty)
          const EmptyStatePanel(
            icon: Icons.assignment_outlined,
            title: 'Sem pedidos registados',
            subtitle: 'Os novos pedidos clínicos aparecem aqui após submissão.',
          )
        else
          for (final p in pedidos) _PedidoCard(pedido: p, mode: mode),
      ],
    );
  }
}

class _PedidoCard extends StatelessWidget {
  const _PedidoCard({required this.pedido, required this.mode});
  final PedidoTrabalho pedido;
  final String mode;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final clinica = app.db.clinicaById(pedido.clinicaId);
    final medico = app.db.medicoById(pedido.medicoId);
    final itens = app.db.trabalhos.where((t) => t.pedidoTrabalhoId == pedido.id).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LcdPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pedido.referencia,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, fontFeatures: [FontFeature.tabularFigures()]),
                  ),
                ),
                StatusChip(pedido.estado),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Paciente ${pedido.paciente} · ${clinica?.nome ?? "Clínica"}',
              style: const TextStyle(color: LcdColors.cream, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              '${formatDoctorName(medico?.nome ?? "")} · Consulta: ${datePt.format(pedido.proximaConsulta ?? pedido.prazo)}',
              style: const TextStyle(color: LcdColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Text(
              pluralPt(itens.length, 'trabalho associado', 'trabalhos associados'),
              style: const TextStyle(color: LcdColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in itens)
                  ActionChip(
                    label: Text('${t.referencia} (${app.db.tipoOf(t)?.nome ?? "Trabalho"})', style: const TextStyle(fontSize: 12)),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => TrabalhoDetailScreen(trabalhoId: t.id)));
                    },
                  ),
              ],
            ),
            if (mode != 'clinica' && pedido.estado == 'em_avaliacao') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: LcdColors.danger,
                        side: const BorderSide(color: LcdColors.danger),
                      ),
                      onPressed: () => runUiAction(
                        context,
                        () => app.recusarPedido(pedido.id),
                        successMessage: 'Pedido ${pedido.referencia} recusado.',
                      ),
                      child: const Text('Recusar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => runUiAction(
                        context,
                        () => app.aceitarPedido(pedido.id),
                        successMessage: 'Pedido ${pedido.referencia} aceite para produção.',
                      ),
                      child: const Text('Aceitar pedido'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SolicitacoesListView extends StatelessWidget {
  const _SolicitacoesListView({required this.mode});
  final String mode;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.session;
    final solicitacoes = app.db.solicitacoes.where((sol) {
      if (mode == 'clinica' && s != null) {
        final t = app.db.trabalhos.where((x) => x.id == sol.trabalhoId).firstOrNull;
        if (t == null) return false;
        final p = app.db.pedidoOf(t);
        return p?.clinicaId == s.utilizadorId;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const PageHeading(
          title: 'Solicitações especiais',
          subtitle: 'Pedidos de conserto, reabertura ou cancelamento após submissão.',
        ),
        if (solicitacoes.isEmpty)
          const EmptyStatePanel(
            icon: Icons.build_outlined,
            title: 'Sem solicitações pendentes',
            subtitle: 'Os pedidos de conserto e reabertura aparecem aqui.',
          )
        else
          for (final sol in solicitacoes) _SolicitacaoCard(solicitacao: sol, mode: mode),
      ],
    );
  }
}

class _SolicitacaoCard extends StatelessWidget {
  const _SolicitacaoCard({required this.solicitacao, required this.mode});
  final Solicitacao solicitacao;
  final String mode;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.db.trabalhos.where((x) => x.id == solicitacao.trabalhoId).firstOrNull;
    final p = t == null ? null : app.db.pedidoOf(t);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LcdPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    solicitacaoTipoNome(solicitacao.tipo),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: LcdColors.gold),
                  ),
                ),
                StatusChip(solicitacao.estado),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Trabalho ${t?.referencia ?? "—"} · Paciente ${p?.paciente ?? "—"}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LcdColors.bgElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LcdColors.line),
              ),
              child: Text(solicitacao.motivo, style: const TextStyle(color: LcdColors.cream, fontSize: 13)),
            ),
            const SizedBox(height: 8),
            Text(
              'Submetido em ${datePt.format(solicitacao.criadoEm)}',
              style: const TextStyle(color: LcdColors.muted, fontSize: 12),
            ),
            if (mode != 'clinica' && solicitacao.estado == 'pendente') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: LcdColors.danger,
                        side: const BorderSide(color: LcdColors.danger),
                      ),
                      onPressed: () => runUiAction(
                        context,
                        () => app.decidirSolicitacao(solicitacao.id, false),
                        successMessage: 'Solicitação recusada.',
                      ),
                      child: const Text('Recusar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => runUiAction(
                        context,
                        () => app.decidirSolicitacao(solicitacao.id, true),
                        successMessage: 'Solicitação aceite.',
                      ),
                      child: const Text('Aceitar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}


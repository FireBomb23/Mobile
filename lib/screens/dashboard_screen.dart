// O que é: Ecrã inicial (Resumo) do portal autenticado, com métricas, fila de prioridades e atalhos rápidos.
// Para a defesa: Adapta os cartões de resumo e a lista de casos ao papel do utilizador (visão simplificada para clínica vs. visão operacional para o laboratório).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'criar_pedido.dart';
import 'trabalho_detail.dart';

// ==========================================
// 1. DASHBOARD SCREEN
// ==========================================
/// Painel de resumo com contadores por estado e acesso rápido aos trabalhos prioritários.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.mode, required this.onOpen});
  final String mode;
  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.session;
    final trabalhos = app.trabalhosVisiveis();
    final isClinica = mode == 'clinica';

    final emProcessamento = trabalhos
        .where((t) => t.estado == 'em_processamento')
        .length;
    final emEspera = trabalhos.where((t) => t.estado == 'em_espera').length;
    final emProva = trabalhos.where((t) => t.estado == 'em_prova').length;
    final concluidos = trabalhos
        .where((t) => t.estado == 'concluido' || t.estado == 'entregue')
        .length;
    final porIniciar = trabalhos
        .where((t) => t.estado == 'por_iniciar' || t.estado == 'em_avaliacao')
        .length;

    final unreadNotifs = s == null
        ? 0
        : app.db.notificacoes
              .where((n) => n.destinatarioId == s.utilizadorId && !n.lida)
              .length;

    final porAceitar = trabalhos
        .where((t) => t.estado == 'em_avaliacao')
        .length;
    final emProdClinica = trabalhos
        .where(
          (t) =>
              t.estado != 'em_avaliacao' &&
              t.estado != 'concluido' &&
              t.estado != 'entregue' &&
              t.estado != 'cancelado' &&
              t.estado != 'recusado',
        )
        .length;
    final concluidosClinica = trabalhos
        .where((t) => t.estado == 'concluido' || t.estado == 'entregue')
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? (isClinica ? 3 : 4)
            : constraints.maxWidth >= 620
            ? (isClinica ? 3 : 2)
            : 1;
        final metricWidth =
            (constraints.maxWidth -
                ((columns - 1) * 12) -
                (constraints.maxWidth >= 900 ? 56 : 32)) /
            columns;

        return ListView(
          padding: EdgeInsets.symmetric(
            horizontal: constraints.maxWidth >= 900 ? 28 : 16,
            vertical: 20,
          ),
          children: [
            PageHeading(
              title: 'Olá, ${s?.nome ?? "Utilizador"}',
              subtitle: isClinica
                  ? 'Resumo clínico dos pedidos e trabalhos em produção.'
                  : 'Painel operacional de produção, bancada técnica e entregas.',
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: isClinica
                  ? [
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Por aceitar',
                          value: '$porAceitar',
                          icon: Icons.hourglass_top_outlined,
                          color: LcdColors.gold,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Em produção',
                          value: '$emProdClinica',
                          icon: Icons.precision_manufacturing_outlined,
                          color: LcdColors.info,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Concluídos',
                          value: '$concluidosClinica',
                          icon: Icons.check_circle_outline,
                          color: LcdColors.success,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                    ]
                  : [
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Em produção',
                          value: '$emProcessamento',
                          icon: Icons.precision_manufacturing_outlined,
                          color: LcdColors.gold,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Por iniciar',
                          value: '$porIniciar',
                          icon: Icons.hourglass_top_outlined,
                          color: const Color(0xFF9BA6C9),
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Prova e espera',
                          value: '${emProva + emEspera}',
                          icon: Icons.pause_circle_outline,
                          color: LcdColors.warning,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                      SizedBox(
                        width: metricWidth,
                        child: _MetricCard(
                          label: 'Concluídos',
                          value: '$concluidos',
                          icon: Icons.check_circle_outline,
                          color: LcdColors.success,
                          onTap: () => onOpen('trabalhos'),
                        ),
                      ),
                    ],
            ),
            const SizedBox(height: 16),
            if (trabalhos.isNotEmpty) ...[
              _PipelineSummaryCard(trabalhos: trabalhos, isClinica: isClinica),
              const SizedBox(height: 16),
            ],
            LcdPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ações rápidas',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Novo pedido'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CriarPedidoScreen(mode: mode),
                            ),
                          );
                        },
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.list_alt_outlined, size: 18),
                        label: const Text('Ver trabalhos'),
                        onPressed: () => onOpen('trabalhos'),
                      ),
                      if (mode != 'clinica')
                        OutlinedButton.icon(
                          icon: const Icon(Icons.handyman_outlined, size: 18),
                          label: const Text('Bancada técnica'),
                          onPressed: () => onOpen('bancada'),
                        ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.chat_outlined, size: 18),
                        label: const Text('Mensagens'),
                        onPressed: () => onOpen('mensagens'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Trabalhos recentes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => onOpen('trabalhos'),
                  child: const Text('Ver todos →'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (trabalhos.isEmpty)
              const EmptyStatePanel(
                icon: Icons.medical_services_outlined,
                title: 'Nenhum trabalho registado',
                subtitle:
                    'Submeta um novo pedido para iniciar o acompanhamento.',
              )
            else
              for (final t in trabalhos.take(4)) _DashboardJobTile(trabalho: t),
            if (unreadNotifs > 0) ...[
              const SizedBox(height: 12),
              LcdPanel(
                color: LcdColors.gold.withValues(alpha: 0.12),
                borderColor: LcdColors.gold.withValues(alpha: 0.45),
                onTap: () => onOpen('notificacoes'),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: LcdColors.gold,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tem ${pluralPt(unreadNotifs, 'notificação por ler', 'notificações por ler')} no portal.',
                        style: const TextStyle(
                          color: LcdColors.cream,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: LcdColors.gold),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

class _PipelineSummaryCard extends StatelessWidget {
  const _PipelineSummaryCard({
    required this.trabalhos,
    required this.isClinica,
  });
  final List<Trabalho> trabalhos;
  final bool isClinica;

  @override
  Widget build(BuildContext context) {
    final counts = <String, ({int count, Color color})>{};
    for (final t in trabalhos) {
      final label = estadoNome(t.estado, isClinica: isClinica);
      final current = counts[label];
      counts[label] = (
        count: (current?.count ?? 0) + 1,
        color: statusColor(t.estado),
      );
    }

    return LcdPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Distribuição atual',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                pluralPt(trabalhos.length, 'trabalho', 'trabalhos'),
                style: const TextStyle(color: LcdColors.muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (final entry in counts.entries)
                    Expanded(
                      flex: entry.value.count,
                      child: Container(color: entry.value.color),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final entry in counts.entries)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: entry.value.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${entry.key}: ${entry.value.count}',
                      style: const TextStyle(
                        color: LcdColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LcdPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 22),
              Text(
                value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: LcdColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardJobTile extends StatelessWidget {
  const _DashboardJobTile({required this.trabalho});
  final Trabalho trabalho;

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final p = app.db.pedidoOf(trabalho);
    final tipo = app.db.tipoOf(trabalho);
    final isClinica = app.session?.isClinica == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LcdPanel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TrabalhoDetailScreen(trabalhoId: trabalho.id),
            ),
          );
        },
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${trabalho.referencia} · Paciente ${p?.paciente ?? "—"}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isClinica
                        ? '${tipo?.nome ?? "Trabalho"}${p?.proximaConsulta != null ? " · Consulta ${dateShort.format(p!.proximaConsulta!)}" : ""}'
                        : '${tipo?.nome ?? "Trabalho"}${p?.prazo != null ? " · ${prazoLabel(p!.prazo)}" : ""}',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          (!isClinica &&
                              p != null &&
                              p.prazo.isBefore(DateTime.now()))
                          ? LcdColors.danger
                          : LcdColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusChip(trabalho.estado, isClinica: isClinica),
          ],
        ),
      ),
    );
  }
}

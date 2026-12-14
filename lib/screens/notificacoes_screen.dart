// O que é: Centro de notificações filtradas pelo destinatário autenticado (clínica ou colaborador).
// Para a defesa: Ao tocar numa notificação, marca-a como lida e navega diretamente para o detalhe do trabalho associado, se existir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'screen_helpers.dart';
import 'trabalho_detail.dart';

// ==========================================
// 8. NOTIFICACOES SCREEN
// ==========================================
/// Lista de notificações do utilizador atual com opção de marcar todas como lidas.
class NotificacoesScreen extends StatelessWidget {
  const NotificacoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.session;
    final notifs = s == null
        ? <Notificacao>[]
        : app.db.notificacoes
              .where((n) => n.destinatarioId == s.utilizadorId)
              .toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PageHeading(
            title: 'Notificações',
            subtitle: 'Atualizações de prova, pedidos aceites e entregas.',
            action: notifs.any((n) => !n.lida)
                ? TextButton(
                    onPressed: () => runUiAction(
                      context,
                      () => app.marcarTodasLidas(notifs.map((n) => n.id)),
                    ),
                    child: const Text('Marcar todas como lidas'),
                  )
                : null,
          ),
          if (notifs.isEmpty)
            const EmptyStatePanel(
              icon: Icons.notifications_none,
              title: 'Sem notificações pendentes',
              subtitle:
                  'Todas as atualizações do laboratório foram consultadas.',
            )
          else
            for (final n in notifs) _NotificacaoCard(notificacao: n),
        ],
      ),
    );
  }
}

class _NotificacaoCard extends StatelessWidget {
  const _NotificacaoCard({required this.notificacao});
  final Notificacao notificacao;

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LcdPanel(
        color: notificacao.lida
            ? LcdColors.panel
            : LcdColors.gold.withValues(alpha: 0.12),
        borderColor: notificacao.lida
            ? LcdColors.line
            : LcdColors.gold.withValues(alpha: 0.45),
        onTap: () async {
          final navigator = Navigator.of(context);
          if (!notificacao.lida) {
            await runUiAction(context, () => app.marcarLida(notificacao.id));
          }
          if (notificacao.trabalhoId != null && context.mounted) {
            navigator.push(
              MaterialPageRoute(
                builder: (_) =>
                    TrabalhoDetailScreen(trabalhoId: notificacao.trabalhoId!),
              ),
            );
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              notificacao.lida
                  ? Icons.notifications_none
                  : Icons.notifications_active_outlined,
              color: notificacao.lida ? LcdColors.muted : LcdColors.gold,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notificacao.titulo,
                          style: TextStyle(
                            fontWeight: notificacao.lida
                                ? FontWeight.w600
                                : FontWeight.w700,
                            fontSize: 14,
                            color: notificacao.lida
                                ? LcdColors.cream
                                : LcdColors.gold,
                          ),
                        ),
                      ),
                      Text(
                        dateShort.format(notificacao.criadoEm),
                        style: const TextStyle(
                          color: LcdColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notificacao.mensagem,
                    style: const TextStyle(
                      color: LcdColors.cream,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

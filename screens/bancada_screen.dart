import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'screen_helpers.dart';
import 'trabalho_detail.dart';

// ==========================================
// 4. BANCADA SCREEN (WORKBENCH)
// ==========================================
class BancadaScreen extends StatelessWidget {
  const BancadaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final colab = app.colaboradorAtual;
    final isAdmin = app.session?.isAdmin == true;
    final currentUserId = app.session?.utilizadorId;
    final myId = colab?.id ?? currentUserId;

    final meusTrabalhos = app.db.trabalhos.where((t) => t.atribuidoA == myId && t.estado != 'concluido' && t.estado != 'entregue').toList();
    final porAtribuir = app.db.trabalhos.where((t) => t.atribuidoA == null && (t.estado == 'por_iniciar' || t.estado == 'em_processamento')).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PageHeading(
            title: colab != null ? 'Bancada de ${colab.nome}' : (isAdmin ? 'Bancada de gestão' : 'Bancada técnica'),
            subtitle: 'Trabalhos em execução física, avanço de fases e fila disponível.',
          ),
          const Text('Atribuídos a mim', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (meusTrabalhos.isEmpty)
            const EmptyStatePanel(
              icon: Icons.handyman_outlined,
              title: 'Sem trabalhos atribuídos',
              subtitle: 'Assuma um trabalho disponível na lista abaixo para iniciar a etapa.',
            )
          else
            for (final t in meusTrabalhos) _BancadaJobTile(trabalho: t, isMine: true),
          const SizedBox(height: 24),
          const Text('Disponíveis para assumir', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (porAtribuir.isEmpty)
            const EmptyStatePanel(
              icon: Icons.check_circle_outline,
              title: 'Fila atribuída na totalidade',
              subtitle: 'Todos os trabalhos ativos têm técnico atribuído.',
            )
          else
            for (final t in porAtribuir) _BancadaJobTile(trabalho: t, isMine: false),
        ],
      ),
    );
  }
}

class _BancadaJobTile extends StatelessWidget {
  const _BancadaJobTile({required this.trabalho, required this.isMine});
  final Trabalho trabalho;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = app.db.pedidoOf(trabalho);
    final tipo = app.db.tipoOf(trabalho);
    final etapa = app.db.etapaById(trabalho.etapaAtualId);
    final isAdmin = app.session?.isAdmin == true;
    final currentUserId = app.session?.utilizadorId;
    final canOperate = isMine || isAdmin;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LcdPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${trabalho.referencia} · Paciente ${p?.paciente ?? "—"}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                StatusChip(trabalho.estado),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${tipo?.nome ?? "Trabalho"} · Etapa atual: ${etapa?.nome ?? "Inicial"}',
              style: const TextStyle(color: LcdColors.gold, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            if (p?.proximaConsulta != null) ...[
              const SizedBox(height: 4),
              Text('Próxima consulta: ${datePt.format(p!.proximaConsulta!)}', style: const TextStyle(color: LcdColors.muted, fontSize: 12)),
            ] else if (p != null) ...[
              const SizedBox(height: 4),
              Text(
                prazoLabel(p.prazo),
                style: TextStyle(color: p.prazo.isBefore(DateTime.now()) ? LcdColors.danger : LcdColors.muted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isMine && (app.colaboradorAtual != null || isAdmin))
                  FilledButton.icon(
                    icon: const Icon(Icons.touch_app_outlined, size: 18),
                    label: const Text('Assumir trabalho'),
                    onPressed: () {
                      final targetId = app.colaboradorAtual?.id ?? currentUserId!;
                      runUiAction(
                        context,
                        () => app.atribuir(trabalho.id, targetId),
                        successMessage: '${trabalho.referencia} atribuído à sua bancada.',
                      );
                    },
                  ),
                if (canOperate) ...[
                  FilledButton.icon(
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Concluir etapa'),
                    onPressed: () => mostrarDialogConcluirEtapa(context, app, trabalho),
                  ),
                  if (trabalho.estado == 'em_espera')
                    OutlinedButton(
                      onPressed: () => runUiAction(context, () => app.retomar(trabalho.id), successMessage: 'Produção retomada.'),
                      child: const Text('Retomar'),
                    )
                  else
                    OutlinedButton(
                      onPressed: () => _mostrarDialogEspera(context, app, trabalho),
                      child: const Text('Pôr em espera'),
                    ),
                ],
                OutlinedButton.icon(
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Detalhe'),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => TrabalhoDetailScreen(trabalhoId: trabalho.id)));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _mostrarDialogEspera(BuildContext context, AppState app, Trabalho t) async {
    final c = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Colocar em espera'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(labelText: 'Motivo da suspensão'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final val = c.text.trim();
              if (val.isNotEmpty) Navigator.pop(dialogCtx, val);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    c.dispose();
    if (reason != null && context.mounted) {
      await runUiAction(context, () => app.colocarEmEspera(t.id, reason));
    }
  }
}


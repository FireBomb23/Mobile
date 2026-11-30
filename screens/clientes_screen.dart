import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'screen_helpers.dart';

// ==========================================
// 3. CLIENTES SCREEN (CLÍNICAS)
// ==========================================
class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});
  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final clinicas = app.db.clinicas.where((c) {
      if (q.isNotEmpty && !c.nome.toLowerCase().contains(q.toLowerCase()) && !c.nif.contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PageHeading(
            title: 'Clínicas parceiras',
            subtitle: 'Clínicas autorizadas a submeter pedidos e respetivo corpo clínico.',
          ),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, color: LcdColors.muted),
              labelText: 'Pesquisar por nome ou NIF',
            ),
            onChanged: (v) => setState(() => q = v),
          ),
          const SizedBox(height: 16),
          if (clinicas.isEmpty)
            const EmptyStatePanel(
              icon: Icons.apartment_outlined,
              title: 'Nenhuma clínica encontrada',
              subtitle: 'Ajuste o termo de pesquisa para localizar outra clínica.',
            )
          else
            for (final c in clinicas) _ClinicaCard(clinica: c),
        ],
      ),
    );
  }
}

class _ClinicaCard extends StatelessWidget {
  const _ClinicaCard({required this.clinica});
  final Clinica clinica;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final medicos = app.db.medicos.where((m) => m.clinicaId == clinica.id).toList();
    final statusTone = clinica.ativa ? LcdColors.success : LcdColors.danger;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LcdPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(clinica.nome, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusTone.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: statusTone.withValues(alpha: 0.55)),
                  ),
                  child: Text(
                    clinica.ativa ? 'Ativa' : 'Inativa',
                    style: TextStyle(color: statusTone, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('NIF ${clinica.nif} · ${clinica.email}', style: const TextStyle(color: LcdColors.muted, fontSize: 13)),
            Text('Morada: ${clinica.morada}', style: const TextStyle(color: LcdColors.muted, fontSize: 13)),
            const SizedBox(height: 2),
            Text('Faturação: ${clinica.faturacao}', style: const TextStyle(color: LcdColors.gold, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const Text('Corpo clínico', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: LcdColors.cream)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in medicos)
                  Chip(
                    label: Text('${formatDoctorName(m.nome)} (${formatOmd(m.numeroOrdem)})', style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  final nextActive = !clinica.ativa;
                  runUiAction(
                    context,
                    () => app.toggleClinicaAtiva(clinica.id),
                    successMessage: 'Estado alterado para ${nextActive ? "Ativa" : "Inativa"}.',
                  );
                },
                icon: Icon(clinica.ativa ? Icons.block : Icons.check_circle_outline, size: 18),
                label: Text(clinica.ativa ? 'Desativar acesso' : 'Ativar acesso'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


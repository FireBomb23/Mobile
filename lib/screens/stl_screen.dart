// O que é: Repositório de ficheiros STL (scans intraorais e modelos 3D) associados aos trabalhos.
// Para a defesa: Mostra os ficheiros carregados, permite associar novos `.stl` a um trabalho e descarregar os existentes quando ligado à API.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'trabalho_detail.dart';

// ==========================================
// 5. STL SCREEN (DIGITAL FILES)
// ==========================================
/// Ecrã de gestão e listagem de digitalizações `.stl` do laboratório.
class StlScreen extends StatelessWidget {
  const StlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final ficheiros = app.db.ficheiros;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PageHeading(
            title: 'Ficheiros STL',
            subtitle: 'Digitalizações intraorais e modelos 3D associados a trabalhos.',
            action: FilledButton.icon(
              icon: const Icon(Icons.upload_file, size: 18),
              label: const Text('Carregar STL'),
              onPressed: () => _mostrarUploadDialog(context, app),
            ),
          ),
          LcdPanel(
            color: LcdColors.navyPanel,
            borderColor: LcdColors.gold.withValues(alpha: 0.4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pluralPt(
                          ficheiros.length,
                          'ficheiro registado',
                          'ficheiros registados',
                        ),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Formatos aceites na plataforma: STL até 100 MB por envio, associados à referência do trabalho.',
                        style: TextStyle(color: LcdColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: LcdColors.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: LcdColors.gold.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Icon(
                    Icons.view_in_ar_outlined,
                    color: LcdColors.gold,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (ficheiros.isEmpty)
            const EmptyStatePanel(
              icon: Icons.view_in_ar_outlined,
              title: 'Nenhum ficheiro STL carregado',
              subtitle: 'Utilize Carregar STL para associar um scan intraoral a um trabalho.',
            )
          else
            for (final f in ficheiros) _StlFileTile(ficheiro: f),
        ],
      ),
    );
  }

  void _mostrarUploadDialog(BuildContext context, AppState app) {
    String? trabalhoId = app.db.trabalhos.firstOrNull?.id;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Carregar ficheiro STL'),
          content: DropdownButtonFormField<String>(
            initialValue: trabalhoId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Associar ao trabalho',
            ),
            items: [
              for (final t in app.db.trabalhos)
                DropdownMenuItem(value: t.id, child: Text(t.referencia)),
            ],
            onChanged: (v) => setState(() => trabalhoId = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (trabalhoId == null) return;
                try {
                  await app.escolherEAdicionarStl(trabalhoId!);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ficheiro STL associado ao trabalho.'),
                      ),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Selecionar ficheiro'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StlFileTile extends StatelessWidget {
  const _StlFileTile({required this.ficheiro});
  final FicheiroStl ficheiro;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.db.trabalhos
        .where((t) => t.id == ficheiro.trabalhoId)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LcdPanel(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LcdColors.bgElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.view_in_ar_outlined,
                color: LcdColors.gold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ficheiro.nome,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${ficheiro.tamanhoKb} KB · ${t?.referencia ?? "Geral"} · ${datePt.format(ficheiro.criadoEm)}',
                    style: const TextStyle(
                      color: LcdColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (app.usingRemote)
              IconButton(
                tooltip: 'Descarregar STL',
                icon: const Icon(
                  Icons.download_outlined,
                  color: LcdColors.gold,
                ),
                onPressed: () async {
                  try {
                    final bytes = await app.api.downloadStl(ficheiro.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${ficheiro.nome} descarregado (${bytes.length} bytes).',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted)
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                },
              ),
            if (t != null)
              IconButton(
                tooltip: 'Abrir trabalho',
                icon: const Icon(Icons.open_in_new, color: LcdColors.muted),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TrabalhoDetailScreen(trabalhoId: t.id),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

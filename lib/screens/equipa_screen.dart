// O que é: Ecrã de consulta da equipa interna do laboratório e respetivas permissões operacionais.
// Para a defesa: Mostra cada colaborador, a sua função (direção ou técnico) e as áreas autorizadas no backoffice.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

// ==========================================
// 7. EQUIPA SCREEN (TEAM & PERMISSIONS)
// ==========================================
/// Lista os colaboradores do laboratório e as permissões atribuídas a cada perfil.
class EquipaScreen extends StatelessWidget {
  const EquipaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final colabs = app.db.colaboradores;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PageHeading(
            title: 'Equipa e permissões',
            subtitle: 'Colaboradores do laboratório e áreas operacionais autorizadas.',
          ),
          for (final c in colabs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LcdPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: LcdColors.gold,
                          child: Icon(Icons.person, color: LcdColors.ink),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.nome,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${papelNome(c.funcao)} · ${c.email}',
                                style: const TextStyle(
                                  color: LcdColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Áreas autorizadas',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: LcdColors.cream,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in c.permissoes)
                          Chip(
                            side: const BorderSide(color: LcdColors.gold),
                            label: Text(
                              permissaoNome(p),
                              style: const TextStyle(
                                fontSize: 11,
                                color: LcdColors.gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

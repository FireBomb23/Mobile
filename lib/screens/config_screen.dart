// O que é: Ecrã de configuração técnica do laboratório dividido em três separadores: Tipos, Etapas e Materiais.
// Para a defesa: Permite consultar os procedimentos protéticos por família, a ordem das etapas de fabrico e o stock atual face ao stock mínimo.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

// ==========================================
// 9. CONFIG SCREEN (TIPOS, ETAPAS & MATERIAIS)
// ==========================================
/// Ecrã com TabBar para consultar tipos de trabalho, etapas de produção e stock de materiais.
class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});
  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
            Tab(text: 'Tipos'),
            Tab(text: 'Etapas'),
            Tab(text: 'Materiais'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_TiposTab(), _EtapasTab(), _MateriaisTab()],
      ),
    );
  }
}

class _TiposTab extends StatelessWidget {
  const _TiposTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const PageHeading(
          title: 'Tipos de trabalho',
          subtitle: 'Procedimentos protéticos agrupados por família e fluxo de etapas.',
        ),
        for (final g in app.db.grupos) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              g.nome,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: LcdColors.gold,
              ),
            ),
          ),
          for (final t in app.db.tipos.where((tipo) => tipo.grupoId == g.id))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LcdPanel(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.nome,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.descricao,
                      style: const TextStyle(
                        color: LcdColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pluralPt(
                        t.etapaIds.length,
                        'etapa no fluxo',
                        'etapas no fluxo',
                      ),
                      style: const TextStyle(
                        color: LcdColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _EtapasTab extends StatelessWidget {
  const _EtapasTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const PageHeading(
          title: 'Etapas de fabrico',
          subtitle: 'Sequência de fases técnicas para rastreabilidade interna.',
        ),
        for (final e in app.db.etapas)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: LcdPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 6,
                    backgroundColor: Color(
                      int.tryParse('0xFF${e.cor.replaceAll('#', '')}') ??
                          0xFFE4C524,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(e.nome, style: const TextStyle(fontSize: 14)),
                  ),
                  Text(
                    'Ordem #${e.ordem}',
                    style: const TextStyle(
                      color: LcdColors.muted,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _MateriaisTab extends StatelessWidget {
  const _MateriaisTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const PageHeading(
          title: 'Stock de materiais',
          subtitle:
              'Lotes ativos de zircónia, cerâmica e consumíveis de bancada.',
        ),
        for (final m in app.db.materiais)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LcdPanel(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lote ${m.lote} · Unidade: ${m.unidade}',
                          style: const TextStyle(
                            color: LcdColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${m.stock} ${m.unidade}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: m.stock <= m.stockMinimo
                              ? LcdColors.danger
                              : LcdColors.gold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        'Mínimo: ${m.stockMinimo}',
                        style: const TextStyle(
                          color: LcdColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

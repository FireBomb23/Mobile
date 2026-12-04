// O que é: Estrutura principal de navegação do portal autenticado (Portal da Clínica e Backoffice LAB CD).
// Para a defesa: Adapta o menu às permissões do utilizador, usa NavigationBar em ecrãs estreitos e Drawer/menu lateral em ecrãs largos, além de permitir sincronizar dados e terminar sessão.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';
import 'modules.dart';
import 'public_home.dart';
import 'trabalhos.dart';

/// Contentor de navegação do portal que alterna entre módulos consoante o papel (`mode`).
class PortalShell extends StatefulWidget {
  const PortalShell({super.key, required this.mode});
  final String mode;
  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _NavItem {
  const _NavItem(this.id, this.label, this.icon, {this.permissao});
  final String id;
  final String label;
  final IconData icon;
  final String? permissao;
}

class _PortalShellState extends State<PortalShell> {
  String page = 'resumo';
  bool syncing = false;

  List<_NavItem> items(AppState app) {
    if (widget.mode == 'clinica') {
      return const [
        _NavItem('resumo', 'Resumo', Icons.dashboard_outlined),
        _NavItem('trabalhos', 'Trabalhos', Icons.medical_services_outlined),
        _NavItem('pedidos', 'Pedidos', Icons.assignment_outlined),
        _NavItem('mensagens', 'Mensagens', Icons.chat_outlined),
        _NavItem('notificacoes', 'Alertas', Icons.notifications_outlined),
      ];
    }
    return [
          const _NavItem('resumo', 'Resumo', Icons.dashboard_outlined),
          const _NavItem(
            'trabalhos',
            'Trabalhos',
            Icons.medical_services_outlined,
            permissao: 'trabalhos',
          ),
          const _NavItem(
            'bancada',
            'Bancada',
            Icons.handyman_outlined,
            permissao: 'trabalhos',
          ),
          const _NavItem(
            'pedidos',
            'Pedidos',
            Icons.assignment_outlined,
            permissao: 'solicitacoes',
          ),
          const _NavItem('mensagens', 'Mensagens', Icons.chat_outlined),
          const _NavItem(
            'clientes',
            'Clínicas',
            Icons.apartment_outlined,
            permissao: 'clientes',
          ),
          const _NavItem(
            'stl',
            'Ficheiros STL',
            Icons.view_in_ar_outlined,
            permissao: 'trabalhos',
          ),
          const _NavItem(
            'notificacoes',
            'Notificações',
            Icons.notifications_outlined,
          ),
          const _NavItem(
            'equipa',
            'Equipa',
            Icons.group_outlined,
            permissao: 'clientes',
          ),
          const _NavItem(
            'config',
            'Catálogo e etapas',
            Icons.tune_outlined,
            permissao: 'configuracao',
          ),
        ]
        .where((e) => e.permissao == null || app.temPermissao(e.permissao!))
        .toList();
  }

  Future<void> _sync(AppState app) async {
    if (!app.usingRemote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modo local ativo. Os dados estão sincronizados.'),
        ),
      );
      return;
    }
    setState(() => syncing = true);
    try {
      await app.syncFromApi();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Dados atualizados.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.session;
    if (s == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const PublicHomeScreen()),
            (_) => false,
          );
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final nav = items(app);
    final unread = app.db.notificacoes
        .where((n) => n.destinatarioId == s.utilizadorId && !n.lida)
        .length;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final bottomNavItems = nav.take(5).toList();
    final selectedBottomIdx = bottomNavItems.indexWhere((e) => e.id == page);

    final content = switch (page) {
      'trabalhos' => TrabalhosScreen(mode: widget.mode),
      'bancada' => const BancadaScreen(),
      'pedidos' => PedidosScreen(mode: widget.mode),
      'clientes' => const ClientesScreen(),
      'stl' => const StlScreen(),
      'mensagens' => const MensagensScreen(),
      'notificacoes' => const NotificacoesScreen(),
      'equipa' => const EquipaScreen(),
      'config' => const ConfigScreen(),
      _ => DashboardScreen(
        mode: widget.mode,
        onOpen: (id) => setState(() => page = id),
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == 'clinica' ? 'Portal da Clínica' : 'Backoffice LAB CD',
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar dados',
            onPressed: syncing ? null : () => _sync(app),
            icon: syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          if (unread > 0)
            IconButton(
              tooltip: 'Ver notificações por ler',
              onPressed: () => setState(() => page = 'notificacoes'),
              icon: Badge.count(
                count: unread,
                backgroundColor: LcdColors.gold,
                textColor: LcdColors.ink,
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          IconButton(
            tooltip: 'Terminar sessão',
            onPressed: () async {
              await app.logout();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const PublicHomeScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: LcdColors.bgElevated,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LabCdBrandLockup(
                      markHeight: 30,
                      subtitle: 'Portal LAB CD',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.nome,
                      style: const TextStyle(
                        color: LcdColors.gold,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      papelNome(s.papel),
                      style: const TextStyle(
                        color: LcdColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    for (final item in nav)
                      ListTile(
                        leading: Icon(
                          item.icon,
                          color: page == item.id
                              ? LcdColors.gold
                              : LcdColors.muted,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            color: page == item.id
                                ? LcdColors.gold
                                : LcdColors.cream,
                            fontWeight: page == item.id
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        selected: page == item.id,
                        selectedTileColor: LcdColors.gold.withValues(
                          alpha: 0.14,
                        ),
                        onTap: () {
                          setState(() => page = item.id);
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.public, color: LcdColors.muted),
                title: const Text('Website público'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PublicHomeScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DesktopNavigation(
                  items: nav,
                  page: page,
                  user: s,
                  unread: unread,
                  onSelect: (id) => setState(() => page = id),
                  onWebsite: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PublicHomeScreen()),
                  ),
                ),
                Expanded(child: _ContentFrame(child: content)),
              ],
            )
          : _ContentFrame(child: content),
      bottomNavigationBar: wide || bottomNavItems.length < 2
          ? null
          : NavigationBar(
              selectedIndex: selectedBottomIdx >= 0 ? selectedBottomIdx : 0,
              onDestinationSelected: (idx) =>
                  setState(() => page = bottomNavItems[idx].id),
              destinations: [
                for (final item in bottomNavItems)
                  NavigationDestination(
                    icon: item.id == 'notificacoes' && unread > 0
                        ? Badge.count(
                            count: unread,
                            backgroundColor: LcdColors.gold,
                            textColor: LcdColors.ink,
                            child: Icon(item.icon),
                          )
                        : Icon(item.icon),
                    label: item.label,
                  ),
              ],
            ),
    );
  }
}

class _ContentFrame extends StatelessWidget {
  const _ContentFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: child,
      ),
    );
  }
}

class _DesktopNavigation extends StatelessWidget {
  const _DesktopNavigation({
    required this.items,
    required this.page,
    required this.user,
    required this.unread,
    required this.onSelect,
    required this.onWebsite,
  });

  final List<_NavItem> items;
  final String page;
  final Session user;
  final int unread;
  final ValueChanged<String> onSelect;
  final VoidCallback onWebsite;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 264,
      decoration: const BoxDecoration(
        color: LcdColors.bgElevated,
        border: Border(right: BorderSide(color: LcdColors.line)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LabCdBrandLockup(
                    markHeight: 30,
                    subtitle: 'Portal LAB CD',
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.nome,
                    style: const TextStyle(
                      color: LcdColors.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    papelNome(user.papel),
                    style: const TextStyle(
                      color: LcdColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  for (final item in items)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        item.icon,
                        color: page == item.id
                            ? LcdColors.gold
                            : LcdColors.muted,
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          color: page == item.id
                              ? LcdColors.gold
                              : LcdColors.cream,
                          fontWeight: page == item.id
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: item.id == 'notificacoes' && unread > 0
                          ? CircleAvatar(
                              radius: 11,
                              backgroundColor: LcdColors.gold,
                              child: Text(
                                '$unread',
                                style: const TextStyle(
                                  color: LcdColors.ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : null,
                      selected: page == item.id,
                      selectedTileColor: LcdColors.gold.withValues(alpha: 0.14),
                      onTap: () => onSelect(item.id),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.public, color: LcdColors.muted),
              title: const Text('Website público'),
              onTap: onWebsite,
            ),
          ],
        ),
      ),
    );
  }
}

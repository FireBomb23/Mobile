// O que é: Ponto de entrada da aplicação Flutter do portal LAB Catarina Domingos.
// Para a defesa: Inicializa a formatação de datas em pt_PT, cria o AppState global
// com Provider e decide automaticamente entre mostrar a página pública ou o portal
// autenticado consoante exista sessão ativa.

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'screens/portal_shell.dart';
import 'screens/public_home.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// Arranque da aplicação: prepara o binding, a localização e lança o boot assíncrono do estado.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_PT', null);
  final app = AppState();
  runApp(
    ChangeNotifierProvider<AppState>.value(value: app, child: const LabCdApp()),
  );
  app.boot();
}

/// Widget raiz que aplica o tema escuro e alterna entre a vitrine pública e o portal.
class LabCdApp extends StatelessWidget {
  const LabCdApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: 'LAB CD · Catarina Domingos',
      debugShowCheckedModeBanner: false,
      theme: LcdTheme.dark(),
      home: app.session != null
          ? PortalShell(mode: app.session!.papel)
          : const PublicHomeScreen(),
    );
  }
}

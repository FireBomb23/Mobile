import 'package:flutter/material.dart';

import 'defrotas.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LabCdApp());
}

class LabCdApp extends StatelessWidget {
  const LabCdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'LAB CD — Catarina Domingos',
      debugShowCheckedModeBanner: false,
      theme: LcdTheme.dark,
      routerConfig: rotas,
    );
  }
}

// O que é: Testes unitários e de widgets para validar o tema, página pública, login, privacidade da clínica e odontograma.
// Para a defesa: Demonstra que os componentes críticos de interface e as regras de visibilidade (ex.: clínica nunca vê etapas internas) são verificados automaticamente.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lab_cd_app/models.dart';
import 'package:lab_cd_app/screens/login_sheet.dart';
import 'package:lab_cd_app/screens/portal_shell.dart';
import 'package:lab_cd_app/screens/public_home.dart';
import 'package:lab_cd_app/screens/trabalho_detail.dart';
import 'package:lab_cd_app/state/app_state.dart';
import 'package:lab_cd_app/theme.dart';
import 'package:lab_cd_app/widgets/brand_logo.dart';
import 'package:lab_cd_app/widgets/odontogram.dart';
import 'package:provider/provider.dart';

/// Envolve um widget em `MaterialApp` com `AppState` injetado e tamanho de ecrã simulado.
Widget _wrapWithApp(
  AppState app,
  Widget child, {
  Size size = const Size(390, 844),
}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ChangeNotifierProvider<AppState>.value(
      value: app,
      child: MaterialApp(theme: LcdTheme.dark(), home: child),
    ),
  );
}

/// Ponto de entrada da suíte de testes de interface e helpers do tema.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('pt_PT', null);
  });

  test('AppState initialization and unified palette tokens', () {
    final app = AppState();
    expect(app.db.clinicas.isNotEmpty, true);
    expect(app.db.trabalhos.isNotEmpty, true);
    expect(LcdColors.gold, const Color(0xFFE4C524));
    expect(LcdColors.navy, const Color(0xFF21244A));
    expect(LcdColors.navyDeep, const Color(0xFF171A3A));
    expect(estadoNome('em_processamento'), 'Em produção');
    expect(formatDoctorName('Dra. Helena Duarte'), 'Dra. Helena Duarte');
    expect(formatOmd('OMD 10482'), 'OMD 10482');
    expect(pluralPt(1, 'dia', 'dias'), '1 dia');
    expect(pluralPt(3, 'dia', 'dias'), '3 dias');
  });

  testWidgets(
    'PublicHomeScreen renders unified copy and logo at mobile width without placeholders',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final app = AppState();
      await tester.pumpWidget(_wrapWithApp(app, const PublicHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(LabCdLogo), findsWidgets);
      expect(find.text('Pedir orçamento'), findsWidgets);
      expect(find.textContaining('morada a confirmar'), findsNothing);
      expect(find.textContaining('+351 000 000 000'), findsNothing);
      expect(find.textContaining('Testemunhos de exemplo'), findsNothing);
    },
  );

  testWidgets('LoginSheet switches between Email and Cédula OMD', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final app = AppState();
    await tester.pumpWidget(
      _wrapWithApp(
        app,
        const Scaffold(body: LoginSheet()),
        size: const Size(430, 900),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LabCdLogo), findsOneWidget);
    expect(find.text('Email'), findsWidgets);
    expect(find.text('Cédula OMD'), findsOneWidget);

    await tester.tap(find.text('Cédula OMD'));
    await tester.pumpAndSettle();
    expect(find.text('Número de cédula OMD'), findsOneWidget);
  });

  testWidgets(
    'PortalShell enforces clinic privacy and shows adaptive NavigationBar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final app = AppState();
      app.session = Session(
        utilizadorId: 'cli-1',
        papel: 'clinica',
        nome: 'Clínica Sorriso do Atlântico',
        expiraEm: DateTime.now()
            .add(const Duration(hours: 8))
            .millisecondsSinceEpoch,
      );

      await tester.pumpWidget(
        _wrapWithApp(app, const PortalShell(mode: 'clinica')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Portal da Clínica'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithApp(app, const TrabalhoDetailScreen(trabalhoId: 'trab-1a')),
      );
      await tester.pumpAndSettle();

      // Clinic must never see internal stage workflow
      expect(find.text('Fluxo técnico de etapas'), findsNothing);
      expect(find.text('CAD CAM'), findsNothing);
    },
  );

  testWidgets('Odontogram toggles FDI teeth and updates summary', (
    tester,
  ) async {
    final selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: LcdTheme.dark(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Odontogram(
              selected: selected,
              onToggle: (d) => setState(
                () =>
                    selected.contains(d) ? selected.remove(d) : selected.add(d),
              ),
              onClear: () => setState(selected.clear),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Arcada superior'), findsOneWidget);
    await tester.tap(find.text('11'));
    await tester.pump();
    expect(selected, ['11']);
    expect(find.text('Dentes selecionados (1): 11'), findsOneWidget);
  });
}

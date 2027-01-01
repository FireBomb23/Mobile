import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_cd_app/screens/login.dart';
import 'package:lab_cd_app/services/basededados.dart';
import 'package:lab_cd_app/theme.dart';
import 'package:lab_cd_app/widgets/odontogram.dart';

void main() {
  test('Basededados gera e valida hash SHA-256 com salt aleatório', () {
    final bd = Basededados();
    final hash = bd.calcularHash('segredo2026');
    expect(hash.contains(':'), isTrue);
    expect(bd.verificarPassword('segredo2026', hash), isTrue);
    expect(bd.verificarPassword('errada', hash), isFalse);
  });

  testWidgets('PaginaLogin preenche credenciais de avaliação', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: LcdTheme.dark, home: const PaginaLogin()),
    );
    expect(find.text('Email ou Utilizador'), findsOneWidget);
    await tester.tap(find.text('Clínica · clinica@demo.pt'));
    await tester.pumpAndSettle();
    expect(find.text('demo2025'), findsOneWidget);
  });

  testWidgets('Odontogram seleciona dentes FDI', (tester) async {
    var selecionados = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: LcdTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) => Odontogram(
                selected: selecionados,
                onToggle: (d) => setState(() {
                  if (selecionados.contains(d)) {
                    selecionados.remove(d);
                  } else {
                    selecionados.add(d);
                  }
                }),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('11'));
    await tester.pump();
    expect(selecionados, contains('11'));
  });
}

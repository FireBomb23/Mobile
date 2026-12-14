// O que é: Funções auxiliares partilhadas pelos ecrãs do portal.
// Para a defesa: Padroniza a execução de ações assíncronas na interface com feedback imediato em SnackBar em caso de sucesso ou erro.

import 'package:flutter/material.dart';

/// Executa uma ação assíncrona na UI mostrando feedback ou mensagem de erro.
Future<void> runUiAction(
  BuildContext context,
  Future<void> Function() action, {
  String? successMessage,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (successMessage != null) {
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    }
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
    );
  }
}

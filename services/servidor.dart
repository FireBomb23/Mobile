import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Camada de comunicação HTTP com a API REST Django (ADM — Aulas 8, 9 e 10).
class Servidor {
  Servidor({String? url, http.Client? client})
      : url = (url ?? const String.fromEnvironment('LABCD_API_URL')).isNotEmpty
            ? (url ?? const String.fromEnvironment('LABCD_API_URL'))
                .replaceAll(RegExp(r'/$'), '')
            : _urlPorDefeito,
        _client = client ?? http.Client();

  final String url;
  final http.Client _client;

  static String get _urlPorDefeito {
    if (kReleaseMode) {
      return 'https://labcd-api.onrender.com/api';
    }
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux) {
      return 'http://127.0.0.1:8000/api';
    }
    return 'http://10.0.2.2:8000/api';
  }

  /// Autenticação por email/username + palavra-passe (`POST /api/auth/login/`).
  Future<Map<String, dynamic>?> login(String email, String password) async {
    final resultado = await _client.post(
      Uri.parse('$url/auth/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (resultado.statusCode == 200) {
      return jsonDecode(utf8.decode(resultado.bodyBytes))
          as Map<String, dynamic>;
    }
    if (resultado.statusCode == 401 || resultado.statusCode == 400) {
      return null;
    }
    throw Exception('Erro inesperado do servidor (${resultado.statusCode}).');
  }

  /// Autenticação por Cédula OMD + PIN (`POST /api/auth/omd-login/`).
  Future<Map<String, dynamic>?> loginOmd(String omd, String pin) async {
    final resultado = await _client.post(
      Uri.parse('$url/auth/omd-login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'omd': omd, 'pin': pin}),
    );
    if (resultado.statusCode == 200) {
      return jsonDecode(utf8.decode(resultado.bodyBytes))
          as Map<String, dynamic>;
    }
    if (resultado.statusCode == 401 || resultado.statusCode == 400) {
      return null;
    }
    throw Exception('Erro no login OMD (${resultado.statusCode}).');
  }

  /// Aula 10 — Sincronização incremental (`GET /api/sync/?desde=...`).
  Future<Map<String, dynamic>> sincronizar(
    String token, {
    String? desde,
  }) async {
    final query = desde != null && desde.isNotEmpty
        ? '?desde=${Uri.encodeQueryComponent(desde)}'
        : '';
    final resultado = await _client.get(
      Uri.parse('$url/sync/$query'),
      headers: {'Authorization': 'Token $token'},
    );
    if (resultado.statusCode == 200) {
      return jsonDecode(utf8.decode(resultado.bodyBytes))
          as Map<String, dynamic>;
    }
    throw Exception('Erro ao sincronizar (${resultado.statusCode}).');
  }

  /// Aula 10 — Envio de etapa atualizada no padrão Outbox (`PATCH /api/etapas/<id>/`).
  Future<bool> atualizarEtapa(
    String token,
    int etapaId,
    Map<String, dynamic> dados,
  ) async {
    try {
      final resultado = await _client.patch(
        Uri.parse('$url/etapas/$etapaId/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'estado': dados['estado'],
          'resultado': dados['resultado'] ?? 'finalizado',
        }),
      );
      return resultado.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Submissão de novo pedido clínico (`POST /api/pedidos-trabalho/`).
  Future<bool> criarPedido(
    String token, {
    required String paciente,
    required String descricao,
    required List<int> dentes,
    String notas = '',
  }) async {
    try {
      final resultado = await _client.post(
        Uri.parse('$url/pedidos-trabalho/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'paciente': paciente,
          'descricao': descricao,
          'dentes': dentes,
          'notas': notas,
        }),
      );
      return resultado.statusCode == 201 || resultado.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Envio de mensagem no portal (`POST /api/mensagens/`).
  Future<bool> enviarMensagem(String token, String texto) async {
    try {
      final resultado = await _client.post(
        Uri.parse('$url/mensagens/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'texto': texto}),
      );
      return resultado.statusCode == 201 || resultado.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

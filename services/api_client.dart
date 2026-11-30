import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = (baseUrl ?? const String.fromEnvironment('LABCD_API_URL')).isNotEmpty
            ? (baseUrl ?? const String.fromEnvironment('LABCD_API_URL')).replaceAll(RegExp(r'/$'), '')
            : _defaultBaseUrl,
        _client = httpClient ?? http.Client();

  static String get _defaultBaseUrl {
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux) {
      return 'http://127.0.0.1:8000/api';
    }
    return 'http://10.0.2.2:8000/api';
  }

  final String baseUrl;
  final http.Client _client;
  String? _token;

  Future<void> restoreToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('labcd-api-token');
    } catch (_) {}
  }

  Future<void> _saveToken(String? token) async {
    _token = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token == null) {
        await prefs.remove('labcd-api-token');
      } else {
        await prefs.setString('labcd-api-token', token);
      }
    } catch (_) {}
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Token $_token',
      };

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri)..headers.addAll({..._headers, ...?headers});
    if (body != null) request.body = jsonEncode(body);
    final response = await _client.send(request);
    final rawBytes = await response.stream.toBytes();
    final text = utf8.decode(rawBytes);
    dynamic data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = text;
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _extractErrorMessage(data, response.statusCode);
      throw ApiException(message, statusCode: response.statusCode);
    }
    return data;
  }

  String _extractErrorMessage(dynamic data, int statusCode) {
    if (data is Map<String, dynamic>) {
      final raw = data['detail'] ?? data['error'] ?? data.values.firstOrNull;
      if (raw is List && raw.isNotEmpty) return raw.first.toString();
      if (raw != null) return raw.toString();
    }
    return 'Erro HTTP $statusCode.';
  }

  Future<Map<String, dynamic>> _postMap(String path, {Object? body}) async {
    final data = await _request('POST', path, body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _postMap('/auth/login/', body: {'email': email, 'password': password});
    await _saveToken(data['token'] as String?);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<Map<String, dynamic>> loginOmd(String omd, String pin) async {
    final data = await _postMap('/auth/omd-login/', body: {'omd': omd, 'pin': pin});
    await _saveToken(data['token'] as String?);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<Map<String, dynamic>> currentUser() async {
    final data = await _request('GET', '/auth/me/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> bootstrap() async {
    final data = await _request('GET', '/bootstrap/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout/');
    } finally {
      await _saveToken(null);
    }
  }

  Future<Map<String, dynamic>> createWorkRequest(Map<String, dynamic> body) =>
      _postMap('/work-requests/', body: body);

  Future<Map<String, dynamic>> acceptWorkRequest(String id) =>
      _postMap('/pedidos-trabalho/${Uri.encodeComponent(id)}/accept/');

  Future<Map<String, dynamic>> rejectWorkRequest(String id) =>
      _postMap('/pedidos-trabalho/${Uri.encodeComponent(id)}/reject/');

  Future<Map<String, dynamic>> advanceWork(
    String id, {
    String? nextStageId,
    String? assignedTo,
    bool includeAssignedTo = false,
  }) =>
      _postMap(
        '/trabalhos/${Uri.encodeComponent(id)}/advance/',
        body: {
          'proximaEtapaId': ?nextStageId,
          if (includeAssignedTo) 'atribuidoA': assignedTo,
        },
      );

  Future<Map<String, dynamic>> assignWork(String id, String? collaboratorId) =>
      _postMap(
        '/trabalhos/${Uri.encodeComponent(id)}/assign/',
        body: {'colaboradorId': collaboratorId},
      );

  Future<Map<String, dynamic>> holdWork(String id, String reason) =>
      _postMap(
        '/trabalhos/${Uri.encodeComponent(id)}/hold/',
        body: {'motivo': reason},
      );

  Future<Map<String, dynamic>> resumeWork(String id) =>
      _postMap('/trabalhos/${Uri.encodeComponent(id)}/resume/');

  Future<Map<String, dynamic>> deliverWork(String id) =>
      _postMap('/trabalhos/${Uri.encodeComponent(id)}/deliver/');

  Future<Map<String, dynamic>> createSolicitation({
    required String workId,
    required String type,
    required String reason,
    String? doctorId,
  }) =>
      _postMap(
        '/solicitacoes/',
        body: {
          'trabalhoId': workId,
          'tipo': type,
          'motivo': reason,
          if (doctorId != null && doctorId.isNotEmpty) 'medicoId': doctorId,
        },
      );

  Future<Map<String, dynamic>> decideSolicitation(String id, bool accepted) =>
      _postMap(
        '/solicitacoes/${Uri.encodeComponent(id)}/decide/',
        body: {'aceite': accepted},
      );

  Future<Map<String, dynamic>> addNote({
    required String workId,
    required String content,
    bool visibleToClinic = true,
  }) =>
      _postMap(
        '/notas/',
        body: {
          'trabalhoId': workId,
          'conteudo': content,
          'visivelClinica': visibleToClinic,
        },
      );

  Future<Map<String, dynamic>> updateClinicActive(String clinicId, bool active) async {
    final data = await _request(
      'PATCH',
      '/clinicas/${Uri.encodeComponent(clinicId)}/',
      body: {'ativa': active},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> sendMessage(String text, {String? workId}) =>
      _postMap(
        '/messages/',
        body: {
          'texto': text,
          'trabalhoId': ?workId,
        },
      );

  Future<Map<String, dynamic>> markNotificationRead(String id) =>
      _postMap('/notifications/${Uri.encodeComponent(id)}/read/');

  Future<Map<String, dynamic>> submitContact({
    required String name,
    required String email,
    required String subject,
    required String message,
  }) =>
      _postMap(
        '/public/contact/',
        body: {
          'nome': name,
          'email': email,
          'assunto': subject,
          'mensagem': message,
        },
      );

  Future<Map<String, dynamic>> subscribeNewsletter(
    String email, {
    required bool consent,
  }) =>
      _postMap(
        '/public/newsletter/',
        body: {
          'email': email,
          'consentimento': consent,
        },
      );

  Future<Map<String, dynamic>> requestPasswordReset(String email) =>
      _postMap('/auth/password-reset/request/', body: {'email': email});

  Future<Map<String, dynamic>> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
  }) =>
      _postMap(
        '/auth/password-reset/confirm/',
        body: {'email': email, 'codigo': code, 'password': password},
      );

  Future<Map<String, dynamic>> uploadStl(String workId, PlatformFile file) async {
    final uri = Uri.parse('$baseUrl/files/');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Token $_token',
      })
      ..fields['trabalhoId'] = workId
      ..fields['nome'] = file.name;
    final bytes = file.bytes;
    if (bytes == null) throw const ApiException('Não foi possível ler os dados do ficheiro STL.');
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));
    final response = await _client.send(request);
    final rawBytes = await response.stream.toBytes();
    final text = utf8.decode(rawBytes);
    final data = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_extractErrorMessage(data, response.statusCode), statusCode: response.statusCode);
    }
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Uint8List> downloadStl(String fileId) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/files/${Uri.encodeComponent(fileId)}/download/'),
      headers: {'Accept': 'application/octet-stream', if (_token != null) 'Authorization': 'Token $_token'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('Falha ao descarregar o ficheiro STL.', statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }
}

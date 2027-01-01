import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Gestão de ficheiros locais, download binário (`bodyBytes`) e upload
/// `multipart/form-data` (ADM — Aulas 11 e 12).
class Ficheiro {
  const Ficheiro();

  Future<Directory> _diretorio({required bool persistente}) {
    return persistente
        ? getApplicationDocumentsDirectory()
        : getTemporaryDirectory();
  }

  String nomeLocal(Map<String, dynamic> dados) =>
      '${dados['id']}_${dados['nome']}';

  Future<File> caminho(
    String nome, {
    bool persistente = false,
  }) async {
    final dir = await _diretorio(persistente: persistente);
    return File('${dir.path}/$nome');
  }

  Future<File> guardar(
    List<int> dados,
    String nome, {
    bool persistente = false,
  }) async {
    final ficheiro = await caminho(nome, persistente: persistente);
    return ficheiro.writeAsBytes(dados);
  }

  Future<List<int>?> ler(
    String nome, {
    bool persistente = false,
  }) async {
    final ficheiro = await caminho(nome, persistente: persistente);
    if (!await ficheiro.exists()) return null;
    return ficheiro.readAsBytes();
  }

  /// Aula 11 — Download binário com `bodyBytes` e gravação persistente.
  Future<File> descarregarDoTrabalho(
    Map<String, dynamic> dados, {
    String? token,
  }) async {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    final resposta = await http.get(
      Uri.parse(dados['url'] as String),
      headers: headers,
    );
    if (resposta.statusCode != 200) {
      throw Exception('Erro ao descarregar ficheiro (${resposta.statusCode}).');
    }
    return guardar(resposta.bodyBytes, nomeLocal(dados), persistente: true);
  }

  Future<File> obterOuDescarregar(
    Map<String, dynamic> dados, {
    String? token,
  }) async {
    final local = await caminho(nomeLocal(dados), persistente: true);
    if (await local.exists()) return local;
    return descarregarDoTrabalho(dados, token: token);
  }

  /// Aula 11/12 — Upload `multipart/form-data` para ficheiros STL ou fotografias.
  Future<bool> enviar(
    String url,
    String token,
    File local, {
    required int trabalhoId,
    required String tipo,
    String visibilidade = 'interna',
  }) async {
    try {
      final pedido = http.MultipartRequest('POST', Uri.parse(url))
        ..headers['Authorization'] = 'Token $token'
        ..fields['id_trabalho'] = '$trabalhoId'
        ..fields['trabalho_id'] = '$trabalhoId'
        ..fields['tipo'] = tipo
        ..fields['visibilidade'] = visibilidade
        ..files.add(
          await http.MultipartFile.fromPath('ficheiro', local.path),
        );
      final resposta = await pedido.send();
      return resposta.statusCode == 201 || resposta.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

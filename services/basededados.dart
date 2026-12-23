import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'ficheiro.dart';
import 'servidor.dart';

/// Singleton SQLite local (ADM — Aulas 6, 9, 10, 11 e 12).
/// Gere utilizadores com hash `salt:sha256`, sincronização incremental,
/// padrão Outbox (`pendente_envio`) e fila local `fotos_pendentes`.
class Basededados {
  static final Basededados _instance = Basededados._internal();
  static Database? _database;

  factory Basededados() => _instance;
  Basededados._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _inicializar();
    return _database!;
  }

  Future<Database> _inicializar() async {
    final caminho = join(await getDatabasesPath(), 'labcd_local.db');
    return openDatabase(
      caminho,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE utilizadores (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            login TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            token TEXT NOT NULL,
            nome TEXT,
            perfil TEXT,
            cliente_id INTEGER,
            ultima_sincronizacao TEXT,
            sessao_ativa INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE trabalhos (
            id INTEGER PRIMARY KEY,
            referencia TEXT,
            descricao TEXT,
            tipo_trabalho TEXT,
            estado TEXT,
            paciente TEXT,
            clinica_nome TEXT,
            percentagem INTEGER DEFAULT 0,
            data_entrega TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE etapas (
            id INTEGER PRIMARY KEY,
            trabalho_id INTEGER NOT NULL,
            nome TEXT NOT NULL,
            ordem INTEGER DEFAULT 1,
            estado TEXT NOT NULL,
            trabalho_descricao TEXT,
            pendente_envio INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE ficheiros (
            id INTEGER PRIMARY KEY,
            trabalho_id INTEGER NOT NULL,
            nome TEXT NOT NULL,
            formato TEXT,
            tipo TEXT,
            url TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE clientes (
            id INTEGER PRIMARY KEY,
            nome TEXT NOT NULL,
            nif TEXT,
            email TEXT,
            telefone TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE fotos_pendentes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            trabalho_id INTEGER NOT NULL,
            caminho_local TEXT NOT NULL,
            tipo TEXT NOT NULL,
            visibilidade TEXT NOT NULL,
            criado_em TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // --- Hash SHA-256 com salt aleatório (Aula 9) ---

  String _gerarSalt() {
    final aleatorio = Random.secure();
    final valores = List<int>.generate(16, (_) => aleatorio.nextInt(256));
    return base64Url.encode(valores);
  }

  String calcularHash(String password, [String? saltExistente]) {
    final salt = saltExistente ?? _gerarSalt();
    final hash = sha256.convert(utf8.encode(salt + password)).toString();
    return '$salt:$hash';
  }

  bool verificarPassword(String password, String hashGuardado) {
    final partes = hashGuardado.split(':');
    if (partes.length != 2) return false;
    return calcularHash(password, partes[0]) == hashGuardado;
  }

  // --- Utilizadores e Login Offline-First (Aula 9) ---

  Future<void> _definirSessaoAtiva(String login) async {
    final bd = await database;
    await bd.rawUpdate('UPDATE utilizadores SET sessao_ativa = 0');
    await bd.rawUpdate(
      'UPDATE utilizadores SET sessao_ativa = 1 WHERE login = ?',
      [login],
    );
  }

  Future<void> guardarUtilizador(
    String login,
    String password,
    Map<String, dynamic> dadosLogin,
  ) async {
    final bd = await database;
    await bd.rawInsert(
      '''
      INSERT OR REPLACE INTO utilizadores
        (login, password_hash, token, nome, perfil, cliente_id, sessao_ativa)
      VALUES (?, ?, ?, ?, ?, ?, 1)
      ''',
      [
        login,
        calcularHash(password),
        dadosLogin['token'] as String,
        dadosLogin['nome'] as String?,
        dadosLogin['perfil'] as String?,
        dadosLogin['cliente_id'] as int?,
      ],
    );
    await _definirSessaoAtiva(login);
  }

  Future<bool> validarUtilizador(
    String login,
    String password, {
    Servidor? servidor,
  }) async {
    final bd = await database;
    final resultado = await bd.rawQuery(
      'SELECT password_hash FROM utilizadores WHERE login = ?',
      [login],
    );

    if (resultado.isNotEmpty) {
      final valido = verificarPassword(
        password,
        resultado.first['password_hash'] as String,
      );
      if (valido) {
        await _definirSessaoAtiva(login);
      }
      return valido;
    }

    final api = servidor ?? Servidor();
    final dadosLogin = await api.login(login, password);
    if (dadosLogin == null) return false;

    await guardarUtilizador(login, password, dadosLogin);
    return true;
  }

  Future<bool> validarUtilizadorOmd(
    String omd,
    String pin, {
    Servidor? servidor,
  }) async {
    final api = servidor ?? Servidor();
    final dadosLogin = await api.loginOmd(omd, pin);
    if (dadosLogin == null) return false;
    await guardarUtilizador(omd.toUpperCase(), pin, dadosLogin);
    return true;
  }

  Future<void> terminarSessao() async {
    final bd = await database;
    await bd.rawUpdate('UPDATE utilizadores SET sessao_ativa = 0');
  }

  Future<Map<String, dynamic>?> obterUtilizadorAtivo() async {
    final bd = await database;
    final resultado = await bd.rawQuery(
      'SELECT * FROM utilizadores WHERE sessao_ativa = 1 LIMIT 1',
    );
    return resultado.isNotEmpty ? resultado.first : null;
  }

  // --- Sincronização Incremental (Aula 10) ---

  Future<void> sincronizarComServidor({Servidor? servidor}) async {
    final ativo = await obterUtilizadorAtivo();
    if (ativo == null) return;
    final token = ativo['token'] as String;
    final desde = ativo['ultima_sincronizacao'] as String?;
    final api = servidor ?? Servidor();

    // 1. Envia primeiro alterações pendentes (Outbox) e fotos pendentes
    await enviarAlteracoesPendentes(token, servidor: api);
    await enviarFotosPendentes(token, servidor: api);

    // 2. Pede novidades ao servidor desde `ultima_sincronizacao`
    final dados = await api.sincronizar(token, desde: desde);
    final bd = await database;

    for (final t in (dados['trabalhos'] as List<dynamic>? ?? const [])) {
      final m = t as Map<String, dynamic>;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO trabalhos
          (id, referencia, descricao, tipo_trabalho, estado, paciente, clinica_nome, percentagem, data_entrega)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          m['idTrabalho'] ?? int.tryParse('${m['id']}') ?? 0,
          m['referencia'] ?? '',
          m['descricao'] ?? '',
          m['tipoTrabalho'] ?? '',
          m['estadoBd'] ?? m['estado'] ?? '',
          m['paciente'] ?? '',
          m['clinicaNome'] ?? '',
          m['percentagem'] ?? 0,
          m['dataEntrega'] ?? '',
        ],
      );
    }

    for (final e in (dados['etapas'] as List<dynamic>? ?? const [])) {
      final m = e as Map<String, dynamic>;
      final id = m['id'] as int;
      // Não sobrescreve etapa com alteração local pendente de envio
      final pendente = await bd.rawQuery(
        'SELECT pendente_envio FROM etapas WHERE id = ? AND pendente_envio = 1',
        [id],
      );
      if (pendente.isNotEmpty) continue;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO etapas
          (id, trabalho_id, nome, ordem, estado, trabalho_descricao, pendente_envio)
        VALUES (?, ?, ?, ?, ?, ?, 0)
        ''',
        [
          id,
          m['trabalho_id'] ?? 0,
          m['nome'] ?? '',
          m['ordem'] ?? 1,
          m['estado'] ?? 'Pendente',
          m['trabalho_descricao'] ?? '',
        ],
      );
    }

    for (final f in (dados['ficheiros'] as List<dynamic>? ?? const [])) {
      final m = f as Map<String, dynamic>;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO ficheiros (id, trabalho_id, nome, formato, tipo, url)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        [
          m['id'] ?? 0,
          m['trabalho_id'] ?? 0,
          m['nome'] ?? '',
          m['formato'] ?? 'STL',
          m['tipo'] ?? 'stl',
          m['url'] ?? '',
        ],
      );
    }

    for (final c in (dados['clientes'] as List<dynamic>? ?? const [])) {
      final m = c as Map<String, dynamic>;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO clientes (id, nome, nif, email, telefone)
        VALUES (?, ?, ?, ?, ?)
        ''',
        [
          m['id_clinica'] ?? 0,
          m['nome'] ?? '',
          m['nif'] ?? '',
          m['email'] ?? '',
          m['telefone'] ?? '',
        ],
      );
    }

    final agora = dados['servidor_agora'] as String?;
    if (agora != null && agora.isNotEmpty) {
      await bd.rawUpdate(
        'UPDATE utilizadores SET ultima_sincronizacao = ? WHERE login = ?',
        [agora, ativo['login']],
      );
    }
  }

  // --- Leituras Locais para FutureBuilder ---

  Future<List<Map<String, dynamic>>> obterTrabalhosMap() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM trabalhos ORDER BY id DESC');
  }

  Future<List<String>> obterTrabalhosFormatados() async {
    final linhas = await obterTrabalhosMap();
    return linhas
        .map((t) => '#${t['id']} — ${t['referencia']} (${t['estado']})')
        .toList();
  }

  Future<List<Map<String, dynamic>>> obterClientes() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM clientes ORDER BY nome ASC');
  }

  Future<List<Map<String, dynamic>>> obterEtapasPorConcluir() async {
    final bd = await database;
    return bd.rawQuery(
      "SELECT * FROM etapas WHERE estado != 'Concluída' ORDER BY trabalho_id, ordem",
    );
  }

  Future<List<Map<String, dynamic>>> obterFicheiros() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM ficheiros ORDER BY id DESC');
  }

  // --- Padrão Outbox (Aula 10) ---

  Future<void> marcarEtapaConcluida(int etapaId) async {
    final bd = await database;
    await bd.rawUpdate(
      "UPDATE etapas SET estado = 'Concluída', pendente_envio = 1 WHERE id = ?",
      [etapaId],
    );
  }

  Future<int> enviarAlteracoesPendentes(
    String token, {
    Servidor? servidor,
  }) async {
    final bd = await database;
    final pendentes = await bd.rawQuery(
      'SELECT * FROM etapas WHERE pendente_envio = 1',
    );
    final api = servidor ?? Servidor();
    var enviados = 0;
    for (final etapa in pendentes) {
      final ok = await api.atualizarEtapa(
        token,
        etapa['id'] as int,
        {'estado': 'concluida', 'resultado': 'finalizado'},
      );
      if (ok) {
        await bd.rawUpdate(
          'UPDATE etapas SET pendente_envio = 0 WHERE id = ?',
          [etapa['id']],
        );
        enviados++;
      }
    }
    return enviados;
  }

  // --- Fila Local de Fotografias (Aula 12) ---

  Future<int> guardarFotoPendente({
    required int trabalhoId,
    required String caminhoLocal,
    String tipo = 'imagem',
    String visibilidade = 'interna',
  }) async {
    final bd = await database;
    return bd.rawInsert(
      '''
      INSERT INTO fotos_pendentes (trabalho_id, caminho_local, tipo, visibilidade, criado_em)
      VALUES (?, ?, ?, ?, ?)
      ''',
      [
        trabalhoId,
        caminhoLocal,
        tipo,
        visibilidade,
        DateTime.now().toIso8601String(),
      ],
    );
  }

  Future<List<Map<String, dynamic>>> obterFotosPendentes() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM fotos_pendentes ORDER BY id DESC');
  }

  Future<int> enviarFotosPendentes(
    String token, {
    Servidor? servidor,
  }) async {
    final bd = await database;
    final pendentes = await obterFotosPendentes();
    final api = servidor ?? Servidor();
    const ficheiro = Ficheiro();
    var enviadas = 0;
    for (final foto in pendentes) {
      final file = File(foto['caminho_local'] as String);
      if (!await file.exists()) {
        await bd.rawDelete(
          'DELETE FROM fotos_pendentes WHERE id = ?',
          [foto['id']],
        );
        continue;
      }
      final ok = await ficheiro.enviar(
        '${api.url}/fotografias/',
        token,
        file,
        trabalhoId: foto['trabalho_id'] as int,
        tipo: foto['tipo'] as String,
        visibilidade: foto['visibilidade'] as String,
      );
      if (ok) {
        await bd.rawDelete(
          'DELETE FROM fotos_pendentes WHERE id = ?',
          [foto['id']],
        );
        enviadas++;
      }
    }
    return enviadas;
  }
}

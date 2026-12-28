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
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS utilizadores (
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
      CREATE TABLE IF NOT EXISTS trabalhos (
        id INTEGER PRIMARY KEY,
        referencia TEXT,
        descricao TEXT,
        tipo_trabalho TEXT,
        estado TEXT,
        paciente TEXT,
        clinica_nome TEXT,
        medico_nome TEXT,
        cor TEXT,
        material TEXT,
        natureza TEXT DEFAULT 'digital',
        material_fisico TEXT,
        data_proxima_consulta TEXT,
        data_limite TEXT,
        aceite INTEGER DEFAULT 0,
        motivo_standby TEXT,
        dentes TEXT,
        percentagem INTEGER DEFAULT 0,
        data_entrega TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS etapas (
        id INTEGER PRIMARY KEY,
        trabalho_id INTEGER NOT NULL,
        nome TEXT NOT NULL,
        ordem INTEGER DEFAULT 1,
        estado TEXT NOT NULL,
        trabalho_descricao TEXT,
        colaborador_username TEXT,
        data_inicio TEXT,
        data_fim TEXT,
        pendente_envio INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ficheiros (
        id INTEGER PRIMARY KEY,
        trabalho_id INTEGER NOT NULL,
        nome TEXT NOT NULL,
        formato TEXT,
        tipo TEXT,
        url TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS clientes (
        id INTEGER PRIMARY KEY,
        nome TEXT NOT NULL,
        nif TEXT,
        email TEXT,
        telefone TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS notas (
        id INTEGER PRIMARY KEY,
        trabalho_id INTEGER NOT NULL,
        autor_username TEXT,
        conteudo TEXT NOT NULL,
        visivel_cliente INTEGER NOT NULL DEFAULT 0,
        data_criacao TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS notificacoes (
        id INTEGER PRIMARY KEY,
        trabalho_id INTEGER,
        mensagem TEXT NOT NULL,
        lida INTEGER NOT NULL DEFAULT 0,
        data_criacao TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tipos_trabalho (
        id INTEGER PRIMARY KEY,
        designacao TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cores (
        id INTEGER PRIMARY KEY,
        codigo TEXT NOT NULL,
        designacao TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS medicos (
        id INTEGER PRIMARY KEY,
        nome TEXT NOT NULL,
        clinica_id INTEGER,
        clinica_nome TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS colaboradores (
        id INTEGER PRIMARY KEY,
        username TEXT NOT NULL,
        nome TEXT,
        tipo_utilizador TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS fotos_pendentes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trabalho_id INTEGER NOT NULL,
        caminho_local TEXT NOT NULL,
        tipo TEXT NOT NULL,
        visibilidade TEXT NOT NULL,
        criado_em TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('DROP TABLE IF EXISTS trabalhos');
      await db.execute('DROP TABLE IF EXISTS etapas');
    }
    await _onCreate(db, newVersion);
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
    final chave = omd.trim().toUpperCase();
    final bd = await database;
    final resultado = await bd.rawQuery(
      'SELECT password_hash FROM utilizadores WHERE login = ?',
      [chave],
    );

    if (resultado.isNotEmpty) {
      final valido = verificarPassword(
        pin,
        resultado.first['password_hash'] as String,
      );
      if (valido) {
        await _definirSessaoAtiva(chave);
      }
      return valido;
    }

    final api = servidor ?? Servidor();
    final dadosLogin = await api.loginOmd(chave, pin);
    if (dadosLogin == null) return false;
    await guardarUtilizador(chave, pin, dadosLogin);
    return true;
  }

  Future<void> _limparDadosNegocioLocais() async {
    final bd = await database;
    await bd.rawDelete('DELETE FROM trabalhos');
    await bd.rawDelete('DELETE FROM etapas');
    await bd.rawDelete('DELETE FROM ficheiros');
    await bd.rawDelete('DELETE FROM clientes');
    await bd.rawDelete('DELETE FROM notas');
    await bd.rawDelete('DELETE FROM notificacoes');
    await bd.rawDelete('DELETE FROM tipos_trabalho');
    await bd.rawDelete('DELETE FROM cores');
    await bd.rawDelete('DELETE FROM medicos');
    await bd.rawDelete('DELETE FROM colaboradores');
    await bd.rawDelete('DELETE FROM fotos_pendentes');
  }

  Future<void> terminarSessao() async {
    final bd = await database;
    await bd.rawUpdate(
      'UPDATE utilizadores SET sessao_ativa = 0, ultima_sincronizacao = NULL',
    );
    await _limparDadosNegocioLocais();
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
      final dentesList = (m['dentes'] as List<dynamic>? ?? const [])
          .map((x) => '$x')
          .join(', ');
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO trabalhos
          (id, referencia, descricao, tipo_trabalho, estado, paciente, clinica_nome,
           medico_nome, cor, material, natureza, material_fisico, data_proxima_consulta,
           data_limite, aceite, motivo_standby, dentes, percentagem, data_entrega)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          m['idTrabalho'] ?? int.tryParse('${m['id']}') ?? 0,
          m['referencia'] ?? '',
          m['descricao'] ?? '',
          m['tipoTrabalho'] ?? '',
          m['estadoBd'] ?? m['estado'] ?? '',
          m['paciente'] ?? '',
          m['clinicaNome'] ?? '',
          m['medicoNome'] ?? '',
          m['cor'] ?? '',
          m['material'] ?? '',
          m['natureza'] ?? 'digital',
          m['materialFisicoEnviado'] ?? '',
          m['dataProximaConsulta'] ?? '',
          m['dataLimite'] ?? m['dataEntrega'] ?? '',
          (m['aceite'] == true) ? 1 : 0,
          m['motivoStandby'] ?? '',
          dentesList,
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
          (id, trabalho_id, nome, ordem, estado, trabalho_descricao,
           colaborador_username, data_inicio, data_fim, pendente_envio)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0)
        ''',
        [
          id,
          m['trabalho_id'] ?? 0,
          m['nome'] ?? '',
          m['ordem'] ?? 1,
          m['estado'] ?? 'Pendente',
          m['trabalho_descricao'] ?? '',
          m['colaborador_username'] ?? '',
          m['data_inicio'] ?? '',
          m['data_fim'] ?? '',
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

    for (final n in (dados['notas'] as List<dynamic>? ?? const [])) {
      final m = n as Map<String, dynamic>;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO notas
          (id, trabalho_id, autor_username, conteudo, visivel_cliente, data_criacao)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        [
          m['id_nota'] ?? 0,
          m['id_trabalho'] ?? 0,
          m['autor_username'] ?? '',
          m['conteudo'] ?? '',
          (m['visivel_cliente'] == true) ? 1 : 0,
          '${m['data_criacao'] ?? ''}',
        ],
      );
    }

    for (final nt in (dados['notificacoes'] as List<dynamic>? ?? const [])) {
      final m = nt as Map<String, dynamic>;
      await bd.rawInsert(
        '''
        INSERT OR REPLACE INTO notificacoes
          (id, trabalho_id, mensagem, lida, data_criacao)
        VALUES (?, ?, ?, ?, ?)
        ''',
        [
          m['id_notificacao'] ?? 0,
          m['id_trabalho'],
          m['mensagem'] ?? '',
          (m['lida'] == true) ? 1 : 0,
          '${m['data_criacao'] ?? ''}',
        ],
      );
    }

    for (final tp in (dados['tipos_trabalho'] as List<dynamic>? ?? const [])) {
      final m = tp as Map<String, dynamic>;
      await bd.rawInsert(
        'INSERT OR REPLACE INTO tipos_trabalho (id, designacao) VALUES (?, ?)',
        [m['id_tipo_trabalho'] ?? 0, m['designacao'] ?? ''],
      );
    }

    for (final cor in (dados['cores'] as List<dynamic>? ?? const [])) {
      final m = cor as Map<String, dynamic>;
      await bd.rawInsert(
        'INSERT OR REPLACE INTO cores (id, codigo, designacao) VALUES (?, ?, ?)',
        [m['id_cor'] ?? 0, m['codigo'] ?? '', m['designacao'] ?? ''],
      );
    }

    for (final med in (dados['medicos'] as List<dynamic>? ?? const [])) {
      final m = med as Map<String, dynamic>;
      await bd.rawInsert(
        'INSERT OR REPLACE INTO medicos (id, nome, clinica_id, clinica_nome) VALUES (?, ?, ?, ?)',
        [m['id_medico'] ?? 0, m['nome'] ?? '', m['id_clinica'], m['clinica_nome'] ?? ''],
      );
    }

    for (final col in (dados['colaboradores'] as List<dynamic>? ?? const [])) {
      final m = col as Map<String, dynamic>;
      await bd.rawInsert(
        'INSERT OR REPLACE INTO colaboradores (id, username, nome, tipo_utilizador) VALUES (?, ?, ?, ?)',
        [m['user_id'] ?? 0, m['username'] ?? '', m['nome'] ?? '', m['tipo_utilizador'] ?? 'COLABORADOR'],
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
    return bd.rawQuery(
      '''
      SELECT * FROM trabalhos
      ORDER BY CASE WHEN data_limite IS NULL OR data_limite = '' THEN 1 ELSE 0 END,
               data_limite ASC, id DESC
      ''',
    );
  }

  Future<Map<String, dynamic>?> obterTrabalhoPorId(int id) async {
    final bd = await database;
    final rows = await bd.rawQuery('SELECT * FROM trabalhos WHERE id = ? LIMIT 1', [id]);
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<List<Map<String, dynamic>>> obterEtapasDoTrabalho(int trabalhoId) async {
    final bd = await database;
    return bd.rawQuery(
      'SELECT * FROM etapas WHERE trabalho_id = ? ORDER BY ordem ASC, id ASC',
      [trabalhoId],
    );
  }

  Future<List<Map<String, dynamic>>> obterNotasDoTrabalho(int trabalhoId) async {
    final bd = await database;
    return bd.rawQuery(
      'SELECT * FROM notas WHERE trabalho_id = ? ORDER BY id DESC',
      [trabalhoId],
    );
  }

  Future<List<Map<String, dynamic>>> obterNotificacoes() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM notificacoes ORDER BY id DESC');
  }

  Future<List<Map<String, dynamic>>> obterTiposTrabalho() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM tipos_trabalho ORDER BY id ASC');
  }

  Future<List<Map<String, dynamic>>> obterCores() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM cores ORDER BY id ASC');
  }

  Future<List<Map<String, dynamic>>> obterMedicos() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM medicos ORDER BY nome ASC');
  }

  Future<List<Map<String, dynamic>>> obterColaboradores() async {
    final bd = await database;
    return bd.rawQuery('SELECT * FROM colaboradores ORDER BY nome ASC, username ASC');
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

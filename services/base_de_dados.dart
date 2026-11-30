import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class BaseDeDados {
  static const String _nomeBaseDados = 'laboratorio_local.db';
  static const int _versao = 1;
  static Database? _baseDeDados;

  Future<Database> get baseDeDados async {
    if (_baseDeDados != null) return _baseDeDados!;
    _baseDeDados = await _initDatabase();
    return _baseDeDados!;
  }

  Future<Database> _initDatabase() async {
    final caminho = join(await getDatabasesPath(), _nomeBaseDados);
    return openDatabase(
      caminho,
      version: _versao,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int versao) async {
    // 1. Tabela de utilizadores e controlo de sessão local
    await db.execute('''
      CREATE TABLE IF NOT EXISTS utilizadores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        servidor_id INTEGER,
        login TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        token TEXT,
        nome TEXT,
        perfil TEXT,
        cliente_id INTEGER,
        ultima_sincronizacao TEXT,
        sessao_ativa INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // 2. Tabela de trabalhos sincronizados
    await db.execute('''
      CREATE TABLE IF NOT EXISTS trabalhos (
        id INTEGER PRIMARY KEY,
        codigo TEXT,
        tipo_trabalho TEXT,
        estado TEXT,
        paciente_id INTEGER,
        cliente_id INTEGER,
        medico_id INTEGER,
        data_entrega TEXT,
        cor TEXT,
        dados_json TEXT
      )
    ''');

    // 3. Tabela de pacientes sincronizados
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pacientes (
        id INTEGER PRIMARY KEY,
        nome TEXT,
        cliente_id INTEGER,
        dados_json TEXT
      )
    ''');

    // 4. Tabela de clientes sincronizados
    await db.execute('''
      CREATE TABLE IF NOT EXISTS clientes (
        id INTEGER PRIMARY KEY,
        nome TEXT,
        dados_json TEXT
      )
    ''');

    // 5. Tabela de cache raw para respostas completas do /login/ e /sync/
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cache_api (
        chave TEXT PRIMARY KEY,
        perfil TEXT,
        dados_json TEXT NOT NULL,
        atualizado_em TEXT NOT NULL
      )
    ''');
  }

  // --- Operações de Hash de Password (Aula 9) ---
  String gerarHash(String password, {String salt = 'labcd_salt_2026'}) {
    final bytes = utf8.encode('$salt:$password');
    final digest = sha256.convert(bytes);
    return '$salt:$digest';
  }

  bool verificarHash(String password, String storedHash) {
    final partes = storedHash.split(':');
    if (partes.length < 2) return false;
    final salt = partes[0];
    return gerarHash(password, salt: salt) == storedHash;
  }

  // --- Gestão de Utilizadores e Sessão ---
  Future<void> guardarUtilizadorLogin({
    required String login,
    required String password,
    required Map<String, dynamic> dadosLogin,
  }) async {
    final db = await baseDeDados;
    final hash = gerarHash(password);

    // Desativa sessões anteriores
    await db.update('utilizadores', {'sessao_ativa': 0});

    // Insere ou atualiza o utilizador autenticado
    await db.rawInsert('''
      INSERT INTO utilizadores (login, password_hash, token, nome, perfil, cliente_id, servidor_id, sessao_ativa)
      VALUES (?, ?, ?, ?, ?, ?, ?, 1)
      ON CONFLICT(login) DO UPDATE SET
        password_hash = excluded.password_hash,
        token = excluded.token,
        nome = excluded.nome,
        perfil = excluded.perfil,
        cliente_id = excluded.cliente_id,
        servidor_id = excluded.servidor_id,
        sessao_ativa = 1
    ''', [
      login,
      hash,
      dadosLogin['token'],
      dadosLogin['nome'],
      dadosLogin['perfil'],
      dadosLogin['cliente_id'],
      dadosLogin['utilizador_id'],
    ]);

    // Guarda também na cache para consulta rápida do Exercício 1
    await guardarCacheJson(
      'login_${dadosLogin['perfil']}',
      dadosLogin['perfil']?.toString() ?? 'utilizador',
      dadosLogin,
    );
  }

  Future<Map<String, dynamic>?> obterUtilizadorAtivo() async {
    final db = await baseDeDados;
    final res = await db.query(
      'utilizadores',
      where: 'sessao_ativa = 1',
      limit: 1,
    );
    if (res.isNotEmpty) return res.first;
    return null;
  }

  Future<void> terminarSessao() async {
    final db = await baseDeDados;
    await db.update('utilizadores', {'sessao_ativa': 0});
  }

  // --- Armazenamento do Sync (Exercício 3) ---
  Future<void> guardarDadosSincronizados(Map<String, dynamic> syncData, String perfil) async {
    final db = await baseDeDados;
    final batch = db.batch();

    // 1. Guardar Trabalhos
    if (syncData['trabalhos'] is List) {
      for (final t in syncData['trabalhos']) {
        if (t is Map) {
          batch.rawInsert('''
            INSERT OR REPLACE INTO trabalhos (id, codigo, tipo_trabalho, estado, paciente_id, cliente_id, medico_id, data_entrega, cor, dados_json)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''', [
            t['id'],
            t['codigo'] ?? t['referencia'],
            t['tipo_trabalho'] ?? t['tipo'],
            t['estado'] ?? t['status'],
            t['paciente_id'],
            t['cliente_id'],
            t['medico_id'],
            t['data_entrega'] ?? t['prazo'],
            t['cor'],
            jsonEncode(t),
          ]);
        }
      }
    }

    // 2. Guardar Pacientes
    if (syncData['pacientes'] is List) {
      for (final p in syncData['pacientes']) {
        if (p is Map) {
          batch.rawInsert('''
            INSERT OR REPLACE INTO pacientes (id, nome, cliente_id, dados_json)
            VALUES (?, ?, ?, ?)
          ''', [
            p['id'],
            p['nome'],
            p['cliente_id'],
            jsonEncode(p),
          ]);
        }
      }
    }

    // 3. Guardar Clientes
    if (syncData['clientes'] is List) {
      for (final c in syncData['clientes']) {
        if (c is Map) {
          batch.rawInsert('''
            INSERT OR REPLACE INTO clientes (id, nome, dados_json)
            VALUES (?, ?, ?)
          ''', [
            c['id'],
            c['nome'],
            jsonEncode(c),
          ]);
        }
      }
    }

    await batch.commit(noResult: true);

    // Guardar payload na cache
    await guardarCacheJson('sync_$perfil', perfil, syncData);
  }

  Future<void> guardarCacheJson(String chave, String perfil, Map<String, dynamic> dados) async {
    final db = await baseDeDados;
    await db.rawInsert('''
      INSERT OR REPLACE INTO cache_api (chave, perfil, dados_json, atualizado_em)
      VALUES (?, ?, ?, ?)
    ''', [chave, perfil, jsonEncode(dados), DateTime.now().toIso8601String()]);
  }

  Future<List<Map<String, dynamic>>> obterTrabalhosLocais() async {
    final db = await baseDeDados;
    return db.rawQuery('''
      SELECT t.*, p.nome AS paciente_nome, c.nome AS cliente_nome
      FROM trabalhos t
      LEFT JOIN pacientes p ON t.paciente_id = p.id
      LEFT JOIN clientes c ON t.cliente_id = c.id
      ORDER BY t.id DESC
    ''');
  }

  Future<Map<String, dynamic>?> obterCacheJson(String chave) async {
    final db = await baseDeDados;
    final res = await db.query('cache_api', where: 'chave = ?', whereArgs: [chave], limit: 1);
    if (res.isNotEmpty) {
      return jsonDecode(res.first['dados_json'] as String) as Map<String, dynamic>;
    }
    return null;
  }
}

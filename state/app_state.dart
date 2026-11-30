import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/seed.dart';
import '../models.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  AppState({ApiClient? apiClient}) : api = apiClient ?? ApiClient() {
    db = buildSeed();
  }

  final _uuid = const Uuid();
  final ApiClient api;
  late LabDatabase db;
  Session? session;
  Map<String, String> passwordOverrides = {};
  bool ready = false;
  bool usingRemote = false;

  Future<void> boot() async {
    await api.restoreToken();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('lcd-demo-passwords-v1');
      if (raw != null && raw.isNotEmpty) {
        for (final part in raw.split(';')) {
          final i = part.indexOf('=');
          if (i > 0) passwordOverrides[part.substring(0, i)] = part.substring(i + 1);
        }
      }
    } catch (_) {}
    try {
      final user = await api.currentUser();
      session = _sessionFromApi(user);
      await syncFromApi();
      usingRemote = true;
    } catch (_) {
      // The demo seed remains available when the API is not configured.
    }
    ready = true;
    notifyListeners();
  }

  DateTime _date(dynamic value) => DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
  String _text(Map<String, dynamic> value, String key, [String fallback = '']) =>
      (value[key] ?? value[_snake(key)] ?? fallback).toString();
  bool _bool(Map<String, dynamic> value, String key, [bool fallback = false]) =>
      value[key] as bool? ?? value[_snake(key)] as bool? ?? fallback;
  int _int(Map<String, dynamic> value, String key, [int fallback = 0]) =>
      (value[key] ?? value[_snake(key)] ?? fallback) as int;
  String _snake(String value) => value.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
  List<dynamic> _list(Map<String, dynamic> value, String key) => (value[key] ?? value[_snake(key)] ?? const []) as List<dynamic>;

  Session _sessionFromApi(Map<String, dynamic> value) => Session(
        utilizadorId: _text(value, 'utilizadorId', _text(value, 'id')),
        papel: _text(value, 'papel', _text(value, 'role', 'clinica')),
        nome: _text(value, 'nome', _text(value, 'name', 'Utilizador')),
        medicoId: value['medicoId'] as String? ?? value['doctor_id'] as String?,
        expiraEm: DateTime.now().millisecondsSinceEpoch + 288000000,
      );

  Future<void> syncFromApi() async {
    final payload = await api.bootstrap();
    final maps = <String, List<Map<String, dynamic>>>{};
    for (final entry in payload.entries) {
      if (entry.value is List) {
        maps[entry.key] = (entry.value as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    }
    if (maps.isEmpty) return;
    db = _databaseFromApi(maps);
    notifyListeners();
  }

  Future<T> _mutateRemote<T>(Future<T> Function() remoteCall) async {
    final result = await remoteCall();
    await syncFromApi();
    return result;
  }

  LabDatabase _databaseFromApi(Map<String, List<Map<String, dynamic>>> m) {
    final etapas = (m['etapas'] ?? []).map((x) => Etapa(id: _text(x, 'id'), nome: _text(x, 'nome'), cor: _text(x, 'cor', '#B89647'), ordem: _int(x, 'ordem'), ativa: _bool(x, 'ativa', true))).toList();
    final grupos = (m['grupos'] ?? []).map((x) => Grupo(id: _text(x, 'id'), nome: _text(x, 'nome'), ordem: _int(x, 'ordem'), ativo: _bool(x, 'ativo', true))).toList();
    final tipos = (m['tipos'] ?? []).map((x) => TipoTrabalho(id: _text(x, 'id'), grupoId: _text(x, 'grupoId'), nome: _text(x, 'nome'), descricao: _text(x, 'descricao'), etapaIds: _list(x, 'etapaIds').map((e) => e.toString()).toList(), ativo: _bool(x, 'ativo', true))).toList();
    final clinicas = (m['clinicas'] ?? []).map((x) => Clinica(id: _text(x, 'id'), nome: _text(x, 'nome'), email: _text(x, 'email'), morada: _text(x, 'morada'), nif: _text(x, 'nif'), faturacao: _text(x, 'faturacao'), ativa: _bool(x, 'ativa'), validada: _bool(x, 'validada'), notificacoesAtivas: _bool(x, 'notificacoesAtivas', true))).toList();
    final medicos = (m['medicos'] ?? []).map((x) => Medico(id: _text(x, 'id'), clinicaId: _text(x, 'clinicaId'), nome: _text(x, 'nome'), numeroOrdem: _text(x, 'numeroOrdem'), ativo: _bool(x, 'ativo', true), pin: _text(x, 'pin'), especialidade: _text(x, 'especialidade'), email: _text(x, 'email'), telefone: _text(x, 'telefone'))).toList();
    final colaboradores = (m['colaboradores'] ?? []).map((x) => Colaborador(id: _text(x, 'id'), nome: _text(x, 'nome'), email: _text(x, 'email'), funcao: _text(x, 'funcao'), permissoes: _list(x, 'permissoes').map((e) => e.toString()).toList(), notificacoesAtivas: _bool(x, 'notificacoesAtivas', true))).toList();
    final pedidos = (m['pedidosTrabalho'] ?? m['workRequests'] ?? []).map((x) => PedidoTrabalho(id: _text(x, 'id'), referencia: _text(x, 'referencia'), clinicaId: _text(x, 'clinicaId'), medicoId: _text(x, 'medicoId'), paciente: _text(x, 'paciente'), estado: _text(x, 'estado'), prazo: _date(x['prazo']), proximaConsulta: x['proximaConsulta'] == null ? null : _date(x['proximaConsulta']), criadoEm: _date(x['criadoEm']), aceiteEm: x['aceiteEm'] == null ? null : _date(x['aceiteEm']), aceitePor: x['aceitePor'] as String?)).toList();
    final trabalhos = (m['trabalhos'] ?? m['works'] ?? []).map((x) => Trabalho(
      id: _text(x, 'id'),
      pedidoTrabalhoId: _text(x, 'pedidoTrabalhoId'),
      referencia: _text(x, 'referencia'),
      tipoId: _text(x, 'tipoId'),
      estado: _text(x, 'estado'),
      etapaAtualId: _text(x, 'etapaAtualId'),
      etapas: _list(x, 'etapas').map((e) {
        final a = Map<String, dynamic>.from(e as Map);
        return EtapaRegisto(
          etapaId: _text(a, 'etapaId'),
          iniciadoEm: _date(a['iniciadoEm']),
          concluidoEm: a['concluidoEm'] == null ? null : _date(a['concluidoEm']),
          colaboradorId: a['colaboradorId'] as String?,
          concluidoPorId: a['concluidoPorId'] as String?,
        );
      }).toList(),
      dentes: _list(x, 'dentes').map((e) => e.toString()).toList(),
      materialClinica: _bool(x, 'materialClinica'),
      materialIds: _list(x, 'materialIds').map((e) => e.toString()).toList(),
      material: x['material'] as String?,
      atribuidoA: x['atribuidoA'] as String?,
      motivoEspera: x['motivoEspera'] as String?,
      estadoAntesEspera: x['estadoAntesEspera'] as String?,
      esperas: _list(x, 'esperas').map((e) {
        final a = Map<String, dynamic>.from(e as Map);
        return Espera(
          iniciadoEm: _date(a['iniciadoEm']),
          motivo: _text(a, 'motivo'),
          colaboradorId: a['colaboradorId'] as String?,
          concluidoEm: a['concluidoEm'] == null ? null : _date(a['concluidoEm']),
        );
      }).toList(),
      criadoEm: _date(x['criadoEm']),
      atualizadoEm: _date(x['atualizadoEm']),
      concluidoEm: x['concluidoEm'] == null ? null : _date(x['concluidoEm']),
    )).toList();
    final materiais = (m['materiais'] ?? []).map((x) => LabMaterial(id: _text(x, 'id'), nome: _text(x, 'nome'), unidade: _text(x, 'unidade'), stock: _int(x, 'stock'), stockMinimo: _int(x, 'stockMinimo'), lote: _text(x, 'lote'))).toList();
    final solicitacoes = (m['solicitacoes'] ?? []).map((x) => Solicitacao(id: _text(x, 'id'), trabalhoId: _text(x, 'trabalhoId'), tipo: _text(x, 'tipo'), estado: _text(x, 'estado'), motivo: _text(x, 'motivo'), medicoId: _text(x, 'medicoId'), termoAceiteEm: _date(x['termoAceiteEm']), termoVersao: _text(x, 'termoVersao'), criadoEm: _date(x['criadoEm']), decididoPor: x['decididoPor'] as String?)).toList();
    final notificacoes = (m['notificacoes'] ?? m['notifications'] ?? []).map((x) => Notificacao(id: _text(x, 'id'), destinatarioId: _text(x, 'destinatarioId'), titulo: _text(x, 'titulo'), mensagem: _text(x, 'mensagem'), lida: _bool(x, 'lida'), criadoEm: _date(x['criadoEm']), trabalhoId: x['trabalhoId'] as String?, pedidoTrabalhoId: x['pedidoTrabalhoId'] as String?)).toList();
    final notas = (m['notas'] ?? []).map((x) => Nota(id: _text(x, 'id'), trabalhoId: _text(x, 'trabalhoId'), autorId: _text(x, 'autorId'), conteudo: _text(x, 'conteudo'), visivelClinica: _bool(x, 'visivelClinica', true), criadoEm: _date(x['criadoEm']))).toList();
    final mensagens = (m['mensagens'] ?? m['messages'] ?? []).map((x) => Mensagem(id: _text(x, 'id'), autorId: _text(x, 'autorId'), autorNome: _text(x, 'autorNome'), texto: _text(x, 'texto'), criadoEm: _date(x['criadoEm']), trabalhoId: x['trabalhoId'] as String?)).toList();
    final ficheiros = (m['ficheiros'] ?? m['files'] ?? []).map((x) => FicheiroStl(id: _text(x, 'id'), nome: _text(x, 'nome'), trabalhoId: _text(x, 'trabalhoId'), tamanhoKb: _int(x, 'tamanhoKb'), criadoEm: _date(x['criadoEm']))).toList();
    return LabDatabase(clinicas: clinicas, medicos: medicos, colaboradores: colaboradores, grupos: grupos, etapas: etapas, tipos: tipos, pedidosTrabalho: pedidos, trabalhos: trabalhos, materiais: materiais, solicitacoes: solicitacoes, notificacoes: notificacoes, notas: notas, mensagens: mensagens, ficheiros: ficheiros);
  }

  Future<void> _persistPasswords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'lcd-demo-passwords-v1',
        passwordOverrides.entries.map((e) => '${e.key}=${e.value}').join(';'),
      );
    } catch (_) {}
  }

  Colaborador? get colaboradorAtual {
    final s = session;
    if (s == null || s.isClinica) return null;
    return db.colaboradores.where((c) => c.id == s.utilizadorId).firstOrNull;
  }

  bool temPermissao(String p) {
    if (session?.isAdmin == true) return true;
    return colaboradorAtual?.permissoes.contains(p) ?? false;
  }

  String passwordOf(DemoAccount a) => passwordOverrides[a.email] ?? a.password;

  Future<Session> loginEmail(String email, String password) async {
    final n = email.trim().toLowerCase();
    try {
      final user = await api.login(n, password);
      session = _sessionFromApi(user);
      await syncFromApi();
      usingRemote = true;
      notifyListeners();
      return session!;
    } on ApiException {
      rethrow;
    } catch (_) {
      // Network failures use the existing demo account flow.
    }
    final acc = demoAccounts.where((a) => a.email == n).firstOrNull;
    if (acc == null || passwordOf(acc) != password) {
      throw Exception('Email ou palavra-passe incorretos.');
    }
    usingRemote = false;
    session = Session(
      utilizadorId: acc.utilizadorId,
      papel: acc.papel,
      nome: acc.nome,
      expiraEm: DateTime.now().millisecondsSinceEpoch + 288000000,
    );
    notifyListeners();
    return session!;
  }

  Future<Session> loginOmd(String omd, String pin) async {
    final digits = omd.replaceAll(RegExp(r'\D'), '');
    try {
      final user = await api.loginOmd(digits, pin);
      session = _sessionFromApi(user);
      await syncFromApi();
      usingRemote = true;
      notifyListeners();
      return session!;
    } on ApiException {
      rethrow;
    } catch (_) {
      // Network failures use the existing demo OMD flow.
    }
    final medico = db.medicos.where((m) => m.ativo && m.numeroOrdem.replaceAll(RegExp(r'\D'), '') == digits).firstOrNull;
    if (medico == null || pin != medico.pin) {
      throw Exception('Cédula OMD ou PIN incorretos.');
    }
    final clinica = db.clinicas.where((c) => c.id == medico.clinicaId).firstOrNull;
    usingRemote = false;
    session = Session(
      utilizadorId: medico.clinicaId,
      papel: 'clinica',
      nome: clinica?.nome ?? 'Clínica',
      medicoId: medico.id,
      expiraEm: DateTime.now().millisecondsSinceEpoch + 288000000,
    );
    notifyListeners();
    return session!;
  }

  Future<String?> recover(String email) async {
    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@')) throw Exception('Introduza um email válido.');
    try {
      await api.requestPasswordReset(normalized);
      return null;
    } on ApiException {
      rethrow;
    } catch (_) {
      return 'LCD-DEMO-2025';
    }
  }

  Future<void> resetPassword(String email, String token, String nova) async {
    final normalized = email.trim().toLowerCase();
    if (nova.length < 8) throw Exception('A palavra-passe deve ter pelo menos 8 caracteres.');
    try {
      await api.confirmPasswordReset(email: normalized, code: token.trim(), password: nova);
      return;
    } on ApiException {
      rethrow;
    } catch (_) {
      if (token.trim().toUpperCase() != 'LCD-DEMO-2025') {
        throw Exception('Código inválido ou expirado.');
      }
      passwordOverrides[normalized] = nova;
      await _persistPasswords();
    }
  }

  Future<void> submitPublicContact({
    required String name,
    required String email,
    required String subject,
    required String message,
  }) async {
    await api.submitContact(
      name: name.trim(),
      email: email.trim(),
      subject: subject,
      message: message.trim(),
    );
  }

  Future<void> subscribeNewsletter(String email, {required bool consent}) async {
    await api.subscribeNewsletter(email.trim(), consent: consent);
  }

  Future<void> logout() async {
    if (usingRemote) await api.logout();
    session = null;
    usingRemote = false;
    notifyListeners();
  }

  void escolherMedico(String id) {
    session = session?.copyWith(medicoId: id);
    notifyListeners();
  }

  List<Trabalho> trabalhosVisiveis() {
    final s = session;
    if (s == null) return [];
    if (s.isLab) return db.trabalhos;
    return db.trabalhos.where((t) {
      final p = db.pedidosTrabalho.where((p) => p.id == t.pedidoTrabalhoId).firstOrNull;
      return p?.clinicaId == s.utilizadorId;
    }).toList();
  }

  void _notify(String dest, String titulo, String msg, {String? trabalhoId, String? pedidoId}) {
    db.notificacoes.insert(
      0,
      Notificacao(
        id: _uuid.v4(),
        destinatarioId: dest,
        titulo: titulo,
        mensagem: msg,
        lida: false,
        criadoEm: DateTime.now(),
        trabalhoId: trabalhoId,
        pedidoTrabalhoId: pedidoId,
      ),
    );
  }

  Future<void> aceitarPedido(String pedidoId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.acceptWorkRequest(pedidoId));
      return;
    }
    final p = db.pedidosTrabalho.firstWhere((e) => e.id == pedidoId);
    p.estado = 'aceite';
    p.aceiteEm = DateTime.now();
    p.aceitePor = session?.utilizadorId;
    for (final t in db.trabalhos.where((t) => t.pedidoTrabalhoId == pedidoId && t.estado == 'em_avaliacao')) {
      t.estado = 'por_iniciar';
      t.atualizadoEm = DateTime.now();
    }
    _notify(p.clinicaId, 'Pedido aceite', '${p.referencia} foi aceite pelo laboratório.', pedidoId: p.id);
    notifyListeners();
  }

  Future<void> recusarPedido(String pedidoId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.rejectWorkRequest(pedidoId));
      return;
    }
    final p = db.pedidosTrabalho.firstWhere((e) => e.id == pedidoId);
    p.estado = 'recusado';
    for (final t in db.trabalhos.where((t) => t.pedidoTrabalhoId == pedidoId)) {
      t.estado = 'recusado';
      t.atualizadoEm = DateTime.now();
    }
    _notify(p.clinicaId, 'Pedido recusado', '${p.referencia} foi recusado.', pedidoId: p.id);
    notifyListeners();
  }

  Future<void> atribuir(String trabalhoId, String? colId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.assignWork(trabalhoId, colId));
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    t.atribuidoA = colId;
    t.atualizadoEm = DateTime.now();
    if (colId != null && t.estado == 'por_iniciar') t.estado = 'em_processamento';
    notifyListeners();
  }

  Future<void> colocarEmEspera(String trabalhoId, String motivo) async {
    final trimmed = motivo.trim();
    if (trimmed.isEmpty) throw Exception('Indique o motivo da suspensão.');
    if (usingRemote) {
      await _mutateRemote(() => api.holdWork(trabalhoId, trimmed));
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    t.estadoAntesEspera = t.estado;
    t.estado = 'em_espera';
    t.motivoEspera = trimmed;
    t.esperas.add(Espera(iniciadoEm: DateTime.now(), motivo: trimmed, colaboradorId: session?.utilizadorId));
    t.atualizadoEm = DateTime.now();
    notifyListeners();
  }

  Future<void> retomar(String trabalhoId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.resumeWork(trabalhoId));
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    t.estado = t.estadoAntesEspera ?? 'em_processamento';
    t.motivoEspera = null;
    for (final e in t.esperas.where((e) => e.concluidoEm == null)) {
      e.concluidoEm = DateTime.now();
    }
    t.atualizadoEm = DateTime.now();
    notifyListeners();
  }

  Future<void> concluirEtapa({
    required String trabalhoId,
    required String proximaEtapaId,
    String? atribuidoA,
  }) async {
    if (usingRemote) {
      await _mutateRemote(
        () => api.advanceWork(
          trabalhoId,
          nextStageId: proximaEtapaId,
          assignedTo: atribuidoA,
          includeAssignedTo: true,
        ),
      );
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    final now = DateTime.now();
    var actual = t.etapas.where((e) => e.etapaId == t.etapaAtualId && e.concluidoEm == null).firstOrNull;
    actual ??= EtapaRegisto(etapaId: t.etapaAtualId, iniciadoEm: now, colaboradorId: session?.utilizadorId);
    if (!t.etapas.contains(actual)) t.etapas.add(actual);
    actual.concluidoEm = now;
    actual.concluidoPorId = session?.utilizadorId;

    if (proximaEtapaId == 'concluido') {
      t.estado = 'concluido';
      t.concluidoEm = now;
    } else {
      t.etapaAtualId = proximaEtapaId;
      t.atribuidoA = atribuidoA;
      t.etapas.add(EtapaRegisto(etapaId: proximaEtapaId, iniciadoEm: now, colaboradorId: atribuidoA));
      final nextEtapa = db.etapaById(proximaEtapaId);
      if (nextEtapa?.nome.toLowerCase().contains('prova') == true) {
        t.estado = 'em_prova';
      } else {
        t.estado = 'em_processamento';
      }
    }
    t.atualizadoEm = now;
    notifyListeners();
  }

  Future<void> avancarEtapa(String trabalhoId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.advanceWork(trabalhoId));
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    final tipo = db.tipos.firstWhere((x) => x.id == t.tipoId);
    final idx = tipo.etapaIds.indexOf(t.etapaAtualId);
    final now = DateTime.now();
    var actual = t.etapas.where((e) => e.etapaId == t.etapaAtualId && e.concluidoEm == null).firstOrNull;
    actual ??= EtapaRegisto(etapaId: t.etapaAtualId, iniciadoEm: now, colaboradorId: session?.utilizadorId);
    if (!t.etapas.contains(actual)) t.etapas.add(actual);
    actual.concluidoEm = now;
    actual.concluidoPorId = session?.utilizadorId;
    if (idx >= tipo.etapaIds.length - 1) {
      t.estado = 'concluido';
      t.concluidoEm = now;
    } else {
      t.etapaAtualId = tipo.etapaIds[idx + 1];
      t.etapas.add(EtapaRegisto(etapaId: t.etapaAtualId, iniciadoEm: now, colaboradorId: session?.utilizadorId));
      if (db.etapas.firstWhere((e) => e.id == t.etapaAtualId).nome.toLowerCase().contains('prova')) {
        t.estado = 'em_prova';
      } else if (t.estado == 'por_iniciar') {
        t.estado = 'em_processamento';
      }
    }
    t.atualizadoEm = now;
    notifyListeners();
  }

  Future<void> entregar(String trabalhoId) async {
    if (usingRemote) {
      await _mutateRemote(() => api.deliverWork(trabalhoId));
      return;
    }
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    t.estado = 'entregue';
    t.concluidoEm = DateTime.now();
    t.atualizadoEm = DateTime.now();
    notifyListeners();
  }

  Future<void> marcarLida(String id) async {
    final n = db.notificacoes.where((e) => e.id == id).firstOrNull;
    if (n == null) return;
    n.lida = true;
    notifyListeners();
    if (usingRemote) {
      await _mutateRemote(() => api.markNotificationRead(id));
    }
  }

  Future<void> marcarTodasLidas(Iterable<String> ids) async {
    final targetIds = ids.where((id) => db.notificacoes.any((n) => n.id == id && !n.lida)).toList();
    if (targetIds.isEmpty) return;
    for (final id in targetIds) {
      final n = db.notificacoes.where((e) => e.id == id).firstOrNull;
      if (n != null) n.lida = true;
    }
    notifyListeners();
    if (usingRemote) {
      await _mutateRemote(() => Future.wait(targetIds.map(api.markNotificationRead)));
    }
  }

  Future<void> toggleClinicaAtiva(String clinicaId) async {
    final clinica = db.clinicas.where((c) => c.id == clinicaId).firstOrNull;
    if (clinica == null) return;
    final nextAtiva = !clinica.ativa;
    if (usingRemote) {
      await _mutateRemote(() => api.updateClinicActive(clinicaId, nextAtiva));
      return;
    }
    clinica.ativa = nextAtiva;
    notifyListeners();
  }

  Future<void> decidirSolicitacao(String id, bool aceite) async {
    final s = db.solicitacoes.firstWhere((e) => e.id == id);
    if (s.estado != 'pendente') throw Exception('Esta solicitação já foi decidida.');
    if (usingRemote) {
      await _mutateRemote(() => api.decideSolicitation(id, aceite));
      return;
    }
    s.estado = aceite ? 'aceite' : 'recusada';
    s.decididoPor = session?.utilizadorId;
    final t = db.trabalhos.firstWhere((e) => e.id == s.trabalhoId);
    if (aceite) {
      if (s.tipo == 'cancelamento') {
        t.estado = 'cancelado';
      } else {
        final first = db.tipos.firstWhere((x) => x.id == t.tipoId).etapaIds.first;
        t.estado = 'por_iniciar';
        t.etapaAtualId = first;
        t.etapas = [];
        t.atribuidoA = null;
        t.concluidoEm = null;
      }
      t.atualizadoEm = DateTime.now();
    }
    notifyListeners();
  }

  Future<void> criarSolicitacao({required String trabalhoId, required String tipo, required String motivo}) async {
    final trimmed = motivo.trim();
    if (trimmed.isEmpty) throw Exception('A solicitação exige uma nota com o motivo.');
    final t = db.trabalhos.firstWhere((e) => e.id == trabalhoId);
    if (['reabertura', 'conserto'].contains(tipo) && t.estado != 'entregue') {
      throw Exception('Reabertura e conserto só podem ser solicitados para trabalhos Entregues.');
    }
    if (usingRemote) {
      await _mutateRemote(
        () => api.createSolicitation(
          workId: trabalhoId,
          type: tipo,
          reason: trimmed,
          doctorId: session?.medicoId,
        ),
      );
      return;
    }
    db.solicitacoes.insert(
      0,
      Solicitacao(
        id: _uuid.v4(),
        trabalhoId: trabalhoId,
        tipo: tipo,
        estado: 'pendente',
        motivo: trimmed,
        medicoId: session?.medicoId ?? 'med-1',
        termoAceiteEm: DateTime.now(),
        termoVersao: '2026.1',
        criadoEm: DateTime.now(),
      ),
    );
    for (final c in db.colaboradores.where((c) => c.notificacoesAtivas)) {
      _notify(c.id, 'Nova solicitação de $tipo', '${t.referencia}: $trimmed', trabalhoId: t.id);
    }
    notifyListeners();
  }

  Future<void> enviarMensagem(String texto, {String? trabalhoId}) async {
    final trimmed = texto.trim();
    if (trimmed.isEmpty) return;
    if (usingRemote) {
      await _mutateRemote(() => api.sendMessage(trimmed, workId: trabalhoId));
      return;
    }
    db.mensagens.insert(
      0,
      Mensagem(
        id: _uuid.v4(),
        autorId: session?.utilizadorId ?? 'anon',
        autorNome: session?.nome ?? 'Utilizador',
        texto: trimmed,
        criadoEm: DateTime.now(),
        trabalhoId: trabalhoId,
      ),
    );
    notifyListeners();
  }

  Future<void> adicionarNota(String trabalhoId, String conteudo, {bool visivelClinica = true}) async {
    final trimmed = conteudo.trim();
    if (trimmed.isEmpty) return;
    if (usingRemote) {
      await _mutateRemote(
        () => api.addNote(
          workId: trabalhoId,
          content: trimmed,
          visibleToClinic: visivelClinica,
        ),
      );
      return;
    }
    db.notas.insert(
      0,
      Nota(
        id: _uuid.v4(),
        trabalhoId: trabalhoId,
        autorId: session?.utilizadorId ?? 'anon',
        conteudo: trimmed,
        visivelClinica: visivelClinica,
        criadoEm: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<String> criarPedido({
    required String clinicaId,
    required String medicoId,
    required String paciente,
    required DateTime proximaConsulta,
    DateTime? prazo,
    String? material,
    String? notas,
    List<PlatformFile>? ficheiros,
    required List<({String tipoId, List<String> dentes})> itens,
  }) async {
    final effectivePrazo = prazo ?? proximaConsulta;
    final trimmedMaterial = material?.trim();
    final trimmedNotas = notas?.trim();

    if (usingRemote) {
      if (ficheiros != null) {
        for (final f in ficheiros) {
          if (!f.name.toLowerCase().endsWith('.stl')) {
            throw Exception('Apenas ficheiros .stl são aceites.');
          }
        }
      }
      final created = await api.createWorkRequest({
        'clinicaId': clinicaId,
        'medicoId': medicoId,
        'paciente': paciente,
        'prazo': effectivePrazo.toIso8601String(),
        'proximaConsulta': proximaConsulta.toIso8601String(),
        if (trimmedNotas != null && trimmedNotas.isNotEmpty) 'notas': trimmedNotas,
        'itens': itens
            .map((item) => {
                  'tipoId': item.tipoId,
                  'dentes': item.dentes,
                  if (trimmedMaterial != null && trimmedMaterial.isNotEmpty) 'material': trimmedMaterial,
                })
            .toList(),
      });
      final createdWorks = (created['trabalhos'] as List?) ?? const [];
      final serverWorkId = createdWorks.isNotEmpty ? (createdWorks.first as Map)['id']?.toString() : null;
      if (ficheiros != null && ficheiros.isNotEmpty && serverWorkId != null && serverWorkId.isNotEmpty) {
        for (final f in ficheiros) {
          await api.uploadStl(serverWorkId, f);
        }
      }
      await syncFromApi();
      return created['id'].toString();
    }

    final n = db.pedidosTrabalho.length + 142;
    final ref = 'PED-${DateTime.now().year}-${n.toString().padLeft(4, '0')}';
    final pid = _uuid.v4();
    db.pedidosTrabalho.insert(
      0,
      PedidoTrabalho(
        id: pid,
        referencia: ref,
        clinicaId: clinicaId,
        medicoId: medicoId,
        paciente: paciente,
        estado: session?.isLab == true ? 'aceite' : 'em_avaliacao',
        prazo: effectivePrazo,
        proximaConsulta: proximaConsulta,
        criadoEm: DateTime.now(),
        aceiteEm: session?.isLab == true ? DateTime.now() : null,
        aceitePor: session?.isLab == true ? session?.utilizadorId : null,
      ),
    );
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final createdWorkIds = <String>[];
    for (var i = 0; i < itens.length; i++) {
      final item = itens[i];
      final first = db.tipos.firstWhere((t) => t.id == item.tipoId).etapaIds.first;
      final wid = _uuid.v4();
      createdWorkIds.add(wid);
      db.trabalhos.insert(
        0,
        Trabalho(
          id: wid,
          pedidoTrabalhoId: pid,
          referencia: '$ref-${letters[i]}',
          tipoId: item.tipoId,
          estado: session?.isLab == true ? 'por_iniciar' : 'em_avaliacao',
          etapaAtualId: first,
          etapas: [],
          dentes: item.dentes,
          material: trimmedMaterial,
          esperas: [],
          criadoEm: DateTime.now(),
          atualizadoEm: DateTime.now(),
        ),
      );
    }
    if (trimmedNotas != null && trimmedNotas.isNotEmpty && createdWorkIds.isNotEmpty) {
      await adicionarNota(createdWorkIds.first, trimmedNotas, visivelClinica: true);
    }
    if (ficheiros != null && ficheiros.isNotEmpty && createdWorkIds.isNotEmpty) {
      for (final f in ficheiros) {
        db.ficheiros.insert(
          0,
          FicheiroStl(
            id: _uuid.v4(),
            nome: f.name,
            trabalhoId: createdWorkIds.first,
            tamanhoKb: ((f.size + 1023) ~/ 1024),
            criadoEm: DateTime.now(),
          ),
        );
      }
    }
    if (session?.isClinica == true) {
      for (final c in db.colaboradores) {
        _notify(c.id, 'Novo pedido', '$ref recebido de ${session?.nome}.', pedidoId: pid);
      }
    }
    notifyListeners();
    return pid;
  }

  void adicionarStl(String trabalhoId, String nome) {
    db.ficheiros.insert(
      0,
      FicheiroStl(
        id: _uuid.v4(),
        nome: nome,
        trabalhoId: trabalhoId,
        tamanhoKb: 120 + db.ficheiros.length * 37,
        criadoEm: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> escolherEAdicionarStl(String trabalhoId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['stl'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (usingRemote) {
      final remote = await api.uploadStl(trabalhoId, file);
      db.ficheiros.insert(
        0,
        FicheiroStl(
          id: _text(remote, 'id'),
          nome: _text(remote, 'nome', file.name),
          trabalhoId: _text(remote, 'trabalhoId', trabalhoId),
          tamanhoKb: _int(remote, 'tamanhoKb', ((file.size + 1023) ~/ 1024)),
          criadoEm: _date(remote['criadoEm']),
        ),
      );
      notifyListeners();
      return;
    }
    adicionarStl(trabalhoId, file.name);
  }
}

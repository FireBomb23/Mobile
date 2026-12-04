// O que é: Testes de integração da camada AppState + ApiClient usando `MockClient` para simular respostas da API Django.
// Para a defesa: Comprova que todas as mutações (aceitar pedido, avançar etapa, atribuir, espera, entregar, notas, solicitações, upload STL, contacto e reset) enviam os pedidos HTTP corretos e mantêm fallback offline.

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab_cd_app/services/api_client.dart';
import 'package:lab_cd_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registo simplificado de cada chamada HTTP intercetada pelo `MockClient`.
typedef RecordedCall = ({
  String method,
  String path,
  String? authHeader,
  Map<String, dynamic>? jsonBody,
  String rawBody,
});

/// Gera um payload JSON mínimo de `/bootstrap/` para alimentar os testes de sincronização.
Map<String, dynamic> _bootstrapPayload() => {
  'clinicas': [
    {
      'id': 'cli-1',
      'nome': 'Clínica Teste',
      'email': 'cli@teste.pt',
      'morada': 'Porto',
      'nif': '501000000',
      'faturacao': 'Mensal',
      'ativa': true,
      'validada': true,
    },
  ],
  'medicos': [
    {
      'id': 'med-1',
      'clinicaId': 'cli-1',
      'nome': 'Dra. Ana',
      'numeroOrdem': 'OMD 123',
      'ativo': true,
      'especialidade': 'Prótese',
      'email': 'ana@teste.pt',
      'telefone': '',
    },
  ],
  'colaboradores': [
    {
      'id': 'col-1',
      'nome': 'Catarina Domingos',
      'email': 'admin@demo.pt',
      'funcao': 'admin',
      'permissoes': ['trabalhos', 'solicitacoes', 'clientes', 'configuracao'],
    },
  ],
  'grupos': [
    {'id': 'grp-1', 'nome': 'Prótese Fixa', 'ordem': 1, 'ativo': true},
  ],
  'etapas': [
    {
      'id': 'et-1',
      'nome': 'Gesso',
      'cor': '#21244A',
      'ordem': 1,
      'ativa': true,
    },
    {
      'id': 'et-2',
      'nome': 'Prova',
      'cor': '#E4C524',
      'ordem': 2,
      'ativa': true,
    },
  ],
  'tipos': [
    {
      'id': 'tip-1',
      'grupoId': 'grp-1',
      'nome': 'Coroa',
      'descricao': 'Coroa zircónia',
      'etapaIds': ['et-1', 'et-2'],
      'ativo': true,
    },
  ],
  'pedidosTrabalho': [
    {
      'id': 'ped-1',
      'referencia': 'PED-2026-0001',
      'clinicaId': 'cli-1',
      'medicoId': 'med-1',
      'paciente': 'M. S.',
      'estado': 'em_avaliacao',
      'prazo': '2026-12-01T09:00:00Z',
      'proximaConsulta': '2026-12-01T09:00:00Z',
      'criadoEm': '2026-11-20T09:00:00Z',
    },
  ],
  'trabalhos': [
    {
      'id': 'trab-1',
      'pedidoTrabalhoId': 'ped-1',
      'referencia': 'PED-2026-0001-A',
      'tipoId': 'tip-1',
      'estado': 'por_iniciar',
      'etapaAtualId': 'et-1',
      'etapas': [],
      'dentes': ['11'],
      'material': 'Zircónia',
      'atribuidoA': 'col-1',
      'esperas': [],
      'criadoEm': '2026-11-20T09:00:00Z',
      'atualizadoEm': '2026-11-20T09:00:00Z',
    },
    {
      'id': 'trab-entregue',
      'pedidoTrabalhoId': 'ped-1',
      'referencia': 'PED-2026-0001-B',
      'tipoId': 'tip-1',
      'estado': 'entregue',
      'etapaAtualId': 'et-2',
      'etapas': [],
      'dentes': ['21'],
      'esperas': [],
      'criadoEm': '2026-11-20T09:00:00Z',
      'atualizadoEm': '2026-11-20T09:00:00Z',
    },
  ],
  'materiais': [],
  'solicitacoes': [
    {
      'id': 'sol-1',
      'trabalhoId': 'trab-entregue',
      'tipo': 'conserto',
      'estado': 'pendente',
      'motivo': 'Ajuste',
      'medicoId': 'med-1',
      'termoAceiteEm': '2026-11-20T09:00:00Z',
      'termoVersao': '2026.1',
      'criadoEm': '2026-11-20T09:00:00Z',
    },
  ],
  'notificacoes': [],
  'notas': [],
  'mensagens': [],
  'ficheiros': [],
};

/// Executa os testes de integração simulada entre `AppState` e os endpoints REST.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'AppState sends all lab/clinic mutations to Django endpoints and syncs',
    () async {
      final calls = <RecordedCall>[];
      final mock = MockClient((request) async {
        final path = request.url.path.replaceFirst('/api', '');
        Map<String, dynamic>? parsed;
        if (request.headers['content-type']?.contains('application/json') ==
                true &&
            request.body.isNotEmpty) {
          parsed = jsonDecode(request.body) as Map<String, dynamic>;
        }
        calls.add((
          method: request.method,
          path: path,
          authHeader: request.headers['Authorization'],
          jsonBody: parsed,
          rawBody: request.body,
        ));

        if (path == '/auth/login/') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'token': 'tok-123',
                'user': {
                  'utilizadorId': 'col-1',
                  'papel': 'admin',
                  'nome': 'Catarina Domingos',
                  'medicoId': null,
                },
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path == '/bootstrap/') {
          return http.Response.bytes(
            utf8.encode(jsonEncode(_bootstrapPayload())),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode({'ok': true, 'id': 'gen-1'})),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final app = AppState(
        apiClient: ApiClient(
          baseUrl: 'http://test.local/api',
          httpClient: mock,
        ),
      );
      await app.loginEmail('admin@demo.pt', 'admin2025');
      expect(app.usingRemote, true);

      await app.aceitarPedido('ped-1');
      await app.concluirEtapa(
        trabalhoId: 'trab-1',
        proximaEtapaId: 'et-2',
        atribuidoA: 'col-2',
      );
      await app.atribuir('trab-1', null);
      await app.colocarEmEspera('trab-1', 'Falta registo');
      await app.retomar('trab-1');
      await app.entregar('trab-1');
      await app.adicionarNota('trab-1', 'Cor A2 confirmada');
      await app.criarSolicitacao(
        trabalhoId: 'trab-entregue',
        tipo: 'conserto',
        motivo: 'Ajuste oclusal',
      );
      await app.decidirSolicitacao('sol-1', true);
      await app.toggleClinicaAtiva('cli-1');

      expect(
        calls.any(
          (c) =>
              c.method == 'POST' && c.path == '/pedidos-trabalho/ped-1/accept/',
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/trabalhos/trab-1/advance/' &&
              c.jsonBody?['proximaEtapaId'] == 'et-2' &&
              c.jsonBody?['atribuidoA'] == 'col-2',
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/trabalhos/trab-1/assign/' &&
              c.jsonBody?.containsKey('colaboradorId') == true &&
              c.jsonBody?['colaboradorId'] == null,
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/trabalhos/trab-1/hold/' &&
              c.jsonBody?['motivo'] == 'Falta registo',
        ),
        true,
      );
      expect(
        calls.any(
          (c) => c.method == 'POST' && c.path == '/trabalhos/trab-1/resume/',
        ),
        true,
      );
      expect(
        calls.any(
          (c) => c.method == 'POST' && c.path == '/trabalhos/trab-1/deliver/',
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/notas/' &&
              c.jsonBody?['trabalhoId'] == 'trab-1' &&
              c.jsonBody?['conteudo'] == 'Cor A2 confirmada',
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/solicitacoes/' &&
              c.jsonBody?['trabalhoId'] == 'trab-entregue' &&
              c.jsonBody?['tipo'] == 'conserto',
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'POST' &&
              c.path == '/solicitacoes/sol-1/decide/' &&
              c.jsonBody?['aceite'] == true,
        ),
        true,
      );
      expect(
        calls.any(
          (c) =>
              c.method == 'PATCH' &&
              c.path == '/clinicas/cli-1/' &&
              c.jsonBody?['ativa'] == false,
        ),
        true,
      );
      expect(calls.where((c) => c.path == '/bootstrap/').length, 11);
    },
  );

  test('AppState.criarPedido sends material, notas and uploads STL using server work id', () async {
    final calls = <RecordedCall>[];
    final mock = MockClient((request) async {
      final path = request.url.path.replaceFirst('/api', '');
      Map<String, dynamic>? parsed;
      if (request.headers['content-type']?.contains('application/json') ==
              true &&
          request.body.isNotEmpty) {
        parsed = jsonDecode(request.body) as Map<String, dynamic>;
      }
      calls.add((
        method: request.method,
        path: path,
        authHeader: request.headers['Authorization'],
        jsonBody: parsed,
        rawBody: request.body,
      ));

      if (path == '/auth/login/') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'token': 'tok-cli',
              'user': {
                'utilizadorId': 'cli-1',
                'papel': 'clinica',
                'nome': 'Clínica Teste',
                'medicoId': 'med-1',
              },
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path == '/bootstrap/') {
        return http.Response.bytes(
          utf8.encode(jsonEncode(_bootstrapPayload())),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path == '/work-requests/') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': 'ped-server-99',
              'trabalhos': [
                {'id': 'work-server-99', 'referencia': 'PED-2026-0099-A'},
              ],
            }),
          ),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path == '/files/') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': 'stl-server-1',
              'nome': 'scan_superior.stl',
              'trabalhoId': 'work-server-99',
            }),
          ),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 200);
    });

    final app = AppState(
      apiClient: ApiClient(baseUrl: 'http://test.local/api', httpClient: mock),
    );
    await app.loginEmail('cli@teste.pt', 'clinic123');

    final createdId = await app.criarPedido(
      clinicaId: 'cli-1',
      medicoId: 'med-1',
      paciente: 'J. M.',
      proximaConsulta: DateTime.utc(2026, 12, 10, 9),
      material: 'Zircónia translúcida',
      notas: 'Margem subgengival 0.5mm',
      ficheiros: [
        PlatformFile(
          name: 'scan_superior.stl',
          size: 10,
          bytes: Uint8List.fromList('solid test'.codeUnits),
        ),
      ],
      itens: [
        (tipoId: 'tip-1', dentes: ['11']),
      ],
    );

    expect(createdId, 'ped-server-99');
    final wrCall = calls.firstWhere((c) => c.path == '/work-requests/');
    expect(wrCall.jsonBody?['notas'], 'Margem subgengival 0.5mm');
    expect(
      (wrCall.jsonBody?['itens'] as List).first['material'],
      'Zircónia translúcida',
    );

    final stlCall = calls.firstWhere((c) => c.path == '/files/');
    expect(stlCall.authHeader, 'Token tok-cli');
    expect(stlCall.rawBody.contains('work-server-99'), true);
    expect(stlCall.rawBody.contains('scan_superior.stl'), true);
  });

  test('Public contact, newsletter and password reset use Django endpoints and keep offline fallback', () async {
    final calls = <RecordedCall>[];
    final mock = MockClient((request) async {
      final path = request.url.path.replaceFirst('/api', '');
      final parsed = request.body.isNotEmpty
          ? jsonDecode(request.body) as Map<String, dynamic>
          : null;
      calls.add((
        method: request.method,
        path: path,
        authHeader: request.headers['Authorization'],
        jsonBody: parsed,
        rawBody: request.body,
      ));
      return http.Response(jsonEncode({'detail': 'OK'}), 200);
    });

    final app = AppState(
      apiClient: ApiClient(baseUrl: 'http://test.local/api', httpClient: mock),
    );
    await app.submitPublicContact(
      name: 'Dra. Beatriz',
      email: 'beatriz@clinica.pt',
      subject: 'Orçamento',
      message: 'Coroa 21 em dissilicato.',
    );
    await app.subscribeNewsletter('beatriz@clinica.pt', consent: true);
    final code = await app.recover('beatriz@clinica.pt');
    await app.resetPassword('beatriz@clinica.pt', 'A1B2C3', 'novaSenha123');

    expect(code, isNull);
    expect(
      calls.any(
        (c) =>
            c.path == '/public/contact/' &&
            c.jsonBody?['nome'] == 'Dra. Beatriz' &&
            c.jsonBody?['assunto'] == 'Orçamento',
      ),
      true,
    );
    expect(
      calls.any(
        (c) =>
            c.path == '/public/newsletter/' &&
            c.jsonBody?['email'] == 'beatriz@clinica.pt' &&
            c.jsonBody?['consentimento'] == true,
      ),
      true,
    );
    expect(
      calls.any(
        (c) =>
            c.path == '/auth/password-reset/request/' &&
            c.jsonBody?['email'] == 'beatriz@clinica.pt',
      ),
      true,
    );
    expect(
      calls.any(
        (c) =>
            c.path == '/auth/password-reset/confirm/' &&
            c.jsonBody?['codigo'] == 'A1B2C3' &&
            c.jsonBody?['password'] == 'novaSenha123',
      ),
      true,
    );

    // Offline network failure preserves evaluation fallback
    final offlineMock = MockClient((_) async => throw Exception('offline'));
    final offlineApp = AppState(
      apiClient: ApiClient(
        baseUrl: 'http://test.local/api',
        httpClient: offlineMock,
      ),
    );
    expect(await offlineApp.recover('clinica@demo.pt'), 'LCD-DEMO-2025');
  });
}

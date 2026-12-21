import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab_cd_app/services/servidor.dart';

void main() {
  test('Servidor executa login, sync incremental (?desde=) e outbox PATCH /etapas/', () async {
    final chamadas = <String>[];
    final mock = MockClient((req) async {
      chamadas.add('${req.method} ${req.url.path}${req.url.hasQuery ? "?${req.url.query}" : ""}');
      if (req.url.path.endsWith('/auth/login/')) {
        return http.Response(
          jsonEncode({'token': 'tok123', 'nome': 'Rui', 'perfil': 'COLABORADOR'}),
          200,
        );
      }
      if (req.url.path.endsWith('/sync/')) {
        return http.Response(
          jsonEncode({
            'servidor_agora': '2026-12-21T14:00:00Z',
            'trabalhos': [],
            'etapas': [],
            'ficheiros': [],
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/etapas/7/') && req.method == 'PATCH') {
        return http.Response(jsonEncode({'id_etapa': 7, 'estado': 'Concluída'}), 200);
      }
      return http.Response('Not found', 404);
    });

    final srv = Servidor(url: 'http://127.0.0.1:8000/api', client: mock);

    final login = await srv.login('tecnico@demo.pt', 'tecnico2025');
    expect(login?['token'], 'tok123');

    final sync = await srv.sincronizar('tok123', desde: '2026-12-20T00:00:00Z');
    expect(sync['servidor_agora'], '2026-12-21T14:00:00Z');

    final ok = await srv.atualizarEtapa('tok123', 7, {'estado': 'concluida'});
    expect(ok, isTrue);

    expect(chamadas, contains('POST /api/auth/login/'));
    expect(chamadas.any((c) => c.startsWith('GET /api/sync/?desde=')), isTrue);
    expect(chamadas, contains('PATCH /api/etapas/7/'));
  });
}

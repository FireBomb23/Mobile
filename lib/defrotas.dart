import 'package:go_router/go_router.dart';

import 'screens/ecraadministrador.dart';
import 'screens/ecracamera.dart';
import 'screens/ecracliente.dart';
import 'screens/ecracolaborador.dart';
import 'screens/ecradetalhetrabalho.dart';
import 'screens/ecraficheiros.dart';
import 'screens/ecratarefas.dart';
import 'screens/legal_screens.dart';
import 'screens/login.dart';
import 'screens/paginicial.dart';

/// Definição de rotas com GoRouter (ADM — Aulas 5 e 11).
final GoRouter rotas = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      name: 'home',
      path: '/',
      builder: (context, state) => const PaginaInicial(),
    ),
    GoRoute(
      name: 'login',
      path: '/login',
      builder: (context, state) => const PaginaLogin(),
    ),
    GoRoute(
      name: 'administrador',
      path: '/administrador',
      builder: (context, state) => const EcraAdministrador(),
    ),
    GoRoute(
      name: 'colaborador',
      path: '/colaborador',
      builder: (context, state) => const EcraColaborador(),
      routes: [
        // Sub-rotas chamadas com context.push para manter o EcraColaborador
        // na pilha e a sincronização periódica ativa em segundo plano (Aula 11).
        GoRoute(
          name: 'tarefas',
          path: 'tarefas',
          builder: (context, state) => const EcraTarefas(),
        ),
        GoRoute(
          name: 'ficheiros',
          path: 'ficheiros',
          builder: (context, state) => const EcraFicheiros(),
        ),
        GoRoute(
          name: 'camera',
          path: 'camera',
          builder: (context, state) => const EcraCamera(),
        ),
      ],
    ),
    GoRoute(
      name: 'cliente',
      path: '/cliente',
      builder: (context, state) => const EcraCliente(),
    ),
    GoRoute(
      name: 'trabalho_detalhe',
      path: '/trabalho/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
        return EcraDetalheTrabalho(trabalhoId: id);
      },
    ),
    GoRoute(
      name: 'ficheiros_geral',
      path: '/ficheiros',
      builder: (context, state) => const EcraFicheiros(),
    ),
    GoRoute(
      name: 'camera_geral',
      path: '/camera',
      builder: (context, state) => const EcraCamera(),
    ),
    GoRoute(
      name: 'privacidade',
      path: '/privacidade',
      builder: (context, state) => const LegalScreen(isPrivacy: true),
    ),
    GoRoute(
      name: 'termos',
      path: '/termos',
      builder: (context, state) => const LegalScreen(isPrivacy: false),
    ),
  ],
);

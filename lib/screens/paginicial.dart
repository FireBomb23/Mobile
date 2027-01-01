import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';

/// Página inicial institucional + entrada no Portal LabCD (ADM Aula 9).
/// Alinhada com a webpage institucional: Hero, Especialidades, Fluxo e Contactos.
class PaginaInicial extends StatefulWidget {
  const PaginaInicial({super.key});

  @override
  State<PaginaInicial> createState() => _PaginaInicialState();
}

class _PaginaInicialState extends State<PaginaInicial> {
  late Future<Map<String, dynamic>?> _futureUtilizador;

  @override
  void initState() {
    super.initState();
    _futureUtilizador = _carregarSessaoLocal();
  }

  Future<Map<String, dynamic>?> _carregarSessaoLocal() async {
    try {
      return await Basededados().obterUtilizadorAtivo();
    } catch (_) {
      return null;
    }
  }

  void _abrirAreaPorPerfil(String perfil) {
    final p = perfil.toUpperCase();
    if (p == 'ADMIN') {
      context.go('/administrador');
    } else if (p == 'COLABORADOR') {
      context.go('/colaborador');
    } else {
      context.go('/cliente');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LabCdBrandLockup(
          markHeight: 30,
          subtitle: 'Prótese Dentária',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => context.go('/login'),
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Portal'),
            ),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _futureUtilizador,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final ativo = snapshot.data;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero institucional (alinhado com index.html)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: LcdColors.panel,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: LcdColors.navyBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: LcdColors.gold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: LcdColors.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Text(
                            'LABORATÓRIO CATARINA DOMINGOS · VISEU',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: LcdColors.gold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Precisão protética que honra cada sorriso.',
                          style: TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                            color: LcdColors.cream,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Dispositivos médicos feitos por medida (MDR 2017/745). '
                          'Acompanhamento de prescrições, odontograma FDI, modelos '
                          '3D STL, fotografias clínicas e rastreabilidade por etapa.',
                          style: TextStyle(
                            color: LcdColors.muted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (ativo != null) ...[
                          Text(
                            'Sessão ativa: ${ativo['nome'] ?? ativo['login']}',
                            style: const TextStyle(
                              color: LcdColors.goldLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _abrirAreaPorPerfil(
                                (ativo['perfil'] as String?) ?? 'CLIENTE',
                              ),
                              icon: const Icon(Icons.dashboard),
                              label: const Text('Continuar para o Painel'),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ativo != null
                                ? ElevatedButton.styleFrom(
                                    backgroundColor: LcdColors.surfaceAlt,
                                    foregroundColor: LcdColors.cream,
                                  )
                                : null,
                            onPressed: () => context.go('/login'),
                            icon: const Icon(Icons.login),
                            label: Text(
                              ativo != null
                                  ? 'Trocar de Conta'
                                  : 'Aceder ao Portal',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Especialidades (alinhado com Web)
                  const Text(
                    'Especialidades & Serviços',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: LcdColors.cream,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CartaoServico(
                    icone: Icons.auto_awesome,
                    titulo: 'Prótese Fixa & Estética',
                    descricao:
                        'Coroas em zircónia monolítica/estratificada, dissilicato '
                        'de lítio, facetas e pontes sobre dentes.',
                  ),
                  _CartaoServico(
                    icone: Icons.medical_services_outlined,
                    titulo: 'Implantologia & CAD/CAM',
                    descricao:
                        'Coroas e pontes sobre implantes, pilares personalizados e '
                        'fluxo digital direto por ficheiro .STL.',
                  ),
                  _CartaoServico(
                    icone: Icons.layers_outlined,
                    titulo: 'Prótese Removível',
                    descricao:
                        'Próteses acrílicas, esqueléticas em Cr-Co, flexíveis e '
                        'reparações com rastreio de material.',
                  ),
                  _CartaoServico(
                    icone: Icons.shield_outlined,
                    titulo: 'Goteiras Desportivas & Miorrelaxantes',
                    descricao:
                        'Goteiras personalizadas para proteção desportiva e '
                        'controlo de bruxismo.',
                  ),
                  const SizedBox(height: 18),

                  // Fluxo
                  const Text(
                    'Fluxo Digital e Físico',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: LcdColors.cream,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          _PassoFluxo(
                            numero: '1',
                            titulo: 'Prescrição & Odontograma FDI',
                            texto:
                                'A clínica regista paciente, material, cor, '
                                'dentes e anexa STL ou fotos clínicas.',
                          ),
                          SizedBox(height: 12),
                          _PassoFluxo(
                            numero: '2',
                            titulo: 'Execução por Etapas',
                            texto:
                                'O laboratório valida o prazo e cada técnico '
                                'regista início, fim, notas e provas.',
                          ),
                          SizedBox(height: 12),
                          _PassoFluxo(
                            numero: '3',
                            titulo: 'Entrega & Notificações',
                            texto:
                                'Atualizações em tempo real com suporte '
                                'offline-first e controlo de visibilidade.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Contactos
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Contactos & Horário',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: LcdColors.gold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Laboratório Catarina Domingos · Viseu\n'
                            'Email: geral@labcatarinadomingos.pt\n'
                            'Horário: Segunda a Sexta, 09:00 – 18:00',
                            style: TextStyle(
                              color: LcdColors.muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => context.push('/privacidade'),
                        child: const Text('Privacidade'),
                      ),
                      const Text('·', style: TextStyle(color: LcdColors.muted)),
                      TextButton(
                        onPressed: () => context.push('/termos'),
                        child: const Text('Termos'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CartaoServico extends StatelessWidget {
  const _CartaoServico({
    required this.icone,
    required this.titulo,
    required this.descricao,
  });

  final IconData icone;
  final String titulo;
  final String descricao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: LcdColors.gold.withValues(alpha: 0.14),
            child: Icon(icone, color: LcdColors.gold),
          ),
          title: Text(
            titulo,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: LcdColors.cream,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              descricao,
              style: const TextStyle(color: LcdColors.muted, fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}

class _PassoFluxo extends StatelessWidget {
  const _PassoFluxo({
    required this.numero,
    required this.titulo,
    required this.texto,
  });

  final String numero;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: LcdColors.gold,
          child: Text(
            numero,
            style: const TextStyle(
              color: LcdColors.ink,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: LcdColors.cream,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                texto,
                style: const TextStyle(color: LcdColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

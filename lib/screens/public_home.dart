// O que é: Página pública institucional (landing page) do Laboratório Catarina Domingos.
// Para a defesa: Apresenta o laboratório, serviços protéticos, fluxo digital CAD/CAM, etapas de trabalho, perguntas frequentes, formulário de contacto, newsletter e acesso à Área do Cliente (`showLoginSheet`).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/brand_logo.dart';
import 'legal_screens.dart';
import 'login_sheet.dart';

/// Ecrã inicial público com navegação por âncoras, secções informativas e formulários.
class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({super.key});
  @override
  State<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  final scroll = ScrollController();
  final _contactFormKey = GlobalKey<FormState>();
  final _newsletterFormKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _newsEmailCtrl = TextEditingController();

  final keys = {
    'inicio': GlobalKey(),
    'sobre': GlobalKey(),
    'servicos': GlobalKey(),
    'tecnologia': GlobalKey(),
    'processo': GlobalKey(),
    'contactos': GlobalKey(),
  };

  int processStep = 0;
  int faqOpen = 0;
  String assunto = 'Novo trabalho';
  bool sent = false;
  bool sendingContact = false;
  String? contactError;
  bool subscribed = false;
  bool sendingNews = false;
  bool newsletterConsent = false;
  String? newsletterError;

  @override
  void dispose() {
    scroll.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _msgCtrl.dispose();
    _newsEmailCtrl.dispose();
    super.dispose();
  }

  void _go(String id, {String? presetSubject}) {
    if (presetSubject != null) {
      setState(() => assunto = presetSubject);
    }
    final ctx = keys[id]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 860;

    return Scaffold(
      backgroundColor: LcdColors.paper,
      body: CustomScrollView(
        controller: scroll,
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: LcdColors.navyDeep.withValues(alpha: 0.96),
            surfaceTintColor: Colors.transparent,
            titleSpacing: 16,
            title: const LabCdBrandLockup(
              markHeight: 30,
              subtitle: 'Prótese Dentária',
            ),
            actions: [
              if (isWide) ...[
                for (final e in [
                  ('Laboratório', 'sobre'),
                  ('Serviços', 'servicos'),
                  ('Fluxo digital', 'tecnologia'),
                  ('Processo', 'processo'),
                  ('Contactos', 'contactos'),
                ])
                  TextButton(
                    onPressed: () => _go(e.$2),
                    child: Text(
                      e.$1,
                      style: const TextStyle(color: LcdColors.cream),
                    ),
                  ),
              ],
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LcdColors.cream,
                    side: const BorderSide(color: LcdColors.gold),
                    minimumSize: const Size(48, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => showLoginSheet(context),
                  child: const Text('Área do Cliente'),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _hero(isWide),
                _sobre(isWide),
                _servicos(isWide),
                _tecnologia(isWide),
                _processo(),
                _padroes(isWide),
                _contactos(isWide),
                _footer(isWide),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LcdColors.gold,
        foregroundColor: LcdColors.ink,
        onPressed: () => _go('contactos', presetSubject: 'Orçamento'),
        label: const Text(
          'Pedir orçamento',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        icon: const Icon(Icons.assignment_outlined),
      ),
    );
  }

  Widget _section({
    required String id,
    required Widget child,
    Color? color,
    EdgeInsets? padding,
  }) {
    return Container(
      key: keys[id],
      width: double.infinity,
      color: color ?? LcdColors.paper,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 52),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: child,
        ),
      ),
    );
  }

  /// Secção principal de destaque (hero) com proposta de valor e acesso rápido ao portal ou orçamento.
  Widget _hero(bool isWide) {
    final copyColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prótese dentária para clínicas que exigem previsibilidade em cada prova.',
          style: Theme.of(context).textTheme.displayMedium
              ?.copyWith(color: LcdColors.cream),
        ),
        const SizedBox(height: 16),
        const Text(
          'Produzimos prótese fixa, removível e goteiras com fluxo CAD/CAM e acabamento cerâmico manual. Cada caso segue rastreado por etapa no Portal da Clínica.',
          style: TextStyle(color: LcdColors.muted, fontSize: 16, height: 1.55),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              onPressed: () => _go('contactos', presetSubject: 'Orçamento'),
              child: const Text('Pedir orçamento'),
            ),
            TextButton.icon(
              onPressed: () => _go('servicos'),
              icon: const Icon(Icons.arrow_forward, size: 18),
              iconAlignment: IconAlignment.end,
              label: const Text('Explorar serviços'),
            ),
          ],
        ),
      ],
    );

    final specCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LcdColors.navyPanel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LcdColors.navyLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Especificação clínica',
                  style: TextStyle(
                    color: LcdColors.cream,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: LcdColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: LcdColors.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  'Porto, Portugal',
                  style: TextStyle(
                    color: LcdColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LcdColors.navyDeepest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LcdColors.navyLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LabCdLogo(height: 36),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: const [
                          _StageTag('STL'),
                          Icon(
                            Icons.arrow_forward,
                            size: 14,
                            color: LcdColors.muted,
                          ),
                          _StageTag('CAD'),
                          Icon(
                            Icons.arrow_forward,
                            size: 14,
                            color: LcdColors.muted,
                          ),
                          _StageTag('CAM'),
                          Icon(
                            Icons.arrow_forward,
                            size: 14,
                            color: LcdColors.muted,
                          ),
                          _StageTag('Prova', highlighted: true),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Odontograma FDI 11–48 · Rastreio por etapa · Lote MDR 2017/745',
                  style: TextStyle(color: LcdColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: LcdColors.navyLine, height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            children: const [
              _SpecMetric('Áreas protéticas', '4 especialidades'),
              _SpecMetric('Receção digital', 'STL / ZIP 100 MB'),
              _SpecMetric('Prazo indicativo', '5 dias úteis'),
            ],
          ),
        ],
      ),
    );

    return Container(
      key: keys['inicio'],
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [LcdColors.navyDeep, LcdColors.navy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: LcdColors.navyLine)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 11, child: copyColumn),
                    const SizedBox(width: 36),
                    Expanded(flex: 9, child: specCard),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [copyColumn, const SizedBox(height: 28), specCard],
                ),
        ),
      ),
    );
  }

  /// Secção "Laboratório": apresenta os compromissos de rigor, prazo e rastreabilidade.
  Widget _sobre(bool isWide) {
    final title = Text(
      'Produção protética pensada para o ritmo real do consultório.',
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(color: LcdColors.navy),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Cada caso entra com prescrição clínica, registo de dentes no odontograma e data da próxima consulta antes de seguir para a bancada.',
          style: TextStyle(
            color: LcdColors.mutedLight,
            fontSize: 16,
            height: 1.55,
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Quando falta um registo oclusal ou surge uma dúvida de cor, falamos diretamente com o médico responsável. Evitamos suposições e reduzimos repetições na cadeira.',
          style: TextStyle(
            color: LcdColors.mutedLight,
            fontSize: 16,
            height: 1.55,
          ),
        ),
        SizedBox(height: 20),
        _CommitmentRow(
          'Validação pré-produção',
          'Conferência de modelos, margens e prazos na receção do pedido.',
        ),
        _CommitmentRow(
          'Rastreabilidade técnica',
          'Histórico de etapas, técnicos responsáveis e lotes de material por trabalho.',
        ),
        _CommitmentRow(
          'Comunicação clínica direta',
          'Mensagens associadas ao número do trabalho no Portal da Clínica.',
        ),
      ],
    );

    return _section(
      id: 'sobre',
      color: LcdColors.paper,
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 9, child: title),
                const SizedBox(width: 40),
                Expanded(flex: 11, child: body),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 18), body],
            ),
    );
  }

  /// Secção "Serviços": lista as famílias protéticas (Coroas, Próteses, Goteiras e Ortodontia).
  Widget _servicos(bool isWide) {
    const items = [
      (
        Icons.medical_services_outlined,
        'Prótese fixa',
        'Coroas em zircónia, facetas em dissilicato e inlays ou onlays em cerâmica feldspática com adaptação marginal controlada.',
        'Coroas · Facetas · Inlay e Onlay',
      ),
      (
        Icons.layers_outlined,
        'Prótese removível',
        'Próteses totais, híbridas, acrílicas e esqueléticas com montagem de dentes, prova de passividade e polimento final.',
        'Total · Híbrida · Acrílica · Esquelético',
      ),
      (
        Icons.shield_outlined,
        'Goteiras e ortodontia',
        'Goteiras de bruxismo acrilizadas, branqueamento, contenção, proteção desportiva e aparelhos ortodônticos sobre modelo digital.',
        'Bruxismo · Contenção · Branqueamento',
      ),
      (
        Icons.build_outlined,
        'Reparações e ajustes',
        'Reaberturas, consertos estruturais e acrescentos com registo de solicitação pós-entrega diretamente na Área do Cliente.',
        'Consertos · Reaberturas · Ajustes',
      ),
    ];

    return _section(
      id: 'servicos',
      color: LcdColors.navyDeep,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Soluções protéticas para reabilitações unitárias e totais.',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: LcdColors.cream),
          ),
          const SizedBox(height: 8),
          const Text(
            'Fluxos configurados por tipo de trabalho, do dente unitário à reabilitação sobre implantes.',
            style: TextStyle(color: LcdColors.muted, fontSize: 15),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 820 ? 2 : 1;
              final tileWidth = cols == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 14) / 2;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: tileWidth,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: LcdColors.navyPanel,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: LcdColors.navyLine),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(item.$1, color: LcdColors.gold, size: 26),
                            const SizedBox(height: 14),
                            Text(
                              item.$2,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: LcdColors.cream),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.$3,
                              style: const TextStyle(
                                color: LcdColors.muted,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Divider(color: LcdColors.navyLine, height: 1),
                            const SizedBox(height: 10),
                            Text(
                              item.$4,
                              style: const TextStyle(
                                color: LcdColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Secção "Fluxo digital": explica a integração CAD/CAM, fresagem e impressão 3D.
  Widget _tecnologia(bool isWide) {
    final blueprint = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LcdColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LcdColors.lineLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Expanded(
                child: Text(
                  'Especificação de receção e bancada',
                  style: TextStyle(
                    color: LcdColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'CAD/CAM + Cerâmica',
                style: TextStyle(
                  color: LcdColors.goldInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(color: LcdColors.lineLight, height: 24),
          const _PipelineRow(
            '01',
            'Receção digital',
            'Ficheiros STL ou ZIP até 100 MB e fotografias clínicas JPG ou PNG até 10 MB.',
          ),
          const _PipelineRow(
            '02',
            'Modelação CAD',
            'Desenho anatómico e validação de passividade sobre odontograma FDI 11–48.',
          ),
          const _PipelineRow(
            '03',
            'Fresagem e Impressão 3D',
            'Produção em fresadoras de 5 eixos e impressão de modelos com controlo dimensional.',
          ),
          const _PipelineRow(
            '04',
            'Sinterização, glaze e prova',
            'Acabamento cerâmico manual, verificação de contactos e envio documentado.',
          ),
        ],
      ),
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Desenho CAD/CAM com acabamento manual em cerâmica.',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: LcdColors.navy),
        ),
        const SizedBox(height: 12),
        const Text(
          'O desenho digital garante repetibilidade nas margens e nos eixos de inserção. Na bancada, o técnico afina textura superficial, translucidez e pontos de contacto antes de cada expedição.',
          style: TextStyle(
            color: LcdColors.mutedLight,
            fontSize: 15,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 18),
        const _LightFeat(
          Icons.layers_outlined,
          'Fluxo ligado ao Portal da Clínica',
          'Submissão de pedidos, anexos STL e histórico de mensagens agrupados por paciente e referência.',
        ),
        const _LightFeat(
          Icons.verified_outlined,
          'Controlo por etapa de fabrico',
          'Cada trabalho passa por etapas definidas para o seu tipo, com registo de quem iniciou e concluiu.',
        ),
        const _LightFeat(
          Icons.auto_awesome_outlined,
          'Acabamento adaptado ao caso',
          'Caracterização de cor, forma e oclusão alinhada com as notas e fotografias enviadas pelo médico.',
        ),
      ],
    );

    return _section(
      id: 'tecnologia',
      color: LcdColors.paper,
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 10, child: blueprint),
                const SizedBox(width: 36),
                Expanded(flex: 10, child: copy),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 24), blueprint],
            ),
    );
  }

  /// Secção interativa "Processo": permite alternar entre os 4 passos desde o envio até à entrega.
  Widget _processo() {
    const steps = [
      (
        'Submissão e receção do pedido',
        'A clínica seleciona o médico prescritor, indica as iniciais do paciente, assinala os dentes no odontograma, define a data da próxima consulta e anexa os ficheiros STL ou fotografias.',
      ),
      (
        'Avaliação técnica e planeamento',
        'Validamos os registos enviados, confirmamos o material pretendido e atribuímos a sequência de etapas adequada para cumprir a data de consulta agendada.',
      ),
      (
        'Produção e acompanhamento de prova',
        'O trabalho avança pela bancada com registo interno de cada fase. Quando é necessária prova clínica ou confirmação de cor, a clínica recebe notificação imediata no portal.',
      ),
      (
        'Controlo final e expedição',
        'Após verificação final de ajuste e acabamento, documentamos os lotes de material aplicados e expedimos o trabalho para a clínica antes da consulta do paciente.',
      ),
    ];

    return _section(
      id: 'processo',
      color: LcdColors.paperAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quatro fases claras, do pedido à entrega na clínica.',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: LcdColors.navy),
          ),
          const SizedBox(height: 8),
          const Text(
            'O portal mostra à clínica apenas o estado essencial do trabalho, mantendo os prazos de consulta em destaque.',
            style: TextStyle(color: LcdColors.mutedLight, fontSize: 15),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < steps.length; i++)
                ChoiceChip(
                  label: Text(
                    '${i + 1}. ${steps[i].$1.split(' ').take(2).join(' ')}',
                  ),
                  selected: processStep == i,
                  onSelected: (_) => setState(() => processStep = i),
                  selectedColor: LcdColors.navy,
                  backgroundColor: LcdColors.white,
                  side: BorderSide(
                    color: processStep == i
                        ? LcdColors.navy
                        : LcdColors.lineLight,
                  ),
                  labelStyle: TextStyle(
                    color: processStep == i ? LcdColors.gold : LcdColors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: LcdColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LcdColors.lineLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '0${processStep + 1} · ${steps[processStep].$1}',
                  style: const TextStyle(
                    color: LcdColors.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  steps[processStep].$2,
                  style: const TextStyle(
                    color: LcdColors.mutedLight,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Secção de padrões de qualidade e perguntas frequentes (FAQ) em acordeão.
  Widget _padroes(bool isWide) {
    const faqs = [
      (
        'Que formatos de ficheiros digitais aceitam?',
        'Recebemos ficheiros STL e pacotes ZIP até 100 MB provenientes de scanners intraorais, bem como fotografias clínicas em JPG ou PNG até 10 MB.',
      ),
      (
        'Qual é o prazo habitual de produção?',
        'O prazo indicativo para casos convencionais é de cinco dias úteis. Reabilitações extensas ou trabalhos com prova intermédia são alinhados de acordo com a data da próxima consulta.',
      ),
      (
        'Como acompanho os trabalhos enviados pela clínica?',
        'Na Área do Cliente consulta os trabalhos por estado, o odontograma, as notas partilhadas, os ficheiros STL anexados e o canal direto de mensagens.',
      ),
      (
        'Como pedir um conserto ou ajuste após entrega?',
        'Dentro do detalhe de um trabalho já entregue na Área do Cliente, pode registar uma solicitação de conserto ou reabertura com o motivo clínico para avaliação imediata.',
      ),
    ];

    final standardsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transparência operacional em cada caso enviado.',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: LcdColors.navy),
        ),
        const SizedBox(height: 10),
        const Text(
          'O Portal da Clínica centraliza pedidos, ficheiros STL e mensagens num único fluxo, acessível no telemóvel ou no computador.',
          style: TextStyle(color: LcdColors.mutedLight, height: 1.5),
        ),
        const SizedBox(height: 18),
        const _StandardCard(
          'Acesso por clínica e cédula OMD',
          'A entrada pode ser feita com credenciais da clínica ou com cédula profissional OMD e PIN do médico prescritor.',
        ),
        const _StandardCard(
          'Visibilidade focada no que importa',
          'A clínica acompanha pedidos por aceitar, trabalhos em produção, provas e entregas concluídas sem ruído técnico interno.',
        ),
        const _StandardCard(
          'Rastreabilidade e conformidade MDR 2017/745',
          'Controlo de lotes de zircónia, cerâmica e resinas associadas aos dispositivos fabricados.',
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: LcdColors.navy,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Já colabora com o laboratório?',
                    style: TextStyle(
                      color: LcdColors.cream,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Entre na Área do Cliente para gerir pedidos.',
                    style: TextStyle(color: LcdColors.muted, fontSize: 13),
                  ),
                ],
              ),
              FilledButton(
                onPressed: () => showLoginSheet(context),
                child: const Text('Aceder ao Portal'),
              ),
            ],
          ),
        ),
      ],
    );

    final faqColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Perguntas frequentes',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: LcdColors.navy),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < faqs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: LcdColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: LcdColors.lineLight),
              ),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: ValueKey('faq-$i-${faqOpen == i}'),
                  initiallyExpanded: faqOpen == i,
                  onExpansionChanged: (open) =>
                      setState(() => faqOpen = open ? i : -1),
                  iconColor: LcdColors.navy,
                  collapsedIconColor: LcdColors.navy,
                  title: Text(
                    faqs[i].$1,
                    style: const TextStyle(
                      color: LcdColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        faqs[i].$2,
                        style: const TextStyle(
                          color: LcdColors.mutedLight,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    return _section(
      id: 'faq',
      color: LcdColors.paper,
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: standardsColumn),
                const SizedBox(width: 36),
                Expanded(flex: 9, child: faqColumn),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                standardsColumn,
                const SizedBox(height: 28),
                faqColumn,
              ],
            ),
    );
  }

  /// Secção de contactos com formulário ligado à API (`submitPublicContact`) e dados do laboratório.
  Widget _contactos(bool isWide) {
    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fale com a equipa técnica.',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: LcdColors.cream),
        ),
        const SizedBox(height: 10),
        const Text(
          'Partilhe as especificações do caso ou peça condições de parceria para a sua clínica dentária.',
          style: TextStyle(color: LcdColors.muted, height: 1.5),
        ),
        const SizedBox(height: 24),
        const _ContactInfoRow(
          'Email geral',
          'geral@laboratoriocatarinadomingos.pt',
        ),
        const _ContactInfoRow('Localização', 'Porto, Portugal'),
        const _ContactInfoRow(
          'Horário de atendimento',
          'Segunda a sexta, 09h00 às 18h00',
        ),
        const SizedBox(height: 8),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => showLoginSheet(context),
          child: const Text('Abrir Área do Cliente →'),
        ),
      ],
    );

    final formPanel = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LcdColors.navyDeep,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LcdColors.navyLine),
      ),
      child: sent
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: LcdColors.success,
                  size: 32,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pedido registado. A equipa do laboratório responde por email em dia útil.',
                  style: TextStyle(
                    color: LcdColors.cream,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () {
                    _nameCtrl.clear();
                    _emailCtrl.clear();
                    _msgCtrl.clear();
                    setState(() => sent = false);
                  },
                  child: const Text('Enviar nova mensagem'),
                ),
              ],
            )
          : Form(
              key: _contactFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nome completo *',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Indique o seu nome ou o nome da clínica.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email profissional *',
                    ),
                    validator: (v) {
                      final text = v?.trim() ?? '';
                      if (text.isEmpty || !text.contains('@'))
                        return 'Indique um endereço de email válido.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: assunto,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: 'Novo trabalho',
                        child: Text('Novo trabalho'),
                      ),
                      DropdownMenuItem(
                        value: 'Orçamento',
                        child: Text('Orçamento'),
                      ),
                      DropdownMenuItem(
                        value: 'Reparação',
                        child: Text('Reparação'),
                      ),
                      DropdownMenuItem(
                        value: 'Parceria',
                        child: Text('Parceria com clínica'),
                      ),
                      DropdownMenuItem(
                        value: 'Outro',
                        child: Text('Outro assunto'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => assunto = v);
                    },
                    decoration: const InputDecoration(labelText: 'Assunto'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _msgCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Mensagem e detalhes do caso *',
                      hintText: 'Indique o tipo de prótese, material pretendido ou prazo da consulta.',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Descreva brevemente o trabalho ou pedido.'
                        : null,
                  ),
                  if (contactError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      contactError!,
                      style: const TextStyle(
                        color: LcdColors.danger,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: sendingContact
                        ? null
                        : () async {
                            if (_contactFormKey.currentState?.validate() !=
                                true)
                              return;
                            final app = context.read<AppState>();
                            setState(() {
                              sendingContact = true;
                              contactError = null;
                            });
                            try {
                              await app.submitPublicContact(
                                name: _nameCtrl.text.trim(),
                                email: _emailCtrl.text.trim(),
                                subject: assunto,
                                message: _msgCtrl.text.trim(),
                              );
                              if (!mounted) return;
                              setState(() => sent = true);
                            } on ApiException catch (e) {
                              if (!mounted) return;
                              setState(() => contactError = e.message);
                            } catch (_) {
                              if (!mounted) return;
                              setState(
                                () => contactError = 'Não foi possível ligar ao servidor do laboratório. Confirme se a API está ativa.',
                              );
                            } finally {
                              if (mounted)
                                setState(() => sendingContact = false);
                            }
                          },
                    child: sendingContact
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: LcdColors.ink,
                            ),
                          )
                        : const Text('Enviar mensagem'),
                  ),
                ],
              ),
            ),
    );

    return _section(
      id: 'contactos',
      color: LcdColors.navy,
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 8, child: infoColumn),
                const SizedBox(width: 40),
                Expanded(flex: 12, child: formPanel),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [infoColumn, const SizedBox(height: 24), formPanel],
            ),
    );
  }

  /// Rodapé institucional com subscrição de newsletter (RGPD) e ligações para Privacidade e Termos.
  Widget _footer(bool isWide) {
    return Material(
      color: LcdColors.navyDeepest,
      child: Column(
        children: [
          Container(height: 1, color: LcdColors.navyLine),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 96),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LabCdBrandLockup(
                      markHeight: 34,
                      subtitle:
                          'Laboratório certificado Infarmed · MDR 2017/745',
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Prótese dentária com rastreio digital e acompanhamento clínico próximo, no Porto.',
                      style: TextStyle(color: LcdColors.muted),
                    ),
                    const Divider(color: LcdColors.navyLine, height: 32),
                    if (subscribed)
                      const Text(
                        'Subscrição registada com sucesso.',
                        style: TextStyle(
                          color: LcdColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Form(
                        key: _newsletterFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Novidades técnicas do laboratório',
                              style: TextStyle(
                                color: LcdColors.cream,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: TextFormField(
                                controller: _newsEmailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email da clínica',
                                ),
                                validator: (v) {
                                  final text = v?.trim() ?? '';
                                  if (text.isEmpty || !text.contains('@'))
                                    return 'Introduza um email válido.';
                                  return null;
                                },
                              ),
                            ),
                            CheckboxListTile(
                              value: newsletterConsent,
                              onChanged: (v) => setState(() {
                                newsletterConsent = v ?? false;
                                newsletterError = null;
                              }),
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: LcdColors.gold,
                              checkColor: LcdColors.ink,
                              title: const Text(
                                'Autorizo o envio de comunicações informativas e aceito a Política de Privacidade.',
                                style: TextStyle(
                                  color: LcdColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (newsletterError != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  newsletterError!,
                                  style: const TextStyle(
                                    color: LcdColors.danger,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: LcdColors.gold),
                              ),
                              onPressed: sendingNews
                                  ? null
                                  : () async {
                                      final ok =
                                          _newsletterFormKey.currentState
                                              ?.validate() ==
                                          true;
                                      if (!ok) return;
                                      if (!newsletterConsent) {
                                        setState(
                                          () => newsletterError = 'Confirme a autorização de comunicações antes de subscrever.',
                                        );
                                        return;
                                      }
                                      final app = context.read<AppState>();
                                      setState(() {
                                        sendingNews = true;
                                        newsletterError = null;
                                      });
                                      try {
                                        await app.subscribeNewsletter(
                                          _newsEmailCtrl.text.trim(),
                                          consent: newsletterConsent,
                                        );
                                        if (!mounted) return;
                                        setState(() => subscribed = true);
                                      } on ApiException catch (e) {
                                        if (!mounted) return;
                                        setState(
                                          () => newsletterError = e.message,
                                        );
                                      } catch (_) {
                                        if (!mounted) return;
                                        setState(
                                          () => newsletterError = 'Não foi possível ligar ao servidor do laboratório. Confirme se a API está ativa.',
                                        );
                                      } finally {
                                        if (mounted)
                                          setState(() => sendingNews = false);
                                      }
                                    },
                              child: sendingNews
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: LcdColors.gold,
                                      ),
                                    )
                                  : const Text('Subscrever'),
                            ),
                          ],
                        ),
                      ),
                    const Divider(color: LcdColors.navyLine, height: 32),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PrivacyScreen(),
                            ),
                          ),
                          child: const Text('Privacidade'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TermsScreen(),
                            ),
                          ),
                          child: const Text('Termos de utilização'),
                        ),
                        const Text(
                          '© 2026 LAB Catarina Domingos. Todos os direitos reservados.',
                          style: TextStyle(
                            color: LcdColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta de fase clínica/técnica exibida no cartão de destaque do hero.
class _StageTag extends StatelessWidget {
  const _StageTag(this.label, {this.highlighted = false});
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? LcdColors.gold : LcdColors.navyDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted ? LcdColors.gold : LcdColors.navyBorder,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: highlighted ? LcdColors.ink : LcdColors.cream,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Indicador numérico/métrico com rótulo e valor em dourado.
class _SpecMetric extends StatelessWidget {
  const _SpecMetric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: LcdColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: LcdColors.gold,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

/// Linha de compromisso na secção institucional do laboratório.
class _CommitmentRow extends StatelessWidget {
  const _CommitmentRow(this.title, this.subtitle);
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: LcdColors.lineLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: LcdColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: LcdColors.mutedLight, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// Passo numerado do fluxo digital na secção de tecnologia.
class _PipelineRow extends StatelessWidget {
  const _PipelineRow(this.num, this.title, this.body);
  final String num;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: LcdColors.navy,
              shape: BoxShape.circle,
            ),
            child: Text(
              num,
              style: const TextStyle(
                color: LcdColors.gold,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: LcdColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    color: LcdColors.mutedLight,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LightFeat extends StatelessWidget {
  const _LightFeat(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: LcdColors.lineLight)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: LcdColors.goldInk, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: LcdColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    color: LcdColors.mutedLight,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StandardCard extends StatelessWidget {
  const _StandardCard(this.title, this.body);
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LcdColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LcdColors.lineLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: LcdColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              color: LcdColors.mutedLight,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactInfoRow extends StatelessWidget {
  const _ContactInfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: LcdColors.gold,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(color: LcdColors.cream, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

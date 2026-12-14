// O que é: Dados iniciais de demonstração (seed) para o modo offline do portal LAB CD.
// Para a defesa: Garante que a aplicação funciona de imediato sem backend ativo, populando contas demo, clínicas, médicos, etapas, tipos de trabalho, pedidos, materiais e notificações realistas.

import '../models.dart';

DateTime _h(int hours) => DateTime.now().add(Duration(hours: hours));
DateTime _d(int days) => DateTime.now().add(Duration(days: days));

const etapaNames = [
  'Gesso',
  'Impressão 3D',
  'Articulação',
  'CAD CAM',
  'Cera',
  'Cera e passividade',
  'Montagem de dentes',
  'Esqueleto',
  'Pesagem prova',
  'Preparação prova',
  'Embalamento e envio p/ prova',
  'Pesagem Zr.',
  'Preparação e sinterização Zr.',
  'Pesagem dissilicato',
  'Preparação e cristalização',
  'Pesagem feldspato',
  'Preparação feldspato',
  'Preparação base',
  'Acrilização',
  'Polimento',
  'Glaze',
  'Cimentação',
  'Corte',
  'Execução',
  'Faturação',
  'Embalamento e envio final',
];

const etapaCores = [
  '#4D5388',
  '#5D68A8',
  '#68B8E8',
  '#B29A0E',
  '#E4C524',
  '#EFD447',
  '#5AC48B',
];

const coroaBase = [
  'Gesso',
  'Impressão 3D',
  'Articulação',
  'CAD CAM',
  'Pesagem prova',
  'Preparação prova',
  'Embalamento e envio p/ prova',
];

const goteiraBase = [
  'Gesso',
  'Impressão 3D',
  'Corte',
  'Faturação',
  'Embalamento e envio final',
];

/// Contas de demonstração disponíveis para testar os papéis Clínica, Direção e Técnico.
const demoAccounts = [
  DemoAccount(
    email: 'clinica@demo.pt',
    password: 'demo2025',
    utilizadorId: 'cli-1',
    papel: 'clinica',
    nome: 'Clínica Sorriso do Atlântico',
  ),
  DemoAccount(
    email: 'admin@demo.pt',
    password: 'admin2025',
    utilizadorId: 'col-1',
    papel: 'admin',
    nome: 'Catarina Domingos',
  ),
  DemoAccount(
    email: 'tecnico@demo.pt',
    password: 'tecnico2025',
    utilizadorId: 'col-2',
    papel: 'tecnico',
    nome: 'Rui Martins',
  ),
];

/// Lista de equipamentos de produção apresentados na página pública do laboratório.
const equipamentos = [
  ('Fresadora CAD/CAM · Roland DWX-52', 'Fresagem'),
  ('Fresadora CAD/CAM · imes-icore 350i', 'Fresagem'),
  ('Forno de sinterização · Zirkonofen 700', 'Sinterização'),
  ('Forno de cerâmica · Programat P710', 'Cerâmica'),
  ('Impressora 3D · Asiga Max', 'Impressão'),
];

/// Constrói e devolve a base de dados em memória inicializada com todos os registos de demonstração.
LabDatabase buildSeed() {
  final etapas = [
    for (var i = 0; i < etapaNames.length; i++)
      Etapa(
        id: 'et-${i + 1}',
        nome: etapaNames[i],
        cor: etapaCores[i % etapaCores.length],
        ordem: i + 1,
      ),
  ];
  String et(String nome) => etapas.firstWhere((e) => e.nome == nome).id;

  TipoTrabalho tipo(String id, String grupo, String nome, List<String> fluxo) =>
      TipoTrabalho(
        id: id,
        grupoId: grupo,
        nome: nome,
        descricao: '$nome com fluxo técnico configurado pelo laboratório.',
        etapaIds: fluxo.map(et).toList(),
      );

  final tipos = [
    tipo('tip-coroa-zr', 'grp-coroas', 'Coroa', [
      ...coroaBase,
      'Pesagem Zr.',
      'Preparação e sinterização Zr.',
      'Glaze',
      'Cimentação',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-coroa-dissilicato', 'grp-coroas', 'Faceta', [
      ...coroaBase,
      'Pesagem dissilicato',
      'Preparação e cristalização',
      'Glaze',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-coroa-feldspato', 'grp-coroas', 'Inlay / Onlay', [
      ...coroaBase,
      'Pesagem feldspato',
      'Preparação feldspato',
      'Glaze',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-protese-hibrida', 'grp-proteses', 'Prótese híbrida', [
      'Gesso',
      'Cera e passividade',
      'Articulação',
      'Montagem de dentes',
      'Embalamento e envio p/ prova',
      'CAD CAM',
      'Preparação base',
      'Acrilização',
      'Polimento',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-protese-total-zr', 'grp-proteses', 'Prótese total', [
      'Gesso',
      'Cera e passividade',
      'Articulação',
      'CAD CAM',
      'Montagem de dentes',
      'Pesagem prova',
      'Preparação prova',
      'Embalamento e envio p/ prova',
      'Pesagem Zr.',
      'Preparação e sinterização Zr.',
      'Glaze',
      'Cimentação',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-protese-acrilica', 'grp-proteses', 'Prótese acrílica', [
      'Gesso',
      'Impressão 3D',
      'Cera',
      'Articulação',
      'Montagem de dentes',
      'Embalamento e envio p/ prova',
      'Acrilização',
      'Polimento',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-protese-esqueletico', 'grp-proteses', 'Prótese esquelético', [
      'Gesso',
      'Impressão 3D',
      'Cera',
      'Articulação',
      'Esqueleto',
      'Montagem de dentes',
      'Embalamento e envio p/ prova',
      'Acrilização',
      'Polimento',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo(
      'tip-goteira-branqueamento',
      'grp-goteiras',
      'Goteira branqueamento',
      goteiraBase,
    ),
    tipo(
      'tip-goteira-contencao',
      'grp-goteiras',
      'Goteira contenção',
      goteiraBase,
    ),
    tipo(
      'tip-goteira-desporto',
      'grp-goteiras',
      'Goteira desporto',
      goteiraBase,
    ),
    tipo('tip-goteira-bruxismo', 'grp-goteiras', 'Goteira bruxismo', [
      'Gesso',
      'Impressão 3D',
      'Articulação',
      'Corte',
      'Acrilização',
      'Faturação',
      'Embalamento e envio final',
    ]),
    tipo('tip-aparelho-ortodontico', 'grp-ortodontia', 'Aparelho ortodôntico', [
      'Gesso',
      'Impressão 3D',
      'Execução',
      'Faturação',
      'Embalamento e envio final',
    ]),
  ];

  List<EtapaRegisto> fluxoAte(
    String tipoId,
    String etapaNome,
    int offsetHours, {
    bool currentOpen = true,
  }) {
    final tipo = tipos.firstWhere((t) => t.id == tipoId);
    final current = et(etapaNome);
    final ids = tipo.etapaIds;
    final a = ids.indexOf(current);
    return [
      for (var t = 0; t <= a; t++)
        EtapaRegisto(
          etapaId: ids[t],
          iniciadoEm: _h(offsetHours + t * 8),
          concluidoEm: (t < a || !currentOpen)
              ? _h(offsetHours + t * 8 + 5)
              : null,
          colaboradorId: ids[t] == et('Faturação') ? 'col-1' : 'col-2',
          concluidoPorId: (t < a || !currentOpen)
              ? (ids[t] == et('Faturação') ? 'col-1' : 'col-2')
              : null,
        ),
    ];
  }

  Trabalho trab(
    String id,
    String pedido,
    String ref,
    String tipoId,
    String estado,
    String etapaNome,
    List<String> dentes, {
    List<EtapaRegisto>? etapasReg,
    List<String> materialIds = const [],
    String? material,
    String? atribuidoA,
    String? motivoEspera,
    String? estadoAntesEspera,
    List<Espera>? esperas,
    DateTime? concluidoEm,
  }) {
    return Trabalho(
      id: id,
      pedidoTrabalhoId: pedido,
      referencia: ref,
      tipoId: tipoId,
      estado: estado,
      etapaAtualId: et(etapaNome),
      etapas: etapasReg ?? [],
      dentes: dentes,
      materialIds: materialIds,
      material: material,
      atribuidoA: atribuidoA,
      motivoEspera: motivoEspera,
      estadoAntesEspera: estadoAntesEspera,
      esperas: esperas ?? [],
      criadoEm: _d(-5),
      atualizadoEm: _h(-2),
      concluidoEm: concluidoEm,
    );
  }

  final bruxismo = tipos.firstWhere((t) => t.id == 'tip-goteira-bruxismo');

  return LabDatabase(
    clinicas: [
      Clinica(
        id: 'cli-1',
        nome: 'Clínica Sorriso do Atlântico',
        email: 'clinica@demo.pt',
        morada: 'Rua do Mar, 24, Porto',
        nif: '501234567',
        faturacao: 'Mensal',
        ativa: true,
        validada: true,
      ),
      Clinica(
        id: 'cli-2',
        nome: 'Clínica Nova Luz',
        email: 'novaluz@demo.pt',
        morada: 'Av. Central, 81, Braga',
        nif: '509876543',
        faturacao: 'Por trabalho',
        ativa: false,
        validada: false,
      ),
    ],
    medicos: [
      Medico(
        id: 'med-1',
        clinicaId: 'cli-1',
        nome: 'Dra. Helena Duarte',
        numeroOrdem: 'OMD 10482',
        ativo: true,
        pin: '4821',
        especialidade: 'Reabilitação oral e estética',
        email: 'helena.duarte@sorrisoatlantico.pt',
        telefone: '+351 912 345 601',
      ),
      Medico(
        id: 'med-2',
        clinicaId: 'cli-1',
        nome: 'Dr. Miguel Reis',
        numeroOrdem: 'OMD 11730',
        ativo: true,
        pin: '7305',
        especialidade: 'Implantologia e cirurgia',
        email: 'miguel.reis@sorrisoatlantico.pt',
        telefone: '+351 912 345 602',
      ),
      Medico(
        id: 'med-3',
        clinicaId: 'cli-1',
        nome: 'Dra. Sofia Antunes',
        numeroOrdem: 'OMD 6780',
        ativo: true,
        pin: '2594',
        especialidade: 'Prótese fixa e oclusão',
        email: 'sofia.antunes@sorrisoatlantico.pt',
        telefone: '+351 912 345 603',
      ),
    ],
    colaboradores: [
      Colaborador(
        id: 'col-1',
        nome: 'Catarina Domingos',
        email: 'admin@demo.pt',
        funcao: 'admin',
        permissoes: [
          'trabalhos',
          'pilha',
          'solicitacoes',
          'configuracao',
          'clientes',
        ],
      ),
      Colaborador(
        id: 'col-2',
        nome: 'Rui Martins',
        email: 'tecnico@demo.pt',
        funcao: 'tecnico',
        permissoes: ['trabalhos', 'pilha', 'solicitacoes'],
      ),
    ],
    grupos: [
      Grupo(id: 'grp-coroas', nome: 'Coroas', ordem: 1),
      Grupo(id: 'grp-proteses', nome: 'Próteses', ordem: 2),
      Grupo(id: 'grp-goteiras', nome: 'Goteiras', ordem: 3),
      Grupo(id: 'grp-ortodontia', nome: 'Ortodontia', ordem: 4),
    ],
    etapas: etapas,
    tipos: tipos,
    pedidosTrabalho: [
      PedidoTrabalho(
        id: 'ped-trab-1',
        referencia: 'PED-2025-0142',
        clinicaId: 'cli-1',
        medicoId: 'med-1',
        paciente: 'M. A.',
        estado: 'aceite',
        prazo: _d(6),
        proximaConsulta: _d(8),
        criadoEm: _d(-6),
        aceiteEm: _d(-5),
        aceitePor: 'col-1',
      ),
      PedidoTrabalho(
        id: 'ped-trab-2',
        referencia: 'PED-2025-0143',
        clinicaId: 'cli-1',
        medicoId: 'med-2',
        paciente: 'J. P.',
        estado: 'em_avaliacao',
        prazo: _d(9),
        proximaConsulta: _d(11),
        criadoEm: _d(-1),
      ),
      PedidoTrabalho(
        id: 'ped-trab-3',
        referencia: 'PED-2025-0139',
        clinicaId: 'cli-1',
        medicoId: 'med-1',
        paciente: 'A. C.',
        estado: 'aceite',
        prazo: _d(3),
        criadoEm: _d(-10),
        aceiteEm: _d(-9),
        aceitePor: 'col-1',
      ),
      PedidoTrabalho(
        id: 'ped-trab-4',
        referencia: 'PED-2025-0128',
        clinicaId: 'cli-1',
        medicoId: 'med-2',
        paciente: 'R. S.',
        estado: 'aceite',
        prazo: _d(-2),
        criadoEm: _d(-18),
        aceiteEm: _d(-17),
        aceitePor: 'col-1',
      ),
    ],
    trabalhos: [
      trab(
        'trab-1a',
        'ped-trab-1',
        'PED-2025-0142-A',
        'tip-coroa-zr',
        'em_processamento',
        'CAD CAM',
        ['11'],
        etapasReg: fluxoAte('tip-coroa-zr', 'CAD CAM', -120),
        materialIds: ['mat-1'],
        atribuidoA: 'col-2',
      ),
      trab(
        'trab-1b',
        'ped-trab-1',
        'PED-2025-0142-B',
        'tip-protese-esqueletico',
        'em_prova',
        'Embalamento e envio p/ prova',
        ['35', '36', '37'],
        etapasReg: fluxoAte(
          'tip-protese-esqueletico',
          'Embalamento e envio p/ prova',
          -116,
        ),
        atribuidoA: 'col-2',
      ),
      trab(
        'trab-1c',
        'ped-trab-1',
        'PED-2025-0142-C',
        'tip-goteira-contencao',
        'por_iniciar',
        'Gesso',
        ['13', '12', '11', '21', '22', '23'],
      ),
      trab(
        'trab-2a',
        'ped-trab-2',
        'PED-2025-0143-A',
        'tip-coroa-dissilicato',
        'em_avaliacao',
        'Gesso',
        ['21'],
      ),
      trab(
        'trab-3a',
        'ped-trab-3',
        'PED-2025-0139-A',
        'tip-protese-hibrida',
        'em_espera',
        'Acrilização',
        [],
        etapasReg: fluxoAte('tip-protese-hibrida', 'Acrilização', -200),
        atribuidoA: 'col-2',
        motivoEspera: 'Aguardar confirmação da cor pela clínica.',
        estadoAntesEspera: 'em_processamento',
        esperas: [
          Espera(
            iniciadoEm: _d(-3),
            motivo: 'Aguardar confirmação da cor pela clínica.',
            colaboradorId: 'col-2',
          ),
        ],
      ),
      trab(
        'trab-3b',
        'ped-trab-3',
        'PED-2025-0139-B',
        'tip-coroa-feldspato',
        'concluido',
        'Faturação',
        ['12'],
        etapasReg: fluxoAte(
          'tip-coroa-feldspato',
          'Glaze',
          -196,
          currentOpen: false,
        ),
        concluidoEm: _h(-18),
      ),
      trab(
        'trab-4a',
        'ped-trab-4',
        'PED-2025-0128-A',
        'tip-goteira-bruxismo',
        'entregue',
        'Embalamento e envio final',
        ['14', '13', '12', '11', '21', '22', '23', '24'],
        etapasReg: [
          for (var t = 0; t < bruxismo.etapaIds.length; t++)
            EtapaRegisto(
              etapaId: bruxismo.etapaIds[t],
              iniciadoEm: _h(-360 + t * 10),
              concluidoEm: _h(-355 + t * 10),
              colaboradorId: bruxismo.etapaIds[t] == et('Faturação')
                  ? 'col-1'
                  : 'col-2',
              concluidoPorId: bruxismo.etapaIds[t] == et('Faturação')
                  ? 'col-1'
                  : 'col-2',
            ),
        ],
        atribuidoA: 'col-2',
        concluidoEm: _h(-40),
      ),
    ],
    materiais: [
      LabMaterial(
        id: 'mat-1',
        nome: 'Zircónia translúcida',
        unidade: 'discos',
        stock: 8,
        stockMinimo: 3,
        lote: 'ZR-2408',
      ),
      LabMaterial(
        id: 'mat-2',
        nome: 'Cerâmica de estratificação',
        unidade: 'g',
        stock: 240,
        stockMinimo: 100,
        lote: 'CE-1182',
      ),
    ],
    solicitacoes: [
      Solicitacao(
        id: 'sol-1',
        trabalhoId: 'trab-4a',
        tipo: 'conserto',
        estado: 'pendente',
        motivo: 'Ajuste necessário após controlo clínico.',
        medicoId: 'med-2',
        termoAceiteEm: _d(-5),
        termoVersao: '2025.1',
        criadoEm: _d(-5),
      ),
    ],
    notificacoes: [
      Notificacao(
        id: 'not-1',
        destinatarioId: 'cli-1',
        titulo: 'Trabalho em prova',
        mensagem: 'PED-2025-0142-B entrou na fase de prova.',
        lida: false,
        criadoEm: _h(-8),
        trabalhoId: 'trab-1b',
        pedidoTrabalhoId: 'ped-trab-1',
      ),
    ],
    notas: [
      Nota(
        id: 'nota-1',
        trabalhoId: 'trab-1a',
        autorId: 'col-2',
        conteudo: 'Modelação validada e trabalho em CAD CAM.',
        visivelClinica: true,
        criadoEm: _h(-10),
      ),
    ],
    mensagens: [
      Mensagem(
        id: 'msg-1',
        autorId: 'col-1',
        autorNome: 'Catarina Domingos',
        texto: 'O caso PED-2025-0142 está em produção. Confirmamos prova na próxima semana.',
        criadoEm: _h(-20),
        trabalhoId: 'trab-1b',
      ),
    ],
    ficheiros: [
      FicheiroStl(
        id: 'stl-1',
        nome: 'scan_superior_MA.stl',
        trabalhoId: 'trab-1a',
        tamanhoKb: 1840,
        criadoEm: _d(-6),
      ),
    ],
  );
}

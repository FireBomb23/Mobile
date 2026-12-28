import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../services/servidor.dart';
import '../theme.dart';

/// Ecrã de detalhe do trabalho (PI4 Anexo A + ADM Aulas 5, 6, 7, 10):
/// - Mostra data limite destacada (com aviso de prazo próximo), natureza, dentes FDI, etapas e notas.
/// - Admin/Rececionista: aceitar trabalho com data limite obrigatória.
/// - Colaborador/Admin: assumir etapa, finalizar etapa (encaminhar / standby com motivo / finalizar) e registar notas.
/// - Cliente: consultar notas visíveis e aceder a fotos/STL.
class EcraDetalheTrabalho extends StatefulWidget {
  const EcraDetalheTrabalho({super.key, required this.trabalhoId});

  final int trabalhoId;

  @override
  State<EcraDetalheTrabalho> createState() => _EcraDetalheTrabalhoState();
}

class _EcraDetalheTrabalhoState extends State<EcraDetalheTrabalho> {
  late Future<Map<String, dynamic>> _futureDados;
  final TextEditingController _notaCtrl = TextEditingController();
  bool _notaVisivelCliente = false;
  int? _etapaSelecionadaId;
  bool _aProcessar = false;

  @override
  void initState() {
    super.initState();
    _futureDados = _carregarLocal();
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _carregarLocal() async {
    final bd = Basededados();
    final utilizador = await bd.obterUtilizadorAtivo();
    final trabalho = await bd.obterTrabalhoPorId(widget.trabalhoId);
    final etapas = await bd.obterEtapasDoTrabalho(widget.trabalhoId);
    final notas = await bd.obterNotasDoTrabalho(widget.trabalhoId);
    final colaboradores = await bd.obterColaboradores();
    return {
      'utilizador': utilizador,
      'trabalho': trabalho,
      'etapas': etapas,
      'notas': notas,
      'colaboradores': colaboradores,
    };
  }

  Future<void> _sincronizarERecarregar() async {
    try {
      await Basededados().sincronizarComServidor();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _futureDados = _carregarLocal();
    });
  }

  bool _prazoProximo(String? dataLimite) {
    if (dataLimite == null || dataLimite.isEmpty) return false;
    final dt = DateTime.tryParse(dataLimite);
    if (dt == null) return false;
    final diff = dt.difference(DateTime.now()).inDays;
    return diff <= 3;
  }

  Future<void> _aceitarTrabalho(String token) async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: hoje.add(const Duration(days: 5)),
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
    );
    if (escolhida == null || !mounted) return;
    final iso = '${escolhida.year.toString().padLeft(4, '0')}-'
        '${escolhida.month.toString().padLeft(2, '0')}-'
        '${escolhida.day.toString().padLeft(2, '0')}';

    setState(() => _aProcessar = true);
    try {
      final erro = await Servidor().aceitarTrabalho(token, widget.trabalhoId, iso);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro ?? 'Trabalho aceite com prazo $iso.')),
      );
      if (erro == null) await _sincronizarERecarregar();
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  Future<void> _assumirEtapa(String token) async {
    if (_etapaSelecionadaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione a etapa a assumir.')),
      );
      return;
    }
    setState(() => _aProcessar = true);
    try {
      final erro = await Servidor().assumirEtapa(
        token,
        widget.trabalhoId,
        _etapaSelecionadaId!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro ?? 'Etapa assumida com sucesso.')),
      );
      if (erro == null) await _sincronizarERecarregar();
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  Future<void> _abrirDialogoFinalizarEtapa(
    String token,
    Map<String, dynamic> etapa,
    List<Map<String, dynamic>> todasEtapas,
    List<Map<String, dynamic>> colaboradores,
  ) async {
    String acao = 'encaminhar';
    int? proxColabId;
    int? proxEtapaId;
    final motivoCtrl = TextEditingController();

    final pendentes = todasEtapas
        .where((e) => e['id'] != etapa['id'] && e['estado'] != 'Concluída')
        .toList();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Finalizar: ${etapa['nome']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: acao,
                  decoration: const InputDecoration(labelText: 'Destino do trabalho'),
                  items: const [
                    DropdownMenuItem(value: 'encaminhar', child: Text('Encaminhar para colaborador')),
                    DropdownMenuItem(value: 'standby', child: Text('Colocar em standby')),
                    DropdownMenuItem(value: 'finalizar', child: Text('Finalizar trabalho (Concluído)')),
                  ],
                  onChanged: (v) => setModalState(() => acao = v ?? 'encaminhar'),
                ),
                const SizedBox(height: 12),
                if (acao == 'encaminhar') ...[
                  DropdownButtonFormField<int>(
                    initialValue: proxColabId,
                    decoration: const InputDecoration(labelText: 'Colaborador seguinte (opcional)'),
                    items: colaboradores
                        .map(
                          (c) => DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text('${c['nome']?.toString().isNotEmpty == true ? c['nome'] : c['username']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => proxColabId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: proxEtapaId,
                    decoration: const InputDecoration(labelText: 'Próxima etapa'),
                    items: pendentes
                        .map(
                          (e) => DropdownMenuItem<int>(
                            value: e['id'] as int,
                            child: Text('${e['ordem']}. ${e['nome']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => proxEtapaId = v),
                  ),
                ],
                if (acao == 'standby')
                  TextField(
                    controller: motivoCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Justificação de standby *'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );

    final motivo = motivoCtrl.text.trim();
    motivoCtrl.dispose();
    if (confirmar != true || !mounted) return;

    setState(() => _aProcessar = true);
    try {
      final erro = await Servidor().finalizarEtapaTransicao(
        token,
        widget.trabalhoId,
        etapaId: etapa['id'] as int,
        acao: acao,
        proximoColaboradorId: proxColabId,
        proximaEtapaId: proxEtapaId,
        motivo: motivo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro ?? 'Etapa finalizada e transição registada.')),
      );
      if (erro == null) await _sincronizarERecarregar();
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  Future<void> _enviarNota(String token) async {
    final texto = _notaCtrl.text.trim();
    if (texto.isEmpty) return;
    setState(() => _aProcessar = true);
    try {
      final ok = await Servidor().criarNota(
        token,
        widget.trabalhoId,
        texto,
        visivelCliente: _notaVisivelCliente,
      );
      if (!mounted) return;
      if (ok) {
        _notaCtrl.clear();
        await _sincronizarERecarregar();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Nota registada.' : 'Erro ao registar nota.')),
      );
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Trabalho #${widget.trabalhoId}'),
        actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: _sincronizarERecarregar),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _futureDados,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final dados = snapshot.data!;
          final trabalho = dados['trabalho'] as Map<String, dynamic>?;
          final utilizador = dados['utilizador'] as Map<String, dynamic>?;
          final etapas = dados['etapas'] as List<Map<String, dynamic>>;
          final notas = dados['notas'] as List<Map<String, dynamic>>;
          final colaboradores = dados['colaboradores'] as List<Map<String, dynamic>>;

          if (trabalho == null) {
            return const Center(child: Text('Trabalho não encontrado no SQLite local.'));
          }

          final perfil = ((utilizador?['perfil'] as String?) ?? 'CLIENTE').toUpperCase();
          final token = (utilizador?['token'] as String?) ?? '';
          final ehLab = perfil == 'ADMIN' || perfil == 'COLABORADOR';
          final dataLimite = (trabalho['data_limite'] as String?) ?? '';
          final urgente = _prazoProximo(dataLimite);
          final etapasPendentes = etapas.where((e) => e['estado'] != 'Concluída').toList();

          return RefreshIndicator(
            onRefresh: _sincronizarERecarregar,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (dataLimite.isNotEmpty)
                  Card(
                    color: urgente ? LcdColors.danger.withAlpha(45) : LcdColors.surfaceAlt,
                    child: ListTile(
                      leading: Icon(
                        urgente ? Icons.warning_amber : Icons.event,
                        color: urgente ? LcdColors.danger : LcdColors.gold,
                      ),
                      title: Text(
                        'Prazo limite: $dataLimite',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(urgente ? 'Prazo próximo ou vencido!' : 'Dentro do prazo'),
                    ),
                  ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${trabalho['referencia']} · ${trabalho['tipo_trabalho']}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LcdColors.gold),
                        ),
                        const SizedBox(height: 6),
                        Text('Estado: ${trabalho['estado']}'),
                        Text('Paciente: ${trabalho['paciente']} · Clínica: ${trabalho['clinica_nome']}'),
                        if ((trabalho['medico_nome'] ?? '').toString().isNotEmpty)
                          Text('Médico: ${trabalho['medico_nome']}'),
                        Text('Natureza: ${trabalho['natureza'] == 'fisico' ? 'Físico' : 'Digital'}'),
                        if ((trabalho['material_fisico'] ?? '').toString().isNotEmpty)
                          Text('Material físico: ${trabalho['material_fisico']}'),
                        if ((trabalho['dentes'] ?? '').toString().isNotEmpty)
                          Text('Dentes FDI: ${trabalho['dentes']}'),
                        if ((trabalho['motivo_standby'] ?? '').toString().isNotEmpty)
                          Text(
                            'Standby: ${trabalho['motivo_standby']}',
                            style: const TextStyle(color: LcdColors.danger),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (ehLab && (trabalho['aceite'] == 0 || trabalho['estado'] == 'Em Avaliação'))
                  ElevatedButton.icon(
                    onPressed: _aProcessar ? null : () => _aceitarTrabalho(token),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Aceitar Trabalho (Definir Prazo)'),
                  ),
                if (ehLab && etapasPendentes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: etapasPendentes.any((e) => e['id'] == _etapaSelecionadaId)
                        ? _etapaSelecionadaId
                        : null,
                    decoration: const InputDecoration(labelText: 'Etapa a assumir'),
                    items: etapasPendentes
                        .map(
                          (e) => DropdownMenuItem<int>(
                            value: e['id'] as int,
                            child: Text('${e['ordem']}. ${e['nome']} (${e['estado']})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _etapaSelecionadaId = v),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _aProcessar ? null : () => _assumirEtapa(token),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Assumir Etapa'),
                  ),
                ],
                if (!ehLab) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/camera'),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Enviar Foto'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/ficheiros'),
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Ficheiros STL'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Etapas do Trabalho',
                  style: TextStyle(fontWeight: FontWeight.bold, color: LcdColors.gold),
                ),
                const SizedBox(height: 6),
                ...etapas.map(
                  (e) => ListTile(
                    dense: true,
                    leading: Icon(
                      e['estado'] == 'Concluída'
                          ? Icons.check_circle
                          : e['estado'] == 'Em Execução'
                              ? Icons.play_circle
                              : Icons.radio_button_unchecked,
                      color: e['estado'] == 'Concluída' ? Colors.green : LcdColors.gold,
                    ),
                    title: Text('${e['ordem']}. ${e['nome']}'),
                    subtitle: Text(
                      '${e['estado']}'
                      '${(e['colaborador_username'] ?? '').toString().isNotEmpty ? ' · ${e['colaborador_username']}' : ''}',
                    ),
                    trailing: ehLab && e['estado'] != 'Concluída'
                        ? TextButton(
                            onPressed: _aProcessar
                                ? null
                                : () => _abrirDialogoFinalizarEtapa(token, e, etapas, colaboradores),
                            child: const Text('Fechar'),
                          )
                        : null,
                  ),
                ),
                const Divider(height: 24),
                const Text(
                  'Notas',
                  style: TextStyle(fontWeight: FontWeight.bold, color: LcdColors.gold),
                ),
                const SizedBox(height: 8),
                if (ehLab) ...[
                  TextField(
                    controller: _notaCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Nova nota técnica ou para cliente'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visível para o cliente (envia notificação)'),
                    value: _notaVisivelCliente,
                    onChanged: (v) => setState(() => _notaVisivelCliente = v),
                  ),
                  ElevatedButton.icon(
                    onPressed: _aProcessar ? null : () => _enviarNota(token),
                    icon: const Icon(Icons.note_add),
                    label: const Text('Registar Nota'),
                  ),
                  const SizedBox(height: 12),
                ],
                if (notas.isEmpty)
                  const Text('Sem notas registadas.', style: TextStyle(color: LcdColors.muted))
                else
                  ...notas.map(
                    (n) => Card(
                      child: ListTile(
                        title: Text('${n['conteudo']}'),
                        subtitle: Text(
                          '${n['autor_username'] ?? ''}'
                          ' · ${n['visivel_cliente'] == 1 ? 'Cliente' : 'Interna'}',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

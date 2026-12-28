import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/basededados.dart';
import '../services/servidor.dart';
import '../theme.dart';
import '../widgets/odontogram.dart';

/// Ecrã do Cliente / Clínica (PI4 Anexo A + ADM Aulas 5, 6, 7, 10, 11 e 12):
/// NavigationBar com Trabalhos (ordenados por prazo), Novo Pedido completo
/// (médico, sexo, idade, 12 tipos, físico/digital, cor, odontograma FDI)
/// e Notificações, além de acesso direto a Câmara e Ficheiros STL.
class EcraCliente extends StatefulWidget {
  const EcraCliente({super.key});

  @override
  State<EcraCliente> createState() => _EcraClienteState();
}

class _EcraClienteState extends State<EcraCliente> {
  int _aba = 0;
  bool _aSincronizar = false;

  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  late Future<List<Map<String, dynamic>>> _futureNotificacoes;
  late Future<Map<String, List<Map<String, dynamic>>>> _futureCatalogos;

  final TextEditingController _pacienteCtrl = TextEditingController();
  final TextEditingController _idadeCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _materialCtrl = TextEditingController();
  final TextEditingController _materialFisicoCtrl = TextEditingController();
  final TextEditingController _proximaConsultaCtrl = TextEditingController();
  final TextEditingController _notasCtrl = TextEditingController();

  String _sexo = 'Feminino';
  String _natureza = 'digital';
  int? _medicoId;
  int? _tipoTrabalhoId;
  int? _corId;
  List<String> _dentes = [];
  bool _aEnviar = false;

  @override
  void initState() {
    super.initState();
    _recarregarLocal();
    _sincronizar();
  }

  @override
  void dispose() {
    _pacienteCtrl.dispose();
    _idadeCtrl.dispose();
    _descCtrl.dispose();
    _materialCtrl.dispose();
    _materialFisicoCtrl.dispose();
    _proximaConsultaCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  void _recarregarLocal() {
    final bd = Basededados();
    _futureTrabalhos = bd.obterTrabalhosMap();
    _futureNotificacoes = bd.obterNotificacoes();
    _futureCatalogos = _carregarCatalogos();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _carregarCatalogos() async {
    final bd = Basededados();
    return {
      'medicos': await bd.obterMedicos(),
      'tipos': await bd.obterTiposTrabalho(),
      'cores': await bd.obterCores(),
    };
  }

  Future<void> _sincronizar() async {
    if (_aSincronizar) return;
    _aSincronizar = true;
    try {
      await Basededados().sincronizarComServidor();
    } catch (_) {
      // Offline
    } finally {
      _aSincronizar = false;
    }
    if (!mounted) return;
    setState(_recarregarLocal);
  }

  bool _prazoProximo(String? dataLimite) {
    if (dataLimite == null || dataLimite.isEmpty) return false;
    final dt = DateTime.tryParse(dataLimite);
    if (dt == null) return false;
    return dt.difference(DateTime.now()).inDays <= 3;
  }

  Future<void> _escolherDataConsulta() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: hoje.add(const Duration(days: 7)),
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
    );
    if (escolhida == null || !mounted) return;
    _proximaConsultaCtrl.text = '${escolhida.year.toString().padLeft(4, '0')}-'
        '${escolhida.month.toString().padLeft(2, '0')}-'
        '${escolhida.day.toString().padLeft(2, '0')}';
  }

  Future<void> _submeterPedido() async {
    if (_pacienteCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha paciente e descrição.')),
      );
      return;
    }
    if (_dentes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos um dente no odontograma.')),
      );
      return;
    }

    setState(() => _aEnviar = true);
    try {
      final ativo = await Basededados().obterUtilizadorAtivo();
      if (ativo == null) return;
      final ok = await Servidor().criarPedido(
        ativo['token'] as String,
        paciente: _pacienteCtrl.text.trim(),
        descricao: _descCtrl.text.trim(),
        dentes: _dentes.map(int.parse).toList(),
        notas: _notasCtrl.text.trim(),
        idMedico: _medicoId,
        sexo: _sexo,
        idade: int.tryParse(_idadeCtrl.text.trim()),
        idTipoTrabalho: _tipoTrabalhoId,
        natureza: _natureza,
        materialFisicoEnviado: _natureza == 'fisico' ? _materialFisicoCtrl.text.trim() : null,
        idCor: _corId,
        dataProximaConsulta: _proximaConsultaCtrl.text.trim(),
        material: _materialCtrl.text.trim(),
      );
      if (!mounted) return;
      if (ok) {
        _pacienteCtrl.clear();
        _idadeCtrl.clear();
        _descCtrl.clear();
        _materialCtrl.clear();
        _materialFisicoCtrl.clear();
        _proximaConsultaCtrl.clear();
        _notasCtrl.clear();
        setState(() {
          _dentes = [];
          _aba = 0;
        });
        await _sincronizar();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Pedido submetido (Em Avaliação).' : 'Erro ao enviar pedido.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  Future<void> _sair() async {
    await Basededados().terminarSessao();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LabCD · Portal Clínica'),
        actions: [
          IconButton(
            tooltip: 'Enviar Foto',
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () => context.push('/camera'),
          ),
          IconButton(
            tooltip: 'Ficheiros STL',
            icon: const Icon(Icons.folder_outlined),
            onPressed: () => context.push('/ficheiros'),
          ),
          IconButton(icon: const Icon(Icons.sync), onPressed: _sincronizar),
          IconButton(icon: const Icon(Icons.logout), onPressed: _sair),
        ],
      ),
      body: _aba == 0
          ? _listaTrabalhos()
          : _aba == 1
              ? _formularioPedido()
              : _listaNotificacoes(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Trabalhos'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Novo Pedido'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Notificações'),
        ],
      ),
    );
  }

  Widget _listaTrabalhos() {
    return RefreshIndicator(
      onRefresh: _sincronizar,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureTrabalhos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final itens = snapshot.data ?? const [];
          if (itens.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 80),
                Center(child: Text('Sem trabalhos registados.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: itens.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final t = itens[i];
              final limite = (t['data_limite'] as String?) ?? '';
              final urgente = _prazoProximo(limite);
              return ListTile(
                leading: Icon(
                  urgente ? Icons.warning_amber : Icons.medical_services,
                  color: urgente ? LcdColors.danger : LcdColors.gold,
                ),
                title: Text('${t['referencia']} · ${t['tipo_trabalho']}'),
                subtitle: Text(
                  'Paciente: ${t['paciente']}'
                  '${limite.isNotEmpty ? ' · Prazo: $limite' : ''}',
                ),
                trailing: Chip(label: Text('${t['estado']}')),
                onTap: () => context.push('/trabalho/${t['id']}'),
              );
            },
          );
        },
      ),
    );
  }

  Widget _formularioPedido() {
    return FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
      future: _futureCatalogos,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erro: ${snapshot.error}'));
        }
        final cats = snapshot.data ?? const {};
        final medicos = cats['medicos'] ?? const [];
        final tipos = cats['tipos'] ?? const [];
        final cores = cats['cores'] ?? const [];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (medicos.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: medicos.any((m) => m['id'] == _medicoId) ? _medicoId : null,
                  decoration: const InputDecoration(labelText: 'Médico Responsável'),
                  items: medicos
                      .map(
                        (m) => DropdownMenuItem<int>(
                          value: m['id'] as int,
                          child: Text('${m['nome']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _medicoId = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _pacienteCtrl,
                decoration: const InputDecoration(labelText: 'Nome / Iniciais do Paciente *'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _sexo,
                      decoration: const InputDecoration(labelText: 'Sexo'),
                      items: const [
                        DropdownMenuItem(value: 'Feminino', child: Text('Feminino')),
                        DropdownMenuItem(value: 'Masculino', child: Text('Masculino')),
                        DropdownMenuItem(value: 'Outro', child: Text('Outro')),
                      ],
                      onChanged: (v) => setState(() => _sexo = v ?? 'Feminino'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _idadeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Idade'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (tipos.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: tipos.any((t) => t['id'] == _tipoTrabalhoId) ? _tipoTrabalhoId : null,
                  decoration: const InputDecoration(labelText: 'Tipo de Trabalho (12 tipos LabCD)'),
                  items: tipos
                      .map(
                        (t) => DropdownMenuItem<int>(
                          value: t['id'] as int,
                          child: Text('${t['designacao']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _tipoTrabalhoId = v),
                ),
                const SizedBox(height: 12),
              ],
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'digital', label: Text('Digital (STL)'), icon: Icon(Icons.view_in_ar)),
                  ButtonSegment(value: 'fisico', label: Text('Físico'), icon: Icon(Icons.inventory_2)),
                ],
                selected: {_natureza},
                onSelectionChanged: (s) => setState(() => _natureza = s.first),
              ),
              if (_natureza == 'fisico') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _materialFisicoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Material físico a enviar para o laboratório',
                    hintText: 'Ex.: Molde silicone, antagonista, registo de mordida',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _materialCtrl,
                decoration: const InputDecoration(labelText: 'Material a utilizar (ex.: Zircónia, Acrílico)'),
              ),
              const SizedBox(height: 12),
              if (cores.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: cores.any((c) => c['id'] == _corId) ? _corId : null,
                  decoration: const InputDecoration(labelText: 'Cor'),
                  items: cores
                      .map(
                        (c) => DropdownMenuItem<int>(
                          value: c['id'] as int,
                          child: Text('${c['codigo']} — ${c['designacao']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _corId = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _proximaConsultaCtrl,
                readOnly: true,
                onTap: _escolherDataConsulta,
                decoration: const InputDecoration(
                  labelText: 'Data da Próxima Consulta',
                  suffixIcon: Icon(Icons.calendar_today),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descrição da Prótese / Trabalho *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notasCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notas Clínicas'),
              ),
              const SizedBox(height: 16),
              Odontogram(
                selected: _dentes,
                onToggle: (d) => setState(() {
                  if (_dentes.contains(d)) {
                    _dentes.remove(d);
                  } else {
                    _dentes.add(d);
                  }
                }),
                onClear: () => setState(() => _dentes.clear()),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _aEnviar ? null : _submeterPedido,
                child: _aEnviar
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submeter Pedido'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _listaNotificacoes() {
    return RefreshIndicator(
      onRefresh: _sincronizar,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureNotificacoes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final itens = snapshot.data ?? const [];
          if (itens.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 80),
                Center(child: Text('Sem notificações do laboratório.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: itens.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final n = itens[i];
              return ListTile(
                leading: Icon(
                  n['lida'] == 1 ? Icons.notifications_none : Icons.notifications_active,
                  color: LcdColors.gold,
                ),
                title: Text('${n['mensagem']}'),
                subtitle: Text('${n['data_criacao'] ?? ''}'),
                onTap: n['trabalho_id'] != null
                    ? () => context.push('/trabalho/${n['trabalho_id']}')
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

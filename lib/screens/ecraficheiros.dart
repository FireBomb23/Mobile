import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/basededados.dart';
import '../services/ficheiro.dart';
import '../services/servidor.dart';
import '../theme.dart';
import '../widgets/stl_viewer.dart';

/// Ecrã de Ficheiros STL (ADM — Aula 11):
/// Lista ficheiros do SQLite (`FutureBuilder`), descarrega binários (`bodyBytes`)
/// via `path_provider` (`Ficheiro().obterOuDescarregar`) e faz upload `MultipartRequest`.
class EcraFicheiros extends StatefulWidget {
  const EcraFicheiros({super.key});

  @override
  State<EcraFicheiros> createState() => _EcraFicheirosState();
}

class _EcraFicheirosState extends State<EcraFicheiros> {
  late Future<List<Map<String, dynamic>>> _futureFicheiros;
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  int? _trabalhoSelecionadoId;
  bool _aProcessar = false;

  @override
  void initState() {
    super.initState();
    _futureFicheiros = Basededados().obterFicheiros();
    _futureTrabalhos = Basededados().obterTrabalhosMap();
  }

  Future<void> _recarregarLocal() async {
    final lista = await Basededados().obterFicheiros();
    final trabalhos = await Basededados().obterTrabalhosMap();
    if (!mounted) return;
    setState(() {
      _futureFicheiros = Future.value(lista);
      _futureTrabalhos = Future.value(trabalhos);
    });
  }

  Future<void> _descarregar(Map<String, dynamic> dados, {bool abrir3d = false}) async {
    setState(() => _aProcessar = true);
    try {
      final ativo = await Basededados().obterUtilizadorAtivo();
      final local = await const Ficheiro().obterOuDescarregar(
        dados,
        token: ativo?['token'] as String?,
      );
      if (!mounted) return;
      if (abrir3d) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StlViewerScreen(
              ficheiro: local,
              nome: '${dados['nome'] ?? 'modelo.stl'}',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Guardado em: ${local.path}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao descarregar: $e')),
      );
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  Future<void> _enviarStl() async {
    final trabalhos = await Basededados().obterTrabalhosMap();
    if (trabalhos.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sincronize trabalhos antes de enviar STL.')),
      );
      return;
    }

    final trabalhoId = _trabalhoSelecionadoId ?? trabalhos.first['id'] as int;

    final escolhido = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['stl'],
    );
    if (escolhido == null || escolhido.files.single.path == null) return;

    setState(() => _aProcessar = true);
    try {
      final ativo = await Basededados().obterUtilizadorAtivo();
      if (ativo == null) return;
      final ok = await const Ficheiro().enviar(
        '${Servidor().url}/ficheiros/',
        ativo['token'] as String,
        File(escolhido.files.single.path!),
        trabalhoId: trabalhoId,
        tipo: 'stl',
      );
      if (ok) {
        try {
          await Basededados().sincronizarComServidor();
        } catch (_) {}
        await _recarregarLocal();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Ficheiro STL enviado.' : 'Falha no envio do STL.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _aProcessar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ficheiros STL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: _aProcessar ? null : _enviarStl,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _futureTrabalhos,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Erro: ${snapshot.error}');
                }
                final trabalhos = snapshot.data ?? const [];
                if (trabalhos.isEmpty) return const SizedBox.shrink();
                return DropdownButtonFormField<int>(
                  initialValue: _trabalhoSelecionadoId,
                  decoration: const InputDecoration(labelText: 'Trabalho para upload STL'),
                  items: trabalhos
                      .map(
                        (t) => DropdownMenuItem<int>(
                          value: t['id'] as int,
                          child: Text('#${t['id']} — ${t['referencia']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _trabalhoSelecionadoId = v),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _recarregarLocal,
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _futureFicheiros,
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
                        Center(child: Text('Sem ficheiros STL sincronizados.')),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: itens.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final f = itens[i];
                      return ListTile(
                        leading: const Icon(Icons.view_in_ar, color: LcdColors.gold),
                        title: Text('${f['nome']}'),
                        subtitle: Text('Trabalho #${f['trabalho_id']} · ${f['formato']}'),
                        onTap: _aProcessar ? null : () => _descarregar(f, abrir3d: true),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Visualizar 3D',
                              icon: const Icon(Icons.visibility, color: LcdColors.gold),
                              onPressed: _aProcessar ? null : () => _descarregar(f, abrir3d: true),
                            ),
                            IconButton(
                              tooltip: 'Descarregar',
                              icon: const Icon(Icons.download),
                              onPressed: _aProcessar ? null : () => _descarregar(f),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

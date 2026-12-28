import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/basededados.dart';
import '../services/ficheiro.dart';
import '../theme.dart';

/// Ecrã de Câmara e Fila Local de Fotos (ADM — Aula 12):
/// Captura fotografia com `ImagePicker`, guarda localmente via `Ficheiro().guardar(persistente: true)`
/// e coloca na tabela SQLite `fotos_pendentes` para envio em segundo plano.
class EcraCamera extends StatefulWidget {
  const EcraCamera({super.key});

  @override
  State<EcraCamera> createState() => _EcraCameraState();
}

class _EcraCameraState extends State<EcraCamera> {
  late Future<List<Map<String, dynamic>>> _futureTrabalhos;
  late Future<List<Map<String, dynamic>>> _futurePendentes;

  int? _trabalhoSelecionadoId;
  XFile? _fotoCapturada;
  bool _aGuardar = false;

  @override
  void initState() {
    super.initState();
    _futureTrabalhos = Basededados().obterTrabalhosMap();
    _futurePendentes = Basededados().obterFotosPendentes();
  }

  Future<void> _atualizarPendentes() async {
    final lista = await Basededados().obterFotosPendentes();
    if (!mounted) return;
    setState(() {
      _futurePendentes = Future.value(lista);
    });
  }

  Future<void> _tirarFoto() async {
    try {
      final foto = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (foto == null || !mounted) return;
      setState(() => _fotoCapturada = foto);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao abrir câmara: $e')),
      );
    }
  }

  Future<void> _guardarNaFila() async {
    if (_fotoCapturada == null || _trabalhoSelecionadoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tire uma foto e selecione o trabalho.')),
      );
      return;
    }

    setState(() => _aGuardar = true);
    try {
      final bytes = await _fotoCapturada!.readAsBytes();
      final nome = 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final local = await const Ficheiro().guardar(bytes, nome, persistente: true);

      await Basededados().guardarFotoPendente(
        trabalhoId: _trabalhoSelecionadoId!,
        caminhoLocal: local.path,
      );

      if (!mounted) return;
      setState(() => _fotoCapturada = null);
      await _atualizarPendentes();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto guardada na fila local (fotos_pendentes).')),
      );
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Câmara Clínica · Fila Local')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _futureTrabalhos,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Erro: ${snapshot.error}');
                }
                final trabalhos = snapshot.data ?? const [];
                return DropdownButtonFormField<int>(
                  initialValue: _trabalhoSelecionadoId,
                  decoration: const InputDecoration(labelText: 'Trabalho'),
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
            const SizedBox(height: 16),
            if (_fotoCapturada != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_fotoCapturada!.path),
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _tirarFoto,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Tirar Foto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _aGuardar ? null : _guardarNaFila,
                    icon: const Icon(Icons.save),
                    label: const Text('Guardar Fila'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Fotos pendentes de envio (SQLite)',
              style: TextStyle(fontWeight: FontWeight.bold, color: LcdColors.gold),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _futurePendentes,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Erro: ${snapshot.error}');
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final itens = snapshot.data ?? const [];
                if (itens.isEmpty) {
                  return const Text('Sem fotos pendentes.', style: TextStyle(color: LcdColors.muted));
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: itens.length,
                  itemBuilder: (context, i) {
                    final f = itens[i];
                    return ListTile(
                      leading: const Icon(Icons.photo, color: LcdColors.gold),
                      title: Text('Trabalho #${f['trabalho_id']}'),
                      subtitle: Text('${f['caminho_local']}'),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

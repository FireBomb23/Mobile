// O que é: Formulário de criação de um novo pedido de trabalho protético (clínica ou backoffice).
// Para a defesa: Recolhe clínica/médico prescritor, iniciais do paciente, data da próxima consulta, tipo de trabalho, dentes no odontograma, material, notas e ficheiros `.stl`.

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/odontogram.dart';

/// Ecrã com formulário validado para submeter um novo pedido de trabalho ao laboratório.
class CriarPedidoScreen extends StatefulWidget {
  const CriarPedidoScreen({super.key, required this.mode});
  final String mode;
  @override
  State<CriarPedidoScreen> createState() => _CriarPedidoScreenState();
}

class _CriarPedidoScreenState extends State<CriarPedidoScreen> {
  final _formKey = GlobalKey<FormState>();
  final paciente = TextEditingController();
  final material = TextEditingController();
  final notas = TextEditingController();
  String? clinicaId;
  String? medicoId;
  String? tipoId;
  DateTime? proximaConsulta;
  bool _submitted = false;
  bool _submitting = false;
  final dentes = <String>[];
  final ficheiros = <PlatformFile>[];

  @override
  void dispose() {
    paciente.dispose();
    material.dispose();
    notas.dispose();
    super.dispose();
  }

  Future<void> _escolherFicheiros() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['stl'],
      allowMultiple: true,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        ficheiros.addAll(result.files);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    clinicaId ??= app.session?.isClinica == true
        ? app.session!.utilizadorId
        : app.db.clinicas.firstOrNull?.id;
    final medicos = app.db.medicos
        .where((m) => m.clinicaId == clinicaId && m.ativo)
        .toList();
    if (medicoId != null && !medicos.any((m) => m.id == medicoId)) {
      medicoId = null;
    }
    medicoId ??=
        app.session?.medicoId ?? (medicos.isNotEmpty ? medicos.first.id : null);

    final showDateError = _submitted && proximaConsulta == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Novo pedido')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const PageHeading(
              title: 'Novo pedido',
              subtitle: 'Registe a prescrição clínica, a data da próxima consulta e os dentes envolvidos.',
            ),
            LcdPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Identificação clínica',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (app.session?.isLab == true) ...[
                    DropdownButtonFormField<String>(
                      initialValue: clinicaId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Clínica *'),
                      items: [
                        for (final c in app.db.clinicas)
                          DropdownMenuItem(value: c.id, child: Text(c.nome)),
                      ],
                      validator: (v) =>
                          v == null ? 'Selecione a clínica.' : null,
                      onChanged: (v) => setState(() {
                        clinicaId = v;
                        medicoId = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: medicoId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Médico prescritor *',
                    ),
                    items: [
                      for (final m in medicos)
                        DropdownMenuItem(
                          value: m.id,
                          child: Text(formatDoctorName(m.nome)),
                        ),
                    ],
                    validator: (v) =>
                        v == null ? 'Selecione o médico prescritor.' : null,
                    onChanged: (v) => setState(() => medicoId = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: paciente,
                    decoration: const InputDecoration(
                      labelText: 'Paciente (iniciais ou código) *',
                      hintText: 'Ex.: M. S. ou PAC-104',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Indique as iniciais ou o código do paciente.'
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LcdPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Trabalho e prazo clínico',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: tipoId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de trabalho *',
                    ),
                    items: [
                      for (final t in app.db.tipos)
                        DropdownMenuItem(value: t.id, child: Text(t.nome)),
                    ],
                    validator: (v) =>
                        v == null ? 'Selecione o tipo de trabalho.' : null,
                    onChanged: (v) => setState(() => tipoId = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: material,
                    decoration: const InputDecoration(
                      labelText: 'Material pretendido (opcional)',
                      hintText:
                          'Ex.: Zircónia translúcida, Dissilicato, Resina',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate:
                              proximaConsulta ??
                              DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (d != null) setState(() => proximaConsulta = d);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: LcdColors.bgElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: showDateError
                                ? LcdColors.danger
                                : LcdColors.navyBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Data da próxima consulta *',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: LcdColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    proximaConsulta == null
                                        ? 'Selecionar data agendada com o paciente'
                                        : datePt.format(proximaConsulta!),
                                    style: TextStyle(
                                      color: proximaConsulta == null
                                          ? LcdColors.cream
                                          : LcdColors.gold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: LcdColors.gold,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (showDateError)
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 12),
                      child: Text(
                        'Selecione a data da próxima consulta.',
                        style: TextStyle(color: LcdColors.danger, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LcdPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Odontograma FDI',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Toque nos dentes correspondentes à prescrição.',
                    style: TextStyle(color: LcdColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Odontogram(
                    selected: dentes,
                    onToggle: (d) => setState(
                      () =>
                          dentes.contains(d) ? dentes.remove(d) : dentes.add(d),
                    ),
                    onClear: () => setState(() => dentes.clear()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LcdPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notas e ficheiros digitais',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notas,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Observações clínicas',
                      hintText: 'Especificação de cor, oclusão ou instruções para a bancada.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _escolherFicheiros,
                    icon: const Icon(Icons.attach_file, color: LcdColors.gold),
                    label: const Text('Anexar ficheiros STL'),
                  ),
                  if (ficheiros.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (var i = 0; i < ficheiros.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: LcdColors.bgElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: LcdColors.line),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              size: 18,
                              color: LcdColors.gold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${ficheiros[i].name} (${(ficheiros[i].size + 1023) ~/ 1024} KB)',
                                style: const TextStyle(fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remover anexo',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () =>
                                  setState(() => ficheiros.removeAt(i)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting
                  ? null
                  : () async {
                      setState(() => _submitted = true);
                      final formValid =
                          _formKey.currentState?.validate() == true;
                      if (!formValid ||
                          proximaConsulta == null ||
                          medicoId == null ||
                          clinicaId == null ||
                          tipoId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Verifique os campos obrigatórios assinalados.',
                            ),
                          ),
                        );
                        return;
                      }

                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);
                      setState(() => _submitting = true);
                      try {
                        await app.criarPedido(
                          clinicaId: clinicaId!,
                          medicoId: medicoId!,
                          paciente: paciente.text.trim(),
                          proximaConsulta: proximaConsulta!,
                          material: material.text.trim().isNotEmpty
                              ? material.text.trim()
                              : null,
                          notas: notas.text.trim().isNotEmpty
                              ? notas.text.trim()
                              : null,
                          ficheiros: ficheiros.isNotEmpty
                              ? List.of(ficheiros)
                              : null,
                          itens: [(tipoId: tipoId!, dentes: List.of(dentes))],
                        );
                        if (!mounted) return;
                        navigator.pop();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Pedido submetido com sucesso.'),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) setState(() => _submitting = false);
                      }
                    },
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LcdColors.ink,
                      ),
                    )
                  : const Text('Submeter pedido'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

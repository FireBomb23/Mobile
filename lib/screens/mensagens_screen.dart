// O que é: Canal de mensagens em lista invertida entre a clínica prescritora e a bancada do laboratório.
// Para a defesa: Distingue visualmente as mensagens enviadas pelo próprio utilizador, mostra a referência do trabalho associado e envia novas mensagens via AppState.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

// ==========================================
// 6. MENSAGENS SCREEN (CHAT)
// ==========================================
/// Ecrã de conversação direta entre clínicas e equipa técnica do laboratório.
class MensagensScreen extends StatefulWidget {
  const MensagensScreen({super.key});
  @override
  State<MensagensScreen> createState() => _MensagensScreenState();
}

class _MensagensScreenState extends State<MensagensScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final msgs = app.db.mensagens;
    final isClinica = app.session?.isClinica == true;

    return Scaffold(
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: PageHeading(
              title: 'Mensagens',
              subtitle: 'Canal direto entre a clínica prescritora e a bancada técnica.',
            ),
          ),
          Expanded(
            child: msgs.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: EmptyStatePanel(
                      icon: Icons.chat_bubble_outline,
                      title: 'Ainda sem mensagens',
                      subtitle:
                          'Envie uma nota abaixo para iniciar a conversa.',
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: msgs.length,
                    itemBuilder: (context, idx) {
                      final m = msgs[idx];
                      final isMe = m.autorId == app.session?.utilizadorId;
                      final linkedWork = m.trabalhoId == null
                          ? null
                          : app.db.trabalhos
                                .where((w) => w.id == m.trabalhoId)
                                .firstOrNull;
                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? LcdColors.gold.withValues(alpha: 0.16)
                                : LcdColors.panel,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isMe
                                  ? LcdColors.gold.withValues(alpha: 0.5)
                                  : LcdColors.line,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.autorNome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: LcdColors.gold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    datePt.format(m.criadoEm),
                                    style: const TextStyle(
                                      color: LcdColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              if (linkedWork != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Ref. ${linkedWork.referencia}',
                                  style: const TextStyle(
                                    color: LcdColors.muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                m.texto,
                                style: const TextStyle(
                                  color: LcdColors.cream,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: LcdColors.bgElevated,
              border: Border(top: BorderSide(color: LcdColors.line)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: isClinica
                            ? 'Escreva uma instrução para o laboratório...'
                            : 'Responder à clínica...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _enviar(app),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: LcdColors.gold,
                      foregroundColor: LcdColors.ink,
                      minimumSize: const Size(48, 48),
                    ),
                    tooltip: 'Enviar mensagem',
                    icon: const Icon(Icons.send),
                    onPressed: () => _enviar(app),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _enviar(AppState app) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.enviarMensagem(text);
    } catch (e) {
      if (mounted) {
        if (_controller.text.isEmpty) _controller.text = text;
        messenger.showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }
}

import 'package:flutter/material.dart';

import '../theme.dart';

/// Ecrã legal (Política de Privacidade RGPD e Termos de Utilização).
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.isPrivacy});

  final bool isPrivacy;

  @override
  Widget build(BuildContext context) {
    final titulo = isPrivacy ? 'Política de Privacidade (RGPD)' : 'Termos de Utilização';
    final seccoes = isPrivacy
        ? const [
            (
              'Responsável pelo tratamento',
              'A LAB Catarina Domingos trata os dados fornecidos apenas para gerir a relação com clínicas parceiras e executar trabalhos protéticos.',
            ),
            (
              'Dados clínicos e confidencialidade',
              'Utilize apenas iniciais ou códigos do paciente e partilhe os ficheiros STL e fotografias estritamente necessários à produção.',
            ),
            (
              'Direitos do titular',
              'Pode solicitar acesso, retificação ou eliminação através de geral@laboratoriocatarinadomingos.pt.',
            ),
          ]
        : const [
            (
              'Âmbito de utilização',
              'O portal LabCD destina-se exclusivamente a médicos dentistas, clínicas parceiras e técnicos do laboratório.',
            ),
            (
              'Credenciais e segurança',
              'As credenciais de acesso (email/palavra-passe e Cédula OMD + PIN) são pessoais e intransmissíveis.',
            ),
          ];

    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: seccoes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final (h, body) = seccoes[i];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: LcdColors.gold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(body, style: const TextStyle(color: LcdColors.cream)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

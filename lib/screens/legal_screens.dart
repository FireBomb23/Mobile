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
              '1. Responsável pelo Tratamento',
              'Lab. Catarina Domingos — Laboratório de Prótese Dentária, Lda., com sede em Viseu, Portugal. Encarregado da Proteção de Dados (EPD): epd@labcatarinadomingos.pt.',
            ),
            (
              '2. Enquadramento Legal e Finalidade',
              'O tratamento cumpre o RGPD (Regulamento (UE) 2016/679), a Lei n.º 58/2019 e o MDR (Regulamento (UE) 2017/745). Os dados destinam-se apenas à gestão e rastreabilidade de trabalhos protéticos, recomendando-se o uso de iniciais ou códigos de paciente. Não são cedidos dados a terceiros sem consentimento ou obrigação legal.',
            ),
            (
              '3. Controlo de Acesso e Segurança',
              'Separação estrita por perfis (Administrador, Colaborador e Cliente): cada clínica vê apenas os seus trabalhos e nunca notas, fotografias ou ficheiros internos. Credenciais protegidas com hash irreversível e salt aleatório (PBKDF2-SHA256 / SHA-256), autenticação por Token e comunicações HTTPS/TLS.',
            ),
            (
              '4. Prazo de Conservação',
              'Os dados e ficheiros STL/fotografias são conservados apenas durante o ciclo de produção, controlo de qualidade e prazos legais obrigatórios de rastreabilidade do MDR (Regulamento (UE) 2017/745).',
            ),
            (
              '5. Direitos do Titular',
              'Pode exercer a todo o tempo os direitos de acesso, retificação, apagamento, limitação, oposição, portabilidade e retirada do consentimento através de epd@labcatarinadomingos.pt.',
            ),
            (
              '6. Autoridade de Controlo',
              'O titular tem o direito de apresentar reclamação junto da Comissão Nacional de Proteção de Dados (CNPD — www.cnpd.pt).',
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

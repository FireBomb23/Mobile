// O que é: Ecrãs informativos de Política de Privacidade (RGPD) e Termos de Utilização do portal.
// Para a defesa: Acessíveis a partir do rodapé da página pública e do formulário de newsletter, garantindo conformidade legal e transparência clínica.

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Ecrã com a política de privacidade e tratamento de dados clínicos/profissionais.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidade')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          PageHeading(
            title: 'Política de Privacidade e RGPD',
            subtitle: 'Tratamento de dados profissionais e informação clínica no portal LAB Catarina Domingos.',
          ),
          _LegalSection(
            'Responsável pelo tratamento',
            'A LAB Catarina Domingos trata os dados fornecidos apenas para responder a pedidos de contacto, gerir a relação com clínicas parceiras e executar trabalhos protéticos.',
          ),
          _LegalSection(
            'Dados clínicos e confidencialidade',
            'O portal contém informação clínica do caso. Utilize apenas as iniciais ou códigos do paciente e partilhe os ficheiros estritamente necessários à produção.',
          ),
          _LegalSection(
            'Direitos do titular',
            'Pode solicitar acesso, retificação ou eliminação dos seus dados através do endereço geral@laboratoriocatarinadomingos.pt.',
          ),
        ],
      ),
    );
  }
}

/// Ecrã com os termos e condições de utilização da Área do Cliente e Backoffice.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Termos de utilização')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          PageHeading(
            title: 'Termos de Utilização',
            subtitle:
                'Condições de acesso à Área do Cliente e ao Backoffice LAB CD.',
          ),
          _LegalSection(
            'Utilização do portal',
            'O acesso à Área do Cliente e ao backoffice destina-se a clínicas parceiras e colaboradores autorizados. Cada utilizador é responsável pela guarda das suas credenciais.',
          ),
          _LegalSection(
            'Trabalhos, provas e prazos',
            'Os prazos indicados são estimativas alinhadas com a data da próxima consulta. Casos complexos ou pendentes de confirmação clínica podem ser reajustados.',
          ),
          _LegalSection(
            'Ficheiros STL e propriedade clínica',
            'Os ficheiros STL, pacotes ZIP e fotografias clínicas são tratados como documentação confidencial do caso e utilizados apenas para execução do trabalho prescrito.',
          ),
        ],
      ),
    );
  }
}

class _LegalSection extends StatelessWidget {
  const _LegalSection(this.heading, this.body);
  final String heading;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LcdPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: const TextStyle(
                color: LcdColors.gold,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(color: LcdColors.cream, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 700;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16.0 : 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================================
              // 1. EN-TÊTE AVEC IMAGE DE FOND (Monitoring)
              // ============================================================
              Container(
                width: double.infinity,
                height: isMobile ? 220 : 300,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  image: const DecorationImage(
                    image: AssetImage('assets/images/dashboard_solar.jpg'),
                    fit: BoxFit.cover,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.4),
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'NURU PV',
                        style: TextStyle(
                          fontSize: isMobile ? 28 : 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Le dimensionnement solaire intelligent pour l\'Afrique.',
                        style: TextStyle(
                          fontSize: isMobile ? 14 : 18,
                          color: Colors.white.withOpacity(0.9),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ============================================================
              // 2. PRÉSENTATION DU LOGICIEL
              // ============================================================
              Text(
                'Bienvenue sur votre espace de travail',
                style: TextStyle(
                  fontSize: isMobile ? 24 : 32,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E3A5F),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'NURU PV est conçu pour vous accompagner dans la conception de centrales solaires photovoltaïques fiables et optimisées. Que vous soyez un particulier ou un professionnel, notre outil vous permet de :',
                style: TextStyle(
                  fontSize: isMobile ? 15 : 16,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 24),

              // Liste des fonctionnalités clés
              _buildFeatureRow(Icons.calculate,
                  'Dimensionner précisément vos installations'),
              _buildFeatureRow(Icons.battery_charging_full,
                  'Optimiser le stockage d\'énergie'),
              _buildFeatureRow(
                  Icons.security, 'Sécuriser vos choix techniques'),
              _buildFeatureRow(
                  Icons.picture_as_pdf, 'Générer des rapports professionnels'),

              const SizedBox(height: 40),

              // ============================================================
              // 3. CARTE D'APPEL À L'ACTION (avec la nouvelle image)
              // ============================================================
              Card(
                elevation: 4,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text(
                              'Prêt à commencer ?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00C853),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Rendez-vous dans l\'onglet "Saisie" pour entrer les données de votre projet, définir les charges, et laisser NURU PV calculer la centrale solaire idéale pour vous.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 24),
                            // ✅ NOUVELLE IMAGE ICI
                            Image.asset(
                              'assets/images/maison_solaire.png',
                              height: 150,
                              fit: BoxFit.contain,
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Prêt à commencer ?',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF00C853),
                                    ),
                                  ),
                                  SizedBox(height: 20),
                                  Text(
                                    'Rendez-vous dans l\'onglet "Saisie" pour entrer les données de votre projet, définir les charges, et laisser NURU PV calculer la centrale solaire idéale pour vous.',
                                    style: TextStyle(
                                      fontSize: 16,
                                      height: 1.5,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Expanded(
                              flex: 1,
                              child: Center(
                                // ✅ NOUVELLE IMAGE ICI
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Image(
                                    image: AssetImage(
                                        'assets/images/maison_solaire.png'),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Widget pour les lignes de fonctionnalités
  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00C853), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

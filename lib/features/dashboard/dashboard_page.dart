import 'package:flutter/material.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tableau de bord',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A5F))),
          const SizedBox(height: 10),
          const Text('Bienvenue sur votre logiciel de dimensionnement solaire.',
              style: TextStyle(fontSize: 16, color: Colors.black54)),
          const SizedBox(height: 40),
          Expanded(
            child: Card(
              elevation: 8,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Prêt à commencer ?',
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF00C853))),
                          SizedBox(height: 20),
                          Text(
                              'Rendez-vous dans l\'onglet "Saisie" pour entrer les données de votre projet, définir les charges, et laisser NURU PV calculer la centrale solaire idéale pour vous.',
                              style: TextStyle(
                                  fontSize: 16,
                                  height: 1.5,
                                  color: Colors.black87)),
                        ],
                      ),
                    ),
                    const Expanded(
                      flex: 1,
                      child: Center(
                          child: Icon(Icons.house_siding,
                              size: 200, color: Color(0xFFE3F2FD))),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

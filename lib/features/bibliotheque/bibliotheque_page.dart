import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class BibliothequePage extends StatefulWidget {
  const BibliothequePage({super.key});

  @override
  State<BibliothequePage> createState() => _BibliothequePageState();
}

class _BibliothequePageState extends State<BibliothequePage> {
  late Box _box;
  List<dynamic> _appareils = [];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerDonnees();
  }

  void _chargerDonnees() {
    setState(() {
      _appareils = _box.get('bibliotheque', defaultValue: []);
    });
  }

  void _ajouterAppareil() {
    TextEditingController nomController = TextEditingController();
    TextEditingController puissanceController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Ajouter un appareil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nomController,
                decoration: const InputDecoration(
                    labelText: 'Nom (ex: Lampe LED 10W)',
                    border: OutlineInputBorder())),
            const SizedBox(height: 15),
            TextField(
                controller: puissanceController,
                decoration: const InputDecoration(
                    labelText: 'Puissance (W)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Annuler', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853)),
            onPressed: () {
              if (nomController.text.isNotEmpty &&
                  puissanceController.text.isNotEmpty) {
                final nouvelAppareil = {
                  'nom': nomController.text,
                  'puissance': int.tryParse(puissanceController.text) ?? 0,
                  'demarrage': 1.0,
                  'cycle': 1.0,
                  'categorie': 'Ajouté',
                };
                _appareils.add(nouvelAppareil);
                _box.put('bibliotheque', _appareils);
                _chargerDonnees();
                Navigator.pop(context);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _supprimerAppareil(int index) {
    _appareils.removeAt(index);
    _box.put('bibliotheque', _appareils);
    _chargerDonnees();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.library_books, size: 40, color: Color(0xFF1E3A5F)),
                  SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bibliothèque d\'appareils',
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A5F))),
                      Text('Ajoutez ou supprimez des appareils de votre liste.',
                          style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                              fontStyle: FontStyle.italic)),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _ajouterAppareil,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un appareil'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Expanded(
            child: Card(
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      horizontalMargin: 20,
                      columnSpacing: 30,
                      headingRowColor:
                          WidgetStateProperty.all(const Color(0xFF2C3E50)),
                      headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                      columns: const [
                        DataColumn(label: Text('N°')),
                        DataColumn(label: Text('Appareil')),
                        DataColumn(label: Text('Puissance (W)')),
                        DataColumn(label: Text('Catégorie')),
                        DataColumn(label: Text('Action')),
                      ],
                      rows: List<DataRow>.generate(_appareils.length, (index) {
                        final app = _appareils[index];
                        return DataRow(
                          color: WidgetStateProperty.resolveWith<Color?>(
                              (states) => index % 2 == 0
                                  ? Colors.white
                                  : const Color(0xFFF8F9FA)),
                          cells: [
                            DataCell(Text('${index + 1}')),
                            DataCell(Text(app['nom'],
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500))),
                            DataCell(Text('${app['puissance']}')),
                            DataCell(Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4)),
                              child: Text(app['categorie'],
                                  style: const TextStyle(
                                      color: Colors.blue, fontSize: 12)),
                            )),
                            DataCell(IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _supprimerAppareil(index))),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

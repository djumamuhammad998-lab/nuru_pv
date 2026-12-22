import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ChargesPage extends StatefulWidget {
  const ChargesPage({super.key});

  @override
  State<ChargesPage> createState() => _ChargesPageState();
}

class _ChargesPageState extends State<ChargesPage> {
  late Box _box;
  List<dynamic> _bibliotheque = [];
  List<Map<String, dynamic>> _projetCharges = [];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerBibliotheque();
    _chargerProjetCharges();
  }

  void _chargerBibliotheque() {
    setState(() {
      _bibliotheque = _box.get('bibliotheque', defaultValue: []);
    });
  }

  void _chargerProjetCharges() {
    final saved = _box.get('projet_charges', defaultValue: []);
    setState(() {
      _projetCharges = List<Map<String, dynamic>>.from(
          saved.map((e) => Map<String, dynamic>.from(e as Map)));
    });
  }

  void _sauvegarderProjetCharges() {
    _box.put('projet_charges', _projetCharges);
  }

  void _ajouterLigne() {
    _chargerBibliotheque();
    if (_bibliotheque.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Votre bibliothèque est vide.')));
      return;
    }
    setState(() {
      _projetCharges.add({
        'appareil': _bibliotheque[0]['nom'],
        'puissanceBiblio': _bibliotheque[0]['puissance'],
        'puissancePerso': null,
        'tauxCycleBiblio': _bibliotheque[0]['cycle'] ?? 1.0,
        'tauxCyclePerso': null,
        'demarrage': _bibliotheque[0]['demarrage'] ?? 1.0,
        'quantite': 1.0,
        'heuresJour': 0.0,
        'heuresNuit': 0.0,
      });
      _sauvegarderProjetCharges();
    });
  }

  void _supprimerLigne(int index) {
    setState(() {
      _projetCharges.removeAt(index);
      _sauvegarderProjetCharges();
    });
  }

  // --- CALCULS DES TOTAUX ---
  double get _totalEnergieJour => _projetCharges.fold(0.0, (sum, item) {
        double p =
            (item['puissancePerso'] ?? item['puissanceBiblio']).toDouble();
        double q = item['quantite'].toDouble();
        double t =
            (item['tauxCyclePerso'] ?? item['tauxCycleBiblio']).toDouble();
        double h = item['heuresJour'].toDouble();
        return sum + (p * q * t * h);
      });

  double get _totalEnergieNuit => _projetCharges.fold(0.0, (sum, item) {
        double p =
            (item['puissancePerso'] ?? item['puissanceBiblio']).toDouble();
        double q = item['quantite'].toDouble();
        double t =
            (item['tauxCyclePerso'] ?? item['tauxCycleBiblio']).toDouble();
        double h = item['heuresNuit'].toDouble();
        return sum + (p * q * t * h);
      });

  double get _totalEnergieTotale => _totalEnergieJour + _totalEnergieNuit;

  double get _totalPuissanceInstallee => _projetCharges.fold(0.0, (sum, item) {
        double p =
            (item['puissancePerso'] ?? item['puissanceBiblio']).toDouble();
        double q = item['quantite'].toDouble();
        return sum + (p * q);
      });

  /// Puissance installée + surcharge du plus fort démarrage
  double get _totalPicDemarrage {
    double total = 0.0, surcharge = 0.0;
    for (final item in _projetCharges) {
      final double p =
          (item['puissancePerso'] ?? item['puissanceBiblio']).toDouble();
      final double q = item['quantite'].toDouble();
      final double d = item['demarrage'].toDouble();
      total += p * q;
      if (p * q * (d - 1) > surcharge) surcharge = p * q * (d - 1);
    }
    return total + surcharge;
  }

  int get _lignesSuperieures24h => _projetCharges
      .where((item) =>
          (item['heuresJour'].toDouble() + item['heuresNuit'].toDouble()) > 24)
      .length;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F6F8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 900;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============================================================
                // 1. EN-TÊTE AVEC L'IMAGE DE FOND (ENERGIA SOLAR)
                // ============================================================
                Container(
                  width: double.infinity,
                  height: isWide ? 250 : 180,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/ENERGIA SOLAR.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.3),
                          Colors.black.withOpacity(0.8),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bilan des Charges',
                          style: TextStyle(
                            fontSize: isWide ? 36 : 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Saisissez vos appareils pour calculer votre consommation.',
                          style: TextStyle(
                            fontSize: isWide ? 16 : 13,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ============================================================
                // 2. CONTENU PRINCIPAL
                // ============================================================
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- BOUTON AJOUTER ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Liste des appareils',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A5F),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _ajouterLigne,
                            icon: const Icon(Icons.add, size: 20),
                            label: const Text('Ajouter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00C853),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // --- BLOC DES TOTAUX ---
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E3A5F),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 3))
                          ],
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceAround,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildTotalColumn('Σ E jour',
                                _totalEnergieJour.toStringAsFixed(0),
                                unit: 'Wh/j'),
                            _buildTotalColumn('Σ E nuit',
                                _totalEnergieNuit.toStringAsFixed(0),
                                unit: 'Wh/j'),
                            _buildTotalColumn('Σ E totale',
                                _totalEnergieTotale.toStringAsFixed(0),
                                unit: 'Wh/j'),
                            _buildTotalColumn('P installée',
                                _totalPuissanceInstallee.toStringAsFixed(0),
                                unit: 'W'),
                            _buildTotalColumn('Pic démarrage',
                                _totalPicDemarrage.toStringAsFixed(0),
                                unit: 'W'),
                            _buildTotalColumn(
                                'Lignes > 24h', '$_lignesSuperieures24h',
                                unit: '', isError: _lignesSuperieures24h > 0),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // --- TABLEAU DES CHARGES ---
                      SizedBox(
                        height: 500, // Hauteur fixe pour le tableau
                        child: Card(
                          elevation: 3,
                          shadowColor: Colors.black12,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            // Utilisation de Scrollbar pour Android
                            child: Scrollbar(
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: Scrollbar(
                                  thumbVisibility: true,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                          minWidth:
                                              1500), // FORCE LE DEFILEMENT
                                      child: DataTable(
                                        horizontalMargin: 10,
                                        columnSpacing: 16,
                                        headingRowColor:
                                            MaterialStateProperty.all(
                                                const Color(0xFF2C3E50)),
                                        headingTextStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12),
                                        columns: const [
                                          DataColumn(label: Text('N°')),
                                          DataColumn(label: Text('Appareil')),
                                          DataColumn(label: Text('Qté')),
                                          DataColumn(
                                              label: Text('P biblio.\n(W)')),
                                          DataColumn(
                                              label: Text('P perso.\n(W)')),
                                          DataColumn(
                                              label: Text('Taux\nbiblio.')),
                                          DataColumn(
                                              label: Text('Taux\nperso')),
                                          DataColumn(label: Text('H jour')),
                                          DataColumn(label: Text('H nuit')),
                                          DataColumn(
                                              label: Text('P util.\n(W)')),
                                          DataColumn(
                                              label: Text('Taux\nutil.')),
                                          DataColumn(
                                              label: Text('Fact.\ndém.')),
                                          DataColumn(
                                              label: Text('E jour\n(Wh)')),
                                          DataColumn(
                                              label: Text('E nuit\n(Wh)')),
                                          DataColumn(
                                              label: Text('E totale\n(Wh)')),
                                          DataColumn(
                                              label: Text('P inst.\n(W)')),
                                          DataColumn(
                                              label: Text('Sur.\ndémar.')),
                                          DataColumn(
                                              label: Text('Contrôle\n24h')),
                                          DataColumn(label: Text('Action')),
                                        ],
                                        rows: List<DataRow>.generate(
                                          _projetCharges.length,
                                          (index) {
                                            final item = _projetCharges[index];

                                            double pUtilisee =
                                                (item['puissancePerso'] ??
                                                        item['puissanceBiblio'])
                                                    .toDouble();
                                            double tUtilise =
                                                (item['tauxCyclePerso'] ??
                                                        item['tauxCycleBiblio'])
                                                    .toDouble();
                                            double qte =
                                                item['quantite'].toDouble();
                                            double hJour =
                                                item['heuresJour'].toDouble();
                                            double hNuit =
                                                item['heuresNuit'].toDouble();
                                            double facteurDemarrage =
                                                item['demarrage'].toDouble();

                                            double eJour = pUtilisee *
                                                qte *
                                                tUtilise *
                                                hJour;
                                            double eNuit = pUtilisee *
                                                qte *
                                                tUtilise *
                                                hNuit;
                                            double eTotal = eJour + eNuit;
                                            double pInstallee = pUtilisee * qte;
                                            double surcharge = pInstallee *
                                                (facteurDemarrage - 1);
                                            bool isOk = (hJour + hNuit) <= 24;

                                            return DataRow(
                                              color: MaterialStateProperty
                                                  .resolveWith<Color?>(
                                                      (states) => index % 2 == 0
                                                          ? Colors.white
                                                          : const Color(
                                                              0xFFF8F9FA)),
                                              cells: [
                                                DataCell(Text('${index + 1}',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold))),

                                                // Appareil (Menu déroulant)
                                                DataCell(
                                                  Container(
                                                    width: 160,
                                                    padding: const EdgeInsets
                                                        .symmetric(vertical: 4),
                                                    child:
                                                        DropdownButtonHideUnderline(
                                                      child: DropdownButton<
                                                          String>(
                                                        isExpanded: true,
                                                        value: item['appareil'],
                                                        style: const TextStyle(
                                                            fontSize: 13,
                                                            color:
                                                                Colors.black87),
                                                        items: _bibliotheque.map<
                                                                DropdownMenuItem<
                                                                    String>>(
                                                            (dynamic app) {
                                                          return DropdownMenuItem<
                                                                  String>(
                                                              value: app['nom']
                                                                  as String,
                                                              child: Text(
                                                                  app['nom']
                                                                      as String,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis));
                                                        }).toList(),
                                                        onChanged: (val) {
                                                          setState(() {
                                                            var selected =
                                                                _bibliotheque
                                                                    .firstWhere(
                                                                        (a) =>
                                                                            a['nom'] ==
                                                                            val);
                                                            item['appareil'] =
                                                                val;
                                                            item['puissanceBiblio'] =
                                                                selected[
                                                                    'puissance'];
                                                            item['tauxCycleBiblio'] =
                                                                selected[
                                                                        'cycle'] ??
                                                                    1.0;
                                                            item['demarrage'] =
                                                                selected[
                                                                        'demarrage'] ??
                                                                    1.0;
                                                            _sauvegarderProjetCharges();
                                                          });
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                ),

                                                // Quantité
                                                DataCell(_buildMiniInput(
                                                    item['quantite'].toString(),
                                                    (val) {
                                                  setState(() {
                                                    item['quantite'] =
                                                        double.tryParse(val) ??
                                                            1.0;
                                                    _sauvegarderProjetCharges();
                                                  });
                                                })),

                                                // P biblio
                                                DataCell(Text(
                                                    item['puissanceBiblio']
                                                        .toStringAsFixed(0))),

                                                // P perso
                                                DataCell(_buildMiniInput(
                                                    item['puissancePerso']
                                                            ?.toString() ??
                                                        '', (val) {
                                                  setState(() {
                                                    item['puissancePerso'] = val
                                                            .isEmpty
                                                        ? null
                                                        : double.tryParse(val);
                                                    _sauvegarderProjetCharges();
                                                  });
                                                }, hint: 'Opt.')),

                                                // Taux biblio
                                                DataCell(Text(
                                                    item['tauxCycleBiblio']
                                                        .toStringAsFixed(2))),

                                                // Taux perso
                                                DataCell(_buildMiniInput(
                                                    item['tauxCyclePerso']
                                                            ?.toString() ??
                                                        '', (val) {
                                                  setState(() {
                                                    item['tauxCyclePerso'] = val
                                                            .isEmpty
                                                        ? null
                                                        : double.tryParse(val);
                                                    _sauvegarderProjetCharges();
                                                  });
                                                }, hint: 'Opt.')),

                                                // H/jour
                                                DataCell(_buildMiniInput(
                                                    item['heuresJour']
                                                        .toString(), (val) {
                                                  setState(() {
                                                    item['heuresJour'] =
                                                        double.tryParse(val) ??
                                                            0.0;
                                                    _sauvegarderProjetCharges();
                                                  });
                                                })),

                                                // H/nuit
                                                DataCell(_buildMiniInput(
                                                    item['heuresNuit']
                                                        .toString(), (val) {
                                                  setState(() {
                                                    item['heuresNuit'] =
                                                        double.tryParse(val) ??
                                                            0.0;
                                                    _sauvegarderProjetCharges();
                                                  });
                                                })),

                                                // P utilisée
                                                DataCell(Text(pUtilisee
                                                    .toStringAsFixed(0))),

                                                // Taux utilisé
                                                DataCell(Text(tUtilise
                                                    .toStringAsFixed(2))),

                                                // Facteur démarrage
                                                DataCell(_buildMiniInput(
                                                    item['demarrage']
                                                        .toString(), (val) {
                                                  setState(() {
                                                    item['demarrage'] =
                                                        double.tryParse(val) ??
                                                            1.0;
                                                    _sauvegarderProjetCharges();
                                                  });
                                                })),

                                                // E jour
                                                DataCell(Text(
                                                    eJour.toStringAsFixed(0))),

                                                // E nuit
                                                DataCell(Text(
                                                    eNuit.toStringAsFixed(0))),

                                                // E totale
                                                DataCell(Text(
                                                    eTotal.toStringAsFixed(0),
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold))),

                                                // P installée
                                                DataCell(Text(pInstallee
                                                    .toStringAsFixed(0))),

                                                // Surcharge démarrage
                                                DataCell(Text(surcharge
                                                    .toStringAsFixed(0))),

                                                // Contrôle h
                                                DataCell(
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                        color: isOk
                                                            ? Colors.green
                                                                .withOpacity(
                                                                    0.1)
                                                            : Colors.red
                                                                .withOpacity(
                                                                    0.1),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4)),
                                                    child: Text(
                                                        isOk ? 'OK' : 'ERREUR',
                                                        style: TextStyle(
                                                            fontSize: 11,
                                                            color: isOk
                                                                ? Colors.green
                                                                : Colors.red,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold)),
                                                  ),
                                                ),

                                                // Action (Supprimer)
                                                DataCell(IconButton(
                                                  icon: const Icon(Icons.delete,
                                                      color: Colors.red,
                                                      size: 20),
                                                  onPressed: () =>
                                                      _supprimerLigne(index),
                                                )),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // --- REMARQUES ---
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                          border:
                              Border.all(color: Colors.amber.withOpacity(0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text("💡 Remarques :",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange,
                                    fontSize: 13)),
                            SizedBox(height: 4),
                            Text(
                                "• P perso : Saisissez la puissance réelle de l'appareil si elle diffère du catalogue.",
                                style: TextStyle(
                                    fontSize: 12, color: Colors.black87)),
                            Text(
                                "• Taux perso : Modifiez le taux de cycle (ex: 0.3 pour un frigo).",
                                style: TextStyle(
                                    fontSize: 12, color: Colors.black87)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTotalColumn(String title, String value,
      {String unit = '', bool isError = false}) {
    return Column(
      children: [
        Text(title,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text('$value $unit',
            style: TextStyle(
                color: isError ? Colors.redAccent : const Color(0xFF00E676),
                fontSize: 16,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildMiniInput(String value, ValueChanged<String> onChanged,
      {String? hint}) {
    return SizedBox(
      width: 50,
      child: TextFormField(
        initialValue: value,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Colors.grey)),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

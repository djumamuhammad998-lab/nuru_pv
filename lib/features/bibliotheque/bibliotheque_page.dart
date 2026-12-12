import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class BibliothequePage extends StatefulWidget {
  const BibliothequePage({super.key});

  @override
  State<BibliothequePage> createState() => _BibliothequePageState();
}

class _BibliothequePageState extends State<BibliothequePage> {
  late Box _box;
  List<Map<String, dynamic>> _appareils = [];

  final TextEditingController _rechercheCtrl = TextEditingController();
  String _recherche = '';
  String _categorieFiltre = 'Toutes';

  final ScrollController _scrollVertical = ScrollController();
  final ScrollController _scrollHorizontal = ScrollController();

  static const Color _bleu = Color(0xFF1E3A5F);
  static const Color _vert = Color(0xFF00C853);
  static const String _nouvelleCategorie = '➕ Nouvelle catégorie…';

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerDonnees();
  }

  @override
  void dispose() {
    _rechercheCtrl.dispose();
    _scrollVertical.dispose();
    _scrollHorizontal.dispose();
    super.dispose();
  }

  // ============================================================
  // DONNÉES
  // ============================================================
  void _chargerDonnees() {
    final raw = _box.get('bibliotheque', defaultValue: []);
    final liste = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          liste.add({for (final x in e.entries) x.key.toString(): x.value});
        }
      }
    }
    setState(() => _appareils = liste);
  }

  Future<void> _sauvegarder() async {
    // On attend l'écriture avant de relire (sinon la liste peut sembler
    // inchangée à l'écran).
    await _box.put('bibliotheque', _appareils);
    _chargerDonnees();
  }

  double? _nb(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  /// Garde un entier quand la valeur est entière (compatibilité avec le
  /// reste de l'application qui lit 'puissance' comme nombre).
  num _auMieux(double v) => v == v.roundToDouble() ? v.toInt() : v;

  String _texte(dynamic v) => v == null ? '' : v.toString();

  String _affNombre(dynamic v) {
    if (v is num) {
      return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    }
    return v?.toString() ?? '-';
  }

  List<String> get _categories {
    final s = <String>{'Ajouté'};
    for (final a in _appareils) {
      final c = _texte(a['categorie']).trim();
      if (c.isNotEmpty) s.add(c);
    }
    return s.toList()..sort();
  }

  List<MapEntry<int, Map<String, dynamic>>> get _filtres {
    final q = _recherche.trim().toLowerCase();
    final out = <MapEntry<int, Map<String, dynamic>>>[];
    for (var i = 0; i < _appareils.length; i++) {
      final a = _appareils[i];
      if (_categorieFiltre != 'Toutes' &&
          _texte(a['categorie']) != _categorieFiltre) {
        continue;
      }
      if (q.isNotEmpty &&
          !_texte(a['nom']).toLowerCase().contains(q) &&
          !_texte(a['categorie']).toLowerCase().contains(q)) {
        continue;
      }
      out.add(MapEntry(i, a));
    }
    return out;
  }

  // ============================================================
  // DIALOGUES
  // ============================================================
  Future<void> _dialogueAppareil({int? index}) async {
    final bool edition = index != null;
    final Map<String, dynamic> a = edition ? _appareils[index] : {};

    final nomC = TextEditingController(text: _texte(a['nom']));
    final puissC =
        TextEditingController(text: edition ? _affNombre(a['puissance']) : '');
    final demC = TextEditingController(
        text: edition ? _affNombre(a['demarrage'] ?? 1.0) : '1.0');
    final cycleC = TextEditingController(
        text: edition ? _affNombre(a['cycle'] ?? 1.0) : '1.0');
    final nouvCatC = TextEditingController();

    final cats = [..._categories, _nouvelleCategorie];
    String catChoisie = edition && _texte(a['categorie']).isNotEmpty
        ? _texte(a['categorie'])
        : 'Ajouté';
    if (!cats.contains(catChoisie)) cats.insert(0, catChoisie);

    String? erreur;
    final double largeur =
        math.min(460.0, MediaQuery.of(context).size.width * 0.92);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          Future<void> valider() async {
            final nom = nomC.text.trim();
            final p = _nb(puissC.text);
            final d = _nb(demC.text);
            final cy = _nb(cycleC.text);
            final cat = catChoisie == _nouvelleCategorie
                ? nouvCatC.text.trim()
                : catChoisie;

            String? e;
            if (nom.isEmpty) {
              e = 'Le nom est obligatoire.';
            } else if (p == null || p <= 0) {
              e = 'La puissance doit être supérieure à 0 W.';
            } else if (d == null || d < 1) {
              e = 'Le facteur de démarrage doit être ≥ 1.';
            } else if (cy == null || cy <= 0 || cy > 1) {
              e = 'Le taux de cycle doit être entre 0 et 1.';
            } else if (cat.isEmpty) {
              e = 'Saisissez une catégorie.';
            }
            if (e != null) {
              setD(() => erreur = e);
              return;
            }

            final nouveau = <String, dynamic>{
              ...a,
              'nom': nom,
              'puissance': _auMieux(p!),
              'demarrage': d,
              'cycle': cy,
              'categorie': cat,
            };
            if (edition) {
              _appareils[index] = nouveau;
            } else {
              _appareils.add(nouveau);
            }
            await _sauvegarder();
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title:
                Text(edition ? 'Modifier l\'appareil' : 'Ajouter un appareil'),
            content: SizedBox(
              width: largeur,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nomC,
                      decoration: const InputDecoration(
                          labelText: 'Nom (ex: Lampe LED 10W)',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: puissC,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Puissance (W)',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: demC,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Démarrage (×)',
                                helperText: '1 = aucun pic',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: cycleC,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Taux de cycle',
                                helperText: '0 à 1',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: catChoisie,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Catégorie', border: OutlineInputBorder()),
                      items: cats
                          .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) =>
                          setD(() => catChoisie = v ?? catChoisie),
                    ),
                    if (catChoisie == _nouvelleCategorie) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: nouvCatC,
                        decoration: const InputDecoration(
                            labelText: 'Nom de la nouvelle catégorie',
                            border: OutlineInputBorder()),
                      ),
                    ],
                    if (erreur != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(erreur!,
                            style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Annuler',
                      style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _vert, foregroundColor: Colors.white),
                onPressed: valider,
                child: Text(edition ? 'Enregistrer' : 'Ajouter'),
              ),
            ],
          );
        },
      ),
    );

    nomC.dispose();
    puissC.dispose();
    demC.dispose();
    cycleC.dispose();
    nouvCatC.dispose();
  }

  Future<void> _supprimerAppareil(int index) async {
    final nom = _texte(_appareils[index]['nom']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cet appareil ?'),
        content: Text(nom),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    _appareils.removeAt(index);
    await _sauvegarder();
  }

  // ============================================================
  // INTERFACE
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final bool mobile = c.maxWidth < 700;
      final liste = _filtres;

      return Padding(
        padding: EdgeInsets.all(mobile ? 10 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _entete(mobile),
            const SizedBox(height: 12),
            _barreOutils(mobile),
            const SizedBox(height: 8),
            Text(
              '${liste.length} appareil(s) affiché(s) sur ${_appareils.length}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: liste.isEmpty
                  ? const Center(
                      child: Text('Aucun appareil à afficher.',
                          style: TextStyle(color: Colors.black54)))
                  : (mobile ? _listeCartes(liste) : _tableau(liste)),
            ),
          ],
        ),
      );
    });
  }

  Widget _entete(bool mobile) {
    return Row(
      children: [
        Icon(Icons.library_books, size: mobile ? 28 : 32, color: _bleu),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bibliothèque d\'appareils',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: mobile ? 19 : 24,
                      fontWeight: FontWeight.bold,
                      color: _bleu)),
              const Text('Ajoutez, modifiez ou supprimez des appareils.',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        if (mobile)
          IconButton(
            onPressed: () => _dialogueAppareil(),
            icon: const Icon(Icons.add_circle, color: _vert, size: 34),
            tooltip: 'Ajouter un appareil',
          )
        else
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: _vert, foregroundColor: Colors.white),
            onPressed: () => _dialogueAppareil(),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un appareil'),
          ),
      ],
    );
  }

  Widget _barreOutils(bool mobile) {
    final recherche = TextField(
      controller: _rechercheCtrl,
      onChanged: (v) => setState(() => _recherche = v),
      decoration: InputDecoration(
        hintText: 'Rechercher un appareil…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _recherche.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _rechercheCtrl.clear();
                  setState(() => _recherche = '');
                }),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    final cats = ['Toutes', ..._categories];
    final filtre = DropdownButtonFormField<String>(
      value: cats.contains(_categorieFiltre) ? _categorieFiltre : 'Toutes',
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Catégorie',
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      items: cats
          .map((c) => DropdownMenuItem(
              value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) => setState(() => _categorieFiltre = v ?? 'Toutes'),
    );

    if (mobile) {
      return Column(children: [
        recherche,
        const SizedBox(height: 8),
        filtre,
      ]);
    }
    return Row(children: [
      Expanded(flex: 3, child: recherche),
      const SizedBox(width: 12),
      Expanded(flex: 2, child: filtre),
    ]);
  }

  Widget _badge(String texte) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
          color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
      child:
          Text(texte, style: const TextStyle(color: Colors.blue, fontSize: 11)),
    );
  }

  // ───────── PC / tablette ─────────
  Widget _tableau(List<MapEntry<int, Map<String, dynamic>>> liste) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(builder: (context, cc) {
          return Scrollbar(
            controller: _scrollVertical,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scrollVertical,
              child: Scrollbar(
                controller: _scrollHorizontal,
                thumbVisibility: true,
                notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
                child: SingleChildScrollView(
                  controller: _scrollHorizontal,
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: cc.maxWidth),
                    child: DataTable(
                      horizontalMargin: 14,
                      columnSpacing: 24,
                      headingRowColor:
                          WidgetStateProperty.all(const Color(0xFF2C3E50)),
                      headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                      columns: const [
                        DataColumn(label: Text('N°')),
                        DataColumn(label: Text('Appareil')),
                        DataColumn(label: Text('Puiss. (W)'), numeric: true),
                        DataColumn(label: Text('Démarrage'), numeric: true),
                        DataColumn(label: Text('Cycle'), numeric: true),
                        DataColumn(label: Text('Catégorie')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: List<DataRow>.generate(liste.length, (i) {
                        final idx = liste[i].key;
                        final a = liste[i].value;
                        return DataRow(
                          color: WidgetStateProperty.resolveWith<Color?>((s) =>
                              i % 2 == 0
                                  ? Colors.white
                                  : const Color(0xFFF8F9FA)),
                          cells: [
                            DataCell(Text('${idx + 1}')),
                            DataCell(
                                Text(_texte(a['nom']),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500)),
                                onTap: () => _dialogueAppareil(index: idx)),
                            DataCell(Text(_affNombre(a['puissance']))),
                            DataCell(Text(_affNombre(a['demarrage'] ?? 1.0))),
                            DataCell(Text(_affNombre(a['cycle'] ?? 1.0))),
                            DataCell(_badge(_texte(a['categorie']))),
                            DataCell(Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Modifier',
                                  icon: const Icon(Icons.edit,
                                      color: Colors.blue, size: 20),
                                  onPressed: () =>
                                      _dialogueAppareil(index: idx),
                                ),
                                IconButton(
                                  tooltip: 'Supprimer',
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red, size: 20),
                                  onPressed: () => _supprimerAppareil(idx),
                                ),
                              ],
                            )),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ───────── Android / téléphone ─────────
  Widget _listeCartes(List<MapEntry<int, Map<String, dynamic>>> liste) {
    return ListView.separated(
      itemCount: liste.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final idx = liste[i].key;
        final a = liste[i].value;
        return Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            onTap: () => _dialogueAppareil(index: idx),
            contentPadding: const EdgeInsets.only(left: 12, right: 4),
            title: Text(_texte(a['nom']),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${_affNombre(a['puissance'])} W',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: _bleu)),
                  Text('démarrage ×${_affNombre(a['demarrage'] ?? 1.0)}',
                      style: const TextStyle(fontSize: 12)),
                  _badge(_texte(a['categorie'])),
                ],
              ),
            ),
            trailing: IconButton(
              tooltip: 'Supprimer',
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _supprimerAppareil(idx),
            ),
          ),
        );
      },
    );
  }
}

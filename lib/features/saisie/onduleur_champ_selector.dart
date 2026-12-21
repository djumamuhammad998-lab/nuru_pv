import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Catégorie séparée : ces appareils n'apparaissent pas dans la liste
/// des onduleurs-chargeurs (catégorie "Onduleurs").
const String categorieOnduleurChamp = 'Onduleurs réseau';

List<Map<String, dynamic>> listerOnduleursChamp(Box box) {
  final List catalogue = box.get('catalogue', defaultValue: []) as List;
  return catalogue
      .whereType<Map>()
      .where((e) => e['categorie'] == categorieOnduleurChamp)
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

double _num(dynamic v) => v is num
    ? v.toDouble()
    : double.tryParse('${v ?? ''}'.replaceAll(',', '.')) ?? 0.0;

/// Retrouve un appareil par son nom et garantit des valeurs numériques.
Map<String, dynamic>? trouverOnduleurChamp(Box box, String? nom) {
  for (final e in listerOnduleursChamp(box)) {
    if (e['nom'] != nom) continue;
    for (final k in [
      'puissanceAcW',
      'rendement',
      'vMax',
      'vMpptMin',
      'vMpptMax',
      'courantMaxMppt',
      'prix'
    ]) {
      e[k] = _num(e[k]);
    }
    e['nbMppt'] = _num(e['nbMppt']).round().clamp(1, 12);
    return e;
  }
  return null;
}

class OnduleurChampSelector extends StatelessWidget {
  final Box box;
  final Map<String, dynamic>? selection;
  final Map? brouillon; // anciennes valeurs saisies, pour préremplir
  final ValueChanged<Map<String, dynamic>?> onChanged;

  const OnduleurChampSelector({
    super.key,
    required this.box,
    required this.selection,
    required this.onChanged,
    this.brouillon,
  });

  @override
  Widget build(BuildContext context) {
    final noms = listerOnduleursChamp(box)
        .map((e) => e['nom'].toString())
        .toSet()
        .toList();
    final String? nom = selection?['nom']?.toString();
    final s = selection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('$nom-${noms.length}'),
          value: noms.contains(nom) ? nom : null,
          isExpanded: true,
          decoration: const InputDecoration(
              labelText: 'Onduleur de champ (catalogue)',
              border: OutlineInputBorder()),
          items: noms
              .map((n) => DropdownMenuItem(value: n, child: Text(n)))
              .toList(),
          onChanged: (v) => onChanged(trouverOnduleurChamp(box, v)),
        ),
        if (s != null) ...[
          const SizedBox(height: 8),
          Text(
              '${(_num(s['puissanceAcW']) / 1000).toStringAsFixed(1)} kW · '
              'MPPT ${s['vMpptMin']}–${s['vMpptMax']} V · max ${s['vMax']} V · '
              '${s['courantMaxMppt']} A × ${s['nbMppt']} MPPT',
              style: const TextStyle(fontSize: 12)),
        ],
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () => _formulaire(context, null),
            icon: const Icon(Icons.add),
            label: const Text('Nouvel onduleur'),
          ),
          if (s != null)
            TextButton.icon(
              onPressed: () => _formulaire(context, s),
              icon: const Icon(Icons.edit),
              label: const Text('Modifier'),
            ),
        ]),
      ],
    );
  }

  Future<void> _formulaire(
      BuildContext context, Map<String, dynamic>? existant) async {
    // clé -> libellé
    const champs = {
      'nom': 'Nom / modèle',
      'puissanceAcW': 'Puissance AC nominale (W)',
      'rendement': 'Rendement (ex : 0.98)',
      'vMax': 'Tension DC max (V)',
      'vMpptMin': 'Tension MPPT mini (V)',
      'vMpptMax': 'Tension MPPT maxi (V)',
      'courantMaxMppt': 'Courant DC max par MPPT (A)',
      'nbMppt': 'Nombre d\'entrées MPPT',
      'prix': 'Prix unitaire (USD, facultatif)',
    };
    final Map source = existant ?? brouillon ?? {};
    final c = {
      for (final k in champs.keys)
        k: TextEditingController(text: '${source[k] ?? ''}')
    };
    bool triphase = source['triphase'] != false;
    String? erreur;

    final resultat = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, maj) => AlertDialog(
          title: Text(existant == null
              ? 'Nouvel onduleur réseau'
              : 'Modifier l\'onduleur'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final e in champs.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextField(
                      controller: c[e.key],
                      decoration: InputDecoration(
                          labelText: e.value,
                          border: const OutlineInputBorder()),
                    ),
                  ),
                SwitchListTile(
                  title: const Text('Triphasé'),
                  value: triphase,
                  onChanged: (v) => maj(() => triphase = v),
                ),
                if (erreur != null)
                  Text(erreur!, style: const TextStyle(color: Colors.red)),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () {
                final nom = c['nom']!.text.trim();
                double v(String k) => _num(c[k]!.text.trim());
                final List catalogue =
                    box.get('catalogue', defaultValue: []) as List;
                final doublon = nom != existant?['nom'] &&
                    catalogue.any((e) => e is Map && e['nom'] == nom);
                String? err;
                if (nom.isEmpty || doublon) {
                  err = 'Le nom est vide ou existe déjà.';
                } else if ([
                  'puissanceAcW',
                  'vMax',
                  'vMpptMin',
                  'vMpptMax',
                  'courantMaxMppt',
                  'nbMppt'
                ].any((k) => v(k) <= 0)) {
                  err = 'Toutes les valeurs techniques doivent être > 0.';
                } else if (v('rendement') < 0.5 || v('rendement') > 1) {
                  err = 'Le rendement doit être entre 0.5 et 1.';
                } else if (v('vMpptMin') >= v('vMpptMax') ||
                    v('vMpptMax') > v('vMax')) {
                  err = 'Il faut MPPT mini < MPPT maxi ≤ tension DC max.';
                }
                if (err != null) {
                  maj(() => erreur = err);
                  return;
                }
                Navigator.pop(ctx, <String, dynamic>{
                  'marque': '—',
                  ...?existant,
                  'categorie': categorieOnduleurChamp,
                  'nom': nom,
                  for (final k in champs.keys)
                    if (k != 'nom') k: v(k),
                  'nbMppt': v('nbMppt').round().clamp(1, 12),
                  'puissance': v('puissanceAcW'),
                  'specs': '${v('puissanceAcW')} W • max ${v('vMax')} V',
                  'triphase': triphase,
                });
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (resultat == null) return;

    final catalogue =
        List<dynamic>.from(box.get('catalogue', defaultValue: []) as List);
    final i = existant == null
        ? -1
        : catalogue.indexWhere((e) =>
            e is Map &&
            e['categorie'] == categorieOnduleurChamp &&
            e['nom'] == existant['nom']);
    if (i >= 0) {
      catalogue[i] = resultat;
    } else {
      catalogue.add(resultat);
    }
    await box.put('catalogue', catalogue);
    onChanged(resultat);
  }
}

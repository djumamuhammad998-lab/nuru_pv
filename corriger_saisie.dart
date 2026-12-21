// Usage : dart run corriger_saisie.dart chemin/vers/saisie_page.dart
import 'dart:io';

void main(List<String> args) {
  if (args.isEmpty) {
    print('Indique le chemin de saisie_page.dart');
    return;
  }
  final fichier = File(args.first);
  final original = fichier.readAsStringSync();
  var s = original.replaceAll('\r\n', '\n');

  // Remplace le texte depuis [debut] jusqu'à [fin] (non compris).
  void bloc(String debut, String fin, String nouveau) {
    final i = s.indexOf(debut);
    final j = i < 0 ? -1 : s.indexOf(fin, i + debut.length);
    if (j < 0) {
      print('Repère introuvable : $debut\nAucun fichier modifié.');
      exit(1);
    }
    s = s.replaceRange(i, j, nouveau);
  }

  s = s.replaceAll("import '../../core/calculs/couplage_ac_calc.dart';\n", '');
  if (!s.contains("import 'onduleur_champ_selector.dart';")) {
    s = "import 'onduleur_champ_selector.dart';\n$s";
  }

  bloc('final _champNomController', 'final List<String> _typesSysteme',
      r'''Map<String, dynamic>? _champChoisi;
  Map? _ancienChamp;

  ''');

  bloc('final champ = OnduleurChamp.fromMap(', "if (params['nomProjet']",
      r'''_ancienChamp = params['champ'] is Map ? params['champ'] as Map : null;
      _champChoisi =
          trouverOnduleurChamp(_box, _ancienChamp?['nom']?.toString());
      ''');

  bloc("_buildTextField('Onduleur de champ (nom)'",
      'Widget _buildSectionProjet()', r'''OnduleurChampSelector(
        box: _box,
        selection: _champChoisi,
        brouillon: _ancienChamp,
        onChanged: (v) => setState(() => _champChoisi = v),
      ),
    ];
  }

  ''');

  bloc('double nb(TextEditingController c', 'final partAcSaisie', '');

  bloc("'champ': OnduleurChamp(", "'nomProjet':",
      r''''champ': _champChoisi ?? _ancienChamp,
      ''');

  bloc('List<_AlerteComposant> _alertesIntegrite()', 'if (_selectedModulePv',
      r'''List<_AlerteComposant> _alertesIntegrite() {
    final l = <_AlerteComposant>[];
    if (_selectedArchitecture == 'Couplage AC' && _champChoisi == null) {
      l.add(_bloq('Onduleur de champ non choisi',
          'En couplage AC, choisissez un onduleur réseau du catalogue.',
          suggestion: 'Onglet Projet : « Nouvel onduleur » si la liste est vide.',
          image: 'onduleur.jpg'));
    }
    ''');

  s = s.replaceAll('ci-dessous sont à recopier de la fiche technique.',
      'de l\\\'onduleur réseau viennent du catalogue.');

  File('${fichier.path}.bak').writeAsStringSync(original);
  fichier.writeAsStringSync(s);
  print('Page Saisie corrigée. Ancienne version : ${fichier.path}.bak');
}

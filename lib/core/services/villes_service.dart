import 'package:hive_flutter/hive_flutter.dart';
import '../data/villes_rdc_data.dart';
import '../models/site_data.dart';

/// Gestion centralisée de la table des villes (Hive : clé 'villes').
///
/// Utilisé par les pages Saisie, Villes et Résultats pour que TOUTES
/// lisent et écrivent exactement le même format de ville :
///
///   nom, province, latitude, longitude, altitude,
///   pshMoyen, pshDefavorable, pshStandard, pshCritique,
///   tempAmbMoy, tempMax, tempMin, fiabilite
class VillesService {
  VillesService._();

  static const String fiabiliteGuide = 'Valeurs du guide';
  static const String fiabiliteIndicative =
      'Estimation indicative — à vérifier avec PVGIS';
  static const String fiabiliteCalculee =
      'Estimation calculée (latitude/altitude) — à vérifier avec PVGIS';
  static const String fiabiliteApi = 'Données API météo';
  static const String fiabiliteManuelle = 'Saisi manuellement';

  /// Champs numériques de la table.
  static const List<String> champsNumeriques = [
    'latitude',
    'longitude',
    'altitude',
    'pshMoyen',
    'pshDefavorable',
    'pshStandard',
    'pshCritique',
    'tempAmbMoy',
    'tempMax',
    'tempMin',
  ];

  // ============================================================
  // OUTILS
  // ============================================================

  /// Clé de comparaison : minuscule, sans accent, sans parenthèse,
  /// sans espace/tiret. "Kindu (Maniema)" == "kindu" == " KINDU ".
  static String cle(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp(r'\(.*?\)'), '');
    const avec = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœ';
    const sans = 'aaaaaaceeeeiiiinooooouuuuyyo';
    final b = StringBuffer();
    for (final ch in t.split('')) {
      final i = avec.indexOf(ch);
      b.write(i >= 0 ? sans[i] : ch);
    }
    return b.toString().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static double? nombre(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim().replaceAll(',', '.'));
    return null;
  }

  static double _arrondi1(double v) => (v * 10).roundToDouble() / 10;
  static double _arrondi05(double v) => (v * 2).roundToDouble() / 2;

  static VilleRef? reference(String nom) {
    final k = cle(nom);
    for (final r in VillesRDCData.liste) {
      if (cle(r.nom) == k) return r;
    }
    return null;
  }

  // ============================================================
  // ESTIMATION CLIMATIQUE (valable pour TOUT point de la RDC)
  // ============================================================
  /// Estimation simple à partir de la latitude et de l'altitude.
  /// Ordre de grandeur validé sur les villes de référence (±0,3 h/j de PSH,
  /// ±2 °C). À vérifier avec PVGIS pour un dimensionnement réel.
  static Map<String, double> estimerClimat(double lat, double alt) {
    final al = lat.abs();
    final tAmb = 28.3 - 0.0062 * alt - 0.04 * al;
    final ecart = al > 4 ? al - 4 : 0.0;
    final tMax = tAmb + 7.0 + 0.35 * ecart;
    final tMin = tAmb - 8.5 - 0.8 * ecart;

    double psh = 4.4 + (lat < 0 ? 0.065 : 0.05) * al + 0.00015 * alt;
    if (psh < 4.2) psh = 4.2;
    if (psh > 5.6) psh = 5.6;

    final faible = psh - (alt > 1000 ? 0.7 : 0.8);
    return {
      'pshMoyen': _arrondi1(psh),
      'pshDefavorable': _arrondi1(faible),
      'pshStandard': _arrondi1(faible + 0.3),
      'pshCritique': _arrondi1(faible - 0.1),
      'tempAmbMoy': _arrondi05(tAmb),
      'tempMax': tMax.roundToDouble(),
      'tempMin': tMin.roundToDouble(),
    };
  }

  // ============================================================
  // CONSTRUCTION D'UNE VILLE À PARTIR DU RÉFÉRENTIEL
  // ============================================================
  static Map<String, dynamic> depuisReference(VilleRef r) {
    final est = estimerClimat(r.lat, r.alt.toDouble());
    return {
      'nom': r.nom,
      'province': '${r.province}, RDC',
      'latitude': r.lat,
      'longitude': r.lon,
      'altitude': r.alt.toDouble(),
      'pshMoyen': r.pshMoy ?? est['pshMoyen'],
      'pshDefavorable': r.pshFaible ?? est['pshDefavorable'],
      'pshStandard': r.pshStd ?? est['pshStandard'],
      'pshCritique': r.pshCrit ?? est['pshCritique'],
      'tempAmbMoy': r.tAmbMoy ?? est['tempAmbMoy'],
      'tempMax': r.tMax ?? est['tempMax'],
      'tempMin': r.tMin ?? est['tempMin'],
      'fiabilite': r.guide
          ? fiabiliteGuide
          : (r.aValeursCurees ? fiabiliteIndicative : fiabiliteCalculee),
    };
  }

  /// Complète TOUS les champs manquants d'une ville (aucune cellule vide).
  static void completer(Map<String, dynamic> m) {
    final lat = nombre(m['latitude']);
    final lon = nombre(m['longitude']);
    final alt = nombre(m['altitude']);

    m['latitude'] = lat ?? 0.0;
    m['longitude'] = lon ?? 0.0;
    m['altitude'] = alt ?? 500.0;

    final est = estimerClimat(lat ?? -4.0, nombre(m['altitude']) ?? 500.0);

    // 1) Champs de base (SiteData met 0.0 quand une valeur manque :
    //    0 ou négatif = valeur absente)
    for (final k in ['pshMoyen', 'pshDefavorable']) {
      final v = nombre(m[k]);
      m[k] = (v == null || v <= 0) ? est[k] : v;
    }
    final tMax0 = nombre(m['tempMax']);
    final tMin0 = nombre(m['tempMin']);
    if (tMax0 == null || tMin0 == null || tMax0 <= 0 || tMax0 <= tMin0) {
      m['tempMax'] = est['tempMax'];
      m['tempMin'] = est['tempMin'];
    } else {
      m['tempMax'] = tMax0;
      m['tempMin'] = tMin0;
    }

    // 2) Champs dérivés des champs de base
    final defav = nombre(m['pshDefavorable'])!;
    final std = nombre(m['pshStandard']);
    if (std == null || std <= 0) m['pshStandard'] = _arrondi1(defav + 0.3);
    final crit = nombre(m['pshCritique']);
    if (crit == null || crit <= 0) m['pshCritique'] = _arrondi1(defav - 0.1);
    final amb = nombre(m['tempAmbMoy']);
    if (amb == null || amb <= 0) {
      m['tempAmbMoy'] =
          _arrondi05((nombre(m['tempMax'])! + nombre(m['tempMin'])!) / 2);
    }

    // 3) Textes
    final prov = (m['province'] ?? '').toString().trim();
    m['province'] = prov.isEmpty ? 'RDC' : prov;
    final fiab = (m['fiabilite'] ?? '').toString().trim();
    m['fiabilite'] = fiab.isEmpty ? fiabiliteCalculee : fiab;
  }

  // ============================================================
  // LECTURE TOLÉRANTE
  // ============================================================
  static List<Map<String, dynamic>> lireVilles(Box box) {
    final raw = box.get('villes', defaultValue: []);
    final out = <Map<String, dynamic>>[];
    if (raw is! List) return out;
    for (final item in raw) {
      Map<String, dynamic>? m;
      if (item is Map) {
        m = {for (final e in item.entries) e.key.toString(): e.value};
      } else if (item is SiteData) {
        m = Map<String, dynamic>.from(item.toMap());
      }
      if (m == null) continue;
      if ((m['nom'] ?? '').toString().trim().isEmpty) continue;
      out.add(m);
    }
    return out;
  }

  static Map<String, dynamic>? trouver(Box box, String nom) {
    final k = cle(nom);
    if (k.isEmpty) return null;
    for (final v in lireVilles(box)) {
      if (cle(v['nom'].toString()) == k) return v;
    }
    return null;
  }

  // ============================================================
  // ANCIENNES VILLES « FANTÔMES » (valeurs par défaut identiques)
  // ============================================================
  /// La page Saisie créait chaque ville avec 4.0 / 4.5 / 30 / 15 / 500 et
  /// aucune autre colonne : ce sont des valeurs factices à remplacer.
  static bool _estFantome(Map<String, dynamic> m) {
    if (m['fiabilite'] != null) return false;
    return nombre(m['pshDefavorable']) == 4.0 &&
        nombre(m['pshMoyen']) == 4.5 &&
        nombre(m['tempMax']) == 30.0 &&
        nombre(m['tempMin']) == 15.0 &&
        nombre(m['altitude']) == 500.0;
  }

  // ============================================================
  // INITIALISATION / MIGRATION (à appeler au démarrage des pages)
  // ============================================================
  /// - Ajoute TOUTES les villes du référentiel manquantes.
  /// - Remplace les anciennes villes factices par les vraies valeurs.
  /// - Complète toutes les cellules vides.
  /// - Fusionne les doublons ("Kindu" / "Kindu (Maniema)").
  /// - Met à jour 'site_actif' si c'était une ville factice.
  /// Retourne la liste finale (triée). Les écritures sont ATTENDUES.
  static Future<List<Map<String, dynamic>>> initialiser(Box box) async {
    final existantes = lireVilles(box);
    final Map<String, Map<String, dynamic>> parCle = {};

    // 1) Fusion des doublons
    for (final v in existantes) {
      final k = cle(v['nom'].toString());
      if (k.isEmpty) continue;
      if (!parCle.containsKey(k)) {
        parCle[k] = v;
      } else {
        for (final e in v.entries) {
          if (parCle[k]![e.key] == null) parCle[k]![e.key] = e.value;
        }
      }
    }

    // 2) Référentiel : ajout / réparation
    for (final r in VillesRDCData.liste) {
      final k = cle(r.nom);
      final ref = depuisReference(r);
      final actuelle = parCle[k];

      if (actuelle == null) {
        parCle[k] = ref;
        continue;
      }

      final fiab = (actuelle['fiabilite'] ?? '').toString();
      final modifieParUtilisateur =
          fiab == fiabiliteManuelle || fiab == fiabiliteApi;

      if (_estFantome(actuelle)) {
        // Valeurs factices → vraies valeurs de référence
        parCle[k] = ref;
      } else if (r.guide && !modifieParUtilisateur && fiab != fiabiliteGuide) {
        // Kindu = valeurs du guide (sauf si l'utilisateur les a modifiées)
        parCle[k] = ref;
      } else {
        // Garde les valeurs existantes, comble seulement les trous
        for (final e in ref.entries) {
          final v = actuelle[e.key];
          final n = nombre(v);
          final vide = v == null ||
              (v is String && v.trim().isEmpty) ||
              (const [
                    'pshMoyen',
                    'pshDefavorable',
                    'pshStandard',
                    'pshCritique',
                    'tempAmbMoy',
                    'tempMax'
                  ].contains(e.key) &&
                  n != null &&
                  n <= 0);
          if (vide) actuelle[e.key] = e.value;
        }
        // Nom propre du référentiel (retire "(Maniema)" etc.)
        actuelle['nom'] = r.nom;
      }
    }

    // 3) Complétion de TOUTES les villes (y compris celles ajoutées par l'API)
    for (final m in parCle.values) {
      if (_estFantome(m)) {
        for (final k in [
          'pshMoyen',
          'pshDefavorable',
          'tempMax',
          'tempMin',
          'altitude'
        ]) {
          m.remove(k);
        }
        m['fiabilite'] = fiabiliteCalculee;
      }
      completer(m);
    }

    final liste = parCle.values.toList()
      ..sort((a, b) =>
          cle(a['nom'].toString()).compareTo(cle(b['nom'].toString())));

    await box.put('villes', liste);

    // 4) Site actif : remplacer s'il contient les anciennes valeurs factices
    final actif = box.get('site_actif', defaultValue: null);
    if (actif is Map) {
      final a = {for (final e in actif.entries) e.key.toString(): e.value};
      if (_estFantome(a) || a['pshStandard'] == null) {
        final fraiche = parCle[cle((a['nom'] ?? '').toString())];
        if (fraiche != null && _estFantome(a)) {
          await box.put('site_actif', Map<String, dynamic>.from(fraiche));
        }
      }
    }

    return liste;
  }

  // ============================================================
  // ENREGISTREMENT D'UNE VILLE (ajout ou modification)
  // ============================================================
  /// Fusionne [ville] avec l'existante (les champs non fournis sont conservés),
  /// complète les trous, puis met à jour 'site_actif' si c'est la même ville
  /// (pour que la page Résultats utilise immédiatement les nouvelles valeurs).
  static Future<Map<String, dynamic>> enregistrer(
      Box box, Map<String, dynamic> ville) async {
    final liste = lireVilles(box);
    final k = cle((ville['nom'] ?? '').toString());
    if (k.isEmpty) return ville;

    final i = liste.indexWhere((v) => cle(v['nom'].toString()) == k);
    final fusion = <String, dynamic>{
      if (i >= 0) ...liste[i],
    };
    // Une valeur null = « non fournie » : on garde l'existante (ou on
    // recalcule), on ne l'écrase pas.
    for (final e in ville.entries) {
      if (e.value != null) fusion[e.key] = e.value;
    }
    // Les champs dérivés (std, crit, T° moy.) sont recalculés si le PSH
    // faible ou les températures changent et que l'appelant n'en fournit pas.
    if (i >= 0) {
      final changeBase = ville['pshDefavorable'] != null ||
          ville['tempMax'] != null ||
          ville['tempMin'] != null;
      if (changeBase) {
        if (ville['pshStandard'] == null) fusion.remove('pshStandard');
        if (ville['pshCritique'] == null) fusion.remove('pshCritique');
        if (ville['tempAmbMoy'] == null) fusion.remove('tempAmbMoy');
      }
    }
    completer(fusion);

    if (i >= 0) {
      liste[i] = fusion;
    } else {
      liste.add(fusion);
    }
    liste.sort(
        (a, b) => cle(a['nom'].toString()).compareTo(cle(b['nom'].toString())));
    await box.put('villes', liste);

    final actif = box.get('site_actif', defaultValue: null);
    if (actif is Map && cle((actif['nom'] ?? '').toString()) == k) {
      await box.put('site_actif', Map<String, dynamic>.from(fusion));
    }
    return fusion;
  }

  static Future<void> supprimer(Box box, String nom) async {
    final k = cle(nom);
    final liste = lireVilles(box)
      ..removeWhere((v) => cle(v['nom'].toString()) == k);
    await box.put('villes', liste);
  }

  /// Remet les valeurs du référentiel pour TOUTES les villes de référence
  /// (les villes ajoutées par l'utilisateur sont conservées).
  static Future<List<Map<String, dynamic>>> reinitialiser(Box box) async {
    final liste = lireVilles(box);
    final clesRef = VillesRDCData.liste.map((r) => cle(r.nom)).toSet();
    liste.removeWhere((v) => clesRef.contains(cle(v['nom'].toString())));
    await box.put('villes', liste);
    return initialiser(box);
  }
}

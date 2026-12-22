// lib/core/calculs/couplage_ac_calc.dart
//
// Architecture « couplage AC » : une partie du champ PV est raccordée à un
// onduleur de champ (grid-tie, ex. Fronius Eco) qui alimente le bus AC ;
// l'onduleur-chargeur (Quattro / Multi) utilise le surplus pour charger les
// batteries et reprend les charges la nuit. Le reste du champ (facultatif)
// reste en couplage DC : régulateurs MPPT -> batteries.
//
// ⚠️ Fichier non compilé ici : à tester dans votre projet.
// ⚠️ Les valeurs par défaut du Fronius Eco 27.0-3-S sont à vérifier avec la
//    fiche technique du constructeur.

import 'dart:math' as math;

class OnduleurChamp {
  final String nom;
  final double puissanceAcW; // puissance AC nominale par onduleur (W)
  final double rendement; // 0..1
  final double vMax; // tension DC max absolue (V)
  final double vMpptMin; // début de plage MPPT (V)
  final double vMpptMax; // fin de plage MPPT (V)
  final double courantMaxMppt; // courant DC max par entrée MPPT (A)
  final int nbMppt; // nombre d'entrées MPPT par onduleur
  final bool triphase;

  const OnduleurChamp({
    required this.nom,
    required this.puissanceAcW,
    required this.rendement,
    required this.vMax,
    required this.vMpptMin,
    required this.vMpptMax,
    required this.courantMaxMppt,
    required this.nbMppt,
    required this.triphase,
  });

  /// Préréglage : celui du mémoire (Fronius Eco 27.0-3-S, 1 MPPT).
  static const OnduleurChamp froniusEco27 = OnduleurChamp(
    nom: 'Fronius Eco 27.0-3-S',
    puissanceAcW: 27000,
    rendement: 0.98,
    vMax: 1000,
    vMpptMin: 580,
    vMpptMax: 850,
    courantMaxMppt: 47.7,
    nbMppt: 1,
    triphase: true,
  );

  Map<String, dynamic> toMap() => {
        'nom': nom,
        'puissanceAcW': puissanceAcW,
        'rendement': rendement,
        'vMax': vMax,
        'vMpptMin': vMpptMin,
        'vMpptMax': vMpptMax,
        'courantMaxMppt': courantMaxMppt,
        'nbMppt': nbMppt,
        'triphase': triphase,
      };

  factory OnduleurChamp.fromMap(Map? m) {
    if (m == null) return froniusEco27;
    double d(String k, double def) => (m[k] as num?)?.toDouble() ?? def;
    return OnduleurChamp(
      nom: (m['nom'] ?? froniusEco27.nom).toString(),
      puissanceAcW: d('puissanceAcW', froniusEco27.puissanceAcW),
      rendement: d('rendement', froniusEco27.rendement),
      vMax: d('vMax', froniusEco27.vMax),
      vMpptMin: d('vMpptMin', froniusEco27.vMpptMin),
      vMpptMax: d('vMpptMax', froniusEco27.vMpptMax),
      courantMaxMppt: d('courantMaxMppt', froniusEco27.courantMaxMppt),
      nbMppt: (m['nbMppt'] as num?)?.toInt() ?? froniusEco27.nbMppt,
      triphase: m['triphase'] != false,
    );
  }
}

class CouplageAcResult {
  final bool partAuto;
  final double
      partAcPct; // part réelle du champ (en modules) sur l'onduleur de champ
  final int modulesTotalCible;
  final int modulesAc;
  final int modulesDcCible; // à arranger ensuite avec PvCalculator + MPPT
  final double puissanceAcWc;
  final double puissanceDcCibleWc;

  // Chaînes côté onduleur de champ
  final int nbOnduleursChamp;
  final int nsAc;
  final int npAc;
  final int nsMin;
  final int nsMax;
  final double vocStringFroid;
  final double vmpStringChaud;
  final double courantParMppt;
  final double iscChampAc;

  // Rapports et contrôles
  final double puissanceOnduleursChampW;
  final double ratioDcAc;
  final double ratioChampSurMulti;
  final double surplusPicW;
  final double absorptionMaxW;
  final double ecretagePct;
  final double energieAcJourWh;
  final double energieDirecteJourWh;
  final double energieStockableWh;
  final double energieNuitAStockerWh;

  final bool tensionOk;
  final bool courantOk;
  final bool ratioDcAcOk;
  final bool ratioMultiOk;
  final bool surplusOk;
  final bool bilanNuitOk;
  final List<String> alertes;

  const CouplageAcResult({
    required this.partAuto,
    required this.partAcPct,
    required this.modulesTotalCible,
    required this.modulesAc,
    required this.modulesDcCible,
    required this.puissanceAcWc,
    required this.puissanceDcCibleWc,
    required this.nbOnduleursChamp,
    required this.nsAc,
    required this.npAc,
    required this.nsMin,
    required this.nsMax,
    required this.vocStringFroid,
    required this.vmpStringChaud,
    required this.courantParMppt,
    required this.iscChampAc,
    required this.puissanceOnduleursChampW,
    required this.ratioDcAc,
    required this.ratioChampSurMulti,
    required this.surplusPicW,
    required this.absorptionMaxW,
    required this.ecretagePct,
    required this.energieAcJourWh,
    required this.energieDirecteJourWh,
    required this.energieStockableWh,
    required this.energieNuitAStockerWh,
    required this.tensionOk,
    required this.courantOk,
    required this.ratioDcAcOk,
    required this.ratioMultiOk,
    required this.surplusOk,
    required this.bilanNuitOk,
    required this.alertes,
  });

  bool get tousControlesOk =>
      tensionOk &&
      courantOk &&
      ratioDcAcOk &&
      ratioMultiOk &&
      surplusOk &&
      bilanNuitOk;
}

class CouplageAcCalculator {
  /// Ratio max (puissance onduleur de champ / puissance onduleur-chargeur).
  /// ⚠️ Valeur prudente par défaut : à confirmer avec la documentation du
  /// constructeur de l'onduleur-chargeur.
  static const double ratioMaxChampSurMulti = 1.5;

  /// Surdimensionnement DC/AC maximal accepté sur l'onduleur de champ.
  static const double ratioDcAcMax = 1.25;

  /// Durée d'ensoleillement utile retenue (cohérent avec simulation_engine).
  static const double heuresSoleil = 12.0;

  static CouplageAcResult calculer({
    required double energieTotaleWh, // avec marge de croissance
    required double energieJourWh, // même échelle (avec marge)
    required double energieNuitWh, // même échelle (avec marge)
    required double pshDefavorable,
    required double performanceRatio,
    required double tempMin,
    required double puissanceModuleWc,
    required double vocModule,
    required double vmpModule,
    required double impModule,
    required double iscModule,
    required double coefTempVoc,
    required double coefTempVmp,
    required OnduleurChamp champ,
    required double
        puissanceMultiW, // onduleur-chargeur : puissance continue totale
    required double courantChargeurTotalA, // onduleur-chargeur : chargeur total
    required double tensionBus,
    required double puissanceMaxChargeBatterieW, // C-rate charge × capacité
    double? partAcPct, // null = automatique
    double rendementChargeur = 0.93,
  }) {
    final alertes = <String>[];

    // 1. Besoin total (même formule que PvCalculator)
    final double pvTotal =
        energieTotaleWh / (pshDefavorable * performanceRatio);
    int nTotal = (pvTotal / puissanceModuleWc).ceil();
    if (nTotal < 1) nTotal = 1;

    // 2. Tensions extrêmes d'un string
    final double facteurFroid = 1 + (coefTempVoc.abs() / 100) * (25 - tempMin);
    final double vocFroid = vocModule * facteurFroid;
    final double facteurFroidVmp =
        1 + (coefTempVmp.abs() / 100) * (25 - tempMin);
    final double vmpFroid = vmpModule * facteurFroidVmp;
    final double facteurChaud = 1 - (coefTempVmp.abs() / 100) * (65 - 25);
    final double vmpChaud = vmpModule * facteurChaud;

    final int nsMaxAbs = (champ.vMax / vocFroid).floor();
    final int nsMaxMpp = (champ.vMpptMax / vmpFroid).floor();
    final int nsMax = math.min(nsMaxAbs, nsMaxMpp);
    final int nsMin = (champ.vMpptMin / vmpChaud).ceil();

    bool tensionOk = true;
    int ns = nsMax;
    if (nsMax < 1 || nsMin > nsMax) {
      tensionOk = false;
      alertes.add(
          'Plage de tension incompatible : il faut au moins $nsMin modules en '
          'série (Vmp à chaud ≥ ${champ.vMpptMin.toStringAsFixed(0)} V) mais '
          'au plus $nsMax (Voc à froid ≤ ${champ.vMax.toStringAsFixed(0)} V). '
          'Choisissez un autre module ou un autre onduleur de champ.');
    }
    if (ns < 1) ns = 1;

    // 3. Répartition du champ entre onduleur de champ (AC) et MPPT (DC)
    final bool auto = partAcPct == null;
    int nb = 1;
    int nAcCible;
    final int mpptTotal = champ.nbMppt < 1 ? 1 : champ.nbMppt;
    if (auto) {
      final int parPuissance =
          (champ.puissanceAcW * ratioDcAcMax / puissanceModuleWc).floor();
      nAcCible = math.min(nTotal, math.max(ns, parPuissance));
    } else {
      final double p = partAcPct!.clamp(0.0, 100.0).toDouble();
      nAcCible = (nTotal * p / 100).round();
      if (nAcCible > 0) {
        nb = math.max(
            1,
            (nAcCible * puissanceModuleWc / (champ.puissanceAcW * ratioDcAcMax))
                .ceil());
      }
    }

    int npAc = 0;
    int modulesAc = 0;
    final int npMaxEntree =
        math.max(1, (champ.courantMaxMppt / impModule).floor());
    // Part imposée : si elle dépasse de 5 % au plus ce que les onduleurs
    // acceptent, l'excédent passe en DC au lieu d'ajouter un onduleur.
    if (!auto && tensionOk) {
      final int capacite = nsMax * npMaxEntree * mpptTotal * nb;
      if (nAcCible > capacite && nAcCible <= capacite * 1.05) {
        nAcCible = capacite;
      }
    }
    if (nAcCible > 0) {
      // Choisit le nombre en série (dans la plage permise) qui dépasse le
      // moins la cible ; à égalité, le plus grand (moins de strings).
      if (tensionOk) {
        int meilleur = ns;
        int ecartMin = ns * (nAcCible / ns).ceil() - nAcCible;
        bool tient(int k) =>
            (nAcCible / k).ceil() <= npMaxEntree * mpptTotal * nb;
        for (int k = nsMax; k >= nsMin && k >= 1; k--) {
          final int e = k * (nAcCible / k).ceil() - nAcCible;
          // D'abord respecter le courant d'entrée, puis le moins de modules
          if ((tient(k) && !tient(meilleur)) ||
              (tient(k) == tient(meilleur) && e < ecartMin)) {
            ecartMin = e;
            meilleur = k;
          }
        }
        ns = meilleur;
      }
      npAc = (nAcCible / ns).ceil();
      // Limite de courant : np par MPPT × Imp ≤ courant max d'une entrée
      final int npMaxParMppt =
          math.max(1, (champ.courantMaxMppt / impModule).floor());
      // Ajoute des onduleurs de champ si le courant dépasse (mode manuel)
      if (auto) {
        final int npMax = npMaxParMppt * mpptTotal;
        if (npAc > npMax) npAc = npMax;
      } else {
        while ((npAc / (nb * mpptTotal)).ceil() > npMaxParMppt && nb < 50) {
          nb++;
        }
      }
      modulesAc = ns * npAc;
    }
    final int modulesDc = math.max(0, nTotal - modulesAc);

    final double pAcWc = modulesAc * puissanceModuleWc;
    final double pDcWc = modulesDc * puissanceModuleWc;
    final double pOnduleursChamp = champ.puissanceAcW * nb;
    final double partReelle = (modulesAc + modulesDc) > 0
        ? 100.0 * modulesAc / (modulesAc + modulesDc)
        : 0.0;

    // 4. Contrôles côté onduleur de champ
    final double courantParMppt =
        npAc == 0 ? 0.0 : (npAc / (nb * mpptTotal)).ceil() * impModule;
    final bool courantOk = courantParMppt <= champ.courantMaxMppt + 1e-9;
    if (!courantOk) {
      alertes.add(
          'Courant DC par entrée MPPT trop élevé (${courantParMppt.toStringAsFixed(1)} A '
          'pour ${champ.courantMaxMppt.toStringAsFixed(1)} A max).');
    }
    final double ratioDcAc =
        pOnduleursChamp > 0 ? pAcWc / pOnduleursChamp : 0.0;
    final bool ratioDcAcOk = ratioDcAc <= ratioDcAcMax + 1e-9;
    if (!ratioDcAcOk) {
      alertes.add(
          'Surdimensionnement DC/AC de ${ratioDcAc.toStringAsFixed(2)} sur '
          'l\'onduleur de champ (max conseillé ${ratioDcAcMax.toStringAsFixed(2)}).');
    }

    // 5. Rapport onduleur de champ / onduleur-chargeur
    final double ratioMulti =
        puissanceMultiW > 0 ? pOnduleursChamp / puissanceMultiW : 0.0;
    final bool ratioMultiOk = ratioMulti <= ratioMaxChampSurMulti + 1e-9;
    if (!ratioMultiOk) {
      alertes.add(
          'Onduleur de champ (${(pOnduleursChamp / 1000).toStringAsFixed(1)} kW) '
          'trop puissant face à l\'onduleur-chargeur '
          '(${(puissanceMultiW / 1000).toStringAsFixed(1)} kW) : rapport '
          '${ratioMulti.toStringAsFixed(2)} pour ${ratioMaxChampSurMulti.toStringAsFixed(2)} '
          'conseillé. Vérifiez la limite donnée par le constructeur.');
    }

    // 6. Surplus de midi absorbable par la batterie
    final double pChargeJourMoy = energieJourWh / heuresSoleil;
    final double pPicAc = math.min(pOnduleursChamp, pAcWc * performanceRatio);
    final double surplusPic = math.max(0.0, pPicAc - pChargeJourMoy);
    final double pDcPic = pDcWc * performanceRatio;
    final double chargeurDcMax = courantChargeurTotalA * tensionBus;
    final double batterieRestanteDc =
        math.max(0.0, puissanceMaxChargeBatterieW - pDcPic);
    final double absorptionAc =
        math.min(chargeurDcMax, batterieRestanteDc) / rendementChargeur;
    final bool surplusOk = surplusPic <= absorptionAc + 1e-9;
    final double ecretage = (!surplusOk && surplusPic > 0)
        ? 100.0 * (1 - absorptionAc / surplusPic)
        : 0.0;
    if (!surplusOk) {
      alertes.add(
          'Le surplus de midi (${(surplusPic / 1000).toStringAsFixed(1)} kW) dépasse '
          'ce que le chargeur / la batterie peuvent absorber '
          '(${(absorptionAc / 1000).toStringAsFixed(1)} kW) : environ '
          '${ecretage.toStringAsFixed(0)} % de la pointe sera écrêtée '
          '(décalage de fréquence). Ajoutez un chargeur ou de la batterie.');
    }

    // 7. Bilan d'énergie journalier
    final double eAc = pAcWc * pshDefavorable * performanceRatio;
    final double eDc = pDcWc * pshDefavorable * performanceRatio;
    final double eDirecte = math.min(eAc, energieJourWh);
    final double eStockable = (eAc - eDirecte) * rendementChargeur + eDc * 0.97;
    const double rendementBatterie = 0.95;
    final double nuitAStocker = energieNuitWh / rendementBatterie;
    final bool bilanOk = eStockable >= nuitAStocker;
    if (!bilanOk) {
      alertes.add('Énergie disponible pour charger la batterie '
          '(${(eStockable / 1000).toStringAsFixed(1)} kWh/j) inférieure au besoin '
          'de nuit (${(nuitAStocker / 1000).toStringAsFixed(1)} kWh/j) : '
          'augmentez le champ PV.');
    }

    return CouplageAcResult(
      partAuto: auto,
      partAcPct: partReelle,
      modulesTotalCible: nTotal,
      modulesAc: modulesAc,
      modulesDcCible: modulesDc,
      puissanceAcWc: pAcWc,
      puissanceDcCibleWc: pDcWc,
      nbOnduleursChamp: modulesAc > 0 ? nb : 0,
      nsAc: modulesAc > 0 ? ns : 0,
      npAc: npAc,
      nsMin: nsMin,
      nsMax: nsMax,
      vocStringFroid: vocFroid * ns,
      vmpStringChaud: vmpChaud * ns,
      courantParMppt: courantParMppt,
      iscChampAc: npAc * iscModule,
      puissanceOnduleursChampW: modulesAc > 0 ? pOnduleursChamp : 0.0,
      ratioDcAc: ratioDcAc,
      ratioChampSurMulti: ratioMulti,
      surplusPicW: surplusPic,
      absorptionMaxW: absorptionAc,
      ecretagePct: ecretage,
      energieAcJourWh: eAc,
      energieDirecteJourWh: eDirecte,
      energieStockableWh: eStockable,
      energieNuitAStockerWh: nuitAStocker,
      tensionOk: tensionOk,
      courantOk: courantOk,
      ratioDcAcOk: ratioDcAcOk,
      ratioMultiOk: ratioMultiOk,
      surplusOk: surplusOk,
      bilanNuitOk: bilanOk,
      alertes: alertes,
    );
  }
}

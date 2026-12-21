// lib/core/calculs/simulation_engine.dart
//
// Simulation horaire d'un système solaire (autonome / hybride réseau /
// hybride groupe). Pas de temps = 1 heure, donc W == Wh sur un pas.
// Durée libre : 30 jours (un mois), 365 jours, 10 ans, etc.
//
// Utilise BatteryParams (battery_calculator.dart) comme source unique des
// paramètres de batterie (DoD, rendement, kT, C-rates, durée de vie).
//
// ⚠️ Fichier non compilé ni testé ici : à tester dans votre projet.

import 'dart:math';
import 'battery_calculator.dart';

enum ModeSysteme { autonome, hybrideReseau, hybrideGroupe }

class SimConfig {
  // --- Système (issu du dimensionnement) ---
  final ModeSysteme mode;
  final String technoBatterie; // 'LiFePO4', 'AGM', ...
  final double puissancePvWc; // puissance PV installée
  final double capaciteBatterieWh; // capacité nominale installée
  final double tensionBus;
  final double puissanceOnduleurW; // puissance continue totale
  final double rendementOnduleur;
  final double courantMaxMpptA; // somme des régulateurs (0 = pas de limite)
  final double
      prChampPv; // pertes champ PV seul (câbles, température, salissure)

  // --- Charges (Wh/jour, avant croissance) ---
  final double chargeJourWh; // répartie sur 6h-18h
  final double chargeNuitWh; // répartie sur 18h-6h
  final double croissanceChargeAn; // ex: 0.03 = +3 %/an

  // --- Météo ---
  final double pshMoyen;
  final double facteurScenario; // 1.0 moyen ; pshCritique/pshMoyen = pire cas
  final List<double>? pshMensuel; // 12 valeurs (facultatif)
  final List<double>?
      pshJournalier; // série réelle, ex. NASA POWER (facultatif)

  // --- Durée ---
  final int nbJours;
  final int graine; // même graine = même météo (résultats reproductibles)
  final double degradationPvAn; // ex: 0.005 = -0,5 %/an

  // --- Réseau (mode hybrideReseau) ---
  final int reseauHeuresParJour; // 24 = toujours disponible
  final int reseauHeureDebut; // heure de début de la plage

  // --- Groupe (mode hybrideGroupe) ---
  final double groupePuissanceW;
  final double? groupeSeuilDemarrage; // fraction de capacité ; null = DoD+10 %
  final double groupeSeuilArret; // fraction de capacité
  final double chargeurMaxW; // puissance max de charge DC depuis le groupe
  final double rendementChargeur;
  final double groupeLitresParKwh;

  // --- Couplage AC (onduleur de champ sur le bus AC) ---
  // puissancePvAcWc = part du champ raccordée à l'onduleur de champ
  // (puissancePvWc = part DC passant par les régulateurs MPPT).
  final double puissancePvAcWc;
  final double puissanceOnduleurChampW; // 0 = pas de plafond
  final double rendementOnduleurChamp;
  final double chargeurAcMaxW; // puissance DC max de charge depuis le bus AC

  const SimConfig({
    required this.mode,
    required this.technoBatterie,
    required this.puissancePvWc,
    required this.capaciteBatterieWh,
    required this.tensionBus,
    required this.puissanceOnduleurW,
    required this.chargeJourWh,
    required this.chargeNuitWh,
    required this.pshMoyen,
    required this.nbJours,
    this.rendementOnduleur = 0.90,
    this.courantMaxMpptA = 0,
    this.prChampPv = 0.78,
    this.croissanceChargeAn = 0.0,
    this.facteurScenario = 1.0,
    this.pshMensuel,
    this.pshJournalier,
    this.graine = 42,
    this.degradationPvAn = 0.005,
    this.reseauHeuresParJour = 24,
    this.reseauHeureDebut = 18,
    this.groupePuissanceW = 0,
    this.groupeSeuilDemarrage,
    this.groupeSeuilArret = 0.80,
    this.chargeurMaxW = 0,
    this.rendementChargeur = 0.90,
    this.groupeLitresParKwh = 0.40,
    this.puissancePvAcWc = 0,
    this.puissanceOnduleurChampW = 0,
    this.rendementOnduleurChamp = 0.98,
    this.chargeurAcMaxW = 1e12,
  });
}

class MoisStat {
  final int index; // 0 = premier mois simulé
  double chargeWh = 0, pvWh = 0, pertePvWh = 0, nonServiWh = 0;
  double reseauWh = 0, groupeWh = 0, groupeHeures = 0;
  double socMin = 1.0, socSomme = 0;
  int nbPas = 0;
  MoisStat(this.index);
  double get socMoy => nbPas == 0 ? 0 : socSomme / nbPas;
}

class SimResult {
  final List<MoisStat> mois;
  final List<double> socJourMin; // 0..1 par jour (pour les graphiques)
  final List<double> socJourMoy;
  final double chargeTotaleWh, pvTotalWh, pertePvWh, nonServiWh;
  final double reseauWh, groupeWh, groupeHeures, carburantL;
  final double energieDechargeeWh;
  final double capaciteNominaleWh, capaciteFinaleWh;
  final int heuresCoupure, heuresTotal, joursSocMin;

  SimResult({
    required this.mois,
    required this.socJourMin,
    required this.socJourMoy,
    required this.chargeTotaleWh,
    required this.pvTotalWh,
    required this.pertePvWh,
    required this.nonServiWh,
    required this.reseauWh,
    required this.groupeWh,
    required this.groupeHeures,
    required this.carburantL,
    required this.energieDechargeeWh,
    required this.capaciteNominaleWh,
    required this.capaciteFinaleWh,
    required this.heuresCoupure,
    required this.heuresTotal,
    required this.joursSocMin,
  });

  /// % de la demande réellement servie (toutes sources)
  double get tauxServi =>
      chargeTotaleWh > 0 ? 100 * (1 - nonServiWh / chargeTotaleWh) : 100;

  /// % de la demande couverte sans réseau ni groupe
  double get tauxSolaire => chargeTotaleWh > 0
      ? 100 * (1 - (nonServiWh + reseauWh + groupeWh) / chargeTotaleWh)
      : 100;

  /// Probabilité de coupure (% des heures avec charge non servie)
  double get probabiliteCoupure =>
      heuresTotal > 0 ? 100 * heuresCoupure / heuresTotal : 0;

  /// Cycles complets équivalents de la batterie
  double get cyclesEquivalents =>
      capaciteNominaleWh > 0 ? energieDechargeeWh / capaciteNominaleWh : 0;
}

class SimulationEngine {
  static double _gauss(Random r) {
    final u1 = 1 - r.nextDouble();
    final u2 = r.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  static bool _reseauDispo(int h, SimConfig c) =>
      c.reseauHeuresParJour >= 24 ||
      ((h - c.reseauHeureDebut + 24) % 24) < c.reseauHeuresParJour;

  static SimResult lancer(SimConfig c) {
    final p = BatteryParams.pour(c.technoBatterie);
    final etaB = sqrt(p.rendement); // rendement à la charge ET à la décharge
    final etaInv = c.rendementOnduleur;
    final socMinFrac = 1 - p.dod;
    final seuilDemarrage = c.groupeSeuilDemarrage ?? (socMinFrac + 0.10);
    final rnd = Random(c.graine);

    // Profil d'irradiation sur la journée (somme = 1), soleil de 6h à 18h
    final f = List<double>.filled(24, 0);
    double somme = 0;
    for (int h = 6; h < 18; h++) {
      f[h] = sin(pi * (h + 0.5 - 6) / 12);
      somme += f[h];
    }
    for (int h = 6; h < 18; h++) {
      f[h] /= somme;
    }

    final mois = <int, MoisStat>{};
    final socJMin = <double>[];
    final socJMoy = <double>[];

    double soc = c.capaciteBatterieWh * p.kT; // départ : batterie pleine
    bool genOn = false;
    double ar = 0; // mémoire des mauvais jours (autocorrélation météo)

    double tCharge = 0, tPv = 0, tPerte = 0, tNonServi = 0;
    double tReseau = 0, tGroupe = 0, tGroupeH = 0, tDecharge = 0;
    int heuresCoupure = 0, joursSocMin = 0;
    double capEffFinale = soc;

    for (int j = 0; j < c.nbJours; j++) {
      final an = j ~/ 365;
      final facPv = pow(1 - c.degradationPvAn, an).toDouble();
      final facCharge = pow(1 + c.croissanceChargeAn, an).toDouble();
      // Perte de capacité batterie : 20 % à la fin de la durée de vie
      final facBat = max(0.6, 1 - 0.2 * ((j / 365) / p.dureeVie));
      final capEff = c.capaciteBatterieWh * p.kT * facBat;
      capEffFinale = capEff;
      if (soc > capEff) soc = capEff;

      // PSH du jour
      double psh;
      final pj = c.pshJournalier;
      if (pj != null && pj.isNotEmpty) {
        psh = pj[j % pj.length];
      } else {
        final pm = c.pshMensuel;
        final base = (pm != null && pm.length == 12)
            ? pm[min(11, ((j % 365) * 12) ~/ 365)]
            : c.pshMoyen;
        ar = 0.6 * ar + 0.8 * _gauss(rnd);
        psh = base * (1 + 0.35 * ar).clamp(0.15, 1.5).toDouble();
      }
      psh = (psh * c.facteurScenario).clamp(0.0, 7.5).toDouble();

      final m =
          mois.putIfAbsent((j * 12) ~/ 365, () => MoisStat((j * 12) ~/ 365));

      double socMinJour = 1.0, socSommeJour = 0;
      bool atteintMin = false;

      for (int h = 0; h < 24; h++) {
        final jour = h >= 6 && h < 18;
        final charge =
            (jour ? c.chargeJourWh : c.chargeNuitWh) / 12 * facCharge;

        // --- Production PV (DC), plafonnée par les régulateurs ---
        double pv = c.puissancePvWc * facPv * psh * f[h] * c.prChampPv;
        double ecretage = 0;
        if (c.courantMaxMpptA > 0) {
          final limite = c.courantMaxMpptA * c.tensionBus;
          if (pv > limite) {
            ecretage = pv - limite;
            pv = limite;
          }
        }

        // --- Charge servie (limite de l'onduleur) ---
        final servieMax = min(charge, c.puissanceOnduleurW);
        double nonServi = charge - servieMax;

        // --- Groupe : démarrage / arrêt avec hystérésis ---
        double genChargeAc = 0, genBatAc = 0;
        if (c.mode == ModeSysteme.hybrideGroupe) {
          if (!genOn && soc <= seuilDemarrage * capEff) {
            genOn = true;
          } else if (genOn && soc >= c.groupeSeuilArret * capEff) {
            genOn = false;
          }
        } else {
          genOn = false;
        }
        double servie = servieMax;
        if (genOn) {
          genChargeAc = min(c.groupePuissanceW, servie);
          servie -= genChargeAc;
        }

        // --- PV couplé AC : alimente d'abord les charges, sans batterie ---
        double pvAcDcSide = 0, pvAcSortie = 0;
        if (c.puissancePvAcWc > 0) {
          pvAcDcSide = c.puissancePvAcWc * facPv * psh * f[h] * c.prChampPv;
          pvAcSortie = pvAcDcSide * c.rendementOnduleurChamp;
          if (c.puissanceOnduleurChampW > 0 &&
              pvAcSortie > c.puissanceOnduleurChampW) {
            pvAcSortie = c.puissanceOnduleurChampW;
          }
        }
        final directAc = min(pvAcSortie, servie);
        servie -= directAc;
        final surplusAc = pvAcSortie - directAc;

        // --- Flux d'énergie ---
        double besoinDc = servie / etaInv;
        final direct = min(pv, besoinDc);
        final pvReste = pv - direct;
        besoinDc -= direct;

        final maxCharge = p.cRateCharge * capEff;
        final maxDecharge = p.cRateDecharge * capEff;
        double chargeDc = 0;

        // Surplus PV -> batterie
        final place = max(0.0, (capEff - soc) / etaB);
        final entreePv = min(pvReste, min(maxCharge, place));
        soc += entreePv * etaB;
        chargeDc += entreePv;
        final perte = (pvReste - entreePv) + ecretage;

        // Groupe -> batterie (surplus de puissance du groupe)
        if (genOn) {
          final surplusAc = c.groupePuissanceW - genChargeAc;
          final placeG = max(0.0, (capEff - soc) / etaB);
          final entreeG = max(
              0.0,
              min(min(surplusAc * c.rendementChargeur, c.chargeurMaxW),
                  min(maxCharge - chargeDc, placeG)));
          soc += entreeG * etaB;
          genBatAc = entreeG / c.rendementChargeur;
        }

        // Surplus du champ AC -> batterie (via le chargeur de l'onduleur-chargeur)
        double ecretageAc = 0;
        if (surplusAc > 0) {
          final placeA = max(0.0, (capEff - soc) / etaB);
          final entreeA = max(
              0.0,
              min(min(surplusAc * c.rendementChargeur, c.chargeurAcMaxW),
                  min(maxCharge - chargeDc, placeA)));
          soc += entreeA * etaB;
          chargeDc += entreeA;
          ecretageAc = surplusAc - entreeA / c.rendementChargeur;
        }

        // Batterie -> charge
        final dispo = max(0.0, soc - socMinFrac * capEff);
        final sortie = min(besoinDc, min(maxDecharge, dispo * etaB));
        soc -= sortie / etaB;
        tDecharge += sortie / etaB;
        besoinDc -= sortie;

        // Reste à couvrir : réseau, sinon coupure
        double reseau = 0;
        if (besoinDc > 1e-9) {
          final besoinAc = besoinDc * etaInv;
          if (c.mode == ModeSysteme.hybrideReseau && _reseauDispo(h, c)) {
            reseau = besoinAc;
          } else {
            nonServi += besoinAc;
          }
        }

        // --- Statistiques ---
        final socFrac = capEff > 0 ? soc / capEff : 0.0;
        if (socFrac <= socMinFrac + 0.005) atteintMin = true;
        socMinJour = min(socMinJour, socFrac);
        socSommeJour += socFrac;
        final genWh = genChargeAc + genBatAc;
        if (nonServi > 1e-6) heuresCoupure++;

        m.chargeWh += charge;
        m.pvWh += pv + ecretage + pvAcDcSide;
        m.pertePvWh += perte + ecretageAc;
        m.nonServiWh += nonServi;
        m.reseauWh += reseau;
        m.groupeWh += genWh;
        if (genOn) m.groupeHeures += 1;
        m.socMin = min(m.socMin, socFrac);
        m.socSomme += socFrac;
        m.nbPas++;

        tCharge += charge;
        tPv += pv + ecretage + pvAcDcSide;
        tPerte += perte + ecretageAc;
        tNonServi += nonServi;
        tReseau += reseau;
        tGroupe += genWh;
        if (genOn) tGroupeH += 1;
      }

      if (atteintMin) joursSocMin++;
      socJMin.add(socMinJour);
      socJMoy.add(socSommeJour / 24);
    }

    final liste = mois.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return SimResult(
      mois: liste,
      socJourMin: socJMin,
      socJourMoy: socJMoy,
      chargeTotaleWh: tCharge,
      pvTotalWh: tPv,
      pertePvWh: tPerte,
      nonServiWh: tNonServi,
      reseauWh: tReseau,
      groupeWh: tGroupe,
      groupeHeures: tGroupeH,
      carburantL: tGroupe / 1000 * c.groupeLitresParKwh,
      energieDechargeeWh: tDecharge,
      capaciteNominaleWh: c.capaciteBatterieWh,
      capaciteFinaleWh: capEffFinale,
      heuresCoupure: heuresCoupure,
      heuresTotal: c.nbJours * 24,
      joursSocMin: joursSocMin,
    );
  }
}

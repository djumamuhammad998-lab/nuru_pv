import 'dart:math' as math;
import '../calculs/cable_protection_calc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Résumé d'une simulation (un bloc par scénario)
class SimulationRapport {
  final String scenario;
  final String mode;
  final int jours;
  final double tauxServi;
  final double tauxSolaire;
  final double probabiliteCoupure;
  final int heuresCoupure;
  final int joursBatterieMin;
  final double nonServiKwh;
  final double pertePvKwh;
  final double cycles;
  final double capaciteFinalePct;
  final double reseauKwh;
  final double groupeHeures;
  final double carburantL;

  const SimulationRapport({
    required this.scenario,
    required this.mode,
    required this.jours,
    required this.tauxServi,
    required this.tauxSolaire,
    required this.probabiliteCoupure,
    required this.heuresCoupure,
    required this.joursBatterieMin,
    required this.nonServiKwh,
    required this.pertePvKwh,
    required this.cycles,
    required this.capaciteFinalePct,
    required this.reseauKwh,
    required this.groupeHeures,
    required this.carburantL,
  });
}

/// Une ligne d'accessoire (matériel de raccordement) du rapport
class AccessoireRapport {
  final String designation;
  final double quantite;
  final String unite;
  final String note;
  final bool dansCatalogue;
  final double prixUnitaire;
  final double cout;

  const AccessoireRapport({
    required this.designation,
    required this.quantite,
    required this.unite,
    required this.note,
    required this.dansCatalogue,
    required this.prixUnitaire,
    required this.cout,
  });
}

/// Une alerte / optimisation de la page Résultats
class AlerteRapport {
  final String titre;
  final String description;
  final String niveau; // 'critical' | 'warning' | 'info'
  final String action;

  const AlerteRapport({
    required this.titre,
    required this.description,
    required this.niveau,
    this.action = '',
  });
}

/// Une ligne des « Contrôles de cohérence »
class ControleRapport {
  final String libelle;
  final bool ok;
  final String etat; // 'OK' | 'ALERTE' | 'ERREUR'

  const ControleRapport({
    required this.libelle,
    required this.ok,
    required this.etat,
  });
}

class RapportData {
  // Identité du projet
  final String nomProjet;
  final String ville;
  final String typeSysteme;
  final String secours;

  // Module PV
  final String moduleNom;
  final double modulePuissance;
  final double moduleVoc;
  final double moduleVmp;
  final double moduleIsc;
  final double moduleImp;
  final double moduleLongueur;
  final double moduleSurface;
  final double moduleCoefTempVoc;
  final double moduleCoefTempVmp;
  final double moduleNoct;
  final int nombreModules;
  final int modulesEnSerie;
  final int stringsEnParallele;
  final double puissancePvInstallee;
  final double puissancePvNecessaire;
  final double tensionVocFroid;
  final double tensionVmpChaud;
  final double courantCourtCircuitChamp;

  // Régulateur
  final String regulateurNom;
  final double regulateurCourant;
  final double regulateurTensionMax;
  final int nombreMpptNecessaires;
  final bool sansRegulateur;
  final List<List<String>> lignesCouplageAc;
  final double budgetOnduleurChamp;

  // Détails MPPT et alertes
  final double mpptCourantTotal;
  final double mpptCourantParMppt;
  final int mpptStringsMaxParMppt;
  final String? alerteRegulateur;
  final String? alerteTensionBus;

  // Batterie
  final String batterieNom;
  final String batterieTechno;
  final double batterieTensionUnitaire;
  final double batterieCapaciteUnitaire;
  final int batterieUnitesEnSerie;
  final int batterieBranchesParallele;
  final int batterieTotalUnites;
  final double batterieCapaciteInstalleeAh;
  final double batterieCapaciteInstalleeWh;
  final double batterieAutonomieReelleJours;
  final double batterieDodUtilise;
  final double batterieRendementUtilise;
  final double batterieKTUtilise;
  final double batterieRegimeChargeReel;
  final double batterieRegimeChargeMax;
  final double batterieRegimeDechargeReel;
  final double batterieRegimeDechargeMax;
  final double batterieTensionChargeMaxBanc;
  final double batterieCoutKwhRestitue;
  final double batterieDureeVieIndicative;

  // Onduleur
  final String onduleurNom;
  final double onduleurTension;
  final double onduleurPuissanceUnitaire;
  final double onduleurPuissanceSurcharge;
  final double onduleurRendement;
  final double onduleurCourantChargeurMax;
  final int onduleurNombreNecessaires;
  final double onduleurPuissanceContinueTotale;
  final double onduleurTensionMiniBanc;
  final double onduleurCourantDcMaxParOnduleur;

  // Énergie
  final double energieJour;
  final double energieNuit;
  final double energieBase;
  final double energieDimensionnement;
  final double puissanceInstallee;
  final double puissanceSimultanee;
  final double maxStartSurge;
  final double puissancePourOnduleur;
  final double partConsommationNuit;

  // Site
  final double pshDefavorable;
  final double pshMoyen;
  final double performanceRatio;
  final double tempMax;
  final double tempMin;

  // Câbles
  final double cablePvSection;
  final double cablePvSectionMin;
  final double cableBatterieSection;
  final double cableBatterieSectionMin;
  final double cableAcSection;
  final double cableAcSectionMin;

  // Protections
  final double fusibleDc;
  final double disjoncteurAc;

  // Implantation
  final double surfaceTotale;
  final double surfaceAuSol;

  // Production
  final double productionJournaliere;
  final double tauxCouverture;
  final double productionAnnuelle;
  final double productibleSpecifique;

  // Groupe électrogène
  final bool groupeApplicable;
  final double groupeCourantChargeBatterie;
  final double groupePuissanceChargeBatterie;
  final double groupePuissanceGenMini1;
  final double groupePuissanceGenMini2;
  final double groupePuissanceMinimale;
  final double groupeChargeMinimaleConseillee;
  final double groupePuissanceConseillee;

  // Réseau
  final bool reseauApplicable;

  // Budget
  final bool budgetDisponible;
  final double budgetModules;
  final double budgetBatteries;
  final double budgetRegulateurs;
  final double budgetOnduleurs;
  final double budgetSousTotal;
  final double budgetCables;
  final double budgetInstallation;
  final double budgetTotal;
  final double budgetParWc;

  // Statut global des contrôles (facultatif : ligne omise si null)
  final bool? statutGlobalOk;
  final List<SimulationRapport> simulations;

  // ============================================================
  // NOUVEAUX CHAMPS (tous facultatifs : l'ancien appel reste valide)
  // ============================================================

  // Site complet (table des villes)
  final String province;
  final num latitude;
  final num longitude;
  final num altitude;
  final num pshStandard;
  final num pshCritique;
  final num tempAmbMoy;
  final String fiabilite;
  final num tensionBus;
  final num autonomieCible;

  // Besoins
  final num puissanceContinueOnduleurRequise;
  final num puissanceApparente;

  // Module / champ PV
  final num moduleCoefTempPmax;
  final num nombreModulesAvantArrondi;
  final num modulesSerieMax;
  final num modulesSerieMin;
  final num surfaceModules;

  // Batterie (détail du calcul)
  final num batterieCapaciteNecessaireWh;
  final num batterieCapaciteNecessaireAh;
  final num batterieTensionReelleBanc;
  final num batterieCourantChargeMaxPv;
  final num batterieRatioCapaciteCourant;
  final num batterieBranchesRegimeCharge;
  final num batterieEnergieUtileWh;
  final num batterieConsommationNuitWh;
  final num batterieTensionChargeMaxPar12V;

  // Régulateur
  final num regulateurTensionMini;

  // Câbles : hypothèses et chutes de tension
  final num longueurPv;
  final num longueurBatterie;
  final num longueurAc;
  final num chuteTensionPv;
  final num chuteTensionBatterie;
  final num chuteTensionAc;
  final num courantAcSortie;

  // Listes détaillées
  final List<AccessoireRapport> accessoires;
  final List<AlerteRapport> alertes;
  final List<ControleRapport> controles;
  final List<Map<String, dynamic>> tableauSeries;

  // Solution optimisée / texte IA
  final double? onduleurPuissanceOptimisee;
  final String? explicationIA;
  final String clientNom, clientContact, installateurNom, installateurContact;
  final String cableBatterieLibelle; // ex. « 4 × 185 mm² »
  final bool acTriphase;

  RapportData({
    required this.nomProjet,
    required this.ville,
    required this.typeSysteme,
    required this.secours,
    required this.moduleNom,
    required this.modulePuissance,
    required this.moduleVoc,
    required this.moduleVmp,
    required this.moduleIsc,
    required this.moduleImp,
    required this.moduleLongueur,
    required this.moduleSurface,
    required this.moduleCoefTempVoc,
    required this.moduleCoefTempVmp,
    required this.moduleNoct,
    required this.nombreModules,
    required this.modulesEnSerie,
    required this.stringsEnParallele,
    required this.puissancePvInstallee,
    required this.puissancePvNecessaire,
    required this.tensionVocFroid,
    required this.tensionVmpChaud,
    required this.courantCourtCircuitChamp,
    required this.regulateurNom,
    required this.regulateurCourant,
    required this.regulateurTensionMax,
    required this.nombreMpptNecessaires,
    this.sansRegulateur = false,
    this.lignesCouplageAc = const [],
    this.budgetOnduleurChamp = 0,
    required this.mpptCourantTotal,
    required this.mpptCourantParMppt,
    required this.mpptStringsMaxParMppt,
    this.alerteRegulateur,
    this.alerteTensionBus,
    required this.batterieNom,
    required this.batterieTechno,
    required this.batterieTensionUnitaire,
    required this.batterieCapaciteUnitaire,
    required this.batterieUnitesEnSerie,
    required this.batterieBranchesParallele,
    required this.batterieTotalUnites,
    required this.batterieCapaciteInstalleeAh,
    required this.batterieCapaciteInstalleeWh,
    required this.batterieAutonomieReelleJours,
    required this.batterieDodUtilise,
    required this.batterieRendementUtilise,
    required this.batterieKTUtilise,
    required this.batterieRegimeChargeReel,
    required this.batterieRegimeChargeMax,
    required this.batterieRegimeDechargeReel,
    required this.batterieRegimeDechargeMax,
    required this.batterieTensionChargeMaxBanc,
    required this.batterieCoutKwhRestitue,
    required this.batterieDureeVieIndicative,
    required this.onduleurNom,
    required this.onduleurTension,
    required this.onduleurPuissanceUnitaire,
    required this.onduleurPuissanceSurcharge,
    required this.onduleurRendement,
    required this.onduleurCourantChargeurMax,
    required this.onduleurNombreNecessaires,
    required this.onduleurPuissanceContinueTotale,
    required this.onduleurTensionMiniBanc,
    required this.onduleurCourantDcMaxParOnduleur,
    required this.energieJour,
    required this.energieNuit,
    required this.energieBase,
    required this.energieDimensionnement,
    required this.puissanceInstallee,
    required this.puissanceSimultanee,
    required this.maxStartSurge,
    required this.puissancePourOnduleur,
    required this.partConsommationNuit,
    required this.pshDefavorable,
    required this.pshMoyen,
    required this.performanceRatio,
    required this.tempMax,
    required this.tempMin,
    required this.cablePvSection,
    required this.cablePvSectionMin,
    required this.cableBatterieSection,
    required this.cableBatterieSectionMin,
    required this.cableAcSection,
    required this.cableAcSectionMin,
    required this.fusibleDc,
    required this.disjoncteurAc,
    required this.surfaceTotale,
    required this.surfaceAuSol,
    required this.productionJournaliere,
    required this.tauxCouverture,
    required this.productionAnnuelle,
    required this.productibleSpecifique,
    required this.groupeApplicable,
    required this.groupeCourantChargeBatterie,
    required this.groupePuissanceChargeBatterie,
    required this.groupePuissanceGenMini1,
    required this.groupePuissanceGenMini2,
    required this.groupePuissanceMinimale,
    required this.groupeChargeMinimaleConseillee,
    required this.groupePuissanceConseillee,
    required this.reseauApplicable,
    required this.budgetDisponible,
    required this.budgetModules,
    required this.budgetBatteries,
    required this.budgetRegulateurs,
    required this.budgetOnduleurs,
    required this.budgetSousTotal,
    required this.budgetCables,
    required this.budgetInstallation,
    required this.budgetTotal,
    required this.budgetParWc,
    this.statutGlobalOk,
    this.simulations = const [],
    // --- nouveaux champs facultatifs ---
    this.province = '',
    this.latitude = 0,
    this.longitude = 0,
    this.altitude = 0,
    this.pshStandard = 0,
    this.pshCritique = 0,
    this.tempAmbMoy = 0,
    this.fiabilite = '',
    this.tensionBus = 0,
    this.autonomieCible = 0,
    this.puissanceContinueOnduleurRequise = 0,
    this.puissanceApparente = 0,
    this.moduleCoefTempPmax = 0,
    this.nombreModulesAvantArrondi = 0,
    this.modulesSerieMax = 0,
    this.modulesSerieMin = 0,
    this.surfaceModules = 0,
    this.batterieCapaciteNecessaireWh = 0,
    this.batterieCapaciteNecessaireAh = 0,
    this.batterieTensionReelleBanc = 0,
    this.batterieCourantChargeMaxPv = 0,
    this.batterieRatioCapaciteCourant = 0,
    this.batterieBranchesRegimeCharge = 0,
    this.batterieEnergieUtileWh = 0,
    this.batterieConsommationNuitWh = 0,
    this.batterieTensionChargeMaxPar12V = 0,
    this.regulateurTensionMini = 0,
    this.longueurPv = 0,
    this.longueurBatterie = 0,
    this.longueurAc = 0,
    this.chuteTensionPv = 0,
    this.chuteTensionBatterie = 0,
    this.chuteTensionAc = 0,
    this.courantAcSortie = 0,
    this.accessoires = const [],
    this.alertes = const [],
    this.controles = const [],
    this.tableauSeries = const [],
    this.onduleurPuissanceOptimisee,
    this.explicationIA,
    this.clientNom = '',
    this.clientContact = '',
    this.installateurNom = '',
    this.installateurContact = '',
    this.cableBatterieLibelle = '',
    this.acTriphase = false,
  });
}

class PdfService {
  // ============================================================
  // ENCODAGE : la police Helvetica du PDF ne gère que le Latin-1.
  // Les tirets typographiques (– —), guillemets courbes, ≥, etc.
  // s'affichaient en carrés. Tout texte passe par _propre().
  // ============================================================
  static const Map<String, String> _remplacements = {
    '\u2013': '-',
    '\u2014': '-',
    '\u2011': '-',
    '\u2212': '-',
    '\u2018': "'",
    '\u2019': "'",
    '\u201A': ',',
    '\u201C': '"',
    '\u201D': '"',
    '\u201E': '"',
    '\u2026': '...',
    '\u2022': '-',
    '\u2192': '->',
    '\u2194': '<->',
    '\u2265': '>=',
    '\u2264': '<=',
    '\u2248': '~',
    '\u20AC': 'EUR',
    '\u0153': 'oe',
    '\u0152': 'OE',
    '\u03B3': 'gamma',
    '\u03B2': 'beta',
    '\u03B7': 'eta',
    '\u03C6': 'phi',
    '\u202F': ' ',
    '\u2009': ' ',
    '\u200A': ' ',
  };

  static String _propre(String texte) {
    var r = texte;
    for (final e in _remplacements.entries) {
      r = r.replaceAll(e.key, e.value);
    }
    final sb = StringBuffer();
    for (final c in r.runes) {
      final ok =
          c == 0x0A || (c >= 0x20 && c <= 0x7E) || (c >= 0xA0 && c <= 0xFF);
      sb.write(ok ? String.fromCharCode(c) : '?');
    }
    return sb.toString();
  }

  static String _dateFr(DateTime d) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d2(d.day)}/${d2(d.month)}/${d.year} ${d2(d.hour)}:${d2(d.minute)}';
  }

  static String _duree(int jours) => jours >= 365
      ? '${(jours / 365).toStringAsFixed(jours % 365 == 0 ? 0 : 1)} an(s)'
      : '$jours jours';

  /// Section de câble : "4 mm²" au lieu de "4.0 mm²"
  static String _sec(num v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  // ---------- Schéma unifilaire de principe ----------
  /// Chaîne horizontale : blocs (indices pairs) reliés par des liaisons.
  static pw.Widget _chaine(String titre, List<String> e, pw.Font font) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(_propre(titre), style: pw.TextStyle(font: font, fontSize: 8)),
          pw.SizedBox(height: 2),
          pw.Row(children: [
            for (int i = 0; i < e.length; i++)
              pw.Expanded(
                flex: i.isEven ? 4 : 3,
                child: i.isEven
                    ? pw.Container(
                        height: 40,
                        alignment: pw.Alignment.center,
                        padding: const pw.EdgeInsets.all(3),
                        decoration:
                            pw.BoxDecoration(border: pw.Border.all(width: 1)),
                        child: pw.Text(_propre(e[i]),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: font, fontSize: 7.5)))
                    : pw.Column(children: [
                        pw.Text(_propre(e[i]),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: font, fontSize: 6.5)),
                        pw.Container(height: 1, color: PdfColors.black),
                      ]),
              ),
          ]),
        ],
      ),
    );
  }

  static Future<void> genererRapport(RapportData data) async {
    final double iBat = data.onduleurCourantDcMaxParOnduleur;
    final double calibreBat =
        CableProtectionCalculator.calibreNormalise(iBat * 1.25);
    final double calibreBranche = CableProtectionCalculator.calibreNormalise(
        iBat *
            math.max(1, data.onduleurNombreNecessaires) /
            math.max(1, data.batterieBranchesParallele) *
            1.25);
    final double sectionPe = data.cableAcSection <= 16
        ? data.cableAcSection
        : (data.cableAcSection <= 35 ? 16.0 : data.cableAcSection / 2);
    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();

    final nomProjet = _propre(data.nomProjet.trim().isEmpty
        ? 'Projet sans nom'
        : data.nomProjet.trim());
    final ville = _propre(
        data.ville.trim().isEmpty ? 'Non renseigné' : data.ville.trim());
    final maintenant = DateTime.now();

    final pdf = pw.Document(
      title: 'NURU PV - Rapport de dimensionnement - $nomProjet',
      author: 'NURU PV',
    );

    String f(num v, [int d = 0]) => v.toStringAsFixed(d);

    pw.TextStyle styleNormal() => pw.TextStyle(font: font, fontSize: 9);
    pw.TextStyle styleBold() => pw.TextStyle(
        font: fontBold, fontSize: 9, fontWeight: pw.FontWeight.bold);
    pw.TextStyle styleSubtitle() => pw.TextStyle(
        font: fontBold,
        fontSize: 11,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.blue800);
    pw.TextStyle styleGreen() => pw.TextStyle(
        font: fontBold,
        fontSize: 11,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.green800);

    // ---------- Ligne standard ----------
    pw.Widget row(String label, String value,
        {bool bold = false, PdfColor? color, bool wide = false}) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: wide ? 2 : 3,
              child: pw.Text(_propre(label),
                  style: bold ? styleBold() : styleNormal()),
            ),
            pw.Expanded(
              flex: wide ? 3 : 2,
              child: pw.Text(
                _propre(value),
                style: (bold ? styleBold() : styleNormal()).copyWith(
                  color: color ?? PdfColors.black,
                ),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }

    // ---------- Ligne avec commentaire vert ----------
    pw.Widget rowWithComment(String label, String value, String comment) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 3,
              child: pw.Text(_propre(label), style: styleNormal()),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    _propre(value),
                    style: styleNormal(),
                    textAlign: pw.TextAlign.right,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    _propre(comment),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 8,
                      color: PdfColors.green700,
                      fontStyle: pw.FontStyle.italic,
                    ),
                    textAlign: pw.TextAlign.right,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // ---------- Ligne de tableau (plusieurs colonnes) ----------
    pw.Widget ligneTab(List<String> cells, List<int> flex,
        {bool entete = false, PdfColor? fond, PdfColor? couleur}) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        decoration: pw.BoxDecoration(
          color: entete ? PdfColors.blue900 : fond,
          border: const pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < cells.length; i++)
              pw.Expanded(
                flex: flex[i],
                child: pw.Text(
                  _propre(cells[i]),
                  textAlign: i == 0 ? pw.TextAlign.left : pw.TextAlign.right,
                  style: entete
                      ? pw.TextStyle(
                          font: fontBold, fontSize: 8, color: PdfColors.white)
                      : pw.TextStyle(
                          font: font,
                          fontSize: 8.5,
                          color: couleur ?? PdfColors.black),
                ),
              ),
          ],
        ),
      );
    }

    // ---------- Encadré d'alerte (3 niveaux) ----------
    pw.Widget alertBox(String title, String message,
        {String niveau = 'warning'}) {
      final PdfColor fond = niveau == 'critical'
          ? PdfColors.red50
          : (niveau == 'info' ? PdfColors.blue50 : PdfColors.orange50);
      final PdfColor bord = niveau == 'critical'
          ? PdfColors.red300
          : (niveau == 'info' ? PdfColors.blue300 : PdfColors.orange300);
      final PdfColor t1 = niveau == 'critical'
          ? PdfColors.red900
          : (niveau == 'info' ? PdfColors.blue900 : PdfColors.orange900);
      final PdfColor t2 = niveau == 'critical'
          ? PdfColors.red800
          : (niveau == 'info' ? PdfColors.blue800 : PdfColors.orange800);
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(8),
        margin: const pw.EdgeInsets.only(bottom: 6),
        decoration: pw.BoxDecoration(
          color: fond,
          border: pw.Border.all(color: bord, width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(_propre(title),
                style: pw.TextStyle(font: fontBold, fontSize: 10, color: t1)),
            pw.SizedBox(height: 3),
            pw.Text(_propre(message),
                style: pw.TextStyle(font: font, fontSize: 8, color: t2)),
          ],
        ),
      );
    }

    pw.Widget sectionTitle(String title) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        decoration: const pw.BoxDecoration(
          color: PdfColors.blue50,
          border: pw.Border(
              left: pw.BorderSide(color: PdfColors.blue900, width: 3)),
        ),
        child: pw.Text(_propre(title), style: styleSubtitle()),
      );
    }

    pw.Widget sectionTitleGreen(String title) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        decoration: const pw.BoxDecoration(
          color: PdfColors.green50,
          border: pw.Border(
              left: pw.BorderSide(color: PdfColors.green800, width: 3)),
        ),
        child: pw.Text(_propre(title), style: styleGreen()),
      );
    }

    pw.Widget sousTitre(String texte) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 6, bottom: 2),
        child: pw.Text(_propre(texte),
            style: pw.TextStyle(
                font: fontBold, fontSize: 9, color: PdfColors.blue900)),
      );
    }

    final String regimeC = 'C';

    // Valeurs dérivées (calculées ici, aucune donnée supplémentaire requise)
    final double facteurFroid =
        1 + data.moduleCoefTempVoc.abs() / 100 * (25 - data.tempMin);
    final double facteurChaud =
        1 - data.moduleCoefTempVmp.abs() / 100 * (65 - 25);
    final double vocStringFroid = data.tensionVocFroid * data.modulesEnSerie;
    final double vmpStringChaud = data.tensionVmpChaud * data.modulesEnSerie;
    final bool accessoiresChiffres =
        data.accessoires.any((a) => a.prixUnitaire > 0);
    final double surfaceModules =
        data.surfaceModules > 0 ? data.surfaceModules.toDouble() : 0;
    final bool aAlertes = data.alertes.isNotEmpty;
    final alertesPrioritaires =
        data.alertes.where((a) => a.niveau != 'info').toList();
    final alertesInfo = data.alertes.where((a) => a.niveau == 'info').toList();
    final bool texteIA =
        data.explicationIA != null && data.explicationIA!.trim().isNotEmpty;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(25),
        footer: (pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 6),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('NURU PV - $nomProjet',
                  style: pw.TextStyle(
                      font: font, fontSize: 8, color: PdfColors.grey700)),
              pw.Text('Page ${ctx.pageNumber} / ${ctx.pagesCount}',
                  style: pw.TextStyle(
                      font: font, fontSize: 8, color: PdfColors.grey700)),
            ],
          ),
        ),
        build: (pw.Context context) {
          return [
            // ==================== EN-TÊTE ====================
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue900,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('NURU PV - Rapport de Dimensionnement',
                      style: pw.TextStyle(
                          font: fontBold,
                          color: PdfColors.white,
                          fontSize: 14)),
                  pw.Text(_dateFr(maintenant),
                      style: pw.TextStyle(
                          font: font, color: PdfColors.white, fontSize: 9)),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            if (data.clientNom.isNotEmpty || data.clientContact.isNotEmpty)
              pw.Text(
                  _propre('Client : ${data.clientNom}  ${data.clientContact}'),
                  style: pw.TextStyle(font: font, fontSize: 9)),
            if (data.installateurNom.isNotEmpty ||
                data.installateurContact.isNotEmpty)
              pw.Text(
                  _propre(
                      'Installateur : ${data.installateurNom}  ${data.installateurContact}'),
                  style: pw.TextStyle(font: font, fontSize: 9)),
            pw.Text('PROJET : $nomProjet',
                style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold)),
            pw.Text(
                data.province.trim().isEmpty
                    ? 'Site : $ville'
                    : _propre('Site : $ville (${data.province.trim()})'),
                style: styleNormal()),
            pw.Text(
                _propre(
                    'Type de système : ${data.typeSysteme} - Secours : ${data.secours}'),
                style: styleNormal()),
            pw.Divider(),

            // ==================== SYNTHÈSE ====================
            sectionTitle('SYNTHÈSE - NOMENCLATURE DE LA CENTRALE'),
            if (data.statutGlobalOk != null)
              row('Statut global des contrôles',
                  data.statutGlobalOk! ? 'OK' : 'VOIR ALERTES',
                  bold: true,
                  color: data.statutGlobalOk!
                      ? PdfColors.green800
                      : PdfColors.orange800),
            row('Type de système', data.typeSysteme),
            row('Source de secours', data.secours),
            row(
                'Champ photovoltaïque',
                data.lignesCouplageAc.isEmpty
                    ? '${data.nombreModules} × ${data.moduleNom} (${data.modulesEnSerie}S × ${data.stringsEnParallele}P)'
                    : '${data.nombreModules} × ${data.moduleNom} (détail en 5 bis)',
                wide: true),
            row(
                'Régulateur MPPT',
                data.sansRegulateur
                    ? 'Aucun (tout le champ est en AC)'
                    : '${data.nombreMpptNecessaires} × ${data.regulateurNom}',
                wide: true),
            if (data.lignesCouplageAc.isNotEmpty)
              row('Onduleur de champ', data.lignesCouplageAc.first[1],
                  wide: true),
            row('Batterie',
                '${data.batterieTotalUnites} × ${data.batterieNom} (${data.batterieUnitesEnSerie}S × ${data.batterieBranchesParallele}P)',
                wide: true),
            row('Onduleur-chargeur',
                '${data.onduleurNombreNecessaires} × ${data.onduleurNom}',
                wide: true),
            row('Câbles',
                'PV: ${_sec(data.cablePvSection)} mm² · Bat: ${data.cableBatterieLibelle.isNotEmpty ? data.cableBatterieLibelle : '${_sec(data.cableBatterieSection)} mm²'} · AC: ${_sec(data.cableAcSection)} mm²',
                wide: true),
            row('Protections',
                'Fusible DC: ${data.fusibleDc.toStringAsFixed(0)} A · Disj AC: ${data.disjoncteurAc.toStringAsFixed(0)} A',
                wide: true),
            row('Puissance PV installée',
                '${data.puissancePvInstallee.toStringAsFixed(0)} Wc'),
            row('Énergie batterie installée',
                '${(data.batterieCapaciteInstalleeWh / 1000).toStringAsFixed(2)} kWh'),
            row('Puissance onduleur (totale)',
                '${data.onduleurPuissanceContinueTotale.toStringAsFixed(0)} W'),
            row('Surface à prévoir',
                '${data.surfaceTotale.toStringAsFixed(1)} m²'),
            row('Taux de couverture',
                '${data.tauxCouverture.toStringAsFixed(0)} %',
                bold: true),
            row('Production journalière',
                '${data.productionJournaliere.toStringAsFixed(2)} kWh/j'),

            // ==================== ALERTES ET OPTIMISATIONS ====================
            if (aAlertes) ...[
              sectionTitle('ALERTES ET OPTIMISATIONS'),
              row(
                  'Bilan',
                  alertesPrioritaires.isEmpty
                      ? 'Aucune alerte'
                      : '${data.alertes.where((a) => a.niveau == 'critical').length} critique(s) - ${data.alertes.where((a) => a.niveau == 'warning').length} avertissement(s)',
                  bold: true),
              for (final a in alertesPrioritaires)
                alertBox(
                    a.titre,
                    a.action.isEmpty
                        ? a.description
                        : '${a.description}\nAction : ${a.action}',
                    niveau: a.niveau),
              if (alertesInfo.isNotEmpty) ...[
                sousTitre('Conseils complémentaires'),
                for (final a in alertesInfo)
                  alertBox(
                      a.titre,
                      a.action.isEmpty
                          ? a.description
                          : '${a.description}\nAction : ${a.action}',
                      niveau: 'info'),
              ],
            ] else if (data.alerteRegulateur != null ||
                data.alerteTensionBus != null) ...[
              sectionTitle('ALERTES TECHNIQUES ET LIMITES'),
              if (data.alerteRegulateur != null)
                alertBox('Limite technique : Régulateurs MPPT',
                    data.alerteRegulateur!),
              if (data.alerteTensionBus != null)
                alertBox('Architecture inadaptée', data.alerteTensionBus!,
                    niveau: 'critical'),
            ],

            // ==================== CONTRÔLES DE COHÉRENCE ====================
            if (data.controles.isNotEmpty) ...[
              sectionTitle('CONTRÔLES DE COHÉRENCE'),
              for (final c in data.controles)
                row(c.libelle, c.etat,
                    bold: false,
                    color: c.ok
                        ? PdfColors.green800
                        : (c.etat == 'ERREUR'
                            ? PdfColors.red800
                            : PdfColors.orange800)),
            ],

            // ==================== 1. BESOINS ====================
            sectionTitle('1. BESOINS'),
            row('Énergie journalière jour',
                '${data.energieJour.toStringAsFixed(0)} Wh/j'),
            row('Énergie journalière nuit',
                '${data.energieNuit.toStringAsFixed(0)} Wh/j'),
            row('Énergie de base E_j',
                '${data.energieBase.toStringAsFixed(0)} Wh/j'),
            row('Énergie de dimensionnement E_dim',
                '${data.energieDimensionnement.toStringAsFixed(0)} Wh/j'),
            row('Puissance installée (tout allumé)',
                '${data.puissanceInstallee.toStringAsFixed(0)} W'),
            row('Puissance simultanée',
                '${data.puissanceSimultanee.toStringAsFixed(0)} W'),
            row('Surcharge de démarrage',
                '${data.maxStartSurge.toStringAsFixed(0)} W'),
            row('Puissance de crête (simultanée + surcharge)',
                '${data.puissancePourOnduleur.toStringAsFixed(0)} W'),
            if (data.puissanceContinueOnduleurRequise > 0)
              row('Puissance continue onduleur requise (P_sim x 1,10)',
                  '${f(data.puissanceContinueOnduleurRequise)} W'),
            if (data.puissanceApparente > 0)
              row('Puissance apparente requise S = P_inst / cos phi',
                  '${f(data.puissanceApparente)} VA'),
            row('Part de consommation nocturne',
                '${data.partConsommationNuit.toStringAsFixed(0)} %'),

            // ==================== 2. SITE ====================
            sectionTitle('2. SITE ET CONDITIONS'),
            row('Site', ville),
            if (data.province.trim().isNotEmpty)
              row('Province', data.province.trim()),
            if (data.latitude != 0 || data.longitude != 0)
              row('Coordonnées / altitude',
                  '${f(data.latitude, 2)}°, ${f(data.longitude, 2)}° - ${f(data.altitude)} m'),
            row('PSH de dimensionnement (défavorable)',
                '${data.pshDefavorable.toStringAsFixed(2)} h/j'),
            row('PSH moyen annuel', '${data.pshMoyen.toStringAsFixed(2)} h/j'),
            if (data.pshStandard > 0)
              row('PSH standard', '${f(data.pshStandard, 2)} h/j'),
            if (data.pshCritique > 0)
              row('PSH critique', '${f(data.pshCritique, 2)} h/j'),
            if (data.tempAmbMoy > 0)
              row('Température ambiante moyenne',
                  '${f(data.tempAmbMoy, 1)} °C'),
            row('Température ambiante max',
                '${data.tempMax.toStringAsFixed(1)} °C'),
            row('Température min (Voc à froid)',
                '${data.tempMin.toStringAsFixed(1)} °C'),
            row('Performance Ratio retenu',
                data.performanceRatio.toStringAsFixed(2)),
            if (data.fiabilite.trim().isNotEmpty)
              row('Fiabilité des données', data.fiabilite.trim(), wide: true),

            // ==================== 3. MODULE ====================
            sectionTitle('3. MODULE PV'),
            row('Module', data.moduleNom),
            row('Puissance crête',
                '${data.modulePuissance.toStringAsFixed(0)} Wc'),
            row('Voc (STC)', '${data.moduleVoc.toStringAsFixed(1)} V'),
            row('Vmp (STC)', '${data.moduleVmp.toStringAsFixed(1)} V'),
            row('Isc (STC)', '${data.moduleIsc.toStringAsFixed(2)} A'),
            row('Imp (STC)', '${data.moduleImp.toStringAsFixed(2)} A'),
            row('Longueur', '${data.moduleLongueur.toStringAsFixed(3)} m'),
            row('Surface unitaire',
                '${data.moduleSurface.toStringAsFixed(2)} m²'),
            if (data.moduleCoefTempPmax != 0)
              row('Coefficient gamma Pmax',
                  '${f(data.moduleCoefTempPmax, 2)} %/°C'),
            row('Coefficient beta Voc',
                '${data.moduleCoefTempVoc.toStringAsFixed(2)} %/°C'),
            row('Coefficient beta Vmp',
                '${data.moduleCoefTempVmp.toStringAsFixed(2)} %/°C'),
            row('NOCT', '${data.moduleNoct.toStringAsFixed(0)} °C'),
            row('Facteur de froid sur Voc', f(facteurFroid, 3)),
            row('Voc à froid (par module)',
                '${data.tensionVocFroid.toStringAsFixed(1)} V'),
            row('Facteur de chaleur sur Vmp', f(facteurChaud, 3)),
            row('Vmp à chaud (par module)',
                '${data.tensionVmpChaud.toStringAsFixed(1)} V'),

            // ==================== 4. CHAMP PV ====================
            sectionTitle('4. CHAMP PHOTOVOLTAÏQUE'),
            if (data.lignesCouplageAc.isNotEmpty)
              row(
                  'Strings détaillés ci-dessous',
                  data.sansRegulateur
                      ? 'côté onduleur de champ'
                      : 'partie DC (AC : voir 5 bis)'),
            row('Puissance PV nécessaire P_pv = E_dim / (PSH x PR)',
                '${data.puissancePvNecessaire.toStringAsFixed(0)} Wc'),
            if (data.nombreModulesAvantArrondi > 0)
              row('Nombre de modules (avant arrondi aux strings)',
                  f(data.nombreModulesAvantArrondi)),
            if (data.modulesSerieMax > 0)
              row(
                  data.sansRegulateur
                      ? 'Modules en série max (onduleur de champ)'
                      : 'Modules en série max (régulateur retenu)',
                  f(data.modulesSerieMax)),
            if (data.modulesSerieMin > 0)
              row(
                  data.sansRegulateur
                      ? 'Modules en série min (onduleur de champ)'
                      : 'Modules en série min (régulateur retenu)',
                  f(data.modulesSerieMin)),
            row('Modules en série par string Ns', '${data.modulesEnSerie}'),
            row('Strings en parallèle Np', '${data.stringsEnParallele}'),
            row('Nombre total de modules', '${data.nombreModules}'),
            row('Puissance PV installée',
                '${data.puissancePvInstallee.toStringAsFixed(0)} Wc'),
            row('Tension à vide du string à froid (Ns x Voc froid)',
                '${f(vocStringFroid, 1)} V'),
            row('Tension du string à chaud (Ns x Vmp chaud)',
                '${f(vmpStringChaud, 1)} V'),
            row('Courant de court-circuit du champ (Np x Isc)',
                '${data.courantCourtCircuitChamp.toStringAsFixed(1)} A'),
            row('Production journalière au PSH de calcul',
                '${data.productionJournaliere.toStringAsFixed(2)} kWh/j'),
            row('Couverture du besoin',
                '${data.tauxCouverture.toStringAsFixed(0)} %',
                color: data.tauxCouverture >= 100
                    ? PdfColors.green800
                    : PdfColors.red800),
            row('Production annuelle estimée',
                '${data.productionAnnuelle.toStringAsFixed(0)} kWh/an'),
            row('Productible spécifique',
                '${data.productibleSpecifique.toStringAsFixed(0)} kWh/kWc'),

            // ==================== 5. BATTERIE ====================
            sectionTitle('5. BATTERIE ET TENSION DU BUS'),
            if (data.tensionBus > 0)
              row('Tension du bus retenue', '${f(data.tensionBus)} V'),
            if (data.autonomieCible > 0)
              row('Jours d\'autonomie visés', '${f(data.autonomieCible, 2)} j'),
            row('Technologie', data.batterieTechno),
            row('DoD utile', data.batterieDodUtilise.toStringAsFixed(2)),
            row('Rendement aller-retour',
                data.batterieRendementUtilise.toStringAsFixed(2)),
            row('Facteur de température k_T',
                data.batterieKTUtilise.toStringAsFixed(2)),
            if (data.batterieCapaciteNecessaireWh > 0)
              row('Capacité nominale nécessaire C_Wh',
                  '${f(data.batterieCapaciteNecessaireWh)} Wh'),
            if (data.batterieCapaciteNecessaireAh > 0)
              row('Capacité nécessaire C_Ah = C_Wh / V_bus',
                  '${f(data.batterieCapaciteNecessaireAh, 1)} Ah'),
            row('Unité retenue', data.batterieNom),
            row('Tension unitaire',
                '${data.batterieTensionUnitaire.toStringAsFixed(1)} V'),
            row('Capacité unitaire',
                '${data.batterieCapaciteUnitaire.toStringAsFixed(0)} Ah'),
            row('Unités en série', '${data.batterieUnitesEnSerie}'),
            if (data.batterieTensionReelleBanc > 0)
              row('Tension nominale réelle du banc',
                  '${f(data.batterieTensionReelleBanc, 1)} V'),
            row('Branches en parallèle', '${data.batterieBranchesParallele}'),
            if (data.batterieBranchesRegimeCharge > 0)
              row('Branches en parallèle (régime de charge)',
                  f(data.batterieBranchesRegimeCharge)),
            row('Nombre total d\'unités', '${data.batterieTotalUnites}'),
            row('Capacité installée',
                '${data.batterieCapaciteInstalleeAh.toStringAsFixed(0)} Ah'),
            row('Énergie nominale installée',
                '${(data.batterieCapaciteInstalleeWh / 1000).toStringAsFixed(2)} kWh'),
            if (data.batterieEnergieUtileWh > 0)
              row('Énergie utilisable (DoD x rendement x k_T)',
                  '${f(data.batterieEnergieUtileWh / 1000, 2)} kWh'),
            row('Autonomie réelle',
                '${data.batterieAutonomieReelleJours.toStringAsFixed(2)} j'),
            if (data.batterieConsommationNuitWh > 0)
              row('Consommation nocturne vue par la batterie',
                  '${f(data.batterieConsommationNuitWh)} Wh'),
            if (data.batterieCourantChargeMaxPv > 0)
              row('Courant de charge max du PV I_chg',
                  '${f(data.batterieCourantChargeMaxPv, 1)} A'),
            if (data.batterieRatioCapaciteCourant > 0)
              row('Ratio capacité / courant de charge exigé',
                  f(data.batterieRatioCapaciteCourant, 1)),
            row('Régime de charge réel',
                '${data.batterieRegimeChargeReel.toStringAsFixed(2)} $regimeC'),
            row('Régime de charge max admis',
                '${data.batterieRegimeChargeMax.toStringAsFixed(2)} $regimeC'),
            row('Régime de décharge réel',
                '${data.batterieRegimeDechargeReel.toStringAsFixed(2)} $regimeC'),
            row('Régime de décharge max admis',
                '${data.batterieRegimeDechargeMax.toStringAsFixed(2)} $regimeC'),
            if (data.batterieTensionChargeMaxPar12V > 0)
              row('Tension de charge max par 12 V',
                  '${f(data.batterieTensionChargeMaxPar12V, 1)} V'),
            row('Tension de charge max du banc',
                '${data.batterieTensionChargeMaxBanc.toStringAsFixed(1)} V'),
            row('Coût par kWh restitué',
                '${data.batterieCoutKwhRestitue.toStringAsFixed(2)} \$'),
            row('Durée de vie indicative',
                '${data.batterieDureeVieIndicative.toStringAsFixed(0)} ans'),

            // ==================== 6. RÉGULATEUR ====================
            if (data.lignesCouplageAc.isNotEmpty) ...[
              sectionTitle('5 bis. COUPLAGE AC'),
              for (final l in data.lignesCouplageAc)
                row(l[0], l[1], wide: true),
            ],
            sectionTitle('6. RÉGULATEUR MPPT'),
            if (data.sansRegulateur)
              row('Statut', 'Aucun module en DC : régulateur non nécessaire',
                  wide: true)
            else ...[
              row('Régulateur retenu', data.regulateurNom),
              row('Courant de sortie du régulateur',
                  '${data.regulateurCourant.toStringAsFixed(0)} A'),
              row('Tension PV max',
                  '${data.regulateurTensionMax.toStringAsFixed(0)} V'),
              if (data.regulateurTensionMini > 0)
                row('Tension mini de fonctionnement',
                    '${f(data.regulateurTensionMini)} V'),
              row('Courant total requis (avec marge)',
                  '${data.mpptCourantTotal.toStringAsFixed(1)} A'),
              row('Courant par régulateur',
                  '${data.mpptCourantParMppt.toStringAsFixed(1)} A'),
              row('Strings max par régulateur',
                  '${data.mpptStringsMaxParMppt}'),
              row('Nombre nécessaire', '${data.nombreMpptNecessaires}',
                  bold: true),
            ],

            // ==================== 7. ONDULEUR ====================
            sectionTitle('7. ONDULEUR-CHARGEUR'),
            row('Onduleur retenu', data.onduleurNom),
            row('Tension DC', '${data.onduleurTension.toStringAsFixed(0)} V'),
            row('Puissance continue (par onduleur)',
                '${data.onduleurPuissanceUnitaire.toStringAsFixed(0)} W'),
            row('Puissance de surcharge (par onduleur)',
                '${data.onduleurPuissanceSurcharge.toStringAsFixed(0)} W'),
            row('Rendement', data.onduleurRendement.toStringAsFixed(2)),
            row('Courant chargeur max (par onduleur)',
                '${data.onduleurCourantChargeurMax.toStringAsFixed(0)} A'),
            row('Nombre nécessaire', '${data.onduleurNombreNecessaires}'),
            row('Puissance continue totale',
                '${data.onduleurPuissanceContinueTotale.toStringAsFixed(0)} W'),
            row('Tension mini du banc (fin de décharge)',
                '${data.onduleurTensionMiniBanc.toStringAsFixed(1)} V'),
            row('Courant DC max par onduleur',
                '${data.onduleurCourantDcMaxParOnduleur.toStringAsFixed(1)} A'),

            // ==================== 8. CÂBLES ET PROTECTIONS ====================
            sectionTitle('8. CÂBLES ET PROTECTIONS'),
            if (data.longueurPv > 0 ||
                data.longueurBatterie > 0 ||
                data.longueurAc > 0)
              row('Longueurs retenues (aller simple)',
                  'PV ${f(data.longueurPv, 1)} m - Batterie ${f(data.longueurBatterie, 1)} m - AC ${f(data.longueurAc, 1)} m',
                  wide: true),
            sousTitre('Côté photovoltaïque (DC)'),
            row('Courant de calcul d\'un string I_b = 1,25 x Isc',
                '${(data.moduleIsc * 1.25).toStringAsFixed(2)} A'),
            row('Section PV - critère chute de tension',
                '${data.cablePvSectionMin.toStringAsFixed(2)} mm²'),
            row('Section PV retenue (câble solaire H1Z2Z2-K)',
                '${_sec(data.cablePvSection)} mm²',
                bold: true),
            if (data.chuteTensionPv > 0)
              row('Chute de tension PV (limite 1,5 %)',
                  '${f(data.chuteTensionPv, 2)} %',
                  color: data.chuteTensionPv > 1.5 ? PdfColors.red800 : null),
            row(
                'Fusible gPV par string',
                data.stringsEnParallele < 3
                    ? 'Non requis (< 3 strings)'
                    : 'Requis'),
            row('Tension nominale du sectionneur DC (>= Ns x Voc froid)',
                '${f(vocStringFroid)} V DC'),
            sousTitre('Côté batterie (DC)'),
            row('Courant DC batterie (onduleur à pleine puissance)',
                '${data.onduleurCourantDcMaxParOnduleur.toStringAsFixed(1)} A'),
            row('Fusible batterie (calibre normalisé >= 1,25 x I_DC)',
                '${data.fusibleDc.toStringAsFixed(0)} A',
                bold: true),
            row('Section batterie - critère chute de tension',
                '${data.cableBatterieSectionMin.toStringAsFixed(2)} mm²'),
            row(
                'Section batterie retenue',
                data.cableBatterieLibelle.isNotEmpty
                    ? data.cableBatterieLibelle
                    : '${_sec(data.cableBatterieSection)} mm²',
                bold: true),
            if (data.chuteTensionBatterie > 0)
              row('Chute de tension batterie (limite 1 %)',
                  '${f(data.chuteTensionBatterie, 2)} %',
                  color: data.chuteTensionBatterie > 1.0
                      ? PdfColors.red800
                      : null),
            sousTitre('Côté alternatif (AC)'),
            if (data.courantAcSortie > 0)
              row('Courant AC de sortie I = P / (U x cos phi)',
                  '${f(data.courantAcSortie, 2)} A'),
            row('Disjoncteur AC (>= 1,25 x I)',
                '${data.disjoncteurAc.toStringAsFixed(0)} A',
                bold: true),
            row('Section AC - critère chute de tension',
                '${data.cableAcSectionMin.toStringAsFixed(2)} mm²'),
            row('Section AC retenue', '${_sec(data.cableAcSection)} mm²',
                bold: true),
            if (data.chuteTensionAc > 0)
              row('Chute de tension AC', '${f(data.chuteTensionAc, 2)} %'),
            sousTitre('Parafoudres et terre'),
            row('Parafoudres', 'DC type 2 (côté PV) et AC type 2'),

            // ==================== 8 bis. ACCESSOIRES ====================
            if (data.accessoires.isNotEmpty) ...[
              sectionTitle('8 bis. ACCESSOIRES ET MATÉRIEL DE RACCORDEMENT'),
              ligneTab([
                'Désignation',
                'Quantité',
                'Prix unit.',
                'Coût'
              ], [
                6,
                2,
                3,
                2
              ], entete: true),
              for (var i = 0; i < data.accessoires.length; i++)
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                  decoration: pw.BoxDecoration(
                    color: i % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                    border: const pw.Border(
                        bottom: pw.BorderSide(
                            color: PdfColors.grey300, width: 0.5)),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        flex: 6,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(_propre(data.accessoires[i].designation),
                                style: pw.TextStyle(font: font, fontSize: 8.5)),
                            if (data.accessoires[i].note.isNotEmpty)
                              pw.Text(_propre(data.accessoires[i].note),
                                  style: pw.TextStyle(
                                      font: font,
                                      fontSize: 7,
                                      color: PdfColors.grey700,
                                      fontStyle: pw.FontStyle.italic)),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                            _propre(
                                '${data.accessoires[i].unite == 'm' ? f(data.accessoires[i].quantite, 1) : f(data.accessoires[i].quantite)} ${data.accessoires[i].unite}'),
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(font: font, fontSize: 8.5)),
                      ),
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                            _propre(!data.accessoires[i].dansCatalogue
                                ? 'absent du catalogue'
                                : (data.accessoires[i].prixUnitaire <= 0
                                    ? 'prix non renseigné'
                                    : '${f(data.accessoires[i].prixUnitaire, 2)} \$')),
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                                font: font,
                                fontSize: 8,
                                color: data.accessoires[i].dansCatalogue &&
                                        data.accessoires[i].prixUnitaire > 0
                                    ? PdfColors.black
                                    : PdfColors.orange800)),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                            data.accessoires[i].prixUnitaire > 0
                                ? '${f(data.accessoires[i].cout)} \$'
                                : '-',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(font: font, fontSize: 8.5)),
                      ),
                    ],
                  ),
                ),
              row('Total accessoires chiffrés',
                  '${f(data.accessoires.fold<double>(0, (s, a) => s + a.cout))} \$',
                  bold: true),
              if (data.accessoires.any((a) => !a.dansCatalogue))
                row('Statut',
                    '${data.accessoires.where((a) => !a.dansCatalogue).length} accessoire(s) à ajouter dans le Catalogue (catégorie Accessoires)',
                    color: PdfColors.orange800, wide: true),
            ],

            // ==================== 8 bis. PROTECTION BATTERIE ====================
            sectionTitle('8 bis. PROTECTION DE LA BATTERIE'),
            row('Fusible principal (par onduleur)',
                '${calibreBat.toStringAsFixed(0)} A DC (NH ou classe T)'),
            if (data.batterieBranchesParallele > 1)
              row('Fusible par branche (${data.batterieBranchesParallele} branches)',
                  '${calibreBranche.toStringAsFixed(0)} A DC'),
            row('Sectionneur DC cadenassable',
                '>= ${calibreBat.toStringAsFixed(0)} A, >= ${data.batterieTensionChargeMaxBanc.toStringAsFixed(0)} V DC'),
            row('Pouvoir de coupure',
                'Supérieur au courant de court-circuit indiqué par le fabricant de la batterie',
                wide: true),
            row('Emplacement', 'Fusible au plus près de la borne +',
                wide: true),
            row('Local',
                'Ventilé (dégagement d\'hydrogène pour le plomb ouvert), sans flamme, bornes capotées',
                wide: true),

            // ==================== 8 ter. MISE À LA TERRE ====================
            sectionTitle('8 ter. MISE À LA TERRE (valeurs indicatives)'),
            row('Résistance de la prise de terre visée',
                '<= 10 ohms (à mesurer)'),
            row('Conducteur principal de terre (cuivre)', '>= 16 mm²'),
            row('Cadres des modules et rails',
                '>= 6 mm² (16 mm² si paratonnerre)'),
            row('Conducteur PE de la sortie AC', '${_sec(sectionPe)} mm²'),
            row('Éléments à relier à la barre de terre',
                'Cadres, structures, coffrets, onduleurs, parafoudres DC et AC',
                wide: true),

            // ==================== 8 quater. SCHÉMA UNIFILAIRE ====================
            sectionTitle('8 quater. SCHÉMA UNIFILAIRE DE PRINCIPE'),
            if (!data.sansRegulateur)
              _chaine(
                  'Champ en couplage DC',
                  [
                    'Champ PV DC\n${data.modulesEnSerie}S x ${data.stringsEnParallele}P',
                    '${_sec(data.cablePvSection)} mm²\nsectionneur + parafoudre',
                    'Régulateurs MPPT\n${data.nombreMpptNecessaires} u',
                    'DC',
                    'Bus batterie\n${data.tensionBus.toStringAsFixed(0)} V',
                  ],
                  font),
            if (data.lignesCouplageAc.length > 1)
              _chaine(
                  'Champ en couplage AC',
                  [
                    'Champ PV AC\n${data.lignesCouplageAc[1][1]}',
                    'sectionneur DC + parafoudre',
                    'Onduleur de champ\n${data.lignesCouplageAc.first[1]}',
                    'disjoncteur AC',
                    'Tableau AC',
                  ],
                  font),
            _chaine(
                'Stockage et distribution',
                [
                  'Batterie\n${data.batterieUnitesEnSerie}S x ${data.batterieBranchesParallele}P',
                  'fusible ${calibreBat.toStringAsFixed(0)} A\n+ sectionneur\n${data.cableBatterieLibelle}',
                  'Onduleur-chargeur\n${data.onduleurNombreNecessaires} u',
                  'disj. ${data.disjoncteurAc.toStringAsFixed(0)} A + diff. 30 mA\n${_sec(data.cableAcSection)} mm²',
                  'Tableau AC\ncharges',
                ],
                font),
            pw.Text(
                _propre(
                    'Toutes les masses et les parafoudres sont reliés à la barre de terre. Schéma de principe, non destiné à l\'exécution.'),
                style: pw.TextStyle(font: font, fontSize: 8)),

            // ==================== 9. IMPLANTATION ====================
            sectionTitle('9. IMPLANTATION'),
            row('Surface des modules',
                '${(surfaceModules > 0 ? surfaceModules : data.surfaceTotale).toStringAsFixed(1)} m²'),
            row('Surface à prévoir (toiture)',
                '${data.surfaceTotale.toStringAsFixed(1)} m²'),
            row('Surface au sol (8 m²/kWc)',
                '${data.surfaceAuSol.toStringAsFixed(1)} m²'),
            row('Inclinaison recommandée', '10 °'),
            row('Orientation recommandée',
                'Nord ou Sud (écart faible près de l\'équateur)'),

            // ==================== 10. GROUPE ====================
            sectionTitle('10. GROUPE ÉLECTROGÈNE'),
            if (data.groupeApplicable) ...[
              row('Courant charge batterie',
                  '${data.groupeCourantChargeBatterie.toStringAsFixed(1)} A'),
              row('Puissance charge batterie',
                  '${data.groupePuissanceChargeBatterie.toStringAsFixed(2)} kW'),
              row('P_gen >= 1,25 x (P_charges + P_charge)',
                  '${data.groupePuissanceGenMini1.toStringAsFixed(2)} kW'),
              row('P_gen >= P_surge / 2,5',
                  '${data.groupePuissanceGenMini2.toStringAsFixed(2)} kW'),
              row('Puissance minimale groupe',
                  '${data.groupePuissanceMinimale.toStringAsFixed(2)} kW',
                  bold: true),
              row('Charge minimale conseillée',
                  '${data.groupeChargeMinimaleConseillee.toStringAsFixed(0)} %'),
              row('Puissance conseillée groupe',
                  '${data.groupePuissanceConseillee.toStringAsFixed(2)} kW',
                  bold: true),
            ] else
              row('Statut',
                  'Non applicable (système non hybride ou sans groupe)'),

            // ==================== 10 bis. RÉSEAU ====================
            if (data.reseauApplicable) ...[
              sectionTitle('10 bis. RACCORDEMENT RÉSEAU'),
              row(
                  'Type de raccordement',
                  data.acTriphase
                      ? 'Triphasé 400 V / 50 Hz'
                      : 'Monophasé 230 V / 50 Hz'),
              row('Puissance de raccordement recommandée',
                  '${f(data.puissanceInstallee / 1000 * 1.2, 2)} kVA'),
              row('Disjoncteur de branchement (>= 1,25 x P / U)',
                  '${f(data.puissanceInstallee / (data.acTriphase ? 690 : 230) * 1.25)} A'),
              row('Compteur de production / injection',
                  'Compteur bidirectionnel (si injection autorisée)',
                  wide: true),
              row('Protection anti-îlotage',
                  'Relais intégré à l\'onduleur hybride'),
              row('Mise à la terre', 'Régime TT'),
            ],

            // ==================== 11. BUDGET ====================
            sectionTitle('11. BUDGET INDICATIF'),
            if (data.budgetDisponible) ...[
              row('Modules PV', '${data.budgetModules.toStringAsFixed(0)} \$'),
              row('Batteries', '${data.budgetBatteries.toStringAsFixed(0)} \$'),
              row('Régulateurs',
                  '${data.budgetRegulateurs.toStringAsFixed(0)} \$'),
              row('Onduleurs', '${data.budgetOnduleurs.toStringAsFixed(0)} \$'),
              if (data.lignesCouplageAc.isNotEmpty)
                row(
                    'Onduleur de champ',
                    data.budgetOnduleurChamp > 0
                        ? '${data.budgetOnduleurChamp.toStringAsFixed(0)} \$'
                        : 'Prix non renseigné'),
              row('Sous-total équipements',
                  '${data.budgetSousTotal.toStringAsFixed(0)} \$',
                  bold: true),
              row(
                  accessoiresChiffres
                      ? 'Câbles, protections et accessoires (catalogue)'
                      : 'Câbles + protections (estimé 5 %)',
                  '${data.budgetCables.toStringAsFixed(0)} \$'),
              row('Installation + logistique (estimé 15 %)',
                  '${data.budgetInstallation.toStringAsFixed(0)} \$'),
              row('TOTAL INDICATIF',
                  '${data.budgetTotal.toStringAsFixed(0)} \$',
                  bold: true),
              row('Coût par Wc installé',
                  '${data.budgetParWc.toStringAsFixed(2)} \$/Wc'),
            ] else
              row('Statut', 'Prix non renseignés dans le catalogue'),

            // ==================== 11 bis. SIMULATION ====================
            if (data.simulations.isNotEmpty) ...[
              sectionTitle('11 bis. SIMULATION DU COMPORTEMENT DU SYSTÈME'),
              for (final s in data.simulations) ...[
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 6, bottom: 2),
                  child: pw.Text(
                      _propre('${s.scenario} - ${s.mode} - ${_duree(s.jours)}'),
                      style: styleBold()),
                ),
                row('Charge servie', '${s.tauxServi.toStringAsFixed(1)} %',
                    bold: true,
                    color: s.tauxServi >= 99
                        ? PdfColors.green800
                        : PdfColors.red800),
                row('Part solaire (sans réseau ni groupe)',
                    '${s.tauxSolaire.toStringAsFixed(1)} %'),
                row('Probabilité de coupure',
                    '${s.probabiliteCoupure.toStringAsFixed(1)} % (${s.heuresCoupure} h)'),
                row('Jours où la batterie atteint son minimum',
                    '${s.joursBatterieMin} j'),
                row('Énergie non servie',
                    '${s.nonServiKwh.toStringAsFixed(0)} kWh'),
                row('PV perdu (batterie pleine)',
                    '${s.pertePvKwh.toStringAsFixed(0)} kWh'),
                row('Cycles équivalents de la batterie',
                    s.cycles.toStringAsFixed(0)),
                row('Capacité batterie en fin de période',
                    '${s.capaciteFinalePct.toStringAsFixed(0)} %'),
                if (s.reseauKwh > 0)
                  row('Énergie fournie par le réseau',
                      '${s.reseauKwh.toStringAsFixed(0)} kWh'),
                if (s.groupeHeures > 0) ...[
                  row('Groupe : heures de fonctionnement',
                      '${s.groupeHeures.toStringAsFixed(0)} h'),
                  row('Groupe : carburant estimé',
                      '${s.carburantL.toStringAsFixed(0)} L'),
                ],
              ],
              pw.SizedBox(height: 4),
              pw.Text(
                _propre(
                    'Simulation horaire indicative (modèle simplifié, météo générée). '
                    'À utiliser pour comparer des configurations, pas comme garantie.'),
                style: pw.TextStyle(
                    font: font,
                    fontSize: 8,
                    color: PdfColors.grey700,
                    fontStyle: pw.FontStyle.italic),
              ),
            ],

            // ==================== 12. SOLUTION OPTIMALE ====================
            sectionTitleGreen('12. SOLUTION OPTIMALE PRÉVISIONNELLE'),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              margin: const pw.EdgeInsets.only(bottom: 6),
              decoration: pw.BoxDecoration(
                color: PdfColors.green50,
                border: pw.Border.all(color: PdfColors.green300, width: 0.5),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                _propre(
                    'Cette section propose une configuration optimisée en intégrant des règles d\'efficacité énergétique '
                    '(passage aux LED, réduction du gaspillage, meilleure répartition). '
                    'Valeurs indicatives obtenues avec des coefficients forfaitaires (-20 % PV, -15 % batterie), '
                    'et non par un nouveau dimensionnement. Pour l\'onduleur, le minimum réel du catalogue est utilisé quand il est connu.'),
                style: pw.TextStyle(
                  font: font,
                  fontSize: 8,
                  color: PdfColors.green900,
                  fontStyle: pw.FontStyle.italic,
                ),
              ),
            ),
            rowWithComment(
                'Puissance PV nécessaire',
                '${data.puissancePvNecessaire.toStringAsFixed(0)} Wc (Réel)',
                'Optimisé : -20% grâce aux LED'),
            rowWithComment('Nombre de panneaux', '${data.nombreModules} (Réel)',
                'Optimisé : ${(data.nombreModules * 0.8).ceil()}'),
            rowWithComment(
                'Énergie batterie',
                '${(data.batterieCapaciteInstalleeWh / 1000).toStringAsFixed(1)} kWh',
                'Optimisé : ${(data.batterieCapaciteInstalleeWh / 1000 * 0.85).toStringAsFixed(1)} kWh'),
            rowWithComment(
                'Puissance onduleur',
                '${data.onduleurPuissanceContinueTotale.toStringAsFixed(0)} W',
                data.onduleurPuissanceOptimisee != null
                    ? 'Optimisé (minimum du catalogue) : ${data.onduleurPuissanceOptimisee!.toStringAsFixed(0)} W'
                    : 'Optimisé : ${(data.onduleurPuissanceContinueTotale * 0.9).toStringAsFixed(0)} W'),
            rowWithComment('Régulateurs MPPT', '${data.nombreMpptNecessaires}',
                'Optimisé : ${(data.nombreMpptNecessaires * 0.8).ceil()}'),
            if (data.budgetDisponible)
              rowWithComment(
                  'Budget estimé',
                  '${data.budgetSousTotal.toStringAsFixed(0)} \$',
                  'Économie estimée : ${(data.budgetSousTotal * 0.2).toStringAsFixed(0)} \$')
            else
              row('Budget estimé', 'Non disponible (prix non renseignés)'),

            // ==================== 13. CALCULS INTERMÉDIAIRES ====================
            if (data.tableauSeries.isNotEmpty) ...[
              sectionTitle(
                  '13. CALCULS INTERMÉDIAIRES - choix du nombre de modules en série'),
              ligneTab([
                'Ns testé',
                'Faisable',
                'Modules',
                'Np (strings)',
                'Puissance (Wc)'
              ], [
                2,
                2,
                2,
                2,
                3
              ], entete: true),
              for (final r in data.tableauSeries)
                ligneTab(
                  [
                    '${r['ns']}',
                    (r['faisable'] == 1) ? 'Oui' : 'Non',
                    (r['faisable'] == 1) ? '${r['nbModulesArrondi']}' : '-',
                    (r['faisable'] == 1) ? '${r['stringsParallele']}' : '-',
                    (r['faisable'] == 1)
                        ? f((r['puissanceInstallee'] as num))
                        : '-',
                  ],
                  [2, 2, 2, 2, 3],
                  fond: (r['faisable'] == 1)
                      ? ((r['ns'] as num) % 2 == 0
                          ? PdfColors.white
                          : PdfColors.grey100)
                      : PdfColors.red50,
                  couleur:
                      (r['faisable'] == 1) ? PdfColors.black : PdfColors.red800,
                ),
              pw.SizedBox(height: 3),
              pw.Text('Ns = modules en série, Np = strings en parallèle.',
                  style: pw.TextStyle(
                      font: font,
                      fontSize: 8,
                      color: PdfColors.grey700,
                      fontStyle: pw.FontStyle.italic)),
            ],

            // ==================== 14. EXPLICATION ====================
            if (texteIA) ...[
              sectionTitle('14. EXPLICATION DE L\'INSTALLATION'),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  border: pw.Border.all(color: PdfColors.blue200, width: 0.5),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(_propre(data.explicationIA!.trim()),
                    style: pw.TextStyle(font: font, fontSize: 9)),
              ),
            ],

            // ==================== VALIDATION ====================
            pw.SizedBox(height: 14),
            pw.Text(
                _propre(
                    'Étude à valider par un technicien qualifié avant réalisation.'),
                style: pw.TextStyle(font: fontBold, fontSize: 9)),
            pw.SizedBox(height: 28),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                for (final s in [
                  'Signature du client',
                  'Signature de l\'installateur'
                ])
                  pw.Text('$s : ______________________',
                      style: pw.TextStyle(font: font, fontSize: 9)),
              ],
            ),

            // ==================== SOURCES ET LIMITES ====================
            pw.SizedBox(height: 14),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('SOURCES DES DONNÉES ET LIMITES',
                      style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 8,
                          color: PdfColors.grey800)),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    _propre(
                        'Les données de site (PSH, températures, altitude) proviennent selon la ville du guide, '
                        'd\'estimations indicatives ou de services en ligne (NASA POWER, SRTM). Elles doivent être '
                        'vérifiées avec PVGIS (© European Communities) avant tout dimensionnement réel. '
                        'Ce rapport est un document d\'aide au dimensionnement : il ne remplace pas '
                        'l\'étude d\'un professionnel qualifié, qui doit valider le choix du matériel, '
                        'les sections de câbles et les protections avant installation.'),
                    style: pw.TextStyle(
                        font: font, fontSize: 7.5, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    // Nom de fichier propre (sans caractères interdits) et daté
    final nomFichier = nomProjet.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    final d = maintenant;
    String d2(int n) => n.toString().padLeft(2, '0');
    final dateFichier = '${d.year}${d2(d.month)}${d2(d.day)}';

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Rapport_${nomFichier}_$dateFichier.pdf',
    );
  }
}

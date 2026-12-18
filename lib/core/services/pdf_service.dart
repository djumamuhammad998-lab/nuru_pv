import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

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

  // ✅ NOUVEAU : Détails MPPT et alertes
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
  });
}

class PdfService {
  // ============================================================
  // ENCODAGE : la police Helvetica du PDF ne gère que le Latin-1.
  // Les tirets typographiques (– —), guillemets courbes, ≥, etc.
  // s'affichaient en carrés. Tout texte passe par _propre().
  // ============================================================
  static const Map<String, String> _remplacements = {
    '\u2013': '-', // – tiret moyen (ex : "100 Wc – 12 V")
    '\u2014': '-', // — tiret long
    '\u2011': '-', // tiret insécable
    '\u2212': '-', // signe moins typographique
    '\u2018': "'",
    '\u2019': "'",
    '\u201A': ',',
    '\u201C': '"',
    '\u201D': '"',
    '\u201E': '"',
    '\u2026': '...',
    '\u2022': '-',
    '\u2192': '->',
    '\u2265': '>=',
    '\u2264': '<=',
    '\u2248': '~',
    '\u20AC': 'EUR',
    '\u0153': 'oe',
    '\u0152': 'OE',
    '\u202F': ' ', // espace fine insécable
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

  static Future<void> genererRapport(RapportData data) async {
    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();

    // ✅ Titre du projet : jamais vide, nettoyé, identique partout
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

    // ---------- Encadré d'alerte ----------
    pw.Widget alertBox(String title, String message,
        {bool isCritical = false}) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(8),
        margin: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(
          color: isCritical ? PdfColors.red50 : PdfColors.orange50,
          border: pw.Border.all(
              color: isCritical ? PdfColors.red300 : PdfColors.orange300,
              width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(_propre(title),
                style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 10,
                    color:
                        isCritical ? PdfColors.red900 : PdfColors.orange900)),
            pw.SizedBox(height: 4),
            pw.Text(_propre(message),
                style: pw.TextStyle(
                    font: font,
                    fontSize: 8,
                    color:
                        isCritical ? PdfColors.red800 : PdfColors.orange800)),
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

    final String regimeC = 'C';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(25),
        // ✅ Pied de page : même titre de projet sur toutes les pages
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
            pw.Text('PROJET : $nomProjet',
                style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold)),
            pw.Text('Site : $ville', style: styleNormal()),
            pw.Text(
                _propre(
                    'Type de système : ${data.typeSysteme} - Secours : ${data.secours}'),
                style: styleNormal()),
            pw.Divider(),

            // ==================== SYNTHÈSE (identique au tableau Résultats) ====================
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
            row('Champ photovoltaïque',
                '${data.nombreModules} × ${data.moduleNom} (${data.modulesEnSerie}S × ${data.stringsEnParallele}P)',
                wide: true),
            row('Régulateur MPPT',
                '${data.nombreMpptNecessaires} × ${data.regulateurNom}',
                wide: true),
            row('Batterie',
                '${data.batterieTotalUnites} × ${data.batterieNom} (${data.batterieUnitesEnSerie}S × ${data.batterieBranchesParallele}P)',
                wide: true),
            row('Onduleur-chargeur',
                '${data.onduleurNombreNecessaires} × ${data.onduleurNom}',
                wide: true),
            row('Câbles',
                'PV: ${data.cablePvSection} mm² · Bat: ${data.cableBatterieSection} mm² · AC: ${data.cableAcSection} mm²',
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

            // ==================== ALERTES TECHNIQUES ====================
            if (data.alerteRegulateur != null ||
                data.alerteTensionBus != null) ...[
              sectionTitle('ALERTES TECHNIQUES ET LIMITES'),
              if (data.alerteRegulateur != null)
                alertBox('Limite technique : Régulateurs MPPT',
                    data.alerteRegulateur!),
              if (data.alerteTensionBus != null)
                alertBox('Architecture inadaptée', data.alerteTensionBus!,
                    isCritical: true),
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
            row('Puissance installée',
                '${data.puissanceInstallee.toStringAsFixed(0)} W'),
            row('Puissance simultanée',
                '${data.puissanceSimultanee.toStringAsFixed(0)} W'),
            row('Surcharge de démarrage',
                '${data.maxStartSurge.toStringAsFixed(0)} W'),
            row('Puissance pour onduleur',
                '${data.puissancePourOnduleur.toStringAsFixed(0)} W'),
            row('Part de consommation nocturne',
                '${data.partConsommationNuit.toStringAsFixed(0)} %'),

            // ==================== 2. SITE ====================
            sectionTitle('2. SITE ET CONDITIONS'),
            row('Site', ville),
            row('PSH défavorable',
                '${data.pshDefavorable.toStringAsFixed(2)} h/j'),
            row('PSH moyen', '${data.pshMoyen.toStringAsFixed(2)} h/j'),
            row('Performance Ratio', data.performanceRatio.toStringAsFixed(2)),
            row('Température max', '${data.tempMax.toStringAsFixed(1)} °C'),
            row('Température min', '${data.tempMin.toStringAsFixed(1)} °C'),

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
            row('Coefficient Voc',
                '${data.moduleCoefTempVoc.toStringAsFixed(2)} %/°C'),
            row('Coefficient Vmp',
                '${data.moduleCoefTempVmp.toStringAsFixed(2)} %/°C'),
            row('NOCT', '${data.moduleNoct.toStringAsFixed(0)} °C'),

            // ==================== 4. CHAMP PV ====================
            sectionTitle('4. CHAMP PHOTOVOLTAÏQUE'),
            row('Puissance PV nécessaire',
                '${data.puissancePvNecessaire.toStringAsFixed(0)} Wc'),
            row('Modules en série', '${data.modulesEnSerie}'),
            row('Strings en parallèle', '${data.stringsEnParallele}'),
            row('Nombre total de modules', '${data.nombreModules}'),
            row('Puissance installée',
                '${data.puissancePvInstallee.toStringAsFixed(0)} Wc'),
            row('Voc à froid', '${data.tensionVocFroid.toStringAsFixed(1)} V'),
            row('Vmp à chaud', '${data.tensionVmpChaud.toStringAsFixed(1)} V'),
            row('Courant court-circuit champ',
                '${data.courantCourtCircuitChamp.toStringAsFixed(1)} A'),
            row('Production annuelle',
                '${data.productionAnnuelle.toStringAsFixed(0)} kWh/an'),
            row('Productible spécifique',
                '${data.productibleSpecifique.toStringAsFixed(0)} kWh/kWc'),

            // ==================== 5. BATTERIE ====================
            sectionTitle('5. BATTERIE'),
            row('Technologie', data.batterieTechno),
            row('Tension unitaire',
                '${data.batterieTensionUnitaire.toStringAsFixed(1)} V'),
            row('Capacité unitaire',
                '${data.batterieCapaciteUnitaire.toStringAsFixed(0)} Ah'),
            row('DoD utile', data.batterieDodUtilise.toStringAsFixed(2)),
            row('Rendement', data.batterieRendementUtilise.toStringAsFixed(2)),
            row('Facteur k_T', data.batterieKTUtilise.toStringAsFixed(2)),
            row('Unités en série', '${data.batterieUnitesEnSerie}'),
            row('Branches en parallèle', '${data.batterieBranchesParallele}'),
            row('Nombre total d\'unités', '${data.batterieTotalUnites}'),
            row('Capacité installée',
                '${data.batterieCapaciteInstalleeAh.toStringAsFixed(0)} Ah'),
            row('Énergie installée',
                '${(data.batterieCapaciteInstalleeWh / 1000).toStringAsFixed(2)} kWh'),
            row('Autonomie réelle',
                '${data.batterieAutonomieReelleJours.toStringAsFixed(2)} j'),
            row('Régime de charge réel',
                '${data.batterieRegimeChargeReel.toStringAsFixed(2)} $regimeC'),
            row('Régime de charge max',
                '${data.batterieRegimeChargeMax.toStringAsFixed(2)} $regimeC'),
            row('Régime de décharge réel',
                '${data.batterieRegimeDechargeReel.toStringAsFixed(2)} $regimeC'),
            row('Régime de décharge max',
                '${data.batterieRegimeDechargeMax.toStringAsFixed(2)} $regimeC'),
            row('Tension charge max banc',
                '${data.batterieTensionChargeMaxBanc.toStringAsFixed(1)} V'),
            row('Coût par kWh restitué',
                '${data.batterieCoutKwhRestitue.toStringAsFixed(2)} \$'),
            row('Durée de vie indicative',
                '${data.batterieDureeVieIndicative.toStringAsFixed(0)} ans'),

            // ==================== 6. RÉGULATEUR ====================
            sectionTitle('6. RÉGULATEUR MPPT'),
            row('Régulateur', data.regulateurNom),
            row('Courant du régulateur',
                '${data.regulateurCourant.toStringAsFixed(0)} A'),
            row('Tension max',
                '${data.regulateurTensionMax.toStringAsFixed(0)} V'),
            row('Courant total requis (avec marge)',
                '${data.mpptCourantTotal.toStringAsFixed(1)} A'),
            row('Courant par régulateur',
                '${data.mpptCourantParMppt.toStringAsFixed(1)} A'),
            row('Strings max par régulateur', '${data.mpptStringsMaxParMppt}'),
            row('Nombre nécessaire', '${data.nombreMpptNecessaires}',
                bold: true),

            // ==================== 7. ONDULEUR ====================
            sectionTitle('7. ONDULEUR-CHARGEUR'),
            row('Onduleur', data.onduleurNom),
            row('Tension DC', '${data.onduleurTension.toStringAsFixed(0)} V'),
            row('Puissance unitaire',
                '${data.onduleurPuissanceUnitaire.toStringAsFixed(0)} W'),
            row('Puissance surcharge',
                '${data.onduleurPuissanceSurcharge.toStringAsFixed(0)} W'),
            row('Rendement', data.onduleurRendement.toStringAsFixed(2)),
            row('Courant chargeur max',
                '${data.onduleurCourantChargeurMax.toStringAsFixed(0)} A'),
            row('Nombre nécessaire', '${data.onduleurNombreNecessaires}'),
            row('Puissance continue totale',
                '${data.onduleurPuissanceContinueTotale.toStringAsFixed(0)} W'),
            row('Tension mini banc',
                '${data.onduleurTensionMiniBanc.toStringAsFixed(1)} V'),
            row('Courant DC max par onduleur',
                '${data.onduleurCourantDcMaxParOnduleur.toStringAsFixed(1)} A'),

            // ==================== 8. CÂBLES ET PROTECTIONS ====================
            sectionTitle('8. CÂBLES ET PROTECTIONS'),
            row('Fusible batterie', '${data.fusibleDc.toStringAsFixed(0)} A'),
            row('Section batterie retenue', '${data.cableBatterieSection} mm²'),
            row('Section batterie calculée',
                '${data.cableBatterieSectionMin.toStringAsFixed(2)} mm²'),
            row('Section PV retenue', '${data.cablePvSection} mm²'),
            row('Section PV calculée',
                '${data.cablePvSectionMin.toStringAsFixed(2)} mm²'),
            row('Section AC retenue', '${data.cableAcSection} mm²'),
            row('Section AC calculée',
                '${data.cableAcSectionMin.toStringAsFixed(2)} mm²'),
            row('Disjoncteur AC', '${data.disjoncteurAc.toStringAsFixed(0)} A'),

            // ==================== 9. IMPLANTATION ====================
            sectionTitle('9. IMPLANTATION'),
            row('Surface des modules',
                '${data.surfaceTotale.toStringAsFixed(1)} m²'),
            row('Surface au sol', '${data.surfaceAuSol.toStringAsFixed(1)} m²'),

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
              row('Type', 'Monophasé 230 V / 50 Hz'),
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
              row('Sous-total équipements',
                  '${data.budgetSousTotal.toStringAsFixed(0)} \$',
                  bold: true),
              row('Câbles + protections',
                  '${data.budgetCables.toStringAsFixed(0)} \$'),
              row('Installation + logistique',
                  '${data.budgetInstallation.toStringAsFixed(0)} \$'),
              row('TOTAL', '${data.budgetTotal.toStringAsFixed(0)} \$',
                  bold: true),
              row('Coût par Wc',
                  '${data.budgetParWc.toStringAsFixed(2)} \$/Wc'),
            ] else
              row('Statut', 'Prix non renseignés dans le catalogue'),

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
                    '(passage aux LED, réduction du gaspillage, meilleure répartition). Elle permet de réduire la puissance '
                    'crête nécessaire et le coût global de l\'installation. '
                    'Valeurs indicatives obtenues avec des coefficients forfaitaires (-20 % PV, -15 % batterie, -10 % onduleur), '
                    'et non par un nouveau dimensionnement.'),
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
                'Optimisé : ${(data.onduleurPuissanceContinueTotale * 0.9).toStringAsFixed(0)} W'),
            // ✅ Plus de "0 $" quand les prix ne sont pas renseignés
            if (data.budgetDisponible)
              rowWithComment(
                  'Budget estimé',
                  '${data.budgetSousTotal.toStringAsFixed(0)} \$',
                  'Économie estimée : ${(data.budgetSousTotal * 0.2).toStringAsFixed(0)} \$')
            else
              row('Budget estimé', 'Non disponible (prix non renseignés)'),
          ];
        },
      ),
    );

    // ✅ Nom de fichier propre (sans caractères interdits) et daté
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

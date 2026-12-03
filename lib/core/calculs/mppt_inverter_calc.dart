// lib/core/calculs/mppt_inverter_calc.dart

class MpptResult {
  final double courantSortieMppt; // Courant requis vers la batterie (A)
  final double courantMpptRecommande; // Courant avec marge de sécurité (A)
  final bool
      tensionEntreeOk; // Vérifie si Voc du champ PV respecte la limite du MPPT
  final int
      nombreMpptNecessaires; // Si on doit mettre plusieurs MPPT en parallèle

  // NOUVEAU : Pour afficher les détails dans ResultatsPage
  final double tensionMaxMppt; // Tension max du régulateur retenu (V)
  final double courantMaxMppt; // Courant max d'un régulateur unitaire (A)
  final double tensionMiniMppt; // Tension mini de fonctionnement (V)
  final int stringsMaxParMppt; // Strings en parallèle max par régulateur
  final double courantParMppt; // Courant réel par régulateur (A)

  MpptResult({
    required this.courantSortieMppt,
    required this.courantMpptRecommande,
    required this.tensionEntreeOk,
    required this.nombreMpptNecessaires,
    required this.tensionMaxMppt,
    required this.courantMaxMppt,
    required this.tensionMiniMppt,
    required this.stringsMaxParMppt,
    required this.courantParMppt,
  });
}

class InverterResult {
  final double puissanceOnduleurRequise; // Puissance en VA
  final double puissanceOnduleurRecommande; // Puissance avec marge (VA)
  final bool surchargeOk; // Vérifie si le pic de démarrage est supporté
  final bool tensionOk; // Vérifie si la tension du bus est compatible
  final int
      nombreOnduleursNecessaires; // Si on doit mettre plusieurs onduleurs en parallèle

  // NOUVEAU : Pour afficher les détails dans ResultatsPage
  final double puissanceUnitaireOnduleur; // Puissance continue (par onduleur) W
  final double
      puissanceSurchargeOnduleur; // Puissance de surcharge (par onduleur) W
  final double rendementOnduleur; // Rendement de l'onduleur
  final double courantChargeurMax; // Courant chargeur max (par onduleur) A
  final double puissanceContinueTotale; // Puissance continue totale (W)
  final double tensionMiniBanc; // Tension mini du banc (fin de décharge) V
  final double courantDcMaxParOnduleur; // Courant DC max par onduleur (A)

  InverterResult({
    required this.puissanceOnduleurRequise,
    required this.puissanceOnduleurRecommande,
    required this.surchargeOk,
    required this.tensionOk,
    required this.nombreOnduleursNecessaires,
    required this.puissanceUnitaireOnduleur,
    required this.puissanceSurchargeOnduleur,
    required this.rendementOnduleur,
    required this.courantChargeurMax,
    required this.puissanceContinueTotale,
    required this.tensionMiniBanc,
    required this.courantDcMaxParOnduleur,
  });
}

class MpptInverterCalculator {
  // ==========================================
  // 1. DIMENSIONNEMENT DU RÉGULATEUR MPPT (Chapitre 7)
  // ==========================================
  static MpptResult calculerMppt({
    required double puissanceCreePv, // Puissance totale du champ PV (Wc)
    required double tensionBus, // Tension du bus batterie (V)
    required double tensionVocFroidChamp, // Voc total d'un string à froid (V)
    required double
        tensionMaxMppt, // Tension d'entrée max supportée par le MPPT (V)
    required double
        courantMaxMpptUnitaire, // Courant max d'un seul MPPT (ex: 60A)
    double tensionMiniMppt = 15.0, // NOUVEAU : tension mini de fonctionnement
    int stringsMaxParMppt = 3, // NOUVEAU : strings max par régulateur
  }) {
    // 1. Courant de sortie théorique (I = P / U)
    double courantSortie = puissanceCreePv / tensionBus;

    // 2. Marge de sécurité de 1.25 (25%)
    double courantRecommande = courantSortie * 1.25;

    // 3. Vérification de la tension d'entrée
    bool tensionOk = tensionVocFroidChamp <= tensionMaxMppt;

    // ✅ CORRECTION TECHNIQUE : Plafonnement du courant pour un régulateur réaliste
    // Un régulateur physique dépasse rarement 200A. Si le catalogue a 600A,
    // on le plafonne à 200A pour que le calcul reste réaliste.
    double courantMaxRealiste =
        courantMaxMpptUnitaire > 200 ? 200 : courantMaxMpptUnitaire;

    // 4. Combien de MPPT faut-il mettre en parallèle ?
    int nombreMppt = (courantRecommande / courantMaxRealiste).ceil();
    if (nombreMppt < 1) nombreMppt = 1;

    // NOUVEAU : Courant réel par MPPT
    double courantParMppt = courantRecommande / nombreMppt;

    return MpptResult(
      courantSortieMppt: courantSortie,
      courantMpptRecommande: courantRecommande,
      tensionEntreeOk: tensionOk,
      nombreMpptNecessaires: nombreMppt,
      tensionMaxMppt: tensionMaxMppt,
      courantMaxMppt: courantMaxRealiste, // On affiche la valeur plafonnée
      tensionMiniMppt: tensionMiniMppt,
      stringsMaxParMppt: stringsMaxParMppt,
      courantParMppt: courantParMppt,
    );
  }

  // ==========================================
  // 2. DIMENSIONNEMENT DE L'ONDULEUR (Chapitre 8)
  // ==========================================
  static InverterResult calculerOnduleur({
    required double puissanceSimultaneeMax, // Puissance max des charges (W)
    required double picDemarrageMax, // Surcharge de démarrage max (W)
    required double facteurPuissance, // Cos phi (ex: 0.8)
    required double
        puissanceUnitaireOnduleur, // Puissance nominale (ex: 3000 VA)
    required double surchargeMaxOnduleur, // Surcharge max supportée (ex: 2.0)
    required double tensionBus, // Tension du bus batterie (ex: 48V)
    required double tensionOnduleur, // Tension d'entrée de l'onduleur
    double rendementOnduleur = 0.88, // NOUVEAU : rendement de l'onduleur
    double courantChargeurMax = 20.0, // NOUVEAU : courant chargeur max (A)
    double tensionMiniBanc = 0.875, // NOUVEAU : tension mini / Vnom (ex: 0.875)
  }) {
    // 1. Conversion W → VA
    double puissanceRequiseVA = puissanceSimultaneeMax / facteurPuissance;

    // 2. Marge de sécurité de 1.25 (25%)
    double puissanceRecommandeVA = puissanceRequiseVA * 1.25;

    // 3. Vérification de la surcharge
    double capaciteSurcharge = puissanceUnitaireOnduleur * surchargeMaxOnduleur;
    bool surchargeOk = picDemarrageMax <= capaciteSurcharge;

    // 4. Vérification de la tension
    bool tensionOk = (tensionBus == tensionOnduleur);

    // 5. Nombre d'onduleurs nécessaires
    int nombreOnduleurs =
        (puissanceRecommandeVA / puissanceUnitaireOnduleur).ceil();
    if (nombreOnduleurs < 1) nombreOnduleurs = 1;

    // NOUVEAU : Calculs des valeurs pour l'affichage
    double puissanceSurchargeOnduleur =
        puissanceUnitaireOnduleur * surchargeMaxOnduleur;
    double puissanceContinueTotale =
        nombreOnduleurs * puissanceUnitaireOnduleur;
    double tensionMiniBancV = tensionBus * tensionMiniBanc;
    double courantDcMaxParOnduleur =
        puissanceUnitaireOnduleur / (tensionMiniBancV * rendementOnduleur);

    return InverterResult(
      puissanceOnduleurRequise: puissanceRequiseVA,
      puissanceOnduleurRecommande: puissanceRecommandeVA,
      surchargeOk: surchargeOk,
      tensionOk: tensionOk,
      nombreOnduleursNecessaires: nombreOnduleurs,
      puissanceUnitaireOnduleur: puissanceUnitaireOnduleur,
      puissanceSurchargeOnduleur: puissanceSurchargeOnduleur,
      rendementOnduleur: rendementOnduleur,
      courantChargeurMax: courantChargeurMax,
      puissanceContinueTotale: puissanceContinueTotale,
      tensionMiniBanc: tensionMiniBancV,
      courantDcMaxParOnduleur: courantDcMaxParOnduleur,
    );
  }
}

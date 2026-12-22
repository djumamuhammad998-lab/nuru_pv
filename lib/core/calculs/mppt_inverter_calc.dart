// lib/core/calculs/mppt_inverter_calc.dart

class MpptResult {
  final double courantSortieMppt; // Courant requis vers la batterie (A)
  final double courantMpptRecommande; // Courant avec marge de sécurité (A)
  final bool
      tensionEntreeOk; // Vérifie si Voc du champ PV respecte la limite du MPPT
  final int
      nombreMpptNecessaires; // Si on doit mettre plusieurs MPPT en parallèle

  // Pour afficher les détails dans ResultatsPage
  final double tensionMaxMppt; // Tension max du régulateur retenu (V)
  final double courantMaxMppt; // Courant max d'un régulateur unitaire (A)
  final double tensionMiniMppt; // Tension mini de fonctionnement (V)
  final int stringsMaxParMppt; // Strings en parallèle max par régulateur
  final double courantParMppt; // Courant réel par régulateur (A)

  // Détail du calcul du nombre de régulateurs (facultatif)
  final int nbParCourant; // selon le courant de sortie
  final int nbParStrings; // selon le nombre de strings par régulateur
  final String critereLimitant; // 'courant' ou 'strings'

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
    this.nbParCourant = 0,
    this.nbParStrings = 0,
    this.critereLimitant = 'courant',
  });
}

class InverterResult {
  final double puissanceOnduleurRequise; // Puissance continue requise (VA)
  final double puissanceOnduleurRecommande; // Avec marge de protection (VA)
  final bool surchargeOk; // Vérifie si le pic de démarrage est supporté
  final bool tensionOk; // Vérifie si la tension du bus est compatible
  final int
      nombreOnduleursNecessaires; // Si on doit mettre plusieurs onduleurs en parallèle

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
    double tensionMiniMppt = 15.0, // Tension mini de fonctionnement
    int stringsMaxParMppt = 3, // Strings max par régulateur
    int stringsEnParallele = 0, // Np du champ DC (0 = critère ignoré)
  }) {
    // 1. Courant de sortie théorique (I = P / U)
    double courantSortie = puissanceCreePv / tensionBus;

    // 2. Marge de sécurité de 1.25 (25%)
    double courantRecommande = courantSortie * 1.25;

    // 3. Vérification de la tension d'entrée
    bool tensionOk = tensionVocFroidChamp <= tensionMaxMppt;

    // Plafonnement du courant pour un régulateur réaliste (max 200 A)
    double courantMaxRealiste =
        courantMaxMpptUnitaire > 200 ? 200 : courantMaxMpptUnitaire;

    // 4. Combien de MPPT faut-il mettre en parallèle ?
    //    Deux critères : le courant de sortie ET le nombre de strings que
    //    chaque régulateur accepte. On prend le plus contraignant.
    final int nbParCourant = (courantRecommande / courantMaxRealiste).ceil();
    final int stringsMax = stringsMaxParMppt < 1 ? 1 : stringsMaxParMppt;
    final int nbParStrings =
        stringsEnParallele > 0 ? (stringsEnParallele / stringsMax).ceil() : 0;
    int nombreMppt = nbParCourant > nbParStrings ? nbParCourant : nbParStrings;
    if (nombreMppt < 1) nombreMppt = 1;
    final String critere = nbParStrings > nbParCourant ? 'strings' : 'courant';

    // Courant réel par MPPT
    double courantParMppt = courantRecommande / nombreMppt;

    return MpptResult(
      courantSortieMppt: courantSortie,
      courantMpptRecommande: courantRecommande,
      tensionEntreeOk: tensionOk,
      nombreMpptNecessaires: nombreMppt,
      tensionMaxMppt: tensionMaxMppt,
      courantMaxMppt: courantMaxRealiste,
      tensionMiniMppt: tensionMiniMppt,
      stringsMaxParMppt: stringsMaxParMppt,
      courantParMppt: courantParMppt,
      nbParCourant: nbParCourant < 1 ? 1 : nbParCourant,
      nbParStrings: nbParStrings,
      critereLimitant: critere,
    );
  }

  // ==========================================
  // 2. DIMENSIONNEMENT DE L'ONDULEUR (Chapitre 8)
  // ==========================================
  //
  // RÈGLE UNIQUE (identique à la page Résultats) :
  //  - puissance continue requise = P_simultanée × 1,10 (déjà calculée
  //    par l'appelant : puissanceContinueRequiseW)
  //  - la pointe de démarrage (P_simultanée + surcharge du plus gros
  //    appareil) est couverte par la SURCHARGE de l'onduleur, elle n'est
  //    PAS ajoutée à la puissance continue.
  //  - nombre d'onduleurs = max(besoin continu, besoin de pointe)
  static InverterResult calculerOnduleur({
    required double puissanceContinueRequiseW, // P_sim × 1,10 (W)
    required double picTotalW, // P_sim + surcharge de démarrage (W)
    required double facteurPuissance, // Cos phi (ex: 0.8), pour l'affichage VA
    required double puissanceUnitaireOnduleur, // Puissance nominale (W)
    required double surchargeMaxOnduleur, // Surcharge max supportée (ex: 2.0)
    required double tensionBus, // Tension du bus batterie (ex: 48V)
    required double tensionOnduleur, // Tension d'entrée de l'onduleur
    double rendementOnduleur = 0.88,
    double courantChargeurMax = 20.0,
    double tensionMiniBanc = 0.875, // tension mini / Vnom (ex: 0.875)
  }) {
    final double surcharge =
        surchargeMaxOnduleur > 1.0 ? surchargeMaxOnduleur : 1.0;

    // 1. Besoin continu en VA (affichage et courant AC)
    final double puissanceRequiseVA =
        puissanceContinueRequiseW / facteurPuissance;

    // 2. Marge de protection AC (disjoncteur) : 25 % sur le courant
    final double puissanceRecommandeVA = puissanceRequiseVA * 1.25;

    // 3. Nombre d'onduleurs : besoin continu ET besoin de pointe
    final int nbContinu =
        (puissanceContinueRequiseW / puissanceUnitaireOnduleur).ceil();
    final int nbPointe =
        (picTotalW / (puissanceUnitaireOnduleur * surcharge)).ceil();
    int nombreOnduleurs = nbContinu > nbPointe ? nbContinu : nbPointe;
    if (nombreOnduleurs < 1) nombreOnduleurs = 1;

    // 4. Vérifications sur l'ensemble des onduleurs retenus
    final double capaciteSurchargeTotale =
        nombreOnduleurs * puissanceUnitaireOnduleur * surcharge;
    final bool surchargeOk = picTotalW <= capaciteSurchargeTotale;
    final bool tensionOk = (tensionBus == tensionOnduleur);

    // 5. Valeurs d'affichage
    final double puissanceSurchargeOnduleur =
        puissanceUnitaireOnduleur * surcharge;
    final double puissanceContinueTotale =
        nombreOnduleurs * puissanceUnitaireOnduleur;
    final double tensionMiniBancV = tensionBus * tensionMiniBanc;
    final double courantDcMaxParOnduleur =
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

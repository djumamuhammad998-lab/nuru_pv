class SiteData {
  final String nom;
  final double pshDefavorable;
  final double pshMoyen;
  final double tempMax;
  final double tempMin;
  final double latitude;
  final double longitude;
  final double altitude;

  // --- NOUVEAUX CHAMPS (Optionnels pour ne pas casser le code existant) ---
  final String province;
  final double pshStandard;
  final double pshCritique;
  final double tempAmbMoy;
  final String fiabilite;

  SiteData({
    required this.nom,
    required this.pshDefavorable,
    required this.pshMoyen,
    required this.tempMax,
    required this.tempMin,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    // Valeurs par défaut si non fournies
    this.province = '',
    this.pshStandard = 0.0,
    this.pshCritique = 0.0,
    this.tempAmbMoy = 0.0,
    this.fiabilite = 'Estimation indicative',
  });

  // --- VILLE PAR DÉFAUT (Kindu) ---
  static SiteData kindu = SiteData(
    nom: "Kindu",
    pshDefavorable: 4.0,
    pshMoyen: 4.6,
    tempMax: 34.0,
    tempMin: 15.0,
    latitude: -2.95,
    longitude: 25.92,
    altitude: 497,
    province: 'Maniema, RDC',
    pshStandard: 4.0,
    pshCritique: 3.6,
    tempAmbMoy: 25.5,
    fiabilite: 'Valeurs du guide',
  );

  // --- MÉTHODE POUR CONVERTIR EN MAP (Utile pour Hive) ---
  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'pshDefavorable': pshDefavorable,
      'pshMoyen': pshMoyen,
      'tempMax': tempMax,
      'tempMin': tempMin,
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'province': province,
      'pshStandard': pshStandard,
      'pshCritique': pshCritique,
      'tempAmbMoy': tempAmbMoy,
      'fiabilite': fiabilite,
    };
  }

  // --- MÉTHODE POUR CRÉER DEPUIS UN MAP (Utile pour Hive) ---
  factory SiteData.fromMap(Map<dynamic, dynamic> map) {
    return SiteData(
      nom: map['nom'] ?? '',
      pshDefavorable: (map['pshDefavorable'] as num?)?.toDouble() ?? 0.0,
      pshMoyen: (map['pshMoyen'] as num?)?.toDouble() ?? 0.0,
      tempMax: (map['tempMax'] as num?)?.toDouble() ?? 0.0,
      tempMin: (map['tempMin'] as num?)?.toDouble() ?? 0.0,
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      altitude: (map['altitude'] as num?)?.toDouble() ?? 0.0,
      province: map['province'] ?? '',
      pshStandard: (map['pshStandard'] as num?)?.toDouble() ?? 0.0,
      pshCritique: (map['pshCritique'] as num?)?.toDouble() ?? 0.0,
      tempAmbMoy: (map['tempAmbMoy'] as num?)?.toDouble() ?? 0.0,
      fiabilite: map['fiabilite'] ?? 'Estimation indicative',
    );
  }
}

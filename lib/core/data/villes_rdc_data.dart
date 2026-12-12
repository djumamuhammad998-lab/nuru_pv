/// Référentiel des villes de la RDC (26 provinces).
///
/// - Les valeurs climatiques (PSH, températures) sont INDICATIVES.
///   Seules les villes dont les valeurs sont renseignées ci-dessous
///   (Kindu = guide, + 11 villes principales) ont des valeurs "à la main".
///   Pour toutes les autres, VillesService calcule une estimation à partir
///   de la latitude et de l'altitude (voir VillesService.estimerClimat).
/// - À vérifier avec PVGIS avant tout dimensionnement réel.
class VilleRef {
  final String nom;
  final String province; // sans ", RDC"
  final double lat;
  final double lon;
  final int alt;
  final double? pshMoy;
  final double? pshFaible;
  final double? pshStd;
  final double? pshCrit;
  final double? tAmbMoy;
  final double? tMax;
  final double? tMin;
  final bool guide; // true = valeurs du guide (Kindu)

  const VilleRef(
    this.nom,
    this.province,
    this.lat,
    this.lon,
    this.alt, {
    this.pshMoy,
    this.pshFaible,
    this.pshStd,
    this.pshCrit,
    this.tAmbMoy,
    this.tMax,
    this.tMin,
    this.guide = false,
  });

  bool get aValeursCurees => pshMoy != null;
}

class VillesRDCData {
  VillesRDCData._();

  static const List<VilleRef> liste = [
    // ───────── Villes avec valeurs renseignées ─────────
    VilleRef('Kindu', 'Maniema', -2.95, 25.92, 497,
        pshMoy: 4.6,
        pshFaible: 4.0,
        pshStd: 4.0,
        pshCrit: 3.6,
        tAmbMoy: 25.5,
        tMax: 34.0,
        tMin: 15.0,
        guide: true),
    VilleRef('Kinshasa', 'Kinshasa', -4.32, 15.31, 310,
        pshMoy: 4.5,
        pshFaible: 3.6,
        pshStd: 4.0,
        pshCrit: 3.6,
        tAmbMoy: 25.5,
        tMax: 33.0,
        tMin: 16.0),
    VilleRef('Lubumbashi', 'Haut-Katanga', -11.66, 27.48, 1230,
        pshMoy: 5.5,
        pshFaible: 4.6,
        pshStd: 4.9,
        pshCrit: 4.5,
        tAmbMoy: 20.5,
        tMax: 32.0,
        tMin: 5.0),
    VilleRef('Kolwezi', 'Lualaba', -10.72, 25.47, 1450,
        pshMoy: 5.5,
        pshFaible: 4.6,
        pshStd: 4.9,
        pshCrit: 4.5,
        tAmbMoy: 20.5,
        tMax: 31.0,
        tMin: 5.0),
    VilleRef('Goma', 'Nord-Kivu', -1.68, 29.22, 1500,
        pshMoy: 5.0,
        pshFaible: 4.3,
        pshStd: 4.6,
        pshCrit: 4.2,
        tAmbMoy: 20.0,
        tMax: 28.0,
        tMin: 12.0),
    VilleRef('Bukavu', 'Sud-Kivu', -2.50, 28.86, 1500,
        pshMoy: 4.9,
        pshFaible: 4.2,
        pshStd: 4.5,
        pshCrit: 4.1,
        tAmbMoy: 19.5,
        tMax: 27.0,
        tMin: 12.0),
    VilleRef('Kisangani', 'Tshopo', 0.52, 25.19, 400,
        pshMoy: 4.4,
        pshFaible: 3.7,
        pshStd: 4.0,
        pshCrit: 3.6,
        tAmbMoy: 25.0,
        tMax: 33.0,
        tMin: 17.0),
    VilleRef('Mbuji-Mayi', 'Kasaï-Oriental', -6.15, 23.60, 700,
        pshMoy: 5.0,
        pshFaible: 4.1,
        pshStd: 4.5,
        pshCrit: 4.0,
        tAmbMoy: 24.0,
        tMax: 32.0,
        tMin: 14.0),
    VilleRef('Kananga', 'Kasaï-Central', -5.90, 22.42, 650,
        pshMoy: 4.9,
        pshFaible: 4.0,
        pshStd: 4.4,
        pshCrit: 3.9,
        tAmbMoy: 24.0,
        tMax: 32.0,
        tMin: 14.0),
    VilleRef('Kalemie', 'Tanganyika', -5.93, 29.19, 780,
        pshMoy: 5.3,
        pshFaible: 4.5,
        pshStd: 4.8,
        pshCrit: 4.4,
        tAmbMoy: 25.0,
        tMax: 33.0,
        tMin: 16.0),
    VilleRef('Bunia', 'Ituri', 1.56, 30.25, 1280,
        pshMoy: 5.0,
        pshFaible: 4.2,
        pshStd: 4.5,
        pshCrit: 4.1,
        tAmbMoy: 22.0,
        tMax: 30.0,
        tMin: 13.0),
    VilleRef('Matadi', 'Kongo-Central', -5.82, 13.45, 30,
        pshMoy: 4.7,
        pshFaible: 3.7,
        pshStd: 4.1,
        pshCrit: 3.6,
        tAmbMoy: 26.0,
        tMax: 33.0,
        tMin: 18.0),

    // ───────── Kinshasa / Kongo-Central ─────────
    VilleRef('Kasangulu', 'Kongo-Central', -4.57, 15.17, 360),
    VilleRef('Kisantu', 'Kongo-Central', -5.13, 15.10, 480),
    VilleRef('Mbanza-Ngungu', 'Kongo-Central', -5.25, 14.86, 500),
    VilleRef('Lukala', 'Kongo-Central', -5.55, 14.53, 150),
    VilleRef('Boma', 'Kongo-Central', -5.85, 13.05, 10),
    VilleRef('Moanda', 'Kongo-Central', -5.93, 12.35, 10),
    VilleRef('Tshela', 'Kongo-Central', -4.98, 12.93, 150),
    VilleRef('Luozi', 'Kongo-Central', -4.95, 14.13, 400),

    // ───────── Kwango / Kwilu / Mai-Ndombe ─────────
    VilleRef('Kenge', 'Kwango', -4.82, 16.95, 540),
    VilleRef('Kasongo-Lunda', 'Kwango', -6.47, 16.82, 750),
    VilleRef('Popokabaka', 'Kwango', -5.70, 16.60, 500),
    VilleRef('Bandundu', 'Kwilu', -3.32, 17.37, 320),
    VilleRef('Kikwit', 'Kwilu', -5.04, 18.82, 480),
    VilleRef('Idiofa', 'Kwilu', -4.97, 19.60, 560),
    VilleRef('Inongo', 'Mai-Ndombe', -1.95, 18.27, 310),
    VilleRef('Nioki', 'Mai-Ndombe', -2.72, 17.68, 300),
    VilleRef('Kutu', 'Mai-Ndombe', -2.73, 18.15, 300),
    VilleRef('Mushie', 'Mai-Ndombe', -2.97, 16.92, 300),
    VilleRef('Bolobo', 'Mai-Ndombe', -2.17, 16.23, 300),
    VilleRef('Lukolela', 'Équateur', -1.05, 17.18, 310),

    // ───────── Kasaï / Kasaï-Central / Kasaï-Oriental / Lomami / Sankuru ─────────
    VilleRef('Tshikapa', 'Kasaï', -6.42, 20.80, 480),
    VilleRef('Ilebo', 'Kasaï', -4.33, 20.58, 400),
    VilleRef('Mweka', 'Kasaï', -4.85, 21.57, 500),
    VilleRef('Luebo', 'Kasaï', -5.35, 21.42, 600),
    VilleRef('Mwene-Ditu', 'Lomami', -7.00, 23.45, 750),
    VilleRef('Kabinda', 'Lomami', -6.13, 24.48, 800),
    VilleRef('Lusambo', 'Sankuru', -4.97, 23.45, 470),
    VilleRef('Lodja', 'Sankuru', -3.48, 23.43, 460),

    // ───────── Maniema / Kivus ─────────
    VilleRef('Kasongo', 'Maniema', -4.45, 26.67, 500),
    VilleRef('Punia', 'Maniema', -1.37, 26.33, 500),
    VilleRef('Lubutu', 'Maniema', -0.73, 26.58, 500),
    VilleRef('Uvira', 'Sud-Kivu', -3.40, 29.14, 780),
    VilleRef('Baraka', 'Sud-Kivu', -4.10, 29.08, 775),
    VilleRef('Kamituga', 'Sud-Kivu', -3.05, 28.18, 1100),
    VilleRef('Shabunda', 'Sud-Kivu', -2.70, 27.33, 800),
    VilleRef('Butembo', 'Nord-Kivu', 0.14, 29.29, 1350),
    VilleRef('Beni', 'Nord-Kivu', 0.49, 29.47, 1100),
    VilleRef('Rutshuru', 'Nord-Kivu', -1.19, 29.45, 1200),
    VilleRef('Masisi', 'Nord-Kivu', -1.40, 28.82, 1700),
    VilleRef('Lubero', 'Nord-Kivu', -0.15, 29.23, 1700),
    VilleRef('Walikale', 'Nord-Kivu', -1.42, 28.05, 700),

    // ───────── Ituri / Haut-Uele / Bas-Uele / Tshopo ─────────
    VilleRef('Mahagi', 'Ituri', 2.30, 30.97, 1100),
    VilleRef('Aru', 'Ituri', 2.87, 30.83, 1200),
    VilleRef('Mambasa', 'Ituri', 1.36, 29.04, 800),
    VilleRef('Isiro', 'Haut-Uele', 2.77, 27.62, 760),
    VilleRef('Watsa', 'Haut-Uele', 3.04, 29.54, 1000),
    VilleRef('Dungu', 'Haut-Uele', 3.62, 28.57, 700),
    VilleRef('Faradje', 'Haut-Uele', 3.73, 29.72, 700),
    VilleRef('Niangara', 'Haut-Uele', 3.70, 27.88, 700),
    VilleRef('Buta', 'Bas-Uele', 2.80, 24.73, 400),
    VilleRef('Aketi', 'Bas-Uele', 2.74, 23.78, 380),
    VilleRef('Bumba', 'Mongala', 2.19, 22.47, 360),
    VilleRef('Basoko', 'Tshopo', 1.23, 23.60, 380),
    VilleRef('Yangambi', 'Tshopo', 0.77, 24.47, 470),
    VilleRef('Ubundu', 'Tshopo', -0.37, 25.48, 400),
    VilleRef('Opala', 'Tshopo', -1.18, 24.25, 400),
    VilleRef('Banalia', 'Tshopo', 1.55, 25.38, 450),

    // ───────── Équateur / Mongala / Nord-Ubangi / Sud-Ubangi / Tshuapa ─────────
    VilleRef('Mbandaka', 'Équateur', 0.05, 18.26, 320),
    VilleRef('Bikoro', 'Équateur', -0.75, 18.12, 330),
    VilleRef('Basankusu', 'Équateur', 1.23, 19.80, 330),
    VilleRef('Lisala', 'Mongala', 2.15, 21.52, 360),
    VilleRef('Bongandanga', 'Mongala', 1.50, 21.05, 380),
    VilleRef('Gemena', 'Sud-Ubangi', 3.25, 19.77, 400),
    VilleRef('Zongo', 'Sud-Ubangi', 4.35, 18.60, 340),
    VilleRef('Libenge', 'Sud-Ubangi', 3.65, 18.63, 330),
    VilleRef('Budjala', 'Sud-Ubangi', 2.63, 19.72, 380),
    VilleRef('Gbadolite', 'Nord-Ubangi', 4.28, 21.00, 520),
    VilleRef('Businga', 'Nord-Ubangi', 3.33, 20.88, 400),
    VilleRef('Boende', 'Tshuapa', -0.22, 20.87, 350),
    VilleRef('Ikela', 'Tshuapa', -1.12, 23.30, 400),

    // ───────── Tanganyika / Haut-Lomami / Lualaba / Haut-Katanga ─────────
    VilleRef('Kongolo', 'Tanganyika', -5.38, 27.00, 600),
    VilleRef('Nyunzu', 'Tanganyika', -5.95, 28.02, 700),
    VilleRef('Kabalo', 'Tanganyika', -6.05, 26.92, 600),
    VilleRef('Manono', 'Tanganyika', -7.28, 27.42, 650),
    VilleRef('Moba', 'Tanganyika', -7.05, 29.78, 780),
    VilleRef('Kamina', 'Haut-Lomami', -8.74, 24.99, 1100),
    VilleRef('Likasi', 'Haut-Katanga', -10.98, 26.73, 1300),
    VilleRef('Kambove', 'Haut-Katanga', -10.87, 26.60, 1300),
    VilleRef('Kipushi', 'Haut-Katanga', -11.77, 27.25, 1250),
    VilleRef('Kasumbalesa', 'Haut-Katanga', -12.25, 27.80, 1250),
    VilleRef('Sakania', 'Haut-Katanga', -12.73, 28.57, 1250),
    VilleRef('Kasenga', 'Haut-Katanga', -10.37, 28.63, 1000),
    VilleRef('Pweto', 'Haut-Katanga', -8.47, 28.90, 950),
    VilleRef('Fungurume', 'Lualaba', -10.57, 26.30, 1300),
    VilleRef('Dilolo', 'Lualaba', -10.70, 22.35, 1100),
  ];
}

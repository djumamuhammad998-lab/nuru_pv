import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/villes_service.dart';

class VillesPage extends StatefulWidget {
  const VillesPage({super.key});

  @override
  State<VillesPage> createState() => _VillesPageState();
}

class _VillesPageState extends State<VillesPage> {
  late Box _box;
  List<Map<String, dynamic>> _villes = [];
  bool _chargement = true;

  final TextEditingController _rechercheCtrl = TextEditingController();
  String _recherche = '';
  String _provinceFiltre = 'Toutes';

  final ScrollController _scrollVertical = ScrollController();
  final ScrollController _scrollHorizontal = ScrollController();

  static const Color _bleu = Color(0xFF1E3A5F);
  static const Color _vert = Color(0xFF00C853);

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _initialiser();
  }

  @override
  void dispose() {
    _rechercheCtrl.dispose();
    _scrollVertical.dispose();
    _scrollHorizontal.dispose();
    super.dispose();
  }

  // ============================================================
  // DONNÉES
  // ============================================================
  Future<void> _initialiser() async {
    // Ajoute les villes manquantes, répare les anciennes lignes vides
    // et ATTEND l'écriture avant de relire.
    final liste = await VillesService.initialiser(_box);
    if (!mounted) return;
    setState(() {
      _villes = liste;
      _chargement = false;
    });
  }

  void _recharger() {
    setState(() => _villes = VillesService.lireVilles(_box)
      ..sort((a, b) => VillesService.cle(a['nom'].toString())
          .compareTo(VillesService.cle(b['nom'].toString()))));
  }

  bool _estReference(String nom) => VillesService.reference(nom) != null;

  List<String> get _provinces {
    final s = <String>{};
    for (final v in _villes) {
      final p = (v['province'] ?? '').toString();
      if (p.isNotEmpty) s.add(p);
    }
    final l = s.toList()..sort();
    return ['Toutes', ...l];
  }

  List<Map<String, dynamic>> get _villesFiltrees {
    final q = VillesService.cle(_recherche);
    return _villes.where((v) {
      if (_provinceFiltre != 'Toutes' &&
          (v['province'] ?? '').toString() != _provinceFiltre) {
        return false;
      }
      if (q.isEmpty) return true;
      return VillesService.cle(v['nom'].toString()).contains(q) ||
          VillesService.cle((v['province'] ?? '').toString()).contains(q);
    }).toList();
  }

  String _f(dynamic v, int d) {
    final n = VillesService.nombre(v);
    return n == null ? '-' : n.toStringAsFixed(d);
  }

  void _msg(String texte, {Color? couleur}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(texte), backgroundColor: couleur));
  }

  // ============================================================
  // ACTIONS
  // ============================================================
  Future<void> _reparer() async {
    final liste = await VillesService.initialiser(_box);
    if (!mounted) return;
    setState(() => _villes = liste);
    _msg('Table complétée : ${liste.length} villes, aucune cellule vide.',
        couleur: _vert);
  }

  Future<void> _reinitialiser() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tout réinitialiser ?'),
        content: const Text(
            'Les valeurs de toutes les villes du référentiel RDC seront remises '
            'à leur état d\'origine (vos modifications sur ces villes seront '
            'perdues). Les villes que vous avez ajoutées sont conservées.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Réinitialiser')),
        ],
      ),
    );
    if (ok != true) return;
    final liste = await VillesService.reinitialiser(_box);
    if (!mounted) return;
    setState(() => _villes = liste);
    _msg('Villes réinitialisées (${liste.length}).', couleur: _vert);
  }

  Future<void> _supprimer(Map<String, dynamic> v) async {
    final nom = v['nom'].toString();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer $nom ?'),
        content: const Text('Cette ville sera retirée de la liste.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    await VillesService.supprimer(_box, nom);
    _recharger();
  }

  // ============================================================
  // DIALOGUE AJOUT / MODIFICATION
  // ============================================================
  Future<void> _dialogueVille({Map<String, dynamic>? existante}) async {
    final bool edition = existante != null;
    final bool ref = edition && _estReference(existante['nom'].toString());

    String txt(String k, {int d = 2, String def = ''}) {
      if (!edition) return def;
      final v = existante[k];
      if (v == null) return def;
      final n = VillesService.nombre(v);
      return n == null ? v.toString() : n.toStringAsFixed(d);
    }

    final nomC = TextEditingController(text: edition ? existante['nom'] : '');
    final provC = TextEditingController(
        text: edition ? (existante['province'] ?? '').toString() : '');
    final latC = TextEditingController(text: txt('latitude'));
    final lonC = TextEditingController(text: txt('longitude'));
    final altC = TextEditingController(text: txt('altitude', d: 0));
    final pMoyC = TextEditingController(text: txt('pshMoyen', d: 1));
    final pDefC = TextEditingController(text: txt('pshDefavorable', d: 1));
    final pStdC = TextEditingController(text: txt('pshStandard', d: 1));
    final pCritC = TextEditingController(text: txt('pshCritique', d: 1));
    final tAmbC = TextEditingController(text: txt('tempAmbMoy', d: 1));
    final tMaxC = TextEditingController(text: txt('tempMax', d: 0));
    final tMinC = TextEditingController(text: txt('tempMin', d: 0));

    final largeurEcran = MediaQuery.of(context).size.width;
    final double largeurDialogue = math.min(560.0, largeurEcran * 0.92);
    final double largeurChamp = (largeurDialogue - 48 - 12) / 2;

    Widget champ(String label, TextEditingController c,
        {bool texte = false, bool lecture = false, bool pleine = false}) {
      return SizedBox(
        width: pleine ? largeurDialogue - 48 : largeurChamp,
        child: TextField(
          controller: c,
          readOnly: lecture,
          keyboardType: texte
              ? TextInputType.text
              : const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            border: const OutlineInputBorder(),
            filled: lecture,
            fillColor: lecture ? Colors.grey.shade200 : null,
          ),
        ),
      );
    }

    String? erreur;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          void estimer() {
            final lat = VillesService.nombre(latC.text);
            final alt = VillesService.nombre(altC.text) ?? 500;
            if (lat == null) {
              setD(() => erreur = 'Renseignez au moins la latitude.');
              return;
            }
            final e = VillesService.estimerClimat(lat, alt);
            setD(() {
              erreur = null;
              pMoyC.text = e['pshMoyen']!.toStringAsFixed(1);
              pDefC.text = e['pshDefavorable']!.toStringAsFixed(1);
              pStdC.text = e['pshStandard']!.toStringAsFixed(1);
              pCritC.text = e['pshCritique']!.toStringAsFixed(1);
              tAmbC.text = e['tempAmbMoy']!.toStringAsFixed(1);
              tMaxC.text = e['tempMax']!.toStringAsFixed(0);
              tMinC.text = e['tempMin']!.toStringAsFixed(0);
            });
          }

          void restaurer() {
            final r = VillesService.reference(existante!['nom'].toString());
            if (r == null) return;
            final m = VillesService.depuisReference(r);
            setD(() {
              erreur = null;
              latC.text = _f(m['latitude'], 2);
              lonC.text = _f(m['longitude'], 2);
              altC.text = _f(m['altitude'], 0);
              pMoyC.text = _f(m['pshMoyen'], 1);
              pDefC.text = _f(m['pshDefavorable'], 1);
              pStdC.text = _f(m['pshStandard'], 1);
              pCritC.text = _f(m['pshCritique'], 1);
              tAmbC.text = _f(m['tempAmbMoy'], 1);
              tMaxC.text = _f(m['tempMax'], 0);
              tMinC.text = _f(m['tempMin'], 0);
            });
          }

          Future<void> valider() async {
            final nom = nomC.text.trim();
            final lat = VillesService.nombre(latC.text);
            final lon = VillesService.nombre(lonC.text);
            final alt = VillesService.nombre(altC.text);
            final pMoy = VillesService.nombre(pMoyC.text);
            final pDef = VillesService.nombre(pDefC.text);
            final tMax = VillesService.nombre(tMaxC.text);
            final tMin = VillesService.nombre(tMinC.text);

            String? e;
            if (nom.isEmpty) {
              e = 'Le nom est obligatoire.';
            } else if (!edition &&
                _villes.any((v) =>
                    VillesService.cle(v['nom'].toString()) ==
                    VillesService.cle(nom))) {
              e = 'Cette ville existe déjà.';
            } else if (lat == null || lat < -90 || lat > 90) {
              e = 'Latitude invalide (-90 à 90).';
            } else if (lon == null || lon < -180 || lon > 180) {
              e = 'Longitude invalide (-180 à 180).';
            } else if (alt == null) {
              e = 'Altitude invalide.';
            } else if (pMoy == null || pMoy <= 0 || pMoy > 9) {
              e = 'PSH moyen invalide (0 à 9 h/j).';
            } else if (pDef == null || pDef <= 0 || pDef > 9) {
              e = 'PSH faible invalide (0 à 9 h/j).';
            } else if (tMax == null || tMin == null || tMax <= tMin) {
              e = 'T° max doit être supérieure à T° min.';
            }
            if (e != null) {
              setD(() => erreur = e);
              return;
            }

            final m = <String, dynamic>{
              'nom': nom,
              'province': provC.text.trim().isEmpty ? 'RDC' : provC.text.trim(),
              'latitude': lat,
              'longitude': lon,
              'altitude': alt,
              'pshMoyen': pMoy,
              'pshDefavorable': pDef,
              'pshStandard': VillesService.nombre(pStdC.text),
              'pshCritique': VillesService.nombre(pCritC.text),
              'tempAmbMoy': VillesService.nombre(tAmbC.text),
              'tempMax': tMax,
              'tempMin': tMin,
              'fiabilite': VillesService.fiabiliteManuelle,
            };
            await VillesService.enregistrer(_box, m);
            if (ctx.mounted) Navigator.pop(ctx);
            _recharger();
            _msg(edition
                ? 'Ville « $nom » modifiée. Résultats mis à jour.'
                : 'Ville « $nom » ajoutée.');
          }

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Text(
                edition ? 'Modifier ${existante['nom']}' : 'Ajouter une ville'),
            content: SizedBox(
              width: largeurDialogue,
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    champ('Nom de la ville', nomC,
                        texte: true, lecture: edition, pleine: true),
                    champ('Province', provC, texte: true, pleine: true),
                    champ('Latitude (°)', latC),
                    champ('Longitude (°)', lonC),
                    champ('Altitude (m)', altC),
                    champ('T° ambiante moy. (°C)', tAmbC),
                    champ('PSH moyen (h/j)', pMoyC),
                    champ('PSH faible (h/j)', pDefC),
                    champ('PSH standard (h/j)', pStdC),
                    champ('PSH critique (h/j)', pCritC),
                    champ('T° max (°C)', tMaxC),
                    champ('T° min (°C)', tMinC),
                    SizedBox(
                      width: largeurDialogue - 48,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton.icon(
                            onPressed: estimer,
                            icon: const Icon(Icons.auto_fix_high, size: 18),
                            label:
                                const Text('Estimer PSH / T° automatiquement'),
                          ),
                          if (ref)
                            OutlinedButton.icon(
                              onPressed: restaurer,
                              icon: const Icon(Icons.restore, size: 18),
                              label: const Text('Valeurs de référence'),
                            ),
                        ],
                      ),
                    ),
                    if (erreur != null)
                      SizedBox(
                        width: largeurDialogue - 48,
                        child: Text(erreur!,
                            style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Annuler',
                      style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _vert, foregroundColor: Colors.white),
                onPressed: valider,
                child: Text(edition ? 'Enregistrer' : 'Ajouter'),
              ),
            ],
          );
        },
      ),
    );

    for (final c in [
      nomC,
      provC,
      latC,
      lonC,
      altC,
      pMoyC,
      pDefC,
      pStdC,
      pCritC,
      tAmbC,
      tMaxC,
      tMinC
    ]) {
      c.dispose();
    }
  }

  // ============================================================
  // INTERFACE
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final bool mobile = c.maxWidth < 700;
      final double pad = mobile ? 10 : 16;
      final liste = _villesFiltrees;

      return Padding(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _entete(mobile),
            const SizedBox(height: 12),
            _barreOutils(mobile),
            const SizedBox(height: 8),
            Text(
              '${liste.length} ville(s) affichée(s) sur ${_villes.length}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _chargement
                  ? const Center(child: CircularProgressIndicator())
                  : liste.isEmpty
                      ? _vide()
                      : (mobile ? _listeCartes(liste) : _tableau(liste, c)),
            ),
          ],
        ),
      );
    });
  }

  Widget _entete(bool mobile) {
    return Row(
      children: [
        Icon(Icons.location_city, size: mobile ? 30 : 36, color: _bleu),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Données des sites (villes)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: mobile ? 19 : 24,
                      fontWeight: FontWeight.bold,
                      color: _bleu)),
              const Text(
                  'Kindu = valeurs du guide. Autres villes = estimations indicatives à vérifier avec PVGIS.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barreOutils(bool mobile) {
    final recherche = TextField(
      controller: _rechercheCtrl,
      onChanged: (v) => setState(() => _recherche = v),
      decoration: InputDecoration(
        hintText: 'Rechercher une ville ou une province…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _recherche.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _rechercheCtrl.clear();
                  setState(() => _recherche = '');
                }),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    final provinces = _provinces;
    final filtre = DropdownButtonFormField<String>(
      value: provinces.contains(_provinceFiltre) ? _provinceFiltre : 'Toutes',
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Province',
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      items: provinces
          .map((p) => DropdownMenuItem(
              value: p, child: Text(p, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) => setState(() => _provinceFiltre = v ?? 'Toutes'),
    );

    final boutons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: _vert, foregroundColor: Colors.white),
          onPressed: () => _dialogueVille(),
          icon: const Icon(Icons.add_location_alt),
          label: const Text('Ajouter'),
        ),
        OutlinedButton.icon(
          onPressed: _reparer,
          icon: const Icon(Icons.build_circle_outlined),
          label: const Text('Compléter / réparer'),
        ),
        PopupMenuButton<String>(
          tooltip: 'Plus',
          onSelected: (v) {
            if (v == 'reset') _reinitialiser();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
                value: 'reset',
                child: Text('Tout réinitialiser (valeurs de référence)')),
          ],
        ),
      ],
    );

    if (mobile) {
      return Column(children: [
        recherche,
        const SizedBox(height: 8),
        filtre,
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: boutons),
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: recherche),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: filtre),
        const SizedBox(width: 12),
        boutons,
      ],
    );
  }

  Widget _vide() => const Center(
        child: Text('Aucune ville ne correspond à la recherche.',
            style: TextStyle(color: Colors.black54)),
      );

  // ───────── PC / tablette : tableau complet ─────────
  Widget _tableau(List<Map<String, dynamic>> liste, BoxConstraints c) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(builder: (context, cc) {
          return Scrollbar(
            controller: _scrollVertical,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scrollVertical,
              child: Scrollbar(
                controller: _scrollHorizontal,
                thumbVisibility: true,
                notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
                child: SingleChildScrollView(
                  controller: _scrollHorizontal,
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: cc.maxWidth),
                    child: DataTable(
                      horizontalMargin: 12,
                      columnSpacing: 18,
                      dataRowMinHeight: 40,
                      dataRowMaxHeight: 52,
                      headingRowColor:
                          WidgetStateProperty.all(const Color(0xFF2C3E50)),
                      headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                      columns: const [
                        DataColumn(label: Text('Ville')),
                        DataColumn(label: Text('Province')),
                        DataColumn(label: Text('Lat.'), numeric: true),
                        DataColumn(label: Text('Long.'), numeric: true),
                        DataColumn(label: Text('Alt. (m)'), numeric: true),
                        DataColumn(label: Text('PSH Moy'), numeric: true),
                        DataColumn(label: Text('PSH Faible'), numeric: true),
                        DataColumn(label: Text('PSH Std'), numeric: true),
                        DataColumn(label: Text('PSH Crit'), numeric: true),
                        DataColumn(label: Text('T° Moy'), numeric: true),
                        DataColumn(label: Text('T° Max'), numeric: true),
                        DataColumn(label: Text('T° Min'), numeric: true),
                        DataColumn(label: Text('Fiabilité')),
                        DataColumn(label: Text('')),
                      ],
                      rows: List<DataRow>.generate(liste.length, (i) {
                        final v = liste[i];
                        final ref = _estReference(v['nom'].toString());
                        return DataRow(
                          color: WidgetStateProperty.resolveWith<Color?>((s) =>
                              i % 2 == 0
                                  ? Colors.white
                                  : const Color(0xFFF8F9FA)),
                          cells: [
                            DataCell(
                                Text(v['nom'].toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _bleu)),
                                onTap: () => _dialogueVille(existante: v)),
                            DataCell(Text((v['province'] ?? '').toString())),
                            DataCell(Text(_f(v['latitude'], 2))),
                            DataCell(Text(_f(v['longitude'], 2))),
                            DataCell(Text(_f(v['altitude'], 0))),
                            DataCell(Text(_f(v['pshMoyen'], 1))),
                            DataCell(Text(_f(v['pshDefavorable'], 1))),
                            DataCell(Text(_f(v['pshStandard'], 1))),
                            DataCell(Text(_f(v['pshCritique'], 1))),
                            DataCell(Text(_f(v['tempAmbMoy'], 1))),
                            DataCell(Text(_f(v['tempMax'], 0))),
                            DataCell(Text(_f(v['tempMin'], 0))),
                            DataCell(ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: Text((v['fiabilite'] ?? '').toString(),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic)),
                            )),
                            DataCell(Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Modifier',
                                  icon: const Icon(Icons.edit,
                                      size: 18, color: Colors.blue),
                                  onPressed: () => _dialogueVille(existante: v),
                                ),
                                if (!ref)
                                  IconButton(
                                    tooltip: 'Supprimer',
                                    icon: const Icon(Icons.delete,
                                        size: 18, color: Colors.red),
                                    onPressed: () => _supprimer(v),
                                  ),
                              ],
                            )),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ───────── Android / téléphone : cartes ─────────
  Widget _listeCartes(List<Map<String, dynamic>> liste) {
    return ListView.separated(
      itemCount: liste.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final v = liste[i];
        final ref = _estReference(v['nom'].toString());
        return Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              title: Text(v['nom'].toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: _bleu)),
              subtitle: Text(
                '${v['province'] ?? ''} • PSH faible ${_f(v['pshDefavorable'], 1)} h/j',
                style: const TextStyle(fontSize: 12),
              ),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _puce('Latitude', _f(v['latitude'], 2)),
                    _puce('Longitude', _f(v['longitude'], 2)),
                    _puce('Altitude', '${_f(v['altitude'], 0)} m'),
                    _puce('PSH moyen', '${_f(v['pshMoyen'], 1)} h/j'),
                    _puce('PSH faible', '${_f(v['pshDefavorable'], 1)} h/j'),
                    _puce('PSH standard', '${_f(v['pshStandard'], 1)} h/j'),
                    _puce('PSH critique', '${_f(v['pshCritique'], 1)} h/j'),
                    _puce('T° moyenne', '${_f(v['tempAmbMoy'], 1)} °C'),
                    _puce('T° max', '${_f(v['tempMax'], 0)} °C'),
                    _puce('T° min', '${_f(v['tempMin'], 0)} °C'),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Fiabilité : ${v['fiabilite'] ?? ''}',
                      style: const TextStyle(
                          fontSize: 11, fontStyle: FontStyle.italic)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _dialogueVille(existante: v),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Modifier'),
                    ),
                    if (!ref)
                      TextButton.icon(
                        onPressed: () => _supprimer(v),
                        icon: const Icon(Icons.delete,
                            size: 18, color: Colors.red),
                        label: const Text('Supprimer',
                            style: TextStyle(color: Colors.red)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _puce(String label, String valeur) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
          Text(valeur,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// lib/features/simulation/simulation_page.dart

import 'package:flutter/foundation.dart'; // compute
import 'package:flutter/material.dart';
import '../../core/calculs/simulation_engine.dart';

/// Fonction de premier niveau (obligatoire pour compute)
SimResult _executer(SimConfig c) => SimulationEngine.lancer(c);

class SimulationPage extends StatefulWidget {
  final String nomSite;
  final double modeAutorise; // réservé (non utilisé)
  final bool groupeDispo;
  final SimConfig Function(
          ModeSysteme mode, int jours, double scenario, int heuresReseau)
      construire;
  final double facteurPireCas; // pshCritique / pshMoyen
  final ModeSysteme modeInitial;
  final int heuresReseauInitiales;
  const SimulationPage({
    super.key,
    required this.nomSite,
    required this.construire,
    required this.facteurPireCas,
    required this.modeInitial,
    this.heuresReseauInitiales = 12,
    this.groupeDispo = true,
    this.modeAutorise = 0,
  });

  @override
  State<SimulationPage> createState() => _SimulationPageState();
}

class _SimulationPageState extends State<SimulationPage> {
  late ModeSysteme _mode = widget.modeInitial;
  int _jours = 365;
  bool _pireCas = false;
  late double _heuresReseau = widget.heuresReseauInitiales.toDouble();
  bool _enCours = false;
  SimResult? _res;
  String? _erreur;

  bool get _modeAvecReseau =>
      _mode == ModeSysteme.hybrideReseau ||
      _mode == ModeSysteme.hybrideReseauGroupe;

  @override
  void initState() {
    super.initState();
    _lancer();
  }

  Future<void> _lancer() async {
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      final cfg = widget.construire(_mode, _jours,
          _pireCas ? widget.facteurPireCas : 1.0, _heuresReseau.round());
      final r = await compute(_executer, cfg);
      if (!mounted) return;
      setState(() => _res = r);
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur de simulation : $e');
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  String _kwh(double wh) => (wh / 1000).toStringAsFixed(0);

  @override
  Widget build(BuildContext context) {
    final r = _res;
    return Scaffold(
      appBar: AppBar(
        title: Text('Simulation — ${widget.nomSite}'),
        backgroundColor: const Color(0xFF1E3A5F),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _commandes(),
              const SizedBox(height: 16),
              if (_enCours) const LinearProgressIndicator(),
              if (_erreur != null)
                SelectableText(_erreur!,
                    style: const TextStyle(color: Colors.red)),
              if (r != null) ...[
                _indicateurs(r),
                const SizedBox(height: 20),
                const Text('État de charge de la batterie (par jour)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                const Text('Bleu : moyenne du jour   Rouge : minimum du jour',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                Container(
                  height: 260,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: CustomPaint(
                      painter: _SocPainter(r.socJourMoy, r.socJourMin)),
                ),
                const SizedBox(height: 20),
                _tableauMensuel(r),
                const SizedBox(height: 12),
                const Text(
                  'Simulation indicative (modèle simplifié, météo générée ou '
                  'scénario). À utiliser pour comparer des configurations, '
                  'pas comme garantie. Le réseau ne recharge pas la batterie '
                  'et l\'injection au réseau n\'est pas modélisée.',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _commandes() {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<int>(
          value: _jours,
          items: const [
            DropdownMenuItem(value: 30, child: Text('1 mois')),
            DropdownMenuItem(value: 365, child: Text('1 an')),
            DropdownMenuItem(value: 1825, child: Text('5 ans')),
            DropdownMenuItem(value: 3650, child: Text('10 ans')),
          ],
          onChanged: (v) => setState(() => _jours = v ?? 365),
        ),
        DropdownButton<ModeSysteme>(
          value: _mode,
          items: [
            const DropdownMenuItem(
                value: ModeSysteme.autonome, child: Text('Autonome')),
            const DropdownMenuItem(
                value: ModeSysteme.hybrideReseau,
                child: Text('Hybride + réseau')),
            if (widget.groupeDispo) ...const [
              DropdownMenuItem(
                  value: ModeSysteme.hybrideGroupe,
                  child: Text('Hybride + groupe')),
              DropdownMenuItem(
                  value: ModeSysteme.hybrideReseauGroupe,
                  child: Text('Hybride + réseau + groupe')),
            ],
          ],
          onChanged: (v) => setState(() => _mode = v ?? _mode),
        ),
        FilterChip(
          label: const Text('Mauvaise météo (pire cas)'),
          selected: _pireCas,
          onSelected: (v) => setState(() => _pireCas = v),
        ),
        if (_modeAvecReseau)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Row(children: [
              Expanded(
                child: Slider(
                  value: _heuresReseau,
                  min: 0,
                  max: 24,
                  divisions: 24,
                  label: '${_heuresReseau.round()} h',
                  onChanged: (v) => setState(() => _heuresReseau = v),
                ),
              ),
              Text('Réseau ${_heuresReseau.round()} h/j',
                  style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ElevatedButton.icon(
          onPressed: _enCours ? null : _lancer,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Lancer la simulation'),
        ),
      ],
    );
  }

  Widget _carte(String titre, String valeur, {Color? couleur}) {
    final double ecran = MediaQuery.of(context).size.width;
    final double largeurCarte = ecran < 420 ? (ecran - 32 - 12) / 2 : 170;
    return Container(
      width: largeurCarte,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titre,
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 6),
        Text(valeur,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: couleur ?? const Color(0xFF1E3A5F))),
      ]),
    );
  }

  Widget _indicateurs(SimResult r) {
    final bon = r.probabiliteCoupure < 1;
    final double pctCapacite = r.capaciteNominaleWh > 0
        ? 100 * r.capaciteFinaleWh / r.capaciteNominaleWh
        : 0.0;
    final double pctPerdu =
        r.pvTotalWh > 0 ? 100 * r.pertePvWh / r.pvTotalWh : 0.0;
    return Wrap(spacing: 12, runSpacing: 12, children: [
      _carte('Charge servie', '${r.tauxServi.toStringAsFixed(1)} %',
          couleur: r.tauxServi >= 99 ? Colors.green : Colors.red),
      _carte('Part solaire', '${r.tauxSolaire.toStringAsFixed(1)} %'),
      _carte('Probabilité de coupure',
          '${r.probabiliteCoupure.toStringAsFixed(1)} %',
          couleur: bon ? Colors.green : Colors.red),
      _carte('Heures de coupure', '${r.heuresCoupure} h'),
      _carte('Jours batterie au minimum', '${r.joursSocMin} j'),
      _carte('Énergie non servie', '${_kwh(r.nonServiWh)} kWh'),
      _carte('Production PV totale', '${_kwh(r.pvTotalWh)} kWh'),
      _carte('PV perdu (batterie pleine)',
          '${_kwh(r.pertePvWh)} kWh (${pctPerdu.toStringAsFixed(0)} %)',
          couleur: pctPerdu > 25 ? Colors.orange : null),
      _carte('Cycles équivalents', r.cyclesEquivalents.toStringAsFixed(0)),
      _carte('Capacité batterie finale', '${pctCapacite.toStringAsFixed(0)} %'),
      if (r.reseauWh > 0) _carte('Énergie réseau', '${_kwh(r.reseauWh)} kWh'),
      if (r.groupeHeures > 0) ...[
        _carte('Groupe : heures', '${r.groupeHeures.toStringAsFixed(0)} h'),
        _carte('Groupe : carburant', '${r.carburantL.toStringAsFixed(0)} L'),
      ],
    ]);
  }

  Widget _tableauMensuel(SimResult r) {
    final lignes = r.mois.take(36).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Résumé mensuel${r.mois.length > 36 ? ' (36 premiers mois)' : ''}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Mois')),
            DataColumn(label: Text('Charge kWh')),
            DataColumn(label: Text('PV kWh')),
            DataColumn(label: Text('PV perdu kWh')),
            DataColumn(label: Text('Non servi kWh')),
            DataColumn(label: Text('Coupure h')),
            DataColumn(label: Text('Réseau/Groupe kWh')),
            DataColumn(label: Text('Batterie min %')),
          ],
          rows: [
            for (final m in lignes)
              DataRow(cells: [
                DataCell(Text('${m.index + 1}')),
                DataCell(Text(_kwh(m.chargeWh))),
                DataCell(Text(_kwh(m.pvWh))),
                DataCell(Text(_kwh(m.pertePvWh))),
                DataCell(Text(_kwh(m.nonServiWh),
                    style: TextStyle(
                        color: m.nonServiWh > 0 ? Colors.red : null))),
                DataCell(Text('${m.heuresCoupure}',
                    style: TextStyle(
                        color: m.heuresCoupure > 0 ? Colors.red : null))),
                DataCell(Text(_kwh(m.reseauWh + m.groupeWh))),
                DataCell(Text((m.socMin * 100).toStringAsFixed(0))),
              ]),
          ],
        ),
      ),
    ]);
  }
}

class _SocPainter extends CustomPainter {
  final List<double> moy, min;
  _SocPainter(this.moy, this.min);

  void _texte(Canvas canvas, String t, Offset pos, {bool droite = false}) {
    final tp = TextPainter(
      text: TextSpan(
          text: t, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(
        droite ? pos.dx - tp.width : pos.dx, pos.dy - tp.height / 2);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const double gauche = 40, droite = 8, haut = 8, bas = 22;
    final double w = size.width - gauche - droite;
    final double h = size.height - haut - bas;

    final grille = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1;

    // Axe vertical gradué : 100 %, 75 %, 50 %, 25 %, 0 %
    for (int i = 0; i <= 4; i++) {
      final y = haut + h * i / 4;
      canvas.drawLine(Offset(gauche, y), Offset(gauche + w, y), grille);
      _texte(canvas, '${100 - i * 25} %', Offset(gauche - 4, y), droite: true);
    }

    // Axe horizontal : jours
    final int n = moy.length;
    if (n > 1) {
      for (int k = 0; k <= 4; k++) {
        final x = gauche + w * k / 4;
        final jour = ((n - 1) * k / 4).round() + 1;
        canvas.drawLine(Offset(x, haut + h), Offset(x, haut + h + 4), grille);
        _texte(canvas, 'j$jour', Offset(x - 8, haut + h + 12));
      }
    }

    void courbe(List<double> d, Color c) {
      if (d.length < 2) return;
      final p = Paint()
        ..color = c
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (int i = 0; i < d.length; i++) {
        final x = gauche + w * i / (d.length - 1);
        final y = haut + h * (1 - d[i].clamp(0.0, 1.0));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, p);
    }

    courbe(moy, Colors.blue);
    courbe(min, Colors.red);
  }

  @override
  bool shouldRepaint(covariant _SocPainter old) =>
      old.moy != moy || old.min != min;
}

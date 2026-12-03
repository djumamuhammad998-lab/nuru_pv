import 'package:flutter_test/flutter_test.dart';
import 'package:nuru_pv/core/models/load_item.dart';
import 'package:nuru_pv/core/calculs/energy_calculator.dart';

void main() {
  test('Test de l\'Exemple A - Petite maison', () {
    // 1. On recrée les charges de l'Exemple A de votre Excel
    final List<LoadItem> exampleALoads = [
      LoadItem(
        name: 'Ampoule LED 9 W',
        quantity: 3,
        power: 9,
        hoursDay: 0,
        hoursNight: 5,
      ),
      LoadItem(
        name: 'Téléviseur LED 32 po',
        quantity: 1,
        power: 55,
        hoursDay: 0,
        hoursNight: 4,
      ),
      LoadItem(
        name: 'Décodeur',
        quantity: 1,
        power: 15,
        hoursDay: 0,
        hoursNight: 4,
      ),
      LoadItem(
        name: 'Charge téléphone',
        quantity: 2,
        power: 10,
        hoursDay: 3,
        hoursNight: 2,
      ),
      LoadItem(
        name: 'Ordinateur portable',
        quantity: 2,
        power: 65,
        hoursDay: 3,
        hoursNight: 0,
      ),
      // (Facteur de démarrage de 3 pour le ventilateur pour tester la surcharge)
      LoadItem(
        name: 'Ventilateur',
        quantity: 1,
        power: 12,
        hoursDay: 1,
        hoursNight: 3,
        startFactor: 3,
      ),
    ];

    // 2. On lance le calcul
    final result = EnergyCalculator.calculate(exampleALoads);

    // 3. On vérifie que le résultat est exactement 2380 Wh/j
    // (On utilise closeTo pour éviter les erreurs d'arrondi des nombres à virgule)
    expect(result.totalEnergy, closeTo(2380.0, 0.1));
  });
}

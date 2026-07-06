import 'package:flutter_test/flutter_test.dart';
import 'package:healthflow/models/nutrition_model.dart';
import 'package:healthflow/services/nutrition_service.dart';

void main() {
  group('NutritionService Vitals Analysis Tests', () {
    test('Healthy Patient - Should recommend balanced diet and return Healthy condition', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 120, // Normal
        bloodPressureDiastolic: 80, // Normal
        bloodSugar: 90,             // Normal
        heartRate: 75,              // Normal
        bmi: 22,                    // Normal
        cholesterol: 180,           // Normal
        spo2: 98,                   // Normal
      );

      expect(result.condition, equals('Healthy'));
      expect(result.foodsToEat, isNotEmpty);
      expect(result.recipes, isNotEmpty);
      
      // Since perfectly healthy, the recommendation size should be limited but present
      expect(result.foodsToEat.length, lessThanOrEqualTo(10));
    });

    test('Hypertensive Patient - Should detect Hypertension and recommend high Potassium/Magnesium', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 150, // High
        bloodPressureDiastolic: 95, // High
        bloodSugar: 90,
        heartRate: 75,
        bmi: 22,
        cholesterol: 180,
        spo2: 98,
      );

      expect(result.condition, contains('Hypertension'));
      
      // Should avoid high sodium foods (like Pickles or Canned Soup)
      final avoidsSodium = result.foodsToAvoid.any((food) => 
        food.name == 'Pickles' || food.name == 'Canned Soup' || food.name == 'Processed Meats (Bacon)'
      );
      expect(avoidsSodium, isTrue);

      // Should recommend DASH meals
      final hasDashRecipe = result.recipes.any((recipe) => recipe.name.contains('DASH Diet'));
      expect(hasDashRecipe, isTrue);
    });

    test('Diabetic Patient - Should detect Hyperglycemia and avoid sugary foods', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        bloodSugar: 160,            // High
        heartRate: 75,
        bmi: 22,
        cholesterol: 180,
        spo2: 98,
      );

      expect(result.condition, contains('Hyperglycemia'));
      
      // Should avoid sugary drinks/foods
      final avoidsSugar = result.foodsToAvoid.any((food) => 
        food.name == 'Soda' || food.name == 'Bananas' || food.name == 'Oranges'
      );
      expect(avoidsSugar, isTrue);
      
      // Should recommend low glycemic meals
      final hasLowGIRecipe = result.recipes.any((recipe) => recipe.name.contains('Low Glycemic'));
      expect(hasLowGIRecipe, isTrue);
    });

    test('High Cholesterol Patient - Should avoid saturated fats', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        bloodSugar: 90,
        heartRate: 75,
        bmi: 22,
        cholesterol: 240,           // High
        spo2: 98,
      );

      expect(result.condition, contains('High Cholesterol'));
      
      // Should avoid saturated fat foods
      final avoidsSatFat = result.foodsToAvoid.any((food) => 
        food.name == 'Butter' || food.name == 'Red Meat (Steak)' || food.name == 'Processed Meats (Bacon)' || food.name == 'Chips'
      );
      expect(avoidsSatFat, isTrue);
    });

    test('Tachycardic Patient - Should avoid caffeine', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 120,
        bloodPressureDiastolic: 80,
        bloodSugar: 90,
        heartRate: 110,             // High
        bmi: 22,
        cholesterol: 180,
        spo2: 98,
      );

      expect(result.condition, contains('Elevated Heart Rate'));
      
      // Should avoid caffeine
      final avoidsCaffeine = result.foodsToAvoid.any((food) => 
        food.name == 'Coffee' || food.name == 'Soda'
      );
      expect(avoidsCaffeine, isTrue);
    });

    test('Multiple Conditions - Should append conditions correctly', () {
      final result = NutritionService.analyzeVitals(
        bloodPressureSystolic: 160, // High BP
        bloodPressureDiastolic: 95, // High BP
        bloodSugar: 180,            // High Sugar
        heartRate: 110,             // High HR
        bmi: 35,                    // Obese
        cholesterol: 250,           // High Cholesterol
        spo2: 98,
      );

      expect(result.condition, contains('Hypertension'));
      expect(result.condition, contains('Hyperglycemia'));
      expect(result.condition, contains('High Cholesterol'));
      expect(result.condition, contains('Elevated Heart Rate'));
      expect(result.condition, contains('Overweight'));
    });
  });
}

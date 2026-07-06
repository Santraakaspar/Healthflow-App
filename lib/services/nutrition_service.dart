
import '../models/nutrition_model.dart';
import 'dart:math';

class NutritionService {

  // Comprehensive Food Database with Clinical Tags
  // Comprehensive Food Database mapped specifically for Diabetes, HTN, Chol, and BMI
  static final List<RawFoodItem> _foodDatabase = [
    // --- Fruits ---
    RawFoodItem(name: 'Apples', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1567306226416-28f0efdc88ce?w=400', benefit: 'High in fiber, low GI', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Mixed Berries', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1464965911861-746a04b4bca6?w=400', benefit: 'High in antioxidants and fiber', tags: RawFoodTags(highFiber: true, lowGI: true, richVitaminC: true)),
    RawFoodItem(name: 'Guava', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1536511132770-e5058c7e8c46?w=400', benefit: 'Low GI fruit', tags: RawFoodTags(lowGI: true, highFiber: true, richVitaminC: true)),
    RawFoodItem(name: 'Oranges', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1547514701-42782101795e?w=400', benefit: 'Rich in Vitamin C', tags: RawFoodTags(richVitaminC: true, highPotassium: true, lowGI: true)),
    RawFoodItem(name: 'Papaya', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1526318896980-cf78c088247c?w=400', benefit: 'Digestive health', tags: RawFoodTags(richVitaminC: true, highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Pomegranate', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1541345023926-55d6e08bb369?w=400', benefit: 'Heart healthy antioxidants', tags: RawFoodTags(richVitaminC: true, lowGI: true)),
    RawFoodItem(name: 'Mango', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1601493700631-2b16ec4b4716?w=400', benefit: 'Excess sugar-Limit for glucose', tags: RawFoodTags(highSugar: true)),
    RawFoodItem(name: 'Bananas', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=800', benefit: 'High in potassium but sugary in excess', tags: RawFoodTags(highPotassium: true, highSugar: true)), // Still helps BP, but penalized for Diabetes

    // --- Vegetables ---
    RawFoodItem(name: 'Spinach & Leafy Greens', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1576044113067-b52a99582937?w=400', benefit: 'Rich in iron and nitrates', tags: RawFoodTags(highIron: true, highMagnesium: true, highPotassium: true, lowGI: true)),
    RawFoodItem(name: 'Broccoli', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1459411555132-7c15d4381e91?w=400', benefit: 'High fiber, low GI', tags: RawFoodTags(highFiber: true, lowGI: true, richVitaminC: true)),
    RawFoodItem(name: 'Kale', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1524179091875-30f41851221f?w=400', benefit: 'Leafy green superfood', tags: RawFoodTags(highFiber: true, lowGI: true, highIron: true)),
    RawFoodItem(name: 'Carrots', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1598170845058-32b9d6a5da37?w=400', benefit: 'Beta-carotene rich', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Sweet Potatoes', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1525263139841-41cc6246f998?w=400', benefit: 'Good source of potassium', tags: RawFoodTags(highPotassium: true, highFiber: true)),
    RawFoodItem(name: 'Garlic', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1580910051074-3eb694886505?w=400', benefit: 'Heart health benefits', tags: RawFoodTags(lowGI: true)),
    RawFoodItem(name: 'Cucumber & Cabbage', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=400', benefit: 'High fiber', tags: RawFoodTags(lowGI: true, highFiber: true)),
    RawFoodItem(name: 'Pickles', category: 'vegetables', imageUrl: 'https://images.unsplash.com/photo-1589621316382-008455b857cd?w=400', benefit: 'Salty/High Sodium', tags: RawFoodTags(highSodium: true)),

    // --- Grains ---
    RawFoodItem(name: 'Oats', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1623428187969-5da2dcea5ebf?w=400', benefit: 'Beta-glucan lowers cholesterol', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Quinoa & Millets', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?w=400', benefit: 'Complete protein & fiber', tags: RawFoodTags(highFiber: true, lowGI: true, highMagnesium: true)),
    RawFoodItem(name: 'Brown Rice', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1512058560366-cd2429bc09ca?w=800', benefit: 'Whole grain fiber', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Barley', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1536882247184-57481f433bc0?w=400', benefit: 'Cholesterol lowering grain', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'White Rice / Refined Flour', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1536304929831-ee1ca9d44906?w=400', benefit: 'Refined carbs/Spikes sugar', tags: RawFoodTags(highSugar: true)), // Tagged as highSugar to penalize for Diabetes/BMI
    RawFoodItem(name: 'White Bread', category: 'grains', imageUrl: 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400', benefit: 'Refined flour', tags: RawFoodTags(highSugar: true)),
    
    // --- Protein ---
    RawFoodItem(name: 'Fatty fish (Salmon/Sardines/Mackerel)', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=400', benefit: 'Rich in Omega-3', tags: RawFoodTags(highOmega3: true, highPotassium: true, lowGI: true)),
    RawFoodItem(name: 'Chicken Breast', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1604503468506-a8da13d82791?w=400', benefit: 'Lean protein', tags: RawFoodTags(lowGI: true)),
    RawFoodItem(name: 'Tofu', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400', benefit: 'Plant-based lean protein', tags: RawFoodTags(lowGI: true, highMagnesium: true)),
    RawFoodItem(name: 'Lentils & Beans', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1547833075-8015dc3b198b?w=800', benefit: 'Plant protein & fiber', tags: RawFoodTags(highFiber: true, lowGI: true, highIron: true, highMagnesium: true)),
    RawFoodItem(name: 'Chickpeas', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1547833075-8015dc3b198b?w=400', benefit: 'High-fiber legume', tags: RawFoodTags(highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Eggs', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1582200540450-424a64ec9f08?w=400', benefit: 'Nutrient dense protein', tags: RawFoodTags(lowGI: true)),
    RawFoodItem(name: 'Red Meat (Beef, Pork)', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1603048297172-c92544798d5a?w=400', benefit: 'High in saturated fat', tags: RawFoodTags(highSaturatedFat: true, highIron: true)),
    RawFoodItem(name: 'Processed Meats (Bacon, Sausage)', category: 'protein', imageUrl: 'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=400', benefit: 'High sodium & saturated fat', tags: RawFoodTags(highSodium: true, highSaturatedFat: true)),

    // --- Dairy & Fats ---
    RawFoodItem(name: 'Greek Yogurt / Low-fat Dairy', category: 'dairy', imageUrl: 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400', benefit: 'Probiotics & Calcium', tags: RawFoodTags(lowGI: true, highPotassium: true)),
    RawFoodItem(name: 'Avocado', category: 'fruits', imageUrl: 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=800', benefit: 'Healthy fats & potassium', tags: RawFoodTags(highPotassium: true, highMagnesium: true, lowGI: true)),
    RawFoodItem(name: 'Olive Oil', category: 'fats', imageUrl: 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=400', benefit: 'Heart-healthy fats', tags: RawFoodTags(lowGI: true, highOmega3: true)),
    RawFoodItem(name: 'Butter / Full-fat Dairy', category: 'dairy', imageUrl: 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=400', benefit: 'High saturated fat', tags: RawFoodTags(highSaturatedFat: true)),
    RawFoodItem(name: 'Margarine', category: 'fats', imageUrl: 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=400', benefit: 'Trans-fats', tags: RawFoodTags(highSaturatedFat: true)),

    // --- Nuts & Seeds ---
    RawFoodItem(name: 'Almonds', category: 'nuts', imageUrl: 'https://images.unsplash.com/photo-1508840485882-6f296c68ca0b?w=800', benefit: 'Healthy fats & magnesium', tags: RawFoodTags(highMagnesium: true, highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Walnuts', category: 'nuts', imageUrl: 'https://images.unsplash.com/photo-1518561705646-6df093863454?w=800', benefit: 'Omega-3 rich', tags: RawFoodTags(highOmega3: true, highFiber: true, lowGI: true)),
    RawFoodItem(name: 'Chia & Flaxseeds', category: 'nuts', imageUrl: 'https://images.unsplash.com/photo-1512534571991-8849b2f67623?w=400', benefit: 'High fiber & omega-3', tags: RawFoodTags(highFiber: true, highOmega3: true, lowGI: true)),

    // --- Snacks & Drinks (Avoid carefully) ---
    RawFoodItem(name: 'Sugary Drinks (Soda, Juice)', category: 'drinks', imageUrl: 'https://images.unsplash.com/photo-1629203851122-3726ecdf080e?w=400', benefit: 'High sugar', tags: RawFoodTags(highSugar: true)),
    RawFoodItem(name: 'Sweets (Cakes, Pastries, Candies)', category: 'snacks', imageUrl: 'https://images.unsplash.com/photo-1557308536-ee471ef2c390?w=400', benefit: 'High sugar & saturated fat', tags: RawFoodTags(highSugar: true, highSaturatedFat: true)),
    RawFoodItem(name: 'Processed Snacks (Chips, Biscuits)', category: 'snacks', imageUrl: 'https://images.unsplash.com/photo-1621447504864-d8686e12698c?w=400', benefit: 'High sodium and trans-fats', tags: RawFoodTags(highSodium: true, highSaturatedFat: true)),
    RawFoodItem(name: 'Deep Fried Foods', category: 'meals', imageUrl: 'https://images.unsplash.com/photo-1562967914-608f82629710?w=400', benefit: 'High saturated fats', tags: RawFoodTags(highSaturatedFat: true)),
    RawFoodItem(name: 'Fast Food (Pizza, Burgers)', category: 'meals', imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=400', benefit: 'Unhealthy saturated fat/sodium mix', tags: RawFoodTags(highSaturatedFat: true, highSodium: true)), 
    RawFoodItem(name: 'Ice Cream & Desserts', category: 'dairy', imageUrl: 'https://images.unsplash.com/photo-1497034825429-c343d7c6a68f?w=400', benefit: 'High sugar & saturated fat', tags: RawFoodTags(highSugar: true, highSaturatedFat: true)),
    RawFoodItem(name: 'High Calorie Sauces (Mayonnaise)', category: 'fats', imageUrl: 'https://images.unsplash.com/photo-1601625463688-6934c2ab153a?w=400', benefit: 'Calorie dense saturated fats', tags: RawFoodTags(highSaturatedFat: true)),
    RawFoodItem(name: 'Instant Noodles / Packaged Soups', category: 'meals', imageUrl: 'https://images.unsplash.com/photo-1612929633738-8fe44f7ec841?w=400', benefit: 'High sodium & refined carbs', tags: RawFoodTags(highSodium: true, highSugar: true)), // Tag highSugar for refined carbs penalty
    RawFoodItem(name: 'Dark Chocolate', category: 'snacks', imageUrl: 'https://images.unsplash.com/photo-1511381939415-e44015466834?w=400', benefit: 'Rich in magnesium', tags: RawFoodTags(highMagnesium: true, highCaffeine: false, lowGI: true))
  ];


  static NutritionRecommendation analyzeVitals({
    required double bloodPressureSystolic,
    required double bloodPressureDiastolic,
    required double bloodSugar,
    required double heartRate,
    required double bmi,
    required double cholesterol,
    required double spo2,
  }) {
    
    // 1. Identify Severity Levels
    List<String> conditions = [];
    StringBuffer adviceBuffer = StringBuffer();
    List<Recipe> recipes = [];

    // Blood Sugar Severity
    String sugarStatus = 'Normal';
    if (bloodSugar > 180) {
      sugarStatus = 'Severe Hyperglycemia';
      conditions.add(sugarStatus);
    } else if (bloodSugar > 140) {
      sugarStatus = 'Moderate Hyperglycemia';
      conditions.add(sugarStatus);
    }

    // Blood Pressure Severity
    String bpStatus = 'Normal';
    if (bloodPressureSystolic >= 160 || bloodPressureDiastolic >= 100) {
      bpStatus = 'Severe Hypertension';
      conditions.add(bpStatus);
    } else if (bloodPressureSystolic >= 140 || bloodPressureDiastolic >= 90) {
      bpStatus = 'Moderate Hypertension';
      conditions.add(bpStatus);
    }

    // Cholesterol Severity
    String cholStatus = 'Normal';
    if (cholesterol >= 240) {
      cholStatus = 'High Cholesterol';
      conditions.add(cholStatus);
    } else if (cholesterol >= 200) {
      cholStatus = 'Borderline Cholesterol';
      conditions.add(cholStatus);
    }

    // BMI Severity
    String bmiStatus = 'Normal';
    if (bmi >= 30) {
      bmiStatus = 'Obese';
      conditions.add(bmiStatus);
    } else if (bmi >= 25) {
      bmiStatus = 'Overweight';
      conditions.add(bmiStatus);
    }

    // Heart Rate
    if (heartRate > 100) {
      conditions.add('Elevated Heart Rate');
    }

    // --- Scoring Logic ---
    Map<RawFoodItem, int> foodScores = {};

    for (var food in _foodDatabase) {
        int score = 100;

        // Global Guidelines
        if (food.tags.highSugar) score -= 30; 
        if (food.tags.highSodium) score -= 20;
        if (food.tags.highSaturatedFat) score -= 20;
        if (food.tags.highFiber) score += 20;
        if (food.tags.lowGI) score += 15;

        // 1. Diabetes / Glucose Penalties (Severity Based)
        if (sugarStatus == 'Severe Hyperglycemia') {
            if (food.tags.highSugar) score -= 80; // Total -110
            if (!food.tags.lowGI) score -= 40; 
            if (food.tags.highFiber) score += 30;
        } else if (sugarStatus == 'Moderate Hyperglycemia') {
            if (food.tags.highSugar) score -= 50; 
            if (!food.tags.lowGI) score -= 20;
            if (food.tags.highFiber) score += 20;
        }

        // 2. Hypertension Penalties
        if (bpStatus == 'Severe Hypertension') {
            if (food.tags.highSodium) score -= 80;
            if (food.tags.highPotassium) score += 40;
        } else if (bpStatus == 'Moderate Hypertension') {
            if (food.tags.highSodium) score -= 40;
            if (food.tags.highPotassium) score += 20;
        }

        // 3. Cholesterol Penalties
        if (cholStatus == 'High Cholesterol') {
            if (food.tags.highSaturatedFat) score -= 70;
            if (food.tags.highOmega3) score += 40;
        } else if (cholStatus == 'Borderline Cholesterol') {
            if (food.tags.highSaturatedFat) score -= 35;
            if (food.tags.highOmega3) score += 20;
        }

        // 4. Combined Medical logic (Special Bonus/Penalties)
        // Rule: High Sugar + High BMI = Double penalty for sugar/saturated fats
        if ((sugarStatus != 'Normal') && (bmiStatus != 'Normal')) {
            if (food.tags.highSugar || food.tags.highSaturatedFat) score -= 25;
            if (food.tags.highFiber) score += 15;
        }

        // Rule: High BP + High Cholesterol = Double penalty for sodium/saturated fats
        if ((bpStatus != 'Normal') && (cholStatus != 'Normal')) {
            if (food.tags.highSodium || food.tags.highSaturatedFat) score -= 25;
            if (food.tags.highOmega3) score += 15;
        }

        foodScores[food] = score;
    }

    // --- Select & Group Foods ---
    List<FoodItem> recommended = [];
    List<FoodItem> avoid = [];
    
    var sortedFoods = foodScores.keys.toList()
      ..sort((a, b) => foodScores[b]!.compareTo(foodScores[a]!));

    // Fill recommended list
    for (var rawFood in sortedFoods) {
         int score = foodScores[rawFood]!;
         if (score >= 120) {
             recommended.add(FoodItem(
                name: rawFood.name, category: rawFood.category,
                imageUrl: rawFood.imageUrl, benefit: rawFood.benefit, 
                isRecommended: true
            ));
         } else if (score <= 80) {
             String reason = "Based on your health profile";
             if (sugarStatus != 'Normal' && rawFood.tags.highSugar) reason = "High Sugar - Limit for Glucose";
             if (bpStatus != 'Normal' && rawFood.tags.highSodium) reason = "High Sodium - Limit for BP";
             if (cholStatus != 'Normal' && rawFood.tags.highSaturatedFat) reason = "High Saturated Fat - Limit for Cholesterol";
             
             avoid.add(FoodItem(
                name: rawFood.name, category: rawFood.category,
                imageUrl: rawFood.imageUrl, benefit: reason,
                isRecommended: false
            ));
         }
    }
    
    // Safety fallback
    if (recommended.isEmpty) {
       for (int i=0; i<min(5, sortedFoods.length); i++) {
           if (foodScores[sortedFoods[i]]! > 90) {
               recommended.add(FoodItem(
                  name: sortedFoods[i].name, category: sortedFoods[i].category, 
                  imageUrl: sortedFoods[i].imageUrl, benefit: sortedFoods[i].benefit, 
                  isRecommended: true
               ));
           }
       }
    }

    // Randomize within lists as requested for variety
    recommended.shuffle();
    avoid.shuffle();
    
    // --- Generate Advice Snippets ---
    if (sugarStatus != 'Normal') {
        adviceBuffer.writeln(sugarStatus == 'Severe Hyperglycemia' 
          ? '• Strict low glycemic diet. Avoid all refined sugars.'
          : '• Control carbs. Include fiber & low-GI foods.');
        recipes.add(Recipe(
          name: 'Low Glycemic Meals',
          description: 'Stable blood sugar recipes.',
          youtubeUrl: 'https://www.youtube.com/results?search_query=diabetes+friendly+meals',
          imageUrl: 'https://img.youtube.com/vi/3g5Mg-qJ4yI/hqdefault.jpg'
        ));
    }
    if (bpStatus != 'Normal') {
        adviceBuffer.writeln('• Eat heart-healthy potassium rich foods.');
        recipes.add(Recipe(
          name: 'DASH Diet Meal Plan',
          description: 'Low sodium recipes.',
          youtubeUrl: 'https://www.youtube.com/results?search_query=low+sodium+recipes+for+hypertension',
          imageUrl: 'https://img.youtube.com/vi/S0TgwXN3t8g/hqdefault.jpg'
        ));
    }
    if (cholStatus != 'Normal') {
        adviceBuffer.writeln('• Focus on Omega-3 fats and soluble fiber.');
        recipes.add(Recipe(
          name: 'Cholesterol Management Diet',
          description: 'Heart healthy recipes.',
          youtubeUrl: 'https://www.youtube.com/results?search_query=cholesterol+lowering+foods',
          imageUrl: 'https://img.youtube.com/vi/F_S6pD52w6M/hqdefault.jpg'
        ));
    }

    if (conditions.isEmpty) {
        conditions.add('Healthy');
        adviceBuffer.writeln('Great job! Maintain a balanced diet.');
         recipes.add(Recipe(
          name: 'Daily Healthy Meals',
          description: 'Nutritious balanced meal inspirations.',
          youtubeUrl: 'https://www.youtube.com/results?search_query=healthy+meal+prep',
          imageUrl: 'https://img.youtube.com/vi/M9-2f2y7j7Y/hqdefault.jpg'
        ));
    }

    return NutritionRecommendation(
      condition: conditions.join(', '),
      advice: adviceBuffer.toString(),
      foodsToEat: recommended.take(15).toList(),
      foodsToAvoid: avoid.take(15).toList(),
      recipes: recipes,
      vitals: {
        'bloodPressureSystolic': bloodPressureSystolic,
        'bloodPressureDiastolic': bloodPressureDiastolic,
        'bloodSugar': bloodSugar,
        'heartRate': heartRate,
        'bmi': bmi,
        'cholesterol': cholesterol,
        'spo2': spo2,
      },
    );
  }
}

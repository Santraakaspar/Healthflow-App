
class RawFoodTags {
  final bool highSodium;
  final bool highSugar;
  final bool highSaturatedFat;
  final bool highFiber;
  final bool highPotassium;
  final bool highMagnesium;
  final bool highOmega3;
  final bool lowGI;
  final bool highIron;
  final bool richVitaminC;
  final bool highCaffeine;

  RawFoodTags({
    this.highSodium = false,
    this.highSugar = false,
    this.highSaturatedFat = false,
    this.highFiber = false,
    this.highPotassium = false,
    this.highMagnesium = false,
    this.highOmega3 = false,
    this.lowGI = false,
    this.highIron = false,
    this.richVitaminC = false,
    this.highCaffeine = false,
  });
}

class RawFoodItem {
  final String name;
  final String category;
  final String imageUrl;
  final String benefit;
  final RawFoodTags tags;

  RawFoodItem({
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.benefit,
    required this.tags,
  });
}

class FoodItem {
  final String name;
  final String category; // 'fruits', 'vegetables', 'grains', 'protein', 'dairy', 'nuts'
  final String imageUrl;
  final String benefit;
  final bool isRecommended; // true for foods to eat, false for foods to avoid

  FoodItem({
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.benefit,
    required this.isRecommended,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'imageUrl': imageUrl,
        'benefit': benefit,
        'isRecommended': isRecommended,
      };

  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
        name: json['name'],
        category: json['category'],
        imageUrl: json['imageUrl'],
        benefit: json['benefit'],
        isRecommended: json['isRecommended'],
      );
}

class Recipe {
  final String name;
  final String description;
  final String youtubeUrl;
  final String imageUrl;

  Recipe({
    required this.name,
    required this.description,
    required this.youtubeUrl,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'youtubeUrl': youtubeUrl,
    'imageUrl': imageUrl,
  };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
    name: json['name'],
    description: json['description'],
    youtubeUrl: json['youtubeUrl'],
    imageUrl: json['imageUrl'] ?? '',
  );
}

class NutritionRecommendation {
  final String condition;
  final String advice;
  final List<FoodItem> foodsToEat;
  final List<FoodItem> foodsToAvoid;
  final List<Recipe> recipes; // Added recipes
  final Map<String, double> vitals;

  NutritionRecommendation({
    required this.condition,
    required this.advice,
    required this.foodsToEat,
    required this.foodsToAvoid,
    this.recipes = const [],
    required this.vitals,
  });

  Map<String, dynamic> toJson() => {
        'condition': condition,
        'advice': advice,
        'foodsToEat': foodsToEat.map((f) => f.toJson()).toList(),
        'foodsToAvoid': foodsToAvoid.map((f) => f.toJson()).toList(),
        'recipes': recipes.map((r) => r.toJson()).toList(),
        'vitals': vitals,
      };

  factory NutritionRecommendation.fromJson(Map<String, dynamic> json) =>
      NutritionRecommendation(
        condition: json['condition'],
        advice: json['advice'],
        foodsToEat: (json['foodsToEat'] as List)
            .map((f) => FoodItem.fromJson(f))
            .toList(),
        foodsToAvoid: (json['foodsToAvoid'] as List)
            .map((f) => FoodItem.fromJson(f))
            .toList(),
        recipes: (json['recipes'] as List?)
            ?.map((r) => Recipe.fromJson(r))
            .toList() ?? [],
        vitals: Map<String, double>.from(json['vitals']),
      );
}

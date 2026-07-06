
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/nutrition_model.dart';
import '../services/nutrition_service.dart';
import '../services/language_service.dart';

class NutritionScreen extends StatefulWidget {
  final NutritionRecommendation recommendation;

  const NutritionScreen({super.key, required this.recommendation});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  String? _selectedCategory;

  void _toggleCategory(String category) {
    setState(() {
      if (_selectedCategory == category) {
        _selectedCategory = null; // Deselect
      } else {
        _selectedCategory = category;
      }
    });
  }

  List<FoodItem> _filterFoods(List<FoodItem> foods) {
    if (_selectedCategory == null) return foods;
    return foods.where((f) => f.category.toLowerCase() == _selectedCategory!.toLowerCase()).toList();
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final filteredEat = _filterFoods(widget.recommendation.foodsToEat);
    final filteredAvoid = _filterFoods(widget.recommendation.foodsToAvoid);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(languageService.t('nutritionRecommendations')),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Health Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primary.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.health_and_safety,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              languageService.t('healthStatus'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.recommendation.condition.split(', ').map((c) => languageService.t(c.trim())).join(', '),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.recommendation.advice.split('\n').where((l) => l.trim().isNotEmpty).map((l) => languageService.t(l.trim())).join('\n'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            
            // Interactive Categories (Moved per user implication or kept handy for filtering)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildCategoryChip('Fruits', Colors.red, languageService),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Vegetables', Colors.green, languageService),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Grains', Colors.amber, languageService),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Protein', Colors.orange, languageService),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Dairy', Colors.blue, languageService),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Nuts', Colors.brown, languageService),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Responsive Side-by-side or Stacked Foods
            LayoutBuilder(
                builder: (context, constraints) {
                    final bool isDoubleColumn = constraints.maxWidth > 700;
                    final int crossAxisCount = constraints.maxWidth > 1200 ? 4 : (constraints.maxWidth > 400 ? 3 : 2);
                    
                    final content = [
                        // Foods to Eat Column
                        if (filteredEat.isNotEmpty)
                        Container(
                            width: isDoubleColumn ? (constraints.maxWidth / 2 - 20) : constraints.maxWidth,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                children: [
                                    Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                        size: 20,
                                    ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                    languageService.t('foodsToEat'),
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                    ),
                                    ),
                                ],
                                ),
                                const SizedBox(height: 16),
                                GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: isDoubleColumn ? 3 : crossAxisCount,
                                    childAspectRatio: 0.7, 
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                ),
                                itemCount: filteredEat.length,
                                itemBuilder: (context, index) {
                                    return _buildFoodCard(
                                    filteredEat[index],
                                    true,
                                    context,
                                    );
                                },
                                ),
                            ],
                            ),
                        ),

                        if (!isDoubleColumn) const SizedBox(height: 32),

                        // Foods to Avoid Column
                        if (filteredAvoid.isNotEmpty)
                        Container(
                            width: isDoubleColumn ? (constraints.maxWidth / 2 - 20) : constraints.maxWidth,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                children: [
                                    Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                        color: Colors.red.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                        Icons.cancel,
                                        color: Colors.red,
                                        size: 20,
                                    ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                    languageService.t('foodsToAvoid'),
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                    ),
                                    ),
                                ],
                                ),
                                const SizedBox(height: 16),
                                GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: isDoubleColumn ? 3 : crossAxisCount,
                                    childAspectRatio: 0.7,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                ),
                                itemCount: filteredAvoid.length,
                                itemBuilder: (context, index) {
                                    return _buildFoodCard(
                                    filteredAvoid[index],
                                    false,
                                    context,
                                    );
                                },
                                ),
                            ],
                            ),
                        ),
                    ];

                    return isDoubleColumn 
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: content) 
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: content);
                }
            ),
            
          ],
        ),
      ),
    );
  }

  Widget _buildFoodCard(FoodItem food, bool isRecommended, BuildContext context) {
    final languageService = Provider.of<LanguageService>(context, listen: false);
    final catColor = _getCategoryColor(food.category);
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isRecommended
              ? Colors.green.withOpacity(0.25)
              : Colors.red.withOpacity(0.25),
          width: 0.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Food Image
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(9)),
                  child: Image.network(
                    food.imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: catColor.withOpacity(0.08),
                        child: Center(
                          child: Icon(
                            _getCategoryIcon(food.category),
                            size: 36,
                            color: catColor.withOpacity(0.5),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          color: catColor.withOpacity(0.08),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(9)),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _getCategoryIcon(food.category),
                                size: 36,
                                color: catColor.withOpacity(0.7),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Recommend / avoid badge
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isRecommended
                          ? Colors.green.shade500
                          : Colors.red.shade500,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      isRecommended ? Icons.check : Icons.close,
                      color: Colors.white,
                      size: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Food Details
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Food Name
                  Text(
                    languageService.t(food.name),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),

                  // Category label
                  Text(
                    languageService.t(food.category.toLowerCase()).toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      color: catColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),

                  const SizedBox(height: 3),

                  // Benefit
                  Expanded(
                    child: Text(
                      languageService.t(food.benefit),
                      style: TextStyle(
                        fontSize: 10,
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category, Color color, LanguageService lang) {
    bool isSelected = _selectedCategory?.toLowerCase() == category.toLowerCase();
    
    return FilterChip(
        label: Text(lang.t(category.toLowerCase())),
        selected: isSelected,
        onSelected: (bool selected) {
            _toggleCategory(category);
        },
        backgroundColor: color.withOpacity(0.1),
        selectedColor: color.withOpacity(0.3),
        labelStyle: TextStyle(
            fontSize: 12,
            color: isSelected ? color.withOpacity(0.9) : Theme.of(context).colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        checkmarkColor: color,
        side: BorderSide(
            color: isSelected ? color : color.withOpacity(0.2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        visualDensity: VisualDensity.compact,
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'fruits':
        return Icons.apple;
      case 'vegetables':
        return Icons.eco;
      case 'grains':
        return Icons.grain;
      case 'protein':
        return Icons.set_meal;
      case 'dairy':
        return Icons.water_drop;
      case 'nuts':
        return Icons.circle;
      default:
        return Icons.restaurant;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'fruits':
        return Colors.red;
      case 'vegetables':
        return Colors.green;
      case 'grains':
        return Colors.amber;
      case 'protein':
        return Colors.orange;
      case 'dairy':
        return Colors.blue;
      case 'nuts':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }
}

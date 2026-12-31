
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  static const List<Map<String, dynamic>> categories = [
    {
      'title': 'VIP',
      'icon': Icons.workspace_premium_rounded,
      'description': 'VIP Membership',
    },
    {
      'title': 'SVIP',
      'icon': Icons.diamond_rounded,
      'description': 'SVIP Membership',
    },
    {
      'title': 'Frames',
      'icon': Icons.crop_portrait_rounded,
      'description': 'Profile Frames',
    },
    {
      'title': 'Effects',
      'icon': Icons.auto_awesome_rounded,
      'description': 'Profile Effects',
    },
    {
      'title': 'Vehicles',
      'icon': Icons.directions_car_rounded,
      'description': 'Special Vehicles',
    },
    {
      'title': 'Decorations',
      'icon': Icons.card_giftcard_rounded,
      'description': 'Room Decorations',
    },
  ];

  void _openCategory(
    BuildContext context,
    String category,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreCategoryScreen(
          category: category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Fresh Live Store'),
        backgroundColor: AppColors.surface,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.15,
        ),
        itemBuilder: (context, index) {
          final item = categories[index];

          return InkWell(
            onTap: () => _openCategory(
              context,
              item['title'] as String,
            ),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.gold.withValues(
                    alpha: 0.55,
                  ),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item['icon'] as IconData,
                    size: 38,
                    color: AppColors.purple,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item['title'] as String,
                    style: const TextStyle(
                      color: AppColors.deepPurple,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item['description'] as String,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class StoreCategoryScreen extends StatelessWidget {
  final String category;

  const StoreCategoryScreen({
    super.key,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(category),
        backgroundColor: AppColors.surface,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 55,
                color: AppColors.purple,
              ),
              const SizedBox(height: 15),
              Text(
                '$category items',
                style: const TextStyle(
                  color: AppColors.deepPurple,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This category will show available products after the store catalogue and purchase system are connected.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

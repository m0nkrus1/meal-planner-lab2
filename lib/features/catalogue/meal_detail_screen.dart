import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

/// How the screen opens a link. Production uses url_launcher's launchUrl;
/// tests pass a fake, so they can check the Uri and the mode.
typedef UrlLauncher = Future<bool> Function(
  Uri uri, {
  launcher.LaunchMode mode,
});

/// Everything about one meal: image, text, the nested ingredients (R13) and
/// links that open outside the app (R27).
class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({
    required this.meal,
    this.launchUrl = launcher.launchUrl,
    super.key,
  });

  final Meal meal;
  final UrlLauncher launchUrl;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  /// R27: the bool from launchUrl is checked. false, or a link that does not
  /// even parse, tells the user instead of failing silently.
  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    final opened =
        uri != null &&
        await widget.launchUrl(
          uri,
          mode: launcher.LaunchMode.externalApplication,
        );
    if (opened || !mounted) return;
    _showMessage('Не удалось открыть ссылку');
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    return Scaffold(
      // The Navigator adds the back button itself (R28).
      appBar: AppBar(title: Text(meal.name)),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(tag: 'meal-${meal.id}', child: _buildImage(meal.thumb)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._buildHeader(context, meal),
                      ..._buildIngredients(context, meal.ingredients),
                      const SizedBox(height: 24),
                      _buildActions(meal),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String? url) {
    const placeholder = SizedBox(
      height: 240,
      width: double.infinity,
      child: ColoredBox(
        color: Colors.black12,
        child: Icon(Icons.restaurant, size: 48),
      ),
    );
    if (url == null) return placeholder;
    return Image.network(
      url,
      height: 240,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }

  List<Widget> _buildHeader(BuildContext context, Meal meal) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = [meal.category, meal.area].whereType<String>().join(' · ');
    return [
      Text(meal.name, style: textTheme.headlineSmall),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(subtitle, style: textTheme.bodySmall),
      ],
      const SizedBox(height: 16),
      Text(
        meal.instructions ?? 'Инструкции недоступны',
        style: textTheme.bodyMedium,
      ),
    ];
  }

  List<Widget> _buildIngredients(
    BuildContext context,
    List<Ingredient> ingredients,
  ) {
    if (ingredients.isEmpty) return const [];
    return [
      const SizedBox(height: 24),
      Text('Ингредиенты', style: Theme.of(context).textTheme.titleMedium),
      for (final ingredient in ingredients) _buildIngredient(ingredient),
    ];
  }

  Widget _buildIngredient(Ingredient ingredient) {
    final measure = ingredient.measure;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(ingredient.name),
      trailing: measure == null ? null : Text(measure),
    );
  }

  Widget _buildActions(Meal meal) {
    final youtube = meal.youtube;
    final source = meal.source;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (youtube != null)
          OutlinedButton.icon(
            onPressed: () => unawaited(_open(youtube)),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Смотреть видео'),
          ),
        if (source != null)
          OutlinedButton.icon(
            onPressed: () => unawaited(_open(source)),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Источник'),
          ),
        FilledButton(
          onPressed: () => _showMessage('Скоро: добавление в коллекцию'),
          child: const Text('Добавить в коллекцию'),
        ),
      ],
    );
  }
}

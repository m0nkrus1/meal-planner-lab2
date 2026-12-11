import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_display_name.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

/// How the screen opens a link. Production uses url_launcher's launchUrl;
/// tests pass a fake, so they can check the Uri and the mode.
typedef UrlLauncher = Future<bool> Function(
  Uri uri, {
  launcher.LaunchMode mode,
});

/// Everything about one meal: image, text, the nested ingredients (R13) and
/// links that open outside the app (R27).
///
/// The ingredient checkboxes mean "I already have this": the shopping list
/// that goes to the clipboard is everything still unchecked. The ticks live
/// in this State only; they are a note for this visit, not data.
class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({
    required this.meal,
    this.launchUrl = launcher.launchUrl,
    this.onAddToPlan,
    super.key,
  });

  final Meal meal;
  final UrlLauncher launchUrl;

  /// Shows the "Добавить в план" button. The caller owns the flow (it is
  /// below the collection providers; this pushed route is not).
  final VoidCallback? onAddToPlan;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  /// Indexes into meal.ingredients the user already has.
  final _have = <int>{};

  void _toggle(int index, bool? checked) =>
      setState(() => checked ?? false ? _have.add(index) : _have.remove(index));

  /// Copies the unchecked ingredients, one per line, under the meal name.
  Future<void> _copyShoppingList() async {
    final meal = widget.meal;
    final lines = [
      for (final (i, ingredient) in meal.ingredients.indexed)
        if (!_have.contains(i))
          ingredient.measure == null
              ? '• ${ingredient.name}'
              : '• ${ingredient.name} — ${ingredient.measure}',
    ];
    if (lines.isEmpty) {
      _showMessage('Всё уже есть, список пуст');
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: [meal.displayName, ...lines].join('\n')),
    );
    if (!mounted) return;
    _showMessage('Список покупок скопирован (${lines.length})');
  }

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
      appBar: AppBar(title: Text(meal.displayName)),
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
                      if (widget.onAddToPlan case final onAdd?) ...[
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(Icons.playlist_add),
                          label: const Text('Добавить в план'),
                        ),
                      ],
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
      Text(meal.displayName, style: textTheme.headlineSmall),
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
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 24),
      Text('Ингредиенты', style: textTheme.titleMedium),
      Text('Отметьте то, что уже есть', style: textTheme.bodySmall),
      for (final (i, ingredient) in ingredients.indexed)
        _buildIngredient(i, ingredient),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => unawaited(_copyShoppingList()),
        icon: const Icon(Icons.copy_all_outlined),
        label: const Text('Скопировать список покупок'),
      ),
    ];
  }

  Widget _buildIngredient(int index, Ingredient ingredient) {
    final measure = ingredient.measure;
    final have = _have.contains(index);
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: have,
      onChanged: (checked) => _toggle(index, checked),
      title: Text(
        ingredient.name,
        style: have
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      secondary: measure == null ? null : Text(measure),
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
      ],
    );
  }
}

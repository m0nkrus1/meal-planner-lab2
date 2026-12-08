import 'package:flutter/material.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:provider/provider.dart';

/// Puts the number of saved plans on [child] (the tab icon).
class CollectionBadge extends StatelessWidget {
  const CollectionBadge({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // R18, select: this tiny widget cares about ONE number. select rebuilds it
    // only when the count changes, not for every notification of the notifier
    // (an error, a reload that ends with the same list, a change of a field
    // the badge does not show). watch would rebuild it each time.
    final count = context.select<CollectionNotifier, int>(
      (notifier) => notifier.count,
    );
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: child,
    );
  }
}

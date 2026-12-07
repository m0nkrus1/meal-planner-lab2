import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_exception.dart';

// Shared by every list in the app (R21): loading, error with Retry and empty
// live here once, so the catalogue and the collection look and behave the
// same. Three small classes share one file on purpose (the R34 exception).

/// A spinner in the middle of the screen.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// An icon, a message for the failure and a Retry button.
class ErrorView extends StatelessWidget {
  const ErrorView(this.error, {required this.onRetry, super.key});

  final ApiException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, message) = _describe(error);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Exhaustive on purpose (R6): a new ApiException subclass will not compile
  /// until it gets a message here (defence task 2).
  static (IconData, String) _describe(ApiException error) => switch (error) {
    NoConnectionException() => (
      Icons.wifi_off,
      'Нет соединения. Проверьте интернет.',
    ),
    UnauthorizedException() => (Icons.lock_outline, 'Нужно войти снова.'),
    NotFoundException() => (Icons.search_off, 'Ничего не найдено.'),
    ClientErrorException(:final statusCode) => (
      Icons.error_outline,
      'Запрос отклонён (код $statusCode).',
    ),
    ServerException(:final statusCode) => (
      Icons.cloud_off,
      'Сервер недоступен (код $statusCode).',
    ),
    BadResponseException() => (
      Icons.report_problem_outlined,
      'Сервер прислал неожиданный ответ.',
    ),
  };
}

/// A sentence, and an optional action button when both [actionLabel] and
/// [onAction] are given.
class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {this.actionLabel, this.onAction, super.key});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final action = onAction;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant_menu, size: 48),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            if (label != null && action != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: action, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}

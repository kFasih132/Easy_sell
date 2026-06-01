import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/services/ai_analytics_service.dart';
import '../../../core/services/product_service.dart';
import '../../../core/services/transaction_service.dart';
import '../../../features/pos/models/product.dart';
import '../../../features/pos/models/transaction.dart' as tm;
import '../models/ai_analytics_result.dart';

/// Controls force-refresh: flip this boolean to trigger a fresh AI query.
final aiForceRefreshProvider = StateProvider<int>((ref) => 0);

/// Main AI provider. Reads cache from the service layer.
/// Invalidating [aiForceRefreshProvider] triggers a fresh Gemini call.
final aiAnalyticsProvider = FutureProvider.autoDispose<AiAnalyticsResult>((
  ref,
) async {
  final service = ref.read(aiAnalyticsServiceProvider);

  // Watch the refresh counter — when it changes, this provider re-runs.
  final refreshCount = ref.watch(aiForceRefreshProvider);

  // Fetch both transactions and current inventory.
  final transactionsAsync = ref.watch(transactionsProvider);
  final productsAsync = ref.watch(activeProductsProvider);

  final transactions = transactionsAsync.when(
    data: (list) => list,
    loading: () => <tm.Transaction>[],
    error: (_, __) => <tm.Transaction>[],
  );

  final inventory = productsAsync.when(
    data: (list) => list,
    loading: () => <Product>[],
    error: (_, __) => <Product>[],
  );

  // Force refresh only when the counter changed (user tapped refresh button).
  final forceRefresh = refreshCount > 0;

  return service.analyze(
    transactions: transactions,
    currentInventory: inventory,
    forceRefresh: forceRefresh,
  );
});

import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../features/ai/models/ai_analytics_result.dart';
import '../../features/pos/models/product.dart';
import '../../features/pos/models/transaction.dart' as tm;

final aiAnalyticsServiceProvider = Provider<AiAnalyticsService>((ref) {
  return AiAnalyticsService();
});

/// Generates AI-powered NEW product recommendations (items NOT in inventory)
/// using transaction + inventory data, with a 6-hour local storage cache to
/// avoid re-querying Gemini on every page visit or app restart.
class AiAnalyticsService {
  static const String _boxName = 'ai_analytics_cache';
  static const String _cacheKey = 'latest_result';
  static const String _timeKey = 'cached_at';

  // Cache valid for 6 hours
  static const _cacheDuration = Duration(days: 7);

  Future<Box> _getBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      return await Hive.openBox(_boxName);
    }
    return Hive.box(_boxName);
  }

  Future<AiAnalyticsResult?> _getCachedResult() async {
    final box = await _getBox();
    final String? jsonStr = box.get(_cacheKey);
    final int? timestamp = box.get(_timeKey);

    if (jsonStr == null || timestamp == null) return null;

    final cachedAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    if (DateTime.now().difference(cachedAt) > _cacheDuration) {
      await invalidateCache();
      return null;
    }

    try {
      final jsonData = jsonDecode(jsonStr) as Map<String, dynamic>;
      return AiAnalyticsResult.fromJson(jsonData);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveToCache(AiAnalyticsResult result) async {
    final box = await _getBox();
    await box.put(_cacheKey, jsonEncode(result.toJson()));
    await box.put(_timeKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Force-clears the cache so the next call always re-queries Gemini.
  Future<void> invalidateCache() async {
    final box = await _getBox();
    await box.delete(_cacheKey);
    await box.delete(_timeKey);
  }

  // ------------------------------------------------------------------ Schema
  static final Schema _responseSchema = Schema.object(
    properties: {
      'newProductRecommendations': Schema.array(
        items: Schema.object(
          properties: {
            'productName': Schema.string(),
            'category': Schema.string(),
            'whyRecommended': Schema.string(),
            'targetCustomer': Schema.string(),
            'trendBasis': Schema.string(),
            'suggestedPriceRange': Schema.string(),
            'demandLevel': Schema.enumString(
              enumValues: ['high', 'medium', 'low'],
            ),
            'icon': Schema.string(),
          },
        ),
      ),
      'smartTips': Schema.array(
        items: Schema.object(
          properties: {
            'title': Schema.string(),
            'description': Schema.string(),
            'icon': Schema.string(),
            'impactArea': Schema.enumString(
              enumValues: ['pricing', 'inventory', 'customer', 'operations'],
            ),
          },
        ),
      ),
      'analysisSummary': Schema.string(),
      'generatedAt': Schema.string(),
    },
  );

  // ------------------------------------------------------------------ Model
  GenerativeModel _buildModel() {
    return FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash',
      systemInstruction: Content.system(
        """You are a smart retail business advisor.

        TASK: Recommend NEW products this business should ADD to their inventory.
        These must be:
        1. NOT already sold/in inventory (check the list below carefully)
        2. Complementary to existing best-sellers, based on retail patterns
        3. In demand in local/general retail markets or rising trends
        4. Practical for a small business to stock

    Provided BUSINESS DATA (last 30 days):
    - Business ID
    - Total transactions
    - Total revenue
    - Top-selling products
    - Current inventory categories
    - Current inventory products

    RULES:
    - Only suggest items NOT already in inventory (names in the inventory list above)
    - For trendBasis, reference real retail trends ("rising demand post-pandemic", "popular in local convenience stores", "seasonal trend", etc.)
    - For targetCustomer, be specific (e.g. "working professionals buying quick snacks")
    - suggestedPriceRange should be retail selling price (e.g. "PKR 200–250")
    - Suggest 6–8 diverse, genuinely useful new products
    - smartTips: 3–4 actionable, specific business tips based on THIS data
    - analysisSummary: 1–2 sentences explaining what pattern drove these recommendations
    - Set generatedAt to current UTC time in ISO-8601 format
    - icon field: use a single relevant emoji (🥤, 📦, 🧴, etc.)
    - Region and currency is Pakistan
    """,
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _responseSchema,
      ),
    );
  }

  // ------------------------------------------------------------------ Public
  Future<AiAnalyticsResult> analyze({
    required List<tm.Transaction> transactions,
    required List<Product> currentInventory,
    bool forceRefresh = false,
  }) async {
    // Check local storage cache first
    if (!forceRefresh) {
      final cached = await _getCachedResult();
      if (cached != null) return cached;
    }

    final model = _buildModel();

    // ---- Build inventory product name list (for AI to exclude)
    final inventoryNames = currentInventory
        .map((p) => p.name.toLowerCase())
        .toList();
    final inventoryCategories = currentInventory
        .map((p) => p.category)
        .toSet()
        .toList();

    // ---- Aggregate product sales from last 30 days
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final recent = transactions
        .where((t) => t.createdAt.isAfter(cutoff))
        .toList();

    final Map<String, _ProductStats> statsMap = {};
    for (final t in recent) {
      for (final item in t.items) {
        final s = statsMap.putIfAbsent(
          item.name,
          () => _ProductStats(item.name),
        );
        s.qty += item.quantity;
        s.revenue += item.subtotal;
      }
    }

    final topSellers =
        (statsMap.values.toList()..sort((a, b) => b.qty.compareTo(a.qty)))
            .take(15)
            .map((s) => '${s.name} (${s.qty} sold)')
            .join(', ');

    final totalTxns = recent.length;
    final totalRevenue = recent.fold<double>(0, (s, t) => s + t.total);
    final businessId = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';

    final prompt =
        '''
BUSINESS DATA (last 30 days):
- Business ID: $businessId
- Total transactions: $totalTxns
- Total revenue: \$${totalRevenue.toStringAsFixed(2)}
- Top-selling products: $topSellers
- Current inventory categories: ${inventoryCategories.join(', ')}
- Current inventory products: ${inventoryNames.join(', ')}
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text ?? '{}';

    final jsonData = jsonDecode(text) as Map<String, dynamic>;
    final result = AiAnalyticsResult.fromJson(jsonData);

    // Store in local Hive cache
    await _saveToCache(result);

    return result;
  }
}

class _ProductStats {
  final String name;
  int qty = 0;
  double revenue = 0;
  _ProductStats(this.name);
}

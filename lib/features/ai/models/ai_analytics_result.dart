// AI Analytics data models — focused purely on what AI adds uniquely:
// NEW product recommendations (not in inventory) + Operational tips.

class AiAnalyticsResult {
  /// Products NOT currently in inventory that the AI suggests adding.
  final List<NewProductRecommendation> newProductRecommendations;

  /// Operational / business tips the AI generated.
  final List<SmartTip> smartTips;

  /// Summary of what drove these recommendations (shown as context).
  final String analysisSummary;

  /// ISO-8601 timestamp of when AI generated this.
  final DateTime generatedAt;

  const AiAnalyticsResult({
    required this.newProductRecommendations,
    required this.smartTips,
    required this.analysisSummary,
    required this.generatedAt,
  });

  factory AiAnalyticsResult.fromJson(Map<String, dynamic> json) {
    return AiAnalyticsResult(
      newProductRecommendations:
          (json['newProductRecommendations'] as List<dynamic>? ?? [])
              .map(
                (e) => NewProductRecommendation.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList(),
      smartTips: (json['smartTips'] as List<dynamic>? ?? [])
          .map((e) => SmartTip.fromJson(e as Map<String, dynamic>))
          .toList(),
      analysisSummary: json['analysisSummary'] as String? ?? '',
      generatedAt: json['generatedAt'] != null
          ? DateTime.tryParse(json['generatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'newProductRecommendations':
        newProductRecommendations.map((e) => e.toJson()).toList(),
    'smartTips': smartTips.map((e) => e.toJson()).toList(),
    'analysisSummary': analysisSummary,
    'generatedAt': generatedAt.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------

class NewProductRecommendation {
  /// Name of the product to add.
  final String productName;

  /// Suggested category.
  final String category;

  /// Why this product fits this business's sales pattern.
  final String whyRecommended;

  /// Who buys it — complements the customer base.
  final String targetCustomer;

  /// Area/trend basis (e.g. "popular in local markets", "rising nationally").
  final String trendBasis;

  /// Suggested price range.
  final String suggestedPriceRange;

  /// Demand urgency: "high" | "medium" | "low"
  final String demandLevel;

  /// Emoji icon hint.
  final String icon;

  const NewProductRecommendation({
    required this.productName,
    required this.category,
    required this.whyRecommended,
    required this.targetCustomer,
    required this.trendBasis,
    required this.suggestedPriceRange,
    required this.demandLevel,
    required this.icon,
  });

  factory NewProductRecommendation.fromJson(Map<String, dynamic> json) {
    return NewProductRecommendation(
      productName: json['productName'] as String? ?? '',
      category: json['category'] as String? ?? '',
      whyRecommended: json['whyRecommended'] as String? ?? '',
      targetCustomer: json['targetCustomer'] as String? ?? '',
      trendBasis: json['trendBasis'] as String? ?? '',
      suggestedPriceRange: json['suggestedPriceRange'] as String? ?? '',
      demandLevel: json['demandLevel'] as String? ?? 'medium',
      icon: json['icon'] as String? ?? '🛒',
    );
  }

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'category': category,
    'whyRecommended': whyRecommended,
    'targetCustomer': targetCustomer,
    'trendBasis': trendBasis,
    'suggestedPriceRange': suggestedPriceRange,
    'demandLevel': demandLevel,
    'icon': icon,
  };
}

// ---------------------------------------------------------------------------

class SmartTip {
  final String title;
  final String description;
  final String icon;
  final String impactArea; // "pricing" | "inventory" | "customer" | "operations"

  const SmartTip({
    required this.title,
    required this.description,
    required this.icon,
    required this.impactArea,
  });

  factory SmartTip.fromJson(Map<String, dynamic> json) {
    return SmartTip(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? '💡',
      impactArea: json['impactArea'] as String? ?? 'operations',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'icon': icon,
    'impactArea': impactArea,
  };
}

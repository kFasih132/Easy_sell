import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the product info returned from a barcode lookup.
class BarcodeProductInfo {
  final String barcode;
  final String? name;
  final String? brand;
  final String? category;
  final bool found;

  const BarcodeProductInfo({
    required this.barcode,
    this.name,
    this.brand,
    this.category,
    required this.found,
  });

  /// Display-friendly name combining brand + product name.
  String get displayName {
    if (name == null && brand == null) return '';
    if (brand == null) return name!;
    if (name == null) return brand!;
    if (name!.toLowerCase().startsWith(brand!.toLowerCase())) return name!;
    return '$brand $name';
  }
}

/// Service to look up product info by barcode using the Open Food Facts API.
/// Free, no account needed, no API key required.
class BarcodeService {
  static const String _baseUrl = 'https://world.openfoodfacts.org/api/v0/product';

  /// Look up a product by its barcode.
  /// Returns a [BarcodeProductInfo] — check [found] to see if the product exists.
  Future<BarcodeProductInfo> lookupBarcode(String barcode) async {
    try {
      final uri = Uri.parse('$_baseUrl/$barcode.json');
      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'EasySellPOS/1.0 (Flutter app)',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return BarcodeProductInfo(barcode: barcode, found: false);
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final status = data['status'] as int? ?? 0;

      if (status == 0) {
        // Product not found in database
        return BarcodeProductInfo(barcode: barcode, found: false);
      }

      final product = data['product'] as Map<String, dynamic>? ?? {};

      final rawName = product['product_name'] as String?;
      final rawBrand = (product['brands'] as String?)?.split(',').first.trim();
      final rawCategory = _parseCategory(product);

      return BarcodeProductInfo(
        barcode: barcode,
        name: rawName?.isNotEmpty == true ? rawName : null,
        brand: rawBrand?.isNotEmpty == true ? rawBrand : null,
        category: rawCategory,
        found: true,
      );
    } catch (e) {
      // Network error, timeout, parse error — treat as not found
      return BarcodeProductInfo(barcode: barcode, found: false);
    }
  }

  String? _parseCategory(Map<String, dynamic> product) {
    final cats = product['categories_tags'] as List<dynamic>?;
    if (cats == null || cats.isEmpty) return null;

    // Find first English category (en:xxx)
    for (final cat in cats) {
      final s = cat.toString();
      if (s.startsWith('en:')) {
        final label = s.substring(3).replaceAll('-', ' ');
        if (label.isNotEmpty) {
          return label[0].toUpperCase() + label.substring(1);
        }
      }
    }
    return null;
  }
}

final barcodeServiceProvider = Provider<BarcodeService>((_) => BarcodeService());

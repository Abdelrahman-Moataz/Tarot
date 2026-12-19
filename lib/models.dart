import 'dart:convert';
import 'package:flutter/services.dart';

class TarotCard {
  final String id;
  final int number;
  final String arcana;
  final String? suit;
  final String nameAr;
  final String nameEn;
  final List<String> themesAr;
  final String uprightAr;
  final String reversedAr;

  const TarotCard({
    required this.id,
    required this.number,
    required this.arcana,
    required this.suit,
    required this.nameAr,
    required this.nameEn,
    required this.themesAr,
    required this.uprightAr,
    required this.reversedAr,
  });

  String assetPath() => 'assets/cards/$id.webp';
  String reading(bool reversed) => reversed ? reversedAr : uprightAr;
  String get suitLabel {
    switch (suit) {
      case 'wands':
        return 'العصي';
      case 'cups':
        return 'الكؤوس';
      case 'swords':
        return 'السيوف';
      case 'pentacles':
        return 'الدراهم';
      default:
        return 'الكروت الكبيرة';
    }
  }

  factory TarotCard.fromJson(Map<String, dynamic> json) => TarotCard(
        id: json['id'] as String,
        number: json['n'] as int,
        arcana: json['arcana'] as String,
        suit: json['suit'] as String?,
        nameAr: json['name_ar'] as String,
        nameEn: json['name_en'] as String,
        themesAr: (json['themes_ar'] as List).cast<String>(),
        uprightAr: json['upright_ar'] as String,
        reversedAr: json['reversed_ar'] as String,
      );
}

class Deck {
  static List<TarotCard>? _cache;

  static Future<List<TarotCard>> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/cards.json');
    final list = (jsonDecode(raw) as List)
        .map((e) => TarotCard.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }
}

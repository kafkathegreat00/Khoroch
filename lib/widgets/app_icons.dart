// ignore_for_file: type=lint
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Material icons only — iOS/Cupertino is out (Salman, 2026-12-12).
/// Outlined when quiet, filled when selected: M3 nav convention.
/// One colour, ink by default; lime only marks the active state.
class AppIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const AppIcon(this.icon, {super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color ?? InkTone.of(context).text);
}

IconData iconForCategory(String name) {
  switch (name) {
    case 'transport':
      return Icons.directions_bus_outlined;
    case 'food':
      return Icons.restaurant_outlined;
    case 'groceries':
      return Icons.shopping_basket_outlined;
    case 'home':
      return Icons.home_outlined;
    case 'mobile':
      return Icons.smartphone_outlined;
    case 'study':
      return Icons.menu_book_outlined;
    case 'health':
      return Icons.favorite_border;
    case 'gaming':
      return Icons.sports_esports_outlined;
    case 'hangout':
      return Icons.groups_outlined;
    case 'smoking':
      return Icons.smoking_rooms_outlined;
    case 'shopping':
      return Icons.local_mall_outlined;
    case 'gift':
      return Icons.card_giftcard_outlined;
    case 'travel':
      return Icons.flight_outlined;
    case 'bills':
      return Icons.receipt_long_outlined;
    case 'clothes':
      return Icons.checkroom_outlined;
    case 'fitness':
      return Icons.fitness_center_outlined;
    case 'pet':
      return Icons.pets_outlined;
    case 'work':
      return Icons.work_outline;
    case 'heart':
      return Icons.favorite_border;
    default:
      return Icons.receipt_long_outlined;
  }
}

/// Icon names offered when creating/editing a category.
const categoryIconNames = <String>[
  'food',
  'transport',
  'groceries',
  'home',
  'mobile',
  'study',
  'health',
  'gaming',
  'hangout',
  'shopping',
  'gift',
  'travel',
  'bills',
  'clothes',
  'fitness',
  'pet',
  'work',
  'receipt',
];

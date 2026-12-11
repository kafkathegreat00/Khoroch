// ignore_for_file: type=lint
import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';

/// The app's only icon set: standard iOS SF-Symbol-style icons
/// (CupertinoIcons). Thin, minimal, one colour — never filled art,
/// never a colour per icon, never decoration. An icon is ink by
/// default; the charcoal primary is used only for the active tab and
/// the primary action, never to decorate an icon.
class AppIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const AppIcon(this.icon, {super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: size,
      color: color ?? InkTone.of(context).text,
    );
  }
}

/// Category name → one thin standard icon. The names are the same
/// strings stored in CategoryDef.iconName, so saved categories keep
/// working; only the drawing changed.
IconData iconForCategory(String name) {
  switch (name) {
    case 'transport':
      return CupertinoIcons.car_fill;
    case 'food':
      return CupertinoIcons.bag;
    case 'groceries':
      return CupertinoIcons.cart;
    case 'home':
      return CupertinoIcons.house;
    case 'mobile':
      return CupertinoIcons.phone;
    case 'study':
      return CupertinoIcons.book;
    case 'health':
      return CupertinoIcons.heart;
    case 'gaming':
      return CupertinoIcons.gamecontroller;
    case 'hangout':
      return CupertinoIcons.person_2;
    case 'smoking':
      return CupertinoIcons.smoke;
    case 'shopping':
      return CupertinoIcons.tag;
    case 'gift':
      return CupertinoIcons.gift;
    case 'travel':
      return CupertinoIcons.airplane;
    case 'bills':
      return CupertinoIcons.doc_text;
    case 'clothes':
      return CupertinoIcons.tag;
    case 'fitness':
      return CupertinoIcons.bolt;
    case 'pet':
      return CupertinoIcons.heart;
    case 'work':
      return CupertinoIcons.doc_text;
    case 'heart':
      return CupertinoIcons.heart;
    default:
      return CupertinoIcons.doc_text;
  }
}

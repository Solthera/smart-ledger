import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AppIcons {
  static const house = LucideIcons.house;
  static const receiptText = LucideIcons.receiptText;
  static const plus = LucideIcons.plus;
  static const inbox = LucideIcons.inbox;
  static const bell = LucideIcons.bell;
  static const settings = LucideIcons.settings;
  static const pencil = LucideIcons.pencil;
  static const camera = LucideIcons.camera;
  static const calendar = LucideIcons.calendar;
  static const wallet = LucideIcons.wallet;
  static const trash2 = LucideIcons.trash2;
  static const close = LucideIcons.x;
  static const shieldCheck = LucideIcons.shieldCheck;
  static const check = LucideIcons.check;
  static const scanLine = LucideIcons.scanLine;
  static const image = LucideIcons.image;
  static const chevronLeft = LucideIcons.chevronLeft;
  static const chevronDown = LucideIcons.chevronDown;
  static const chevronRight = LucideIcons.chevronRight;
  static const layoutGrid = LucideIcons.layoutGrid;
  static const messageCircle = LucideIcons.messageCircle;
  static const send = LucideIcons.sendHorizontal;

  static const List<String> selectableCategoryIcons = [
    'utensils',
    'coffee',
    'shopping-bag',
    'car',
    'clapperboard',
    'bell',
    'wallet',
    'banknote',
    'briefcase',
    'gift',
    'heart',
    'home',
    'graduation-cap',
    'layout-grid',
  ];

  static const Map<String, IconData> _categoryMap = {
    'utensils': LucideIcons.utensils,
    'coffee': LucideIcons.coffee,
    'shopping-bag': LucideIcons.shoppingBag,
    'car': LucideIcons.car,
    'clapperboard': LucideIcons.clapperboard,
    'bell': LucideIcons.bell,
    'wallet': LucideIcons.wallet,
    'banknote': LucideIcons.banknote,
    'briefcase': LucideIcons.briefcase,
    'gift': LucideIcons.gift,
    'heart': LucideIcons.heart,
    'home': LucideIcons.house,
    'graduation-cap': LucideIcons.graduationCap,
    'layout-grid': LucideIcons.layoutGrid,
  };

  static IconData fromName(String slug) =>
      _categoryMap[slug] ?? LucideIcons.layoutGrid;
}

import 'package:flutter/material.dart';

/// Stored by key in the database and in backups: never rename or remove a key.
const categoryLabels = <String, String>{
  'streaming': 'Streaming',
  'software': 'Software',
  'home': 'Hogar',
  'health': 'Salud',
  'transport': 'Transporte',
  'other': 'Otros',
};

/// Suggested icon for each category until the user picks another one.
const categoryIcons = <String, String>{
  'streaming': 'tv',
  'software': 'code',
  'home': 'home',
  'health': 'health',
  'transport': 'car',
  'other': 'card',
};

const subscriptionIcons = <String, IconData>{
  'tv': Icons.live_tv_outlined,
  'movie': Icons.movie_outlined,
  'music': Icons.music_note_outlined,
  'podcast': Icons.podcasts_outlined,
  'games': Icons.sports_esports_outlined,
  'code': Icons.code,
  'cloud': Icons.cloud_outlined,
  'ai': Icons.auto_awesome_outlined,
  'security': Icons.vpn_key_outlined,
  'mail': Icons.mail_outline,
  'home': Icons.home_outlined,
  'power': Icons.bolt_outlined,
  'water': Icons.water_drop_outlined,
  'wifi': Icons.wifi,
  'phone': Icons.smartphone_outlined,
  'health': Icons.favorite_border,
  'gym': Icons.fitness_center_outlined,
  'insurance': Icons.verified_user_outlined,
  'car': Icons.directions_car_outlined,
  'bus': Icons.directions_bus_outlined,
  'news': Icons.newspaper_outlined,
  'book': Icons.menu_book_outlined,
  'school': Icons.school_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'food': Icons.restaurant_outlined,
  'pets': Icons.pets_outlined,
  'donation': Icons.volunteer_activism_outlined,
  'card': Icons.credit_card_outlined,
};

const frequencyLabels = <String, String>{
  'weekly': 'Semanal',
  'monthly': 'Mensual',
  'yearly': 'Anual',
};

/// Next charge after [from]. [anchorDay] keeps "day 31" subscriptions on the
/// last day of short months and back on the 31st afterwards.
DateTime nextCharge(DateTime from, String frequency, int anchorDay) {
  if (frequency == 'weekly') {
    return DateTime(
        from.year, from.month, from.day + 7, from.hour, from.minute);
  }
  final month = from.month + (frequency == 'yearly' ? 12 : 1);
  final lastDay = DateTime(from.year, month + 1, 0).day;
  return DateTime(from.year, month, anchorDay > lastDay ? lastDay : anchorDay,
      from.hour, from.minute);
}

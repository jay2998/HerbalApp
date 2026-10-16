import 'package:flutter/material.dart';

/// Mirrors the hardcoded `CATEGORY_DEFAULTS` list used by the storefront home
/// page so the app presents the same showcase until the catalog has categories.
class ShowcaseCategory {
  const ShowcaseCategory({required this.name, required this.image, required this.icon});

  final String name;
  final String image;
  final IconData icon;
}

const List<ShowcaseCategory> kShowcaseCategories = [
  ShowcaseCategory(
    name: 'Herbal Care',
    image: 'https://images.unsplash.com/photo-1732377449036-3ee4212b2057?auto=format&fit=crop&w=400&q=85',
    icon: Icons.eco_rounded,
  ),
  ShowcaseCategory(
    name: 'Medicine',
    image: 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=400&q=85',
    icon: Icons.medication_outlined,
  ),
  ShowcaseCategory(
    name: 'Vitamins',
    image: 'https://images.unsplash.com/photo-1639772823849-6efbd173043c?auto=format&fit=crop&w=400&q=85',
    icon: Icons.favorite_border_rounded,
  ),
  ShowcaseCategory(
    name: 'Personal Care',
    image: 'https://images.unsplash.com/photo-1556229010-6c3f2c9ca5f8?auto=format&fit=crop&w=400&q=85',
    icon: Icons.spa_outlined,
  ),
  ShowcaseCategory(
    name: 'Health Devices',
    image: 'https://images.unsplash.com/photo-1714642596931-2293df25c4a3?auto=format&fit=crop&w=400&q=85',
    icon: Icons.thermostat_rounded,
  ),
  ShowcaseCategory(
    name: 'Protection',
    image: 'https://images.unsplash.com/photo-1584634731339-252c581abfc5?auto=format&fit=crop&w=400&q=85',
    icon: Icons.health_and_safety_outlined,
  ),
];
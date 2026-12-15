import 'package:flutter/material.dart';

/// A first-launch intro slide managed by the admin — unauthenticated
/// `GET /api/onboarding-slides`. The backend returns only active slides,
/// sorted by `order`.
class OnboardingSlideModel {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final int order;

  /// Optional glyph shown in the orbit art when [imageUrl] is empty
  /// (used by the built-in slides below).
  final IconData? icon;

  const OnboardingSlideModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.order,
    this.icon,
  });

  factory OnboardingSlideModel.fromJson(Map<String, dynamic> json) {
    return OnboardingSlideModel(
      id: (json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      order: json['order'] as int? ?? 0,
    );
  }

  /// Shown on first launch when the admin has not configured any slides in
  /// Admin → App slides. Slides configured by the admin always win.
  static const List<OnboardingSlideModel> defaults = [
    OnboardingSlideModel(
      id: 'default-1',
      title: 'Everything for Education, in One Place',
      subtitle:
          'Textbooks, guides, past papers, worksheets and stationery from trusted sellers.',
      imageUrl: '',
      order: 1,
      icon: Icons.menu_book_rounded,
    ),
    OnboardingSlideModel(
      id: 'default-2',
      title: 'Find Your Class in Seconds',
      subtitle:
          'Browse from Class 1 to O Levels by subject, board and format. Physical books or instant digital downloads.',
      imageUrl: '',
      order: 2,
      icon: Icons.school_rounded,
    ),
    OnboardingSlideModel(
      id: 'default-3',
      title: 'Learn Your Way',
      subtitle:
          'Read digital resources anytime from your Library, or get physical books delivered to your door.',
      imageUrl: '',
      order: 3,
      icon: Icons.local_library_rounded,
    ),
    OnboardingSlideModel(
      id: 'default-4',
      title: 'Sell on Edudeen',
      subtitle:
          'Own a store? Open it in minutes and reach students, parents and teachers across Pakistan.',
      imageUrl: '',
      order: 4,
      icon: Icons.storefront_rounded,
    ),
  ];
}

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class OnboardingStepModel extends Equatable {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final String highlightTag;

  const OnboardingStepModel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.highlightTag,
  });

  @override
  List<Object?> get props => [
        title,
        subtitle,
        icon,
        gradientColors,
        highlightTag,
      ];
}

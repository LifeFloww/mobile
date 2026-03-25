import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusBadge({super.key, required this.status, this.fontSize = 11});

  Color _bg() {
    switch (status.toUpperCase()) {
      case 'VALIDE':
        return AppColors.successLight;
      case 'EN_ATTENTE':
        return AppColors.warningLight;
      case 'REJETE':
        return AppColors.errorLight;
      case 'CRITIQUE':
        return AppColors.errorLight;
      case 'HAUTE':
        return AppColors.warningLight;
      case 'NORMALE':
        return AppColors.infoLight;
      case 'SUSPENDU':
        return const Color(0xFFF3E5F5);
      default:
        return AppColors.accentLight;
    }
  }

  Color _fg() {
    switch (status.toUpperCase()) {
      case 'VALIDE':
        return AppColors.success;
      case 'EN_ATTENTE':
        return AppColors.warning;
      case 'REJETE':
        return AppColors.error;
      case 'CRITIQUE':
        return AppColors.error;
      case 'HAUTE':
        return AppColors.warning;
      case 'NORMALE':
        return AppColors.info;
      case 'SUSPENDU':
        return const Color(0xFF6A1B9A);
      default:
        return AppColors.primary;
    }
  }

  String _label() {
    switch (status.toUpperCase()) {
      case 'EN_ATTENTE':
        return 'En attente';
      case 'VALIDE':
        return 'Validé';
      case 'REJETE':
        return 'Rejeté';
      case 'CRITIQUE':
        return 'Critique';
      case 'HAUTE':
        return 'Haute';
      case 'NORMALE':
        return 'Normale';
      case 'SUSPENDU':
        return 'Suspendu';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bg(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label(),
        style: TextStyle(
          fontSize: fontSize,
          color: _fg(),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

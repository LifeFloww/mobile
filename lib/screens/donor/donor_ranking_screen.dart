import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class DonorRankingScreen extends StatefulWidget {
  const DonorRankingScreen({super.key});

  @override
  State<DonorRankingScreen> createState() => _DonorRankingScreenState();
}

class _DonorRankingScreenState extends State<DonorRankingScreen> {
  List _classement = [];
  bool _loading = true;
  int? _myPosition;
  int _myPoints = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final currentUserId = context.read<AuthProvider>().user?.id;

    try {
      final result = await ApiService.get(ApiConfig.donneurClassement);
      final classement =
          (result['success'] && result['data'] is List)
              ? List.from(result['data'])
              : const [];

      final me = _findCurrentDonor(classement, currentUserId);

      if (!mounted) return;

      setState(() {
        _classement = classement;
        _myPosition = _findCurrentPosition(classement, currentUserId);
        _myPoints = _safeInt(me?['pointsTotal']);
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Map<String, dynamic>? _findCurrentDonor(List classement, int? currentUserId) {
    if (currentUserId == null) return null;

    for (final item in classement) {
      if (item is! Map) continue;
      if (_safeInt(item['utilisateurId']) == currentUserId) {
        return Map<String, dynamic>.from(item);
      }
    }

    return null;
  }

  int? _findCurrentPosition(List classement, int? currentUserId) {
    if (currentUserId == null) return null;

    for (var i = 0; i < classement.length; i++) {
      final item = classement[i];
      if (item is! Map) continue;
      if (_safeInt(item['utilisateurId']) == currentUserId) {
        return i + 1;
      }
    }

    return null;
  }

  int _safeInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  Color _rankColor(int position) {
    if (position == 1) return AppColors.gold;
    if (position == 2) return AppColors.silver;
    if (position == 3) return AppColors.bronze;
    return AppColors.info;
  }

  LinearGradient _rankGradient(int position) {
    if (position == 1) return AppGradients.gold;
    if (position == 2) {
      return const LinearGradient(
        colors: [Color(0xFFBDBDBD), Color(0xFF8D8D8D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    if (position == 3) {
      return const LinearGradient(
        colors: [Color(0xFFA1887F), Color(0xFF8D6E63)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return AppGradients.info;
  }

  String _displayName(Map donor) {
    final prenom = donor['prenom']?.toString().trim() ?? '';
    final nom = donor['nom']?.toString().trim() ?? '';
    final fullName = '$prenom $nom'.trim();
    return fullName.isEmpty ? 'Donneur' : fullName;
  }

  String _initials(Map donor) {
    final name = _displayName(donor);
    final parts = name.split(' ').where((part) => part.isNotEmpty).toList();

    if (parts.isEmpty) return 'D';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Classement',
          style: GoogleFonts.poppins(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: _classement.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 120),
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: const BoxDecoration(
                            color: AppColors.infoLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.leaderboard_rounded,
                            color: AppColors.info,
                            size: 52,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Aucun classement disponible',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h3,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Reessayez apres un rafraichissement.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body2,
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                      children: [
                        if (_myPosition != null) ...[
                          _buildMyRankCard(),
                          const SizedBox(height: 18),
                        ],
                        Text('Top donneurs', style: AppTextStyles.h3),
                        const SizedBox(height: 12),
                        ...List.generate(_classement.length, (index) {
                          final donor = _classement[index];
                          if (donor is! Map) {
                            return const SizedBox.shrink();
                          }

                          final position = index + 1;
                          final currentUserId =
                              context.read<AuthProvider>().user?.id;
                          final isCurrentUser =
                              _safeInt(donor['utilisateurId']) == currentUserId;

                          return _buildRankingTile(
                            donor: Map<String, dynamic>.from(donor),
                            position: position,
                            isCurrentUser: isCurrentUser,
                          );
                        }),
                      ],
                    ),
            ),
    );
  }

  Widget _buildMyRankCard() {
    final position = _myPosition ?? 0;
    final rankColor = _rankColor(position);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: position <= 3 ? _rankGradient(position) : AppGradients.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: rankColor.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.30),
              ),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mon rang',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '#$position',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  'Points',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_myPoints',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingTile({
    required Map<String, dynamic> donor,
    required int position,
    required bool isCurrentUser,
  }) {
    final rankColor = _rankColor(position);
    final points = _safeInt(donor['pointsTotal']);
    final dons = _safeInt(donor['nombreDonsTotal']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCurrentUser ? AppColors.infoLight : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser ? AppColors.info : AppColors.border,
          width: isCurrentUser ? 1.4 : 1,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: position <= 3 ? _rankGradient(position) : null,
              color: position <= 3 ? null : rankColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$position',
              style: GoogleFonts.poppins(
                color: position <= 3 ? Colors.white : rankColor,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: rankColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(donor),
              style: GoogleFonts.poppins(
                color: rankColor,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _displayName(donor),
                        style: AppTextStyles.h4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentUser)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.info,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Moi',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${donor['ville'] ?? 'Ville'}  •  ${donor['groupeSanguin'] ?? '-'}',
                  style: AppTextStyles.caption,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _StatPill(
                      icon: Icons.stars_rounded,
                      label: '$points pts',
                      color: AppColors.primary,
                      background: AppColors.errorLight,
                    ),
                    const SizedBox(width: 8),
                    _StatPill(
                      icon: Icons.water_drop_rounded,
                      label: '$dons dons',
                      color: AppColors.info,
                      background: AppColors.infoLight,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

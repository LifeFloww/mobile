import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:banks/screens/donor/donor_ranking_screen.dart';
import '../../services/api_service.dart';
import '../../config/api_config.dart';
import '../../theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class DonorBadgesScreen extends StatefulWidget {
  const DonorBadgesScreen({super.key});

  @override
  State<DonorBadgesScreen> createState() => _DonorBadgesScreenState();
}

class _DonorBadgesScreenState extends State<DonorBadgesScreen> {
  List _badges = [];
  Map<String, dynamic>? _classement;
  bool _loading = true;

  // Liste prédéfinie de tous les badges possibles et comment les obtenir
  final List<Map<String, dynamic>> _allPossibleBadges = [
    {
      'nom': 'Premier Donneur',
      'description': 'Effectuez votre tout premier don de sang.',
      'niveau': 'Bronze',
      'condition': '1 don effectué',
      'icon': Icons.water_drop_rounded,
      'color': AppColors.bronze,
    },
    {
      'nom': 'Donneur Régulier',
      'description': 'Faites preuve de constance dans vos dons.',
      'niveau': 'Argent',
      'condition': '5 dons effectués',
      'icon': Icons.repeat_rounded,
      'color': AppColors.silver,
    },
    {
      'nom': 'Héros Local',
      'description': 'Un pilier pour la communauté.',
      'niveau': 'Or',
      'condition': '10 dons effectués',
      'icon': Icons.star_rounded,
      'color': AppColors.gold,
    },
    {
      'nom': 'Sauveur de Vies',
      'description': 'Votre impact est immense.',
      'niveau': 'Platine',
      'condition': '20 dons effectués',
      'icon': Icons.health_and_safety_rounded,
      'color': const Color(0xFF607D8B),
    },
    {
      'nom': 'Ambassadeur',
      'description': 'Participez à des campagnes spéciales.',
      'niveau': 'Spécial',
      'condition': 'Participer à 3 campagnes',
      'icon': Icons.campaign_rounded,
      'color': AppColors.info,
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final currentUserId = context.read<AuthProvider>().user?.id;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.get(ApiConfig.donneurBadges),
        ApiService.get(ApiConfig.donneurClassement),
      ]).timeout(const Duration(seconds: 10));

      if (mounted) {
        setState(() {
          _badges = (results[0]['success'] && results[0]['data'] is List)
              ? results[0]['data']
              : [];
          _classement = _buildClassementSummary(
            results[1]['data'],
            currentUserId,
          );
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Map<String, dynamic>? _buildClassementSummary(dynamic data, int? currentUserId) {
    if (currentUserId == null || data is! List) return null;

    for (var i = 0; i < data.length; i++) {
      final item = data[i];
      if (item is! Map) continue;

      final utilisateurId = _safeInt(item['utilisateurId']);
      if (utilisateurId == currentUserId) {
        return {
          ...Map<String, dynamic>.from(item),
          'position': i + 1,
        };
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

  void _showAllBadgesInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text('Guide des Badges', style: AppTextStyles.h2),
              const SizedBox(height: 8),
              Text('Comment obtenir de nouveaux badges ?',
                  style: AppTextStyles.body2),
              const SizedBox(height: 20),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  itemCount: _allPossibleBadges.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) {
                    final b = _allPossibleBadges[i];
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: (b['color'] as Color).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(b['icon'], color: b['color'], size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(b['nom'], style: AppTextStyles.h4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (b['color'] as Color).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        b['niveau'],
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: b['color'],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(b['description'], style: AppTextStyles.body2),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        size: 14, color: AppColors.primary),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Condition: ${b['condition']}',
                                      style: AppTextStyles.caption.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Ranking Card ──

              // ── Section title & Info Button ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: AppGradients.gold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.emoji_events_rounded,
                            color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('Mes badges', style: AppTextStyles.h3),
                      const SizedBox(width: 8),
                      if (_badges.isNotEmpty)
                        Container(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.goldLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('${_badges.length}',
                              style: GoogleFonts.poppins(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12)),
                        ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _showAllBadgesInfo,
                    icon: const Icon(Icons.help_outline, size: 18),
                    label: Text('Guide', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Badge grid or empty state ──
              _badges.isEmpty ? _buildEmptyState() : _buildBadgeGrid(),
              if (_classement != null) ...[
                const SizedBox(height: 24),
                _buildRankingCard(),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRankingCard() {
    final position = _classement!['position'] ?? 0;
    final rankColor = position == 1
        ? AppColors.gold
        : position == 2
            ? AppColors.silver
            : position == 3
                ? AppColors.bronze
                : AppColors.primary;
    final rankGradient = position == 1
        ? AppGradients.gold
        : position <= 3
            ? LinearGradient(
                colors: [rankColor, rankColor.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : AppGradients.primary;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const DonorRankingScreen(),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: rankGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: rankColor.withValues(alpha: 0.35),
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
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
            ),
            child: const Icon(Icons.leaderboard_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Votre classement national',
                    style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.82), fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('#$position',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            height: 1)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          position == 1
                              ? '🏆 Champion'
                              : position == 2
                                  ? '🥈 Finaliste'
                                  : position == 3
                                      ? '🥉 Top 3'
                                      : 'Héros Actif',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.goldLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.emoji_events_outlined,
                  color: AppColors.gold, size: 48),
            ),
            const SizedBox(height: 16),
            Text('Aucun badge pour le moment',
                style: AppTextStyles.h4
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Text('Faites votre premier don pour gagner des badges !',
                textAlign: TextAlign.center,
                style: AppTextStyles.body2),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _showAllBadgesInfo,
              child: const Text('Voir comment gagner des badges'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: _badges.length,
      itemBuilder: (_, i) {
        final badge = _badges[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 400 + i * 100),
          curve: Curves.easeOut,
          builder: (_, v, child) => Opacity(opacity: v, child: child),
          child: _BadgeCard(badge: badge, index: i),
        );
      },
    );
  }
}

class _BadgeCard extends StatelessWidget {
  final dynamic badge;
  final int index;
  const _BadgeCard({required this.badge, required this.index});

  LinearGradient _getGradient() {
    final name = (badge['nom'] ?? '').toString().toLowerCase();
    if (name.contains('bronze')) return LinearGradient(colors: [AppColors.bronze, AppColors.bronze.withValues(alpha: 0.7)]);
    if (name.contains('argent')) return LinearGradient(colors: [AppColors.silver, AppColors.silver.withValues(alpha: 0.7)]);
    if (name.contains('or')) return AppGradients.gold;
    
    final gradients = [
      AppGradients.gold,
      AppGradients.primary,
      AppGradients.success,
      AppGradients.info,
      AppGradients.warning,
    ];
    return gradients[index % gradients.length];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.card,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: _getGradient(),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.emoji_events_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              badge['nom'] ?? 'Badge',
              style: AppTextStyles.h4.copyWith(fontSize: 13),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              badge['description'] ?? '',
              style: AppTextStyles.caption.copyWith(fontSize: 10),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 6),
          if (badge['dateObtention'] != null)
            Text(
              'Obtenu le ${(badge['dateObtention']).toString().split('T')[0]}',
              style: AppTextStyles.caption.copyWith(fontSize: 9, color: AppColors.success),
            ),
        ],
      ),
    );
  }
}

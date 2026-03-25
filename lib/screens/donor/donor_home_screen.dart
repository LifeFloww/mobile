import 'dart:async';
import 'package:banks/screens/donor/donor_ranking_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/api_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/chatbot_widget.dart';
import '../auth/login_screen.dart';
import 'donor_profile_screen.dart';
import 'donor_donation_screen.dart';
import 'donor_badges_screen.dart';

class DonorHomeScreen extends StatefulWidget {
  const DonorHomeScreen({super.key});

  @override
  State<DonorHomeScreen> createState() => _DonorHomeScreenState();
}

class _DonorHomeScreenState extends State<DonorHomeScreen> {
  int _currentIndex = 0;
  String? _donationStatusFilter;

  Map<String, dynamic>? _points;
  List _historique = [];
  List _campagnes = [];
  List _badges = [];
  List _notifications = [];
  int _notifCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  static const _emptyResult = {'success': false};

  Future<void> _loadAll() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final currentUserId = context.read<AuthProvider>().user?.id;

    try {
      List<Map<String, dynamic>> results;
      try {
        results = await Future.wait([
          ApiService.get(ApiConfig.donneurPoints),
          ApiService.get(ApiConfig.donneurHistorique),
          ApiService.get(ApiConfig.donneurCampagnes),
          ApiService.get(ApiConfig.donneurBadges),
          ApiService.get(ApiConfig.notificationsCount),
          ApiService.get(ApiConfig.notifications),
          ApiService.get(ApiConfig.donneurClassement),
        ]).timeout(const Duration(seconds: 12));
      } catch (e) {
        debugPrint('Erreur lors du chargement des données : $e');
        results = List.filled(7, _emptyResult);
      }

      if (!mounted) return;

      final historiqueServeur =
          (results[1]['success'] && results[1]['data'] is List)
              ? List.from(results[1]['data'])
              : const [];
      final totalPoints = _extractTotalPoints(results[0]['data']);
      final classementEntry = _findClassementEntry(results[6]['data'], currentUserId);
      final position = _findClassementPosition(results[6]['data'], currentUserId);
      final nombreDonsTotal = classementEntry != null
          ? _safeInt(classementEntry['nombreDonsTotal'])
          : historiqueServeur.length;

      setState(() {
        _points = {
          'totalPoints': totalPoints,
          'position': position ?? '-',
          'nombreDonsTotal': nombreDonsTotal,
        };

        _historique = _mergeHistoriqueLists(historiqueServeur, _historique);
            
        _campagnes = (results[2]['success'] && results[2]['data'] is List)
            ? results[2]['data']
            : [];
            
        _badges = (results[3]['success'] && results[3]['data'] is List)
            ? results[3]['data']
            : [];

        if (results[4]['success'] && results[4]['data'] != null) {
          final data = results[4]['data'];
          if (data is int) {
            _notifCount = data;
          } else if (data is double) {
            _notifCount = data.toInt();
          } else if (data is Map) {
            final raw = data['count'] ?? data['total'] ?? data['nonLues'] ?? 0;
            _notifCount = _safeInt(raw);
          } else {
            _notifCount = int.tryParse(data.toString()) ?? 0;
          }
        } else {
          _notifCount = 0;
        }

        _notifications = (results[5]['success'] && results[5]['data'] is List)
            ? results[5]['data']
            : [];
            
        _loading = false;
      });
    } catch (e) {
      debugPrint('Erreur critique dans _loadAll : $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _openPage(int index, {String? donationStatusFilter}) {
    setState(() {
      _currentIndex = index;
      if (index == 1) {
        _donationStatusFilter = donationStatusFilter;
      }
    });
  }

  Future<void> _handleDonationDeclared(Map<String, dynamic> donation) async {
    if (!mounted) return;

    setState(() {
      _historique = _mergeDonationIntoHistorique(_historique, donation);
      _donationStatusFilter = 'EN_ATTENTE';
    });
  }

  List _mergeDonationIntoHistorique(List historique, Map<String, dynamic> donation) {
    final newId = donation['id']?.toString();
    final withoutDuplicate = historique.where((item) {
      if (newId == null || newId.isEmpty) return true;
      return item['id']?.toString() != newId;
    }).toList();
    return [donation, ...withoutDuplicate];
  }

  List _mergeHistoriqueLists(List primary, List secondary) {
    var merged = List.of(secondary);

    for (final item in primary.reversed) {
      if (item is Map) {
        merged = _mergeDonationIntoHistorique(
          merged,
          Map<String, dynamic>.from(item),
        );
      }
    }

    return merged;
  }

  int _extractTotalPoints(dynamic data) {
    if (data is int) return data;
    if (data is double) return data.toInt();
    if (data is Map) {
      return _safeInt(data['totalPoints'] ?? data['points'] ?? data['score']);
    }
    return _safeInt(data);
  }

  int? _findClassementPosition(dynamic data, int? currentUserId) {
    if (currentUserId == null || data is! List) return null;

    for (var i = 0; i < data.length; i++) {
      final item = data[i];
      if (item is! Map) continue;

      final utilisateurId = _safeInt(item['utilisateurId']);
      if (utilisateurId == currentUserId) {
        return i + 1;
      }
    }

    return null;
  }

  Map<String, dynamic>? _findClassementEntry(dynamic data, int? currentUserId) {
    if (currentUserId == null || data is! List) return null;

    for (final item in data) {
      if (item is! Map) continue;

      final utilisateurId = _safeInt(item['utilisateurId']);
      if (utilisateurId == currentUserId) {
        return Map<String, dynamic>.from(item);
      }
    }

    return null;
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotificationsSheet(
        notifications: _notifications,
        onMarkAllRead: () {
          setState(() => _notifCount = 0);
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pages = [
      _AccueilTab(
        points: _points,
        historique: _historique,
        campagnes: _campagnes,
        badges: _badges,
        loading: _loading,
        notifCount: _notifCount,
        onRefresh: _loadAll,
        onNavigate: _openPage,
        onShowNotifications: () => _showNotifications(context),
      ),
      DonorDonationScreen(
        initialStatusFilter: _donationStatusFilter,
        onDonationDeclared: _handleDonationDeclared,
      ),
      const DonorBadgesScreen(),
      const DonorProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      floatingActionButton:
          _currentIndex == 0 ? const ChatbotLauncher() : null,
      bottomNavigationBar: _PremiumBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => _openPage(i),
        onLogout: () async {
          await auth.deconnecter();
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Notifications Bottom Sheet
// ─────────────────────────────────────────────
class _NotificationsSheet extends StatelessWidget {
  final List notifications;
  final VoidCallback onMarkAllRead;

  const _NotificationsSheet({
    required this.notifications,
    required this.onMarkAllRead,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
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
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Notifications', style: AppTextStyles.h3),
                  if (notifications.isNotEmpty)
                    TextButton(
                      onPressed: onMarkAllRead,
                      child: Text(
                        'Tout marquer lu',
                        style: GoogleFonts.inter(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_none_rounded,
                              size: 56, color: AppColors.border),
                          const SizedBox(height: 12),
                          Text('Aucune notification',
                              style: AppTextStyles.body2),
                        ],
                      ),
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: notifications.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 20, endIndent: 20),
                      itemBuilder: (_, i) {
                        final n = notifications[i];
                        final isLu = n['lu'] == true;
                        return Container(
                          color: isLu
                              ? Colors.transparent
                              : AppColors.errorLight.withValues(alpha: 0.5),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isLu
                                      ? AppColors.background
                                      : AppColors.errorLight,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.notifications_rounded,
                                  color: isLu
                                      ? AppColors.textHint
                                      : AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      n['titre'] ?? n['message'] ?? 'Notification',
                                      style: AppTextStyles.body1.copyWith(
                                        fontWeight: isLu
                                            ? FontWeight.w400
                                            : FontWeight.w600,
                                      ),
                                    ),
                                    if ((n['message'] ?? '').toString().isNotEmpty &&
                                        n['titre'] != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        n['message'] ?? '',
                                        style: AppTextStyles.caption,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!isLu)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(top: 4, left: 8),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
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
    );
  }
}

class _PremiumBottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  final VoidCallback onLogout;

  const _PremiumBottomNav({
    required this.currentIndex,
    required this.onTap,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: AppShadows.bottomNav,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Accueil',
                  index: 0,
                  current: currentIndex,
                  onTap: onTap),
              _NavItem(
                  icon: Icons.water_drop_rounded,
                  label: 'Dons',
                  index: 1,
                  current: currentIndex,
                  onTap: onTap),
              _NavItem(
                  icon: Icons.emoji_events_rounded,
                  label: 'Badges',
                  index: 2,
                  current: currentIndex,
                  onTap: onTap),
              _NavItem(
                  icon: Icons.person_rounded,
                  label: 'Profil',
                  index: 3,
                  current: currentIndex,
                  onTap: onTap),
              _NavItem(
                  icon: Icons.logout_rounded,
                  label: 'Quitter',
                  index: -1,
                  current: currentIndex,
                  onTap: (_) => onLogout()),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int current;
  final void Function(int) onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = index == current;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              child: Icon(
                icon,
                color: active ? AppColors.primary : const Color(0xFFBDBDBD),
                size: active ? 24 : 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                color: active ? AppColors.primary : const Color(0xFFBDBDBD),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

int _safeInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

class _AccueilTab extends StatelessWidget {
  final Map<String, dynamic>? points;
  final List historique;
  final List campagnes;
  final List badges;
  final bool loading;
  final int notifCount;
  final Future<void> Function() onRefresh;
  final void Function(int, {String? donationStatusFilter}) onNavigate;
  final VoidCallback onShowNotifications;

  const _AccueilTab({
    this.points,
    required this.historique,
    required this.campagnes,
    required this.badges,
    required this.loading,
    required this.notifCount,
    required this.onRefresh,
    required this.onNavigate,
    required this.onShowNotifications,
  });

  String _greeting() {
    final h = TimeOfDay.now().hour;
    if (h < 12) return 'Bonjour';
    if (h < 18) return 'Bon après-midi';
    return 'Bonsoir';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          if (loading)
            const SliverFillRemaining(
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else ...[
            SliverToBoxAdapter(child: _buildStats(context)),
            SliverToBoxAdapter(child: _buildNiveau()),
            SliverToBoxAdapter(child: _buildActions()),
            if (campagnes.isNotEmpty)
              SliverToBoxAdapter(child: _buildCampagnes()),
            SliverToBoxAdapter(child: _buildDerniersActes()),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final totalPts = _safeInt(points?['totalPoints']);
    final nbDons = _safeInt(points?['nombreDonsTotal'] ?? historique.length);
    final nbBadges = badges.length;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppGradients.header,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bloodtype_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('LifeFlow',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ]),
                  GestureDetector(
                    onTap: onShowNotifications,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        if (notifCount > 0)
                          Positioned(
                            top: -6,
                            right: -6,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade700,
                                shape: notifCount > 9
                                    ? BoxShape.rectangle
                                    : BoxShape.circle,
                                borderRadius: notifCount > 9
                                    ? BorderRadius.circular(9)
                                    : null,
                                border: Border.all(
                                    color: Colors.white, width: 1.5),
                              ),
                              child: Text(
                                notifCount > 99 ? '99+' : '$notifCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(_greeting(),
                  style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.80),
                      fontSize: 13)),
              const SizedBox(height: 2),
              Builder(builder: (ctx) {
                final user = ctx.read<AuthProvider>().user;
                final prenom = user?.prenom;
                return Text(
                  prenom != null && prenom.isNotEmpty
                      ? '$prenom !'
                      : 'Donneur de Vie !',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800),
                );
              }),
              const SizedBox(height: 18),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25), width: 1),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mes points',
                            style: GoogleFonts.inter(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 11)),
                        const SizedBox(height: 2),
                        Text('$totalPts',
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const Spacer(),
                    Container(
                        width: 1,
                        height: 40,
                        color: Colors.white.withValues(alpha: 0.25)),
                    const SizedBox(width: 16),
                    _HeaderStat(
                        value: '$nbDons',
                        label: 'Don${nbDons > 1 ? "s" : ""}'),
                    const SizedBox(width: 16),
                    Container(
                        width: 1,
                        height: 40,
                        color: Colors.white.withValues(alpha: 0.25)),
                    const SizedBox(width: 16),
                    _HeaderStat(
                        value: '$nbBadges',
                        label: 'Badge${nbBadges > 1 ? "s" : ""}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStats(BuildContext context) {
    final donsValides =
        historique.where((d) => d['statut'] == 'VALIDE').length;
    final donsEnAttente =
        historique.where((d) => d['statut'] == 'EN_ATTENTE').length;
    final donsRejetes =
        historique.where((d) => d['statut'] == 'REJETE').length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Row(
        children: [
          _MiniStatCard(
            label: 'Validés',
            value: '$donsValides',
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
            bgColor: AppColors.successLight,
            onTap: () => onNavigate(1, donationStatusFilter: 'VALIDE'),
          ),
          const SizedBox(width: 10),
          _MiniStatCard(
            label: 'En attente',
            value: '$donsEnAttente',
            icon: Icons.hourglass_empty_rounded,
            color: AppColors.warning,
            bgColor: AppColors.warningLight,
            onTap: () => onNavigate(1, donationStatusFilter: 'EN_ATTENTE'),
          ),
          const SizedBox(width: 10),
          _MiniStatCard(
            label: 'Rejetes',
            value: '$donsRejetes',
            icon: Icons.cancel_rounded,
            color: AppColors.error,
            bgColor: AppColors.errorLight,
            onTap: () => onNavigate(1, donationStatusFilter: 'REJETE'),
          ),
          const SizedBox(width: 10),
          _MiniStatCard(
            label: 'Classement',
            value: '#${points?['position'] ?? '-'}',
            icon: Icons.leaderboard_rounded,
            color: AppColors.info,
            bgColor: AppColors.infoLight,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DonorRankingScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNiveau() {
    final totalPts = _safeInt(points?['totalPoints']);
    final niveau = totalPts < 100
        ? 'Débutant'
        : totalPts < 500
            ? 'Confirmé'
            : totalPts < 1000
                ? 'Expert'
                : 'Héros';
    final nextLevel = totalPts < 100
        ? 100
        : totalPts < 500
            ? 500
            : totalPts < 1000
                ? 1000
                : 1000;
    final progress = totalPts < 100
        ? totalPts / 100
        : totalPts < 500
            ? (totalPts - 100) / 400
            : totalPts < 1000
                ? (totalPts - 500) / 500
                : 1.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: AppGradients.gold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.military_tech_rounded,
                      color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                Text('Niveau : $niveau', style: AppTextStyles.h4),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('$totalPts pts',
                      style: GoogleFonts.poppins(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: AppColors.border,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  niveau == 'Héros'
                      ? 'Niveau maximum atteint !'
                      : 'Continuez à donner pour progresser',
                  style: AppTextStyles.caption,
                ),
                if (niveau != 'Héros')
                  Text('$nextLevel pts',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Actions rapides', style: AppTextStyles.h3),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionCard(
                icon: Icons.water_drop_rounded,
                label: 'Déclarer\nun don',
                gradient: AppGradients.primary,
                onTap: () => onNavigate(1),
              ),
              const SizedBox(width: 10),
              _ActionCard(
                icon: Icons.history_rounded,
                label: 'Historique\ndons',
                gradient: AppGradients.warning,
                onTap: () => onNavigate(1),
              ),
              const SizedBox(width: 10),
              _ActionCard(
                icon: Icons.emoji_events_rounded,
                label: 'Mes\nbadges',
                gradient: AppGradients.gold,
                onTap: () => onNavigate(2),
              ),
              const SizedBox(width: 10),
              _ActionCard(
                icon: Icons.person_rounded,
                label: 'Mon\nprofil',
                gradient: AppGradients.info,
                onTap: () => onNavigate(3),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCampagnes() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Campagnes actives', style: AppTextStyles.h3),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${campagnes.length} en cours',
                    style: GoogleFonts.inter(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: campagnes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final c = campagnes[i];
                return Container(
                  width: 210,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: AppGradients.campaign,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.campaign_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(height: 10),
                      Text(c['titre'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      const Spacer(),
                      Row(children: [
                        const Icon(Icons.flag_outlined,
                            color: Colors.white70, size: 11),
                        const SizedBox(width: 4),
                        Text('Objectif : ${c['objectif'] ?? '?'} dons',
                            style: GoogleFonts.inter(
                                color: Colors.white70, fontSize: 11)),
                      ]),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDerniersActes() {
    if (historique.isEmpty) return const SizedBox.shrink();
    final derniers = historique.take(3).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Derniers dons', style: AppTextStyles.h3),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary, size: 22),
            ],
          ),
          const SizedBox(height: 12),
          ...derniers.asMap().entries.map((e) {
            final i = e.key;
            final don = e.value;
            final statut = don['statut'] ?? '';
            final isValide = statut == 'VALIDE';
            final color = isValide ? AppColors.success : AppColors.warning;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppShadows.card,
                border: i == 0
                    ? const Border(
                        left: BorderSide(color: AppColors.primary, width: 3))
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child:
                        Icon(Icons.water_drop_rounded, color: color, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${don['quantiteMl'] ?? 450} ml',
                          style: AppTextStyles.h4),
                      Text(
                          (don['dateDon'] ?? '').toString().split('T')[0],
                          style: AppTextStyles.caption),
                    ],
                  ),
                  const Spacer(),
                  StatusBadge(status: statut),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeaderStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(value,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18)),
        Text(label,
            style: GoogleFonts.inter(
                color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback? onTap;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
                const SizedBox(height: 7),
                Text(value, style: AppTextStyles.h4.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(label,
                    style: AppTextStyles.caption, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(widget.icon, color: Colors.white, size: 22),
                const SizedBox(height: 6),
                Text(widget.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

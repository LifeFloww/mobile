import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/api_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/animated_counter.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  Map<String, dynamic>? _dashboard;
  List _dons = [];
  List _demandes = [];
  List _stocks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final results = await Future.wait([
      ApiService.get(ApiConfig.adminDashboard),
      ApiService.get(ApiConfig.adminDons),
      ApiService.get(ApiConfig.adminDemandes),
      ApiService.get(ApiConfig.adminStocks),
    ]);
    if (!mounted) return;
    setState(() {
      _dashboard = results[0]['success'] ? results[0]['data'] : null;
      _dons = results[1]['success'] && results[1]['data'] is List
          ? results[1]['data']
          : [];
      _demandes = results[2]['success'] && results[2]['data'] is List
          ? results[2]['data']
          : [];
      _stocks = results[3]['success'] && results[3]['data'] is List
          ? results[3]['data']
          : [];
      _loading = false;
    });
  }

  Future<void> _validateDon(int id) async {
    await ApiService.put('${ApiConfig.adminDons}/$id/valider');
    _loadAll();
  }

  Future<void> _rejectDon(int id) async {
    await ApiService.put('${ApiConfig.adminDons}/$id/rejeter');
    _loadAll();
  }

  Future<void> _traiterDemande(int id, String statut) async {
    await ApiService.put(
        '${ApiConfig.adminDemandes}/$id/traiter?statut=$statut');
    _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pages = [
      _DashboardTab(
        dashboard: _dashboard,
        dons: _dons,
        demandes: _demandes,
        stocks: _stocks,
        loading: _loading,
        onRefresh: _loadAll,
        onValidateDon: _validateDon,
        onRejectDon: _rejectDon,
        onTraiterDemande: _traiterDemande,
      ),
      _DonsTab(
          dons: _dons,
          loading: _loading,
          onValider: _validateDon,
          onRejeter: _rejectDon),
      _DemandesTab(
          demandes: _demandes,
          loading: _loading,
          onTraiter: _traiterDemande),
      _StocksTab(stocks: _stocks, loading: _loading),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: pages[_currentIndex],
      bottomNavigationBar: _buildBottomNav(auth),
    );
  }

  Widget _buildBottomNav(AuthProvider auth) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: AppShadows.bottomNav,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _AdminNavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  index: 0,
                  current: _currentIndex,
                  onTap: (i) => setState(() => _currentIndex = i)),
              _AdminNavItem(
                  icon: Icons.water_drop_rounded,
                  label: 'Dons',
                  index: 1,
                  current: _currentIndex,
                  onTap: (i) => setState(() => _currentIndex = i)),
              _AdminNavItem(
                  icon: Icons.assignment_rounded,
                  label: 'Demandes',
                  index: 2,
                  current: _currentIndex,
                  onTap: (i) => setState(() => _currentIndex = i)),
              _AdminNavItem(
                  icon: Icons.inventory_2_rounded,
                  label: 'Stocks',
                  index: 3,
                  current: _currentIndex,
                  onTap: (i) => setState(() => _currentIndex = i)),
              GestureDetector(
                onTap: auth.deconnecter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.logout_rounded,
                          color: Color(0xFFBDBDBD), size: 22),
                      const SizedBox(height: 2),
                      Text('Quitter',
                          style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              color: const Color(0xFFBDBDBD))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int current;
  final void Function(int) onTap;

  const _AdminNavItem({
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
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                color: active
                    ? AppColors.primary
                    : const Color(0xFFBDBDBD),
                size: active ? 24 : 22),
            const SizedBox(height: 2),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: active
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: active
                        ? AppColors.primary
                        : const Color(0xFFBDBDBD))),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Dashboard Tab
// ─────────────────────────────────────────────
class _DashboardTab extends StatelessWidget {
  final Map<String, dynamic>? dashboard;
  final List dons;
  final List demandes;
  final List stocks;
  final bool loading;
  final Future<void> Function() onRefresh;
  final Future<void> Function(int) onValidateDon;
  final Future<void> Function(int) onRejectDon;
  final Future<void> Function(int, String) onTraiterDemande;

  const _DashboardTab({
    this.dashboard,
    required this.dons,
    required this.demandes,
    required this.stocks,
    required this.loading,
    required this.onRefresh,
    required this.onValidateDon,
    required this.onRejectDon,
    required this.onTraiterDemande,
  });

  String _formatGroupe(String g) =>
      g.replaceAll('_', ' ').replaceAll('POSITIF', '+').replaceAll('NEGATIF', '-');

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          if (loading)
            const SliverFillRemaining(
                child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary)))
          else ...[
            SliverToBoxAdapter(child: _buildKPIs()),
            SliverToBoxAdapter(child: _buildUrgences()),
            SliverToBoxAdapter(child: _buildDonsEnAttente()),
            SliverToBoxAdapter(child: _buildStocksCritiques()),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final mois = [
      '', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    final dateStr = '${now.day} ${mois[now.month]} ${now.year}';
    final critiques =
        stocks.where((s) => (s['quantiteDisponible'] ?? 0) < 500).length;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppGradients.header,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
                          shape: BoxShape.circle),
                      child: const Icon(Icons.local_hospital_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('Admin Hôpital',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ]),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(dateStr,
                        style: GoogleFonts.inter(
                            color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Tableau de bord',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text("Vue d'ensemble de l'activité",
                  style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13)),
              const SizedBox(height: 18),

              // Quick stats bar
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    _HeaderStatItem(
                        '${dons.length}', 'Dons', Icons.water_drop_rounded),
                    Container(
                        width: 1,
                        height: 36,
                        color: Colors.white.withValues(alpha: 0.3)),
                    _HeaderStatItem('${demandes.length}', 'Demandes',
                        Icons.assignment_rounded),
                    Container(
                        width: 1,
                        height: 36,
                        color: Colors.white.withValues(alpha: 0.3)),
                    _HeaderStatItem('$critiques', 'Critiques',
                        Icons.warning_amber_rounded),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKPIs() {
    final donsEnAttente =
        dons.where((d) => d['statut'] == 'EN_ATTENTE').length;
    final demandesUrgentes =
        demandes.where((d) => d['urgence'] == 'CRITIQUE').length;
    final donsValides =
        dons.where((d) => d['statut'] == 'VALIDE').length;
    final stocksOk =
        stocks.where((s) => (s['quantiteDisponible'] ?? 0) >= 500).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Indicateurs clés', style: AppTextStyles.h3),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _PremiumKpiCard(
                label: 'Dons en attente',
                value: donsEnAttente,
                icon: Icons.hourglass_empty_rounded,
                gradient: AppGradients.warning,
              ),
              _PremiumKpiCard(
                label: 'Urgences critiques',
                value: demandesUrgentes,
                icon: Icons.emergency_rounded,
                gradient: AppGradients.primary,
              ),
              _PremiumKpiCard(
                label: 'Dons validés',
                value: donsValides,
                icon: Icons.check_circle_rounded,
                gradient: AppGradients.success,
              ),
              _PremiumKpiCard(
                label: 'Stocks OK',
                value: stocksOk,
                icon: Icons.inventory_2_rounded,
                gradient: AppGradients.info,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUrgences() {
    final urgentes =
        demandes.where((d) => d['urgence'] == 'CRITIQUE').take(3).toList();
    if (urgentes.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.emergency_rounded,
                    color: AppColors.error, size: 16),
              ),
              const SizedBox(width: 10),
              Text('Urgences critiques',
                  style:
                      AppTextStyles.h3.copyWith(color: AppColors.error)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${urgentes.length} cas',
                    style: GoogleFonts.poppins(
                        color: AppColors.error,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...urgentes.map((d) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: AppShadows.card,
                  border: const Border(
                    left: BorderSide(color: AppColors.error, width: 3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.water_drop_rounded,
                          color: AppColors.error, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${d['prenomPatient'] ?? ''} ${d['nomPatient'] ?? ''}',
                            style: AppTextStyles.h4,
                          ),
                          Text(
                            '${_formatGroupe(d['groupeSanguinDemande'] ?? '')} · ${d['quantiteDemandee']} ml',
                            style: AppTextStyles.body2,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: d['statut'] ?? ''),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildDonsEnAttente() {
    final enAttente =
        dons.where((d) => d['statut'] == 'EN_ATTENTE').take(3).toList();
    if (enAttente.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.hourglass_top_rounded,
                    color: AppColors.warning, size: 16),
              ),
              const SizedBox(width: 10),
              Text('Dons à valider', style: AppTextStyles.h3),
              const Spacer(),
              Text('${enAttente.length} en attente',
                  style: GoogleFonts.inter(
                      color: AppColors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...enAttente.map((don) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: AppShadows.card,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.water_drop_rounded,
                          color: AppColors.warning, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Don #${don['id']}',
                              style: AppTextStyles.h4),
                          Text('${don['quantiteMl'] ?? 450} ml',
                              style: AppTextStyles.body2),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        _IconActionBtn(
                          icon: Icons.check_rounded,
                          color: AppColors.success,
                          onTap: () => onValidateDon(don['id']),
                        ),
                        const SizedBox(width: 8),
                        _IconActionBtn(
                          icon: Icons.close_rounded,
                          color: AppColors.error,
                          onTap: () => onRejectDon(don['id']),
                        ),
                      ],
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildStocksCritiques() {
    final critiques = stocks
        .where((s) => (s['quantiteDisponible'] ?? 0) < 500)
        .take(4)
        .toList();
    if (critiques.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.goldLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber_rounded,
                    color: AppColors.gold, size: 16),
              ),
              const SizedBox(width: 10),
              Text('Stocks critiques', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2),
            itemCount: critiques.length,
            itemBuilder: (_, i) {
              final s = critiques[i];
              final qte = s['quantiteDisponible'] ?? 0;
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accentLight),
                  boxShadow: AppShadows.card,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.water_drop_rounded,
                        color: AppColors.accent, size: 22),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                            _formatGroupe(s['groupeSanguin'] ?? ''),
                            style: AppTextStyles.h4
                                .copyWith(fontSize: 13)),
                        Text('$qte ml',
                            style: GoogleFonts.poppins(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Tab Dons
// ─────────────────────────────────────────────
class _DonsTab extends StatelessWidget {
  final List dons;
  final bool loading;
  final Future<void> Function(int) onValider;
  final Future<void> Function(int) onRejeter;

  const _DonsTab({
    required this.dons,
    required this.loading,
    required this.onValider,
    required this.onRejeter,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          expandedHeight: 90,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: AppGradients.header),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                '${dons.length} don${dons.length != 1 ? "s" : ""} au total',
                style: GoogleFonts.inter(
                    color: Colors.white70, fontSize: 13),
              ),
            ),
            title: Text('Gestion des Dons',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        if (dons.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.water_drop_outlined,
                      color: AppColors.textHint, size: 48),
                  const SizedBox(height: 12),
                  Text('Aucun don enregistré',
                      style: AppTextStyles.h4
                          .copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final don = dons[i];
                  final statut = don['statut'] ?? '';
                  final enAttente = statut == 'EN_ATTENTE';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                      border: enAttente
                          ? const Border(
                              left: BorderSide(
                                  color: AppColors.warning, width: 3))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: enAttente
                                ? AppColors.warningLight
                                : AppColors.successLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.water_drop_rounded,
                              color: enAttente
                                  ? AppColors.warning
                                  : AppColors.success,
                              size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Don #${don['id']}',
                                  style: AppTextStyles.h4),
                              Text(
                                '${don['quantiteMl'] ?? 450} ml · ${(don['dateDon'] ?? '').toString().split('T')[0]}',
                                style: AppTextStyles.body2,
                              ),
                            ],
                          ),
                        ),
                        if (enAttente)
                          Row(children: [
                            _IconActionBtn(
                              icon: Icons.check_rounded,
                              color: AppColors.success,
                              onTap: () => onValider(don['id']),
                            ),
                            const SizedBox(width: 8),
                            _IconActionBtn(
                              icon: Icons.close_rounded,
                              color: AppColors.error,
                              onTap: () => onRejeter(don['id']),
                            ),
                          ])
                        else
                          StatusBadge(status: statut),
                      ],
                    ),
                  );
                },
                childCount: dons.length,
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Tab Demandes
// ─────────────────────────────────────────────
class _DemandesTab extends StatelessWidget {
  final List demandes;
  final bool loading;
  final Future<void> Function(int, String) onTraiter;

  const _DemandesTab({
    required this.demandes,
    required this.loading,
    required this.onTraiter,
  });

  Color _urgenceColor(String u) {
    switch (u) {
      case 'CRITIQUE':
        return AppColors.error;
      case 'HAUTE':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  String _formatGroupe(String g) =>
      g.replaceAll('_', ' ').replaceAll('POSITIF', '+').replaceAll('NEGATIF', '-');

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          expandedHeight: 90,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: AppGradients.header),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                '${demandes.where((d) => d['urgence'] == 'CRITIQUE').length} urgences critiques',
                style: GoogleFonts.inter(
                    color: Colors.white70, fontSize: 13),
              ),
            ),
            title: Text('Demandes de sang',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        if (demandes.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.assignment_outlined,
                      color: AppColors.textHint, size: 48),
                  const SizedBox(height: 12),
                  Text('Aucune demande',
                      style: AppTextStyles.h4
                          .copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final d = demandes[i];
                  final urgence = d['urgence'] ?? 'NORMALE';
                  final color = _urgenceColor(urgence);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                      border: Border(
                          left: BorderSide(color: color, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.1),
                                  borderRadius:
                                      BorderRadius.circular(10)),
                              child: Icon(Icons.water_drop_rounded,
                                  color: color, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${d['prenomPatient'] ?? ''} ${d['nomPatient'] ?? ''}',
                                    style: AppTextStyles.h4,
                                  ),
                                  Text(
                                    '${_formatGroupe(d['groupeSanguinDemande'] ?? '')} · ${d['quantiteDemandee']} ml',
                                    style: AppTextStyles.body2,
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(status: urgence),
                          ],
                        ),
                        if (d['statut'] == 'EN_ATTENTE' ||
                            d['statut'] == 'EN_COURS') ...[
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: AppColors.divider),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _SmallActionBtn(
                                  'Satisfaire',
                                  AppColors.success,
                                  () => onTraiter(d['id'], 'SATISFAITE')),
                              const SizedBox(width: 8),
                              _SmallActionBtn('Rejeter', AppColors.error,
                                  () => onTraiter(d['id'], 'REJETEE')),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
                childCount: demandes.length,
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Tab Stocks
// ─────────────────────────────────────────────
class _StocksTab extends StatelessWidget {
  final List stocks;
  final bool loading;

  const _StocksTab({required this.stocks, required this.loading});

  String _formatGroupe(String g) =>
      g.replaceAll('_', ' ').replaceAll('POSITIF', '+').replaceAll('NEGATIF', '-');

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    final critiquesCount =
        stocks.where((s) => (s['quantiteDisponible'] ?? 0) < 500).length;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          expandedHeight: 90,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: AppGradients.header),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                '$critiquesCount stock(s) critique(s)',
                style: GoogleFonts.inter(
                    color: Colors.white70, fontSize: 13),
              ),
            ),
            title: Text('Stocks sanguins',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.0),
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                final s = stocks[i];
                final qte = (s['quantiteDisponible'] ?? 0) as int;
                final critique = qte < 500;
                final pct = (qte / 2000).clamp(0.0, 1.0);
                final color = critique ? AppColors.error : AppColors.info;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppShadows.card,
                    border: critique
                        ? Border.all(color: AppColors.accent)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.water_drop_rounded,
                                color: color, size: 16),
                          ),
                          if (critique)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: AppColors.errorLight,
                                  borderRadius:
                                      BorderRadius.circular(8)),
                              child: Text('!',
                                  style: GoogleFonts.poppins(
                                      color: AppColors.error,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800)),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        _formatGroupe(s['groupeSanguin'] ?? ''),
                        style: AppTextStyles.h4,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$qte ml',
                        style: GoogleFonts.poppins(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: AppColors.border,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                );
              },
              childCount: stocks.length,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Shared Widgets
// ─────────────────────────────────────────────
class _HeaderStatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _HeaderStatItem(this.value, this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white70, size: 13),
              const SizedBox(width: 4),
              Text(value,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
            ],
          ),
          Text(label,
              style: GoogleFonts.inter(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _PremiumKpiCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final LinearGradient gradient;

  const _PremiumKpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedCounter(
                  value: value,
                  style: AppTextStyles.stat.copyWith(fontSize: 22),
                ),
                Text(label,
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconActionBtn(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}

class _SmallActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SmallActionBtn(this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(label,
            style: GoogleFonts.poppins(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

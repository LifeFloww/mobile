import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../config/api_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/gradient_button.dart';

class DonorDonationScreen extends StatefulWidget {
  final String? initialStatusFilter;
  final Future<void> Function(Map<String, dynamic> donation)? onDonationDeclared;

  const DonorDonationScreen({
    super.key,
    this.initialStatusFilter,
    this.onDonationDeclared,
  });

  @override
  State<DonorDonationScreen> createState() => _DonorDonationScreenState();
}

class _DonorDonationScreenState extends State<DonorDonationScreen> {
  List _historique = [];
  List _hopitaux = [];
  List _campagnes = [];
  bool _loading = true;
  bool _submitting = false;
  String? _statusFilter;

  int? _selectedHopitalId;
  final _notesCtrl = TextEditingController();
  int _quantite = 450;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant DonorDonationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatusFilter != widget.initialStatusFilter) {
      setState(() => _statusFilter = widget.initialStatusFilter);
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        ApiService.get(ApiConfig.donneurHistorique),
        ApiService.get(ApiConfig.hopitauxPublic),
        ApiService.get(ApiConfig.donneurCampagnes),
      ]).timeout(const Duration(seconds: 10));

      if (mounted) {
        setState(() {
          final historiqueServeur =
              (results[0]['success'] && results[0]['data'] is List)
                  ? List.from(results[0]['data'])
                  : const [];
          _historique = _mergeHistoriqueLists(historiqueServeur, _historique);
          _hopitaux = (results[1]['success'] && results[1]['data'] is List) ? results[1]['data'] : [];
          _campagnes = (results[2]['success'] && results[2]['data'] is List) ? results[2]['data'] : [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _declarerDon() async {
    if (_selectedHopitalId == null) {
      _showError("Veuillez sélectionner un hôpital");
      return;
    }

    setState(() => _submitting = true);

    // Préparation des données avec la date du jour (format ISO)
    final body = {
      'hopitalId': _selectedHopitalId,
      'quantiteMl': _quantite,
      'dateDon': DateTime.now().toIso8601String(),
      'notes': _notesCtrl.text.trim(),
      'statut': 'EN_ATTENTE'
    };

    final result = await ApiService.post(ApiConfig.donneurDons, body);

    if (mounted) {
      setState(() => _submitting = false);
      if (result['success']) {
        final createdDonation = _buildCreatedDonation(result['data']);
        if (createdDonation != null) {
          setState(() {
            _historique = _mergeDonationIntoHistorique(
              _historique,
              createdDonation,
            );
          });
        }
        Navigator.pop(context); // Ferme le dialogue
        setState(() => _statusFilter = 'EN_ATTENTE');
        if (widget.onDonationDeclared != null && createdDonation != null) {
          await widget.onDonationDeclared!(createdDonation);
        }
        _showSuccess('Demande de don envoyée avec succès !');
      } else {
        _showError(result['message'] ?? 'Erreur lors de l\'envoi');
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  List get _filteredHistorique {
    if (_statusFilter == null) return _historique;
    return _historique
        .where((don) => (don['statut'] ?? '').toString() == _statusFilter)
        .toList();
  }

  String _filterLabel(String? status) {
    switch (status) {
      case 'EN_ATTENTE':
        return 'En attente';
      case 'VALIDE':
        return 'Valides';
      case 'REJETE':
        return 'Rejetes';
      default:
        return 'Tous';
    }
  }

  Map<String, dynamic>? _buildCreatedDonation(dynamic data) {
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    if (_selectedHopitalId == null) return null;

    return {
      'id': DateTime.now().millisecondsSinceEpoch,
      'hopitalId': _selectedHopitalId,
      'quantiteMl': _quantite,
      'dateDon': DateTime.now().toIso8601String(),
      'notes': _notesCtrl.text.trim(),
      'statut': 'EN_ATTENTE',
    };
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

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(msg)),
        ]),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showDonDialog() {
    _notesCtrl.clear();
    _selectedHopitalId = null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DonBottomSheet(
        hopitaux: _hopitaux,
        notesCtrl: _notesCtrl,
        initialQuantite: 450,
        submitting: _submitting,
        onHopitalChanged: (id) => _selectedHopitalId = id,
        onQuantiteChanged: (v) => _quantite = v,
        onSubmit: _declarerDon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadAll,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mes Dons', style: AppTextStyles.h2),
                    Text('Suivez votre impact et participez aux campagnes', style: AppTextStyles.body2),
                  ],
                ),
              ),
            ),

            if (_campagnes.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.campaign, color: AppColors.primary),
                          ),
                          const SizedBox(width: 10),
                          Text("Campagnes Actives", style: AppTextStyles.h3),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 180,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _campagnes.length,
                        itemBuilder: (context, i) {
                          final c = _campagnes[i];
                          return Container(
                            width: 280,
                            margin: const EdgeInsets.only(right: 14),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xffFF6B6B), Color(0xffFF8E53)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text("URGENT", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(height: 12),
                                Text(c['titre'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                const Spacer(),
                                Row(
                                  children: [
                                    const Icon(Icons.local_hospital, color: Colors.white70, size: 16),
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(c['hopitalNom'] ?? "Hôpital", style: const TextStyle(color: Colors.white70, fontSize: 12), overflow: TextOverflow.ellipsis))
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 25),
                  ],
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox.shrink()),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 20),
                    const SizedBox(width: 8),
                    Text('Historique des Dons', style: AppTextStyles.h3),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _filterLabel(_statusFilter),
                        style: GoogleFonts.inter(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _FilterChip(
                      label: 'Tous',
                      selected: _statusFilter == null,
                      onTap: () => setState(() => _statusFilter = null),
                    ),
                    _FilterChip(
                      label: 'En attente',
                      selected: _statusFilter == 'EN_ATTENTE',
                      onTap: () => setState(() => _statusFilter = 'EN_ATTENTE'),
                    ),
                    _FilterChip(
                      label: 'Valides',
                      selected: _statusFilter == 'VALIDE',
                      onTap: () => setState(() => _statusFilter = 'VALIDE'),
                    ),
                    _FilterChip(
                      label: 'Rejetes',
                      selected: _statusFilter == 'REJETE',
                      onTap: () => setState(() => _statusFilter = 'REJETE'),
                    ),
                  ],
                ),
              ),
            ),

            _filteredHistorique.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(statusFilter: _statusFilter),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final don = _filteredHistorique[i];
                          final statut = don['statut'] ?? '';
                          final date = (don['dateDon'] ?? '').toString().split('T')[0];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: AppShadows.card,
                              border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                                  child: const Icon(Icons.water_drop_rounded, color: AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${don['quantiteMl'] ?? 450} ml', style: AppTextStyles.h4),
                                      Text(date, style: AppTextStyles.caption),
                                    ],
                                  ),
                                ),
                                StatusBadge(status: statut),
                              ],
                            ),
                          );
                        },
                        childCount: _filteredHistorique.length,
                      ),
                    ),
                  ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showDonDialog,
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Déclarer un Don', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      ),
    );
  }

  Widget _buildEmptyState({String? statusFilter}) {
    final label = _filterLabel(statusFilter).toLowerCase();
    final title = statusFilter == null
        ? 'Aucun don pour le moment'
        : 'Aucun don $label';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: const BoxDecoration(color: AppColors.errorLight, shape: BoxShape.circle),
            child: const Icon(Icons.water_drop_outlined, color: AppColors.primary, size: 52),
          ),
          const SizedBox(height: 20),
          Text(title, style: AppTextStyles.h3.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Appuyez sur le bouton pour déclarer votre premier don', textAlign: TextAlign.center, style: AppTextStyles.body2),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 8, top: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.errorLight,
        backgroundColor: Colors.white,
        labelStyle: GoogleFonts.inter(
          color: selected ? AppColors.primary : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }
}

class _DonBottomSheet extends StatefulWidget {
  final List hopitaux;
  final TextEditingController notesCtrl;
  final int initialQuantite;
  final bool submitting;
  final void Function(int?) onHopitalChanged;
  final void Function(int) onQuantiteChanged;
  final VoidCallback onSubmit;

  const _DonBottomSheet({
    required this.hopitaux,
    required this.notesCtrl,
    required this.initialQuantite,
    required this.submitting,
    required this.onHopitalChanged,
    required this.onQuantiteChanged,
    required this.onSubmit,
  });

  @override
  State<_DonBottomSheet> createState() => _DonBottomSheetState();
}

class _DonBottomSheetState extends State<_DonBottomSheet> {
  late int _q;
  int? _hopitalId;

  @override
  void initState() {
    super.initState();
    _q = widget.initialQuantite;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.only(left: 20, right: 20, top: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: AppGradients.primary, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 20)),
                const SizedBox(width: 12),
                Text('Déclarer un don', style: AppTextStyles.h3),
              ],
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              style: AppTextStyles.body1,
              decoration: InputDecoration(
                labelText: "Sélectionner un hôpital",
                prefixIcon: const Icon(Icons.local_hospital_outlined, color: AppColors.primary, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              hint: Text('Choisir un hôpital', style: AppTextStyles.body2),
              isExpanded: true,
              items: widget.hopitaux.map<DropdownMenuItem<int>>((h) {
                return DropdownMenuItem<int>(value: h['id'], child: Text('${h['nom']} — ${h['ville']}', overflow: TextOverflow.ellipsis));
              }).toList(),
              onChanged: (v) {
                setState(() => _hopitalId = v);
                widget.onHopitalChanged(v);
              },
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Quantité', style: AppTextStyles.body2),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(gradient: AppGradients.primary, borderRadius: BorderRadius.circular(10)), child: Text('$_q ml', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14))),
                  ]),
                  Slider(value: _q.toDouble(), min: 200, max: 500, divisions: 6, onChanged: (v) {
                    setState(() => _q = v.toInt());
                    widget.onQuantiteChanged(v.toInt());
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(controller: widget.notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optionnel)', prefixIcon: Icon(Icons.note_outlined, color: AppColors.primary, size: 20))),
            const SizedBox(height: 20),
            GradientButton(label: 'Envoyer la demande', isLoading: widget.submitting, onTap: widget.onSubmit, icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18)),
          ],
        ),
      ),
    );
  }
}

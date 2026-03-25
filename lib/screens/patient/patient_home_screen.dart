import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../config/api_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/gradient_button.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  List _demandes = [];
  bool _loading = true;
  bool _submitting = false;

  final List<String> _groupes = [
    'A_POSITIF', 'A_NEGATIF', 'B_POSITIF', 'B_NEGATIF',
    'AB_POSITIF', 'AB_NEGATIF', 'O_POSITIF', 'O_NEGATIF'
  ];
  String _groupeSelectionne = 'O_POSITIF';
  String _urgence = 'NORMALE';

  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _hopitalCtrl = TextEditingController();
  final _quantiteCtrl = TextEditingController();
  final _diagnosticCtrl = TextEditingController();
  final _medecinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDemandes();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _hopitalCtrl.dispose();
    _quantiteCtrl.dispose();
    _diagnosticCtrl.dispose();
    _medecinCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDemandes() async {
    final result = await ApiService.get(ApiConfig.patientDemandes);
    if (mounted) {
      setState(() {
        _demandes = result['success'] && result['data'] is List
            ? result['data']
            : [];
        _loading = false;
      });
    }
  }

  Future<void> _creerDemande() async {
    final hopId = int.tryParse(_hopitalCtrl.text.trim());
    final qte = int.tryParse(_quantiteCtrl.text.trim());
    if (hopId == null || qte == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vérifiez les champs numériques')),
      );
      return;
    }
    setState(() => _submitting = true);
    final result = await ApiService.post(ApiConfig.patientDemandes, {
      'groupeSanguinDemande': _groupeSelectionne,
      'quantiteDemandee': qte,
      'hopitalId': hopId,
      'urgence': _urgence,
      'nomPatient': _nomCtrl.text.trim(),
      'prenomPatient': _prenomCtrl.text.trim(),
      'diagnostic': _diagnosticCtrl.text.trim(),
      'medecinPrescripteur': _medecinCtrl.text.trim(),
      'dateBesoin':
          DateTime.now().add(const Duration(days: 1)).toIso8601String(),
    });
    setState(() => _submitting = false);
    if (mounted) {
      if (result['success']) {
        Navigator.pop(context);
        _loadDemandes();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: 10),
              const Text('Demande créée !'),
            ]),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(result['message'] ?? 'Erreur'),
              backgroundColor: AppColors.error),
        );
      }
    }
  }

  String _formatGroupe(String g) => g
      .replaceAll('_', ' ')
      .replaceAll('POSITIF', '+')
      .replaceAll('NEGATIF', '-');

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

  LinearGradient _urgenceGradient(String u) {
    switch (u) {
      case 'CRITIQUE':
        return AppGradients.primary;
      case 'HAUTE':
        return AppGradients.warning;
      default:
        return AppGradients.success;
    }
  }

  void _showDemandeDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.water_drop_rounded,
                          color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text('Nouvelle demande de sang', style: AppTextStyles.h3),
                  ],
                ),
                const SizedBox(height: 20),

                // Patient fields
                _buildSheetField(_prenomCtrl, 'Prénom patient',
                    Icons.person_outlined),
                const SizedBox(height: 12),
                _buildSheetField(
                    _nomCtrl, 'Nom patient', Icons.person_outline),
                const SizedBox(height: 12),

                // Blood type
                Text('Groupe sanguin', style: AppTextStyles.body2),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _groupes.map((g) {
                    final selected = g == _groupeSelectionne;
                    return GestureDetector(
                      onTap: () =>
                          setModal(() => _groupeSelectionne = g),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient:
                              selected ? AppGradients.primary : null,
                          color:
                              selected ? null : const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          _formatGroupe(g),
                          style: GoogleFonts.poppins(
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Urgence
                Text('Niveau d\'urgence', style: AppTextStyles.body2),
                const SizedBox(height: 8),
                Row(
                  children: ['NORMALE', 'HAUTE', 'CRITIQUE'].map((u) {
                    final selected = u == _urgence;
                    final color = _urgenceColor(u);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setModal(() => _urgence = u),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: EdgeInsets.only(
                              right: u != 'CRITIQUE' ? 8 : 0),
                          padding:
                              const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? color : AppColors.border,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            u == 'NORMALE'
                                ? 'Normale'
                                : u == 'HAUTE'
                                    ? 'Haute'
                                    : 'Critique',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color:
                                  selected ? color : AppColors.textSecondary,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                        child: _buildSheetField(
                            _quantiteCtrl, 'Quantité (ml)', Icons.water_drop,
                            type: TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _buildSheetField(
                            _hopitalCtrl, 'ID Hôpital', Icons.local_hospital,
                            type: TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 12),
                _buildSheetField(_diagnosticCtrl, 'Diagnostic',
                    Icons.medical_services_outlined),
                const SizedBox(height: 12),
                _buildSheetField(_medecinCtrl, 'Médecin prescripteur',
                    Icons.person_pin_outlined),
                const SizedBox(height: 20),

                GradientButton(
                  label: 'Créer la demande',
                  isLoading: _submitting,
                  onTap: _submitting ? null : _creerDemande,
                  icon: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType type = TextInputType.text,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      style: AppTextStyles.body1,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: AppTextStyles.caption.copyWith(fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Espace Patient',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: Colors.white, size: 18),
            ),
            onPressed: () => auth.deconnecter(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _demandes.isEmpty
              ? _buildEmptyState()
              : _buildList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showDemandeDialog,
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Nouvelle demande',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
                color: AppColors.errorLight, shape: BoxShape.circle),
            child: const Icon(Icons.assignment_outlined,
                color: AppColors.primary, size: 52),
          ),
          const SizedBox(height: 20),
          Text('Aucune demande pour le moment',
              style: AppTextStyles.h3
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Créez votre première demande de sang',
              style: AppTextStyles.body2),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _demandes.length,
      itemBuilder: (_, i) {
        final d = _demandes[i];
        final urgence = d['urgence'] ?? 'NORMALE';
        final color = _urgenceColor(urgence);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppShadows.card,
            border: Border(
              left: BorderSide(color: color, width: 4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Blood type circle
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: _urgenceGradient(urgence),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _formatGroupe(
                          d['groupeSanguinDemande'] ?? ''),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${d['quantiteDemandee']} ml',
                            style: AppTextStyles.h4,
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status: urgence, fontSize: 10),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (d['nomPatient'] != null)
                        Text(
                          '${d['prenomPatient'] ?? ''} ${d['nomPatient'] ?? ''}',
                          style: AppTextStyles.body2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),

                // Status badge
                StatusBadge(status: d['statut'] ?? ''),
              ],
            ),
          ),
        );
      },
    );
  }
}

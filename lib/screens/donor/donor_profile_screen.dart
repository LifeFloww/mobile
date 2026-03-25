import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_button.dart';
import '../auth/login_screen.dart';

class DonorProfileScreen extends StatelessWidget {
  const DonorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _ProfileContent();
  }
}

class _ProfileContent extends StatefulWidget {
  const _ProfileContent();

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent> {
  Map<String, dynamic>? _profil;
  bool _loading = true;
  bool _saving = false;
  bool _editing = false;
  bool _showPassword = false;

  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _telephoneCtrl = TextEditingController();
  final _cinCtrl = TextEditingController();
  final _poidsCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _villeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();

  String _sexe = 'HOMME';
  String _groupeSanguin = 'O_POSITIF';
  DateTime? _dateNaissance;

  final List<String> _groupes = const [
    'A_POSITIF',
    'A_NEGATIF',
    'B_POSITIF',
    'B_NEGATIF',
    'AB_POSITIF',
    'AB_NEGATIF',
    'O_POSITIF',
    'O_NEGATIF',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfil();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _telephoneCtrl.dispose();
    _cinCtrl.dispose();
    _poidsCtrl.dispose();
    _adresseCtrl.dispose();
    _villeCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _loadProfil() async {
    final result = await ApiService.get(ApiConfig.donneurProfil);
    if (!mounted) return;

    if (await _handleUnauthorized(result)) return;

    final data = result['success'] && result['data'] is Map
        ? Map<String, dynamic>.from(result['data'] as Map)
        : null;

    if (data != null) {
      _fillFormFromProfil(data);
      await context.read<AuthProvider>().refreshUserFromProfil(data);
    } else {
      _fillIdentityFromUser();
    }

    if (!mounted) return;
    setState(() {
      _profil = data;
      _loading = false;
      _editing = false;
      _showPassword = false;
      _passwordCtrl.clear();
    });
  }

  Future<bool> _handleUnauthorized(Map<String, dynamic> result) async {
    if (result['status'] != 401) return false;

    await context.read<AuthProvider>().deconnecter();
    if (!mounted) return true;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    return true;
  }

  Future<void> _createProfil() async {
    if (_dateNaissance == null) {
      _showSnackBar('Veuillez selectionner votre date de naissance');
      return;
    }

    final poids = _parsePoids();
    if (poids == null) {
      _showSnackBar('Veuillez saisir un poids valide');
      return;
    }

    if (_cinCtrl.text.trim().isEmpty ||
        _adresseCtrl.text.trim().isEmpty ||
        _villeCtrl.text.trim().isEmpty) {
      _showSnackBar('Veuillez remplir tous les champs obligatoires');
      return;
    }

    setState(() => _saving = true);

    final result = await ApiService.post(ApiConfig.donneurProfil, {
      'cin': _cinCtrl.text.trim(),
      'dateNaissance': _toApiDate(_dateNaissance!),
      'sexe': _sexe,
      'groupeSanguin': _groupeSanguin,
      'poids': poids,
      'adresse': _adresseCtrl.text.trim(),
      'ville': _villeCtrl.text.trim(),
    });

    if (!mounted) return;
    if (await _handleUnauthorized(result)) return;

    setState(() => _saving = false);

    if (result['success'] && result['data'] is Map) {
      await _applyProfil(Map<String, dynamic>.from(result['data'] as Map));
      _showSnackBar(
        'Profil enregistre avec succes',
        backgroundColor: AppColors.success,
      );
      return;
    }

    _showSnackBar(result['message'] ?? 'Erreur lors de la creation du profil');
  }

  Future<void> _updateProfil() async {
    if (_dateNaissance == null) {
      _showSnackBar('Veuillez selectionner votre date de naissance');
      return;
    }

    final poids = _parsePoids();
    if (poids == null) {
      _showSnackBar('Veuillez saisir un poids valide');
      return;
    }

    if (_nomCtrl.text.trim().isEmpty ||
        _prenomCtrl.text.trim().isEmpty ||
        _telephoneCtrl.text.trim().isEmpty ||
        _cinCtrl.text.trim().isEmpty ||
        _adresseCtrl.text.trim().isEmpty ||
        _villeCtrl.text.trim().isEmpty ||
        _passwordCtrl.text.isEmpty) {
      _showSnackBar('Veuillez remplir tous les champs, y compris le mot de passe');
      return;
    }

    if (_telephoneCtrl.text.trim().length != 10) {
      _showSnackBar('Le telephone doit contenir 10 chiffres');
      return;
    }

    setState(() => _saving = true);

    final result = await ApiService.put(ApiConfig.donneurProfil, {
      'motDePasse': _passwordCtrl.text,
      'nom': _nomCtrl.text.trim(),
      'prenom': _prenomCtrl.text.trim(),
      'telephone': _telephoneCtrl.text.trim(),
      'cin': _cinCtrl.text.trim(),
      'dateNaissance': _toApiDate(_dateNaissance!),
      'sexe': _sexe,
      'groupeSanguin': _groupeSanguin,
      'poids': poids,
      'adresse': _adresseCtrl.text.trim(),
      'ville': _villeCtrl.text.trim(),
    });

    if (!mounted) return;
    if (await _handleUnauthorized(result)) return;

    setState(() => _saving = false);

    if (result['success'] && result['data'] is Map) {
      await _applyProfil(Map<String, dynamic>.from(result['data'] as Map));
      _showSnackBar(
        'Profil modifie avec succes',
        backgroundColor: AppColors.success,
      );
      return;
    }

    _showSnackBar(result['message'] ?? 'Impossible de modifier le profil');
  }

  Future<void> _applyProfil(Map<String, dynamic> profil) async {
    _fillFormFromProfil(profil);
    await context.read<AuthProvider>().refreshUserFromProfil(profil);

    if (!mounted) return;
    setState(() {
      _profil = profil;
      _editing = false;
      _showPassword = false;
      _passwordCtrl.clear();
    });
  }

  void _startEditing() {
    if (_profil == null) return;

    _fillFormFromProfil(_profil!);
    setState(() {
      _editing = true;
      _showPassword = false;
      _passwordCtrl.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_passwordFocus);
      }
    });
  }

  void _cancelEditing() {
    if (_profil != null) {
      _fillFormFromProfil(_profil!);
    }
    setState(() {
      _editing = false;
      _showPassword = false;
      _passwordCtrl.clear();
    });
  }

  void _fillIdentityFromUser() {
    final user = context.read<AuthProvider>().user;
    _nomCtrl.text = user?.nom ?? '';
    _prenomCtrl.text = user?.prenom ?? '';
    _telephoneCtrl.text = user?.telephone ?? '';
  }

  void _fillFormFromProfil(Map<String, dynamic> profil) {
    _nomCtrl.text = _valueOrFallback(
      profil['nom'],
      fallback: context.read<AuthProvider>().user?.nom ?? '',
      allowFallbackEmpty: true,
    );
    _prenomCtrl.text = _valueOrFallback(
      profil['prenom'],
      fallback: context.read<AuthProvider>().user?.prenom ?? '',
      allowFallbackEmpty: true,
    );
    _telephoneCtrl.text = _valueOrFallback(
      profil['telephone'],
      fallback: context.read<AuthProvider>().user?.telephone ?? '',
      allowFallbackEmpty: true,
    );
    _cinCtrl.text = _rawValue(profil['cin']);
    _poidsCtrl.text = _editablePoids(profil['poids']);
    _adresseCtrl.text = _rawValue(profil['adresse']);
    _villeCtrl.text = _rawValue(profil['ville']);

    final parsedDate = DateTime.tryParse(_rawValue(profil['dateNaissance']));
    _dateNaissance = parsedDate ?? _dateNaissance;
    _sexe = _rawValue(profil['sexe']).isEmpty ? 'HOMME' : _rawValue(profil['sexe']);
    _groupeSanguin = _rawValue(profil['groupeSanguin']).isEmpty
        ? 'O_POSITIF'
        : _rawValue(profil['groupeSanguin']);
  }

  String _rawValue(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _valueOrFallback(
    dynamic value, {
    String fallback = 'Non renseigne',
    bool allowFallbackEmpty = false,
  }) {
    final text = _rawValue(value);
    if (text.isNotEmpty) return text;
    if (allowFallbackEmpty) return fallback;
    return fallback.isEmpty ? 'Non renseigne' : fallback;
  }

  double? _parsePoids() {
    final value = _poidsCtrl.text.trim().replaceAll(',', '.');
    return double.tryParse(value);
  }

  String _editablePoids(dynamic poids) {
    final value = poids is num
        ? poids.toDouble()
        : double.tryParse(_rawValue(poids).replaceAll(',', '.'));
    if (value == null) return '';
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString().replaceAll('.', ',');
  }

  String _formatPoids(dynamic poids) {
    final value = poids is num
        ? poids.toDouble()
        : double.tryParse(_rawValue(poids).replaceAll(',', '.'));
    if (value == null) return 'Non renseigne';
    if (value == value.truncateToDouble()) {
      return '${value.toInt()} kg';
    }
    return '${value.toStringAsFixed(1).replaceAll('.', ',')} kg';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Non renseignee';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _toApiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _showSnackBar(
    String message, {
    Color backgroundColor = AppColors.error,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
      ),
    );
  }

  String _formatGroupe(String g) => g
      .replaceAll('_', ' ')
      .replaceAll('POSITIF', '+')
      .replaceAll('NEGATIF', '-');

  String _buildInitials({
    required String prenom,
    required String nom,
  }) {
    final first = prenom.isNotEmpty ? prenom[0] : '';
    final last = nom.isNotEmpty ? nom[0] : '';
    final initials = '$first$last'.trim();
    return initials.isEmpty ? 'D' : initials.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _profil == null
          ? _buildCreateForm()
          : (_editing ? _buildEditForm() : _buildProfilView()),
    );
  }

  Widget _buildProfilView() {
    final authUser = context.watch<AuthProvider>().user;
    final prenom = _valueOrFallback(
      _profil!['prenom'],
      fallback: authUser?.prenom ?? '',
      allowFallbackEmpty: true,
    );
    final nom = _valueOrFallback(
      _profil!['nom'],
      fallback: authUser?.nom ?? '',
      allowFallbackEmpty: true,
    );
    final email = _valueOrFallback(
      _profil!['email'],
      fallback: authUser?.email ?? '',
      allowFallbackEmpty: true,
    );
    final groupe = _formatGroupe(_rawValue(_profil!['groupeSanguin']));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppShadows.deep,
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _buildInitials(prenom: prenom, nom: nom),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$prenom $nom'.trim().isEmpty ? 'Donneur' : '$prenom $nom'.trim(),
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    _HeaderChip(
                      icon: Icons.water_drop_rounded,
                      label: groupe,
                    ),
                    _HeaderChip(
                      icon: Icons.monitor_weight_rounded,
                      label: _formatPoids(_profil!['poids']),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _startEditing,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Modifier mon profil'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildInfoCard(),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          _InfoTile(
            icon: Icons.wc_rounded,
            label: 'Sexe',
            value: _rawValue(_profil!['sexe']) == 'FEMME' ? 'Femme' : 'Homme',
            iconBg: AppColors.infoLight,
            iconColor: AppColors.info,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.cake_rounded,
            label: 'Date de naissance',
            value: _formatDate(
              DateTime.tryParse(_rawValue(_profil!['dateNaissance'])),
            ),
            iconBg: AppColors.goldLight,
            iconColor: AppColors.gold,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.monitor_weight_rounded,
            label: 'Poids',
            value: _formatPoids(_profil!['poids']),
            iconBg: AppColors.warningLight,
            iconColor: AppColors.warning,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.phone_rounded,
            label: 'Telephone',
            value: _valueOrFallback(_profil!['telephone']),
            iconBg: AppColors.infoLight,
            iconColor: AppColors.info,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.location_city_rounded,
            label: 'Ville',
            value: _valueOrFallback(_profil!['ville']),
            iconBg: AppColors.successLight,
            iconColor: AppColors.success,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.home_rounded,
            label: 'Adresse',
            value: _valueOrFallback(_profil!['adresse']),
            iconBg: AppColors.accentLight,
            iconColor: AppColors.primary,
          ),
          const Divider(height: 1, indent: 56),
          _InfoTile(
            icon: Icons.badge_rounded,
            label: 'CIN',
            value: _valueOrFallback(_profil!['cin']),
            iconBg: AppColors.errorLight,
            iconColor: AppColors.error,
          ),
        ],
      ),
    );
  }

  Widget _buildCreateForm() {
    final user = context.watch<AuthProvider>().user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  'Completez votre profil',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Ces informations sont necessaires pour declarer vos dons.',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _AccountInfoCard(
            fullName: user?.fullName.trim().isNotEmpty == true
                ? user!.fullName
                : 'Compte utilisateur',
            email: user?.email ?? '',
            telephone: user?.telephone ?? '',
          ),
          const SizedBox(height: 16),
          _buildField(
            controller: _cinCtrl,
            label: 'Numero CIN',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 12),
          _buildDatePicker(),
          const SizedBox(height: 12),
          _buildDropdown(
            value: _sexe,
            label: 'Sexe',
            icon: Icons.wc_rounded,
            items: const {'HOMME': 'Homme', 'FEMME': 'Femme'},
            onChanged: (v) => setState(() => _sexe = v!),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            value: _groupeSanguin,
            label: 'Groupe sanguin',
            icon: Icons.water_drop_rounded,
            items: {for (final g in _groupes) g: _formatGroupe(g)},
            onChanged: (v) => setState(() => _groupeSanguin = v!),
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _poidsCtrl,
            label: 'Poids (kg)',
            icon: Icons.monitor_weight_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _adresseCtrl,
            label: 'Adresse',
            icon: Icons.home_outlined,
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _villeCtrl,
            label: 'Ville',
            icon: Icons.location_city_outlined,
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: 'Enregistrer mon profil',
            isLoading: _saving,
            onTap: _saving ? null : _createProfil,
            icon: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildEditForm() {
    final email = _valueOrFallback(
      _profil?['email'],
      fallback: context.watch<AuthProvider>().user?.email ?? '',
      allowFallbackEmpty: true,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppGradients.header,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.edit_note_rounded, color: Colors.white, size: 32),
                const SizedBox(height: 8),
                Text(
                  'Modifier le profil',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pour confirmer les changements, saisissez le mot de passe du compte.',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_person_rounded,
                  color: AppColors.warning,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Entrez le mot de passe du compte pour autoriser la modification.',
                    style: AppTextStyles.body2.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _passwordCtrl,
            focusNode: _passwordFocus,
            label: 'Mot de passe du compte',
            icon: Icons.lock_outline_rounded,
            obscureText: !_showPassword,
            suffix: IconButton(
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.textSecondary,
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
          const SizedBox(height: 16),
          if (email.isNotEmpty)
            _AccountInfoCard(
              fullName: '${_prenomCtrl.text} ${_nomCtrl.text}'.trim(),
              email: email,
              telephone: _telephoneCtrl.text,
            ),
          if (email.isNotEmpty) const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildField(
                  controller: _prenomCtrl,
                  label: 'Prenom',
                  icon: Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField(
                  controller: _nomCtrl,
                  label: 'Nom',
                  icon: Icons.badge_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _telephoneCtrl,
            label: 'Telephone',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _cinCtrl,
            label: 'Numero CIN',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 12),
          _buildDatePicker(),
          const SizedBox(height: 12),
          _buildDropdown(
            value: _sexe,
            label: 'Sexe',
            icon: Icons.wc_rounded,
            items: const {'HOMME': 'Homme', 'FEMME': 'Femme'},
            onChanged: (v) => setState(() => _sexe = v!),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            value: _groupeSanguin,
            label: 'Groupe sanguin',
            icon: Icons.water_drop_rounded,
            items: {for (final g in _groupes) g: _formatGroupe(g)},
            onChanged: (v) => setState(() => _groupeSanguin = v!),
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _poidsCtrl,
            label: 'Poids (kg)',
            icon: Icons.monitor_weight_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _adresseCtrl,
            label: 'Adresse',
            icon: Icons.home_outlined,
          ),
          const SizedBox(height: 12),
          _buildField(
            controller: _villeCtrl,
            label: 'Ville',
            icon: Icons.location_city_outlined,
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: 'Enregistrer les modifications',
            isLoading: _saving,
            onTap: _saving ? null : _updateProfil,
            icon: const Icon(Icons.save_outlined, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _saving ? null : _cancelEditing,
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _dateNaissance ?? DateTime(2000),
          firstDate: DateTime(1940),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          setState(() => _dateNaissance = picked);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              _dateNaissance == null
                  ? 'Date de naissance'
                  : _formatDate(_dateNaissance),
              style: _dateNaissance == null
                  ? AppTextStyles.body2
                  : AppTextStyles.body1,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        suffixIcon: suffix,
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required String label,
    required IconData icon,
    required Map<String, String> items,
    required void Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
      ),
      items: items.entries
          .map(
            (e) => DropdownMenuItem<String>(
              value: e.key,
              child: Text(e.value),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String fullName;
  final String email;
  final String telephone;

  const _AccountInfoCard({
    required this.fullName,
    required this.email,
    required this.telephone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Compte', style: AppTextStyles.h4),
          const SizedBox(height: 10),
          _AccountRow(icon: Icons.person_outline_rounded, value: fullName),
          const SizedBox(height: 8),
          _AccountRow(icon: Icons.email_outlined, value: email),
          if (telephone.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _AccountRow(icon: Icons.phone_outlined, value: telephone),
          ],
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final IconData icon;
  final String value;

  const _AccountRow({
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value.trim().isEmpty ? 'Non renseigne' : value,
            style: AppTextStyles.body1,
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconBg;
  final Color iconColor;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconBg,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppTextStyles.body2)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.h4,
            ),
          ),
        ],
      ),
    );
  }
}

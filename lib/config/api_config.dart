class ApiConfig {
  // Sur émulateur Android, localhost du PC = 10.0.2.2
  static const String baseUrl = 'http://10.0.2.2:8080/api';

  // Auth
  static const String inscription = '$baseUrl/auth/inscription';
  static const String connexion = '$baseUrl/auth/connexion';
  static const String validerToken = '$baseUrl/auth/valider-token';

  // Donneur
  static const String donneurProfil = '$baseUrl/donneur/profil';
  static const String donneurDons = '$baseUrl/donneur/dons';
  static const String donneurHistorique = '$baseUrl/donneur/dons/historique';
  static const String donneurBadges = '$baseUrl/donneur/badges';
  static const String donneurPoints = '$baseUrl/donneur/points';
  static const String donneurClassement = '$baseUrl/donneur/classement';
  static const String donneurCampagnes = '$baseUrl/donneur/campagnes';

  // Patient
  static const String patientDemandes = '$baseUrl/patient/demandes';
  static String patientStocks(int hopitalId) => '$baseUrl/patient/stocks/$hopitalId';

  // Admin
  static const String adminDashboard = '$baseUrl/admin/dashboard';
  static const String adminDons = '$baseUrl/admin/dons';
  static const String adminDemandes = '$baseUrl/admin/demandes';
  static const String adminStocks = '$baseUrl/admin/stocks';
  static const String adminDonneurs = '$baseUrl/admin/donneurs';
  static const String adminCampagnes = '$baseUrl/admin/campagnes';

  // Super Admin
  static const String superAdminHopitaux = '$baseUrl/superadmin/hopitaux';
  static const String superAdminStats = '$baseUrl/superadmin/stats';
  static const String superAdminDashboard = '$baseUrl/superadmin/dashboard';
  static const String superAdminCampagnes = '$baseUrl/superadmin/campagnes';

  // Public
  static const String hopitauxPublic = '$baseUrl/public/hopitaux';

  // Notifications
  static const String notifications = '$baseUrl/notifications';
  static const String notificationsNonLues = '$baseUrl/notifications/non-lues';
  static const String notificationsCount = '$baseUrl/notifications/count';

  // Chatbot
  static const String chatbotMessage = '$baseUrl/chatbot/message';
  static const String chatbotSuggestions = '$baseUrl/chatbot/suggestions';
  static const String chatbotHistorique = '$baseUrl/chatbot/historique';
}

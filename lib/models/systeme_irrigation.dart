class SystemeIrrigation {
  final String code;
  final String nom;

  /// Part de l'eau apportée réellement utile à la plante (0 à 1).
  final double efficience;

  const SystemeIrrigation({required this.code, required this.nom, required this.efficience});
}

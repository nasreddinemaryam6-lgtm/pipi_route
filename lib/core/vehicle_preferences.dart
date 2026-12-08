enum Gender {
  man('Homme'),
  woman('Femme');

  const Gender(this.label);
  final String label;
}

enum VehiclePreference {
  mixed('Véhicule mixte', null),
  womenOnly('Femmes uniquement', Gender.woman),
  menOnly('Hommes uniquement', Gender.man);

  const VehiclePreference(this.label, this.requiredGender);
  final String label;
  final Gender? requiredGender;

  bool accepts(Gender? gender) =>
      requiredGender == null || requiredGender == gender;
}

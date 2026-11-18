import 'calorie_plan.dart';

// Los datos que usa la calculadora (se guardan en el dispositivo).
class UserProfile {
  const UserProfile({
    this.sex,
    this.birthYear,
    this.heightCm,
    this.activity = ActivityLevel.light,
    this.goal = CalorieGoal.maintain,
    this.split = MacroSplit.balanced,
  });

  final Sex? sex;
  final int? birthYear;
  final double? heightCm;
  final ActivityLevel activity;
  final CalorieGoal goal;
  final MacroSplit split;

  Map<String, dynamic> toJson() => {
        'sex': sex?.name,
        'birthYear': birthYear,
        'heightCm': heightCm,
        'activity': activity.name,
        'goal': goal.name,
        'split': split.name,
      };

  // asNameMap() convierte "light" en ActivityLevel.light.
  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        sex: Sex.values.asNameMap()[json['sex']],
        birthYear: json['birthYear'] as int?,
        heightCm: (json['heightCm'] as num?)?.toDouble(),
        activity: ActivityLevel.values.asNameMap()[json['activity']] ??
            ActivityLevel.light,
        goal:
            CalorieGoal.values.asNameMap()[json['goal']] ?? CalorieGoal.maintain,
        split:
            MacroSplit.values.asNameMap()[json['split']] ?? MacroSplit.balanced,
      );
}
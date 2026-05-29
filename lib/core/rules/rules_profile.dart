enum RulesProfile {
  modernStandardBaseFarmers;

  String get id => switch (this) {
        RulesProfile.modernStandardBaseFarmers =>
          'modern_standard_base_farmers',
      };

  String get displayName => switch (this) {
        RulesProfile.modernStandardBaseFarmers =>
          'Modern standard rules (base + farmers)',
      };
}

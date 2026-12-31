/// What moves in front of a picture.
enum PanelEffect {
  none('None'),
  speed('Speed'),
  rain('Rain'),
  snow('Snow'),
  hearts('Hearts'),
  party('Party'),
  sparkle('Sparkle');

  final String label;

  const PanelEffect(this.label);

  /// The effect a moment has at first, for the name of its drawing.
  static PanelEffect of(String picture) => switch (picture) {
    'rain' || 'umbrella' => rain,
    'snow' => snow,
    'love' || 'ring' => hearts,
    'party' || 'birthday' || 'trophy' || 'graduation' || 'medal' => party,
    'stars' || 'fireworks' || 'lamp' => sparkle,
    'rocket' || 'run' || 'motorbike' || 'train' => speed,
    _ => none,
  };
}

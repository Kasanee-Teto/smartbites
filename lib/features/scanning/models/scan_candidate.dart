class ScanNutrition {
  const ScanNutrition({
    required this.referenceAmount,
    required this.energyKcal,
    this.proteinGrams,
    this.sugarGrams,
    this.fatGrams,
    this.caffeineMg,
  });

  final double referenceAmount;
  final double energyKcal;
  final double? proteinGrams;
  final double? sugarGrams;
  final double? fatGrams;
  final double? caffeineMg;

  String describe(double amount) {
    final scale = amount / referenceAmount;
    String value(double number) => (number * scale).toStringAsFixed(1);
    return [
      '${value(energyKcal)} kkal',
      if (proteinGrams != null) 'Protein ${value(proteinGrams!)} g',
      if (sugarGrams != null) 'Gula ${value(sugarGrams!)} g',
      if (fatGrams != null) 'Lemak ${value(fatGrams!)} g',
      if (caffeineMg != null) 'Kafein ${value(caffeineMg!)} mg',
    ].join(' • ');
  }
}

class ScanCandidate {
  const ScanCandidate({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    this.keywords = const [],
    this.imageAsset = '',
    this.nutrition,
    this.expiryDays,
  });

  final String id;
  final String name;
  final double quantity;
  final String unit;
  final List<String> keywords;
  final String imageAsset;
  final ScanNutrition? nutrition;
  final int? expiryDays;
}

typedef ScanResult = ({
  ScanCandidate candidate,
  double quantity,
  DateTime? expiry,
});

const generalScanLabels = {'fruit', 'vegetable', 'drink', 'beverage'};

/// A recognized label is a suggestion. The user must choose the actual food.
List<ScanCandidate> matchScanLabels(
  List<ScanCandidate> candidates,
  List<String> labels,
) {
  final normalizedLabels = labels
      .map((label) => label.toLowerCase().trim())
      .toList();
  final ranked = <({ScanCandidate item, int rank, bool general})>[];
  for (final candidate in candidates) {
    final names = [
      candidate.name.toLowerCase(),
      ...candidate.keywords.map((word) => word.toLowerCase()),
    ];
    final specific = normalizedLabels.indexWhere(
      (label) => names.contains(label) && !generalScanLabels.contains(label),
    );
    final general = normalizedLabels.indexWhere(names.contains);
    if (specific >= 0) {
      ranked.add((item: candidate, rank: specific, general: false));
    } else if (general >= 0) {
      ranked.add((item: candidate, rank: general, general: true));
    }
  }
  ranked.sort((a, b) {
    if (a.general != b.general) return a.general ? 1 : -1;
    return a.rank.compareTo(b.rank);
  });
  return ranked.map((match) => match.item).toList();
}

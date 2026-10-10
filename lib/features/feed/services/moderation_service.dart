class ModerationResult {
  final bool isApproved;
  final String? rejectionReason;
  final List<String> flaggedWords;

  const ModerationResult({
    required this.isApproved,
    this.rejectionReason,
    this.flaggedWords = const [],
  });
}

class ModerationService {
  // Russian profanity roots & common abusive derivations
  static const List<String> _profanityRoots = [
    'хуй',
    'хуе',
    'хуя',
    'хуи',
    'нах',
    'пох',
    'пизд',
    'пезд',
    'ебат',
    'ебан',
    'ебло',
    'ебуч',
    'выеб',
    'заеб',
    'бляд',
    'блят',
    'сука',
    'суки',
    'сучк',
    'мудак',
    'мудил',
    'гандон',
    'гондон',
    'пидор',
    'пидар',
    'говн',
    'жоп',
    'срака',
    'шлюх',
  ];

  // Prohibited themes: narcotics, weapons, scams, terrorism, hate speech
  static const List<String> _prohibitedKeywords = [
    'закладк',
    'наркот',
    'мефедрон',
    'героин',
    'кокаин',
    'гашиш',
    'соли для ванн',
    'марихуан',
    'спайс',
    'оружие',
    'купить ствол',
    'патроны',
    'взрывчатк',
    'террориз',
    'экстремиз',
    'казино',
    'ставки на спорт 1xbet',
    'онлайн заработок легкие деньги',
    'порно',
    'секс за деньги',
    'проститутка',
  ];

  static ModerationResult checkContent(String text) {
    if (text.trim().isEmpty) {
      return const ModerationResult(
        isApproved: false,
        rejectionReason: 'Текст записи не может быть пустым',
      );
    }

    final lower = text.toLowerCase();
    // Normalize common leetspeak substitutions (e.g. x -> х, y -> у, @ -> а)
    final normalized = lower
        .replaceAll('@', 'а')
        .replaceAll('0', 'о')
        .replaceAll('1', 'и')
        .replaceAll('3', 'з')
        .replaceAll(RegExp(r'[^а-яa-z0-9\s]'), '');

    final List<String> flagged = [];

    // Check prohibited words
    for (final term in _prohibitedKeywords) {
      if (normalized.contains(term.toLowerCase())) {
        flagged.add(term);
      }
    }

    if (flagged.isNotEmpty) {
      return ModerationResult(
        isApproved: false,
        rejectionReason: 'Запись содержит запрещённые темы или рекламу: ${flagged.join(", ")}',
        flaggedWords: flagged,
      );
    }

    // Check profanity roots
    final words = normalized.split(RegExp(r'\s+'));
    for (final word in words) {
      for (final root in _profanityRoots) {
        if (word.contains(root)) {
          flagged.add(word);
          break;
        }
      }
    }

    if (flagged.isNotEmpty) {
      return ModerationResult(
        isApproved: false,
        rejectionReason: 'Запись содержит ненормативную лексику или оскорбления. Пожалуйста, соблюдайте спортивную этику.',
        flaggedWords: flagged,
      );
    }

    return const ModerationResult(isApproved: true);
  }
}

/// Curated high-resolution fitness & sports stock photography
class StockPhotos {
  // ─── Workout & Exercise Action Photos ─────────────────────────────────────
  static const String chestWorkout =
      'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?q=80&w=900&auto=format&fit=crop';
  static const String dumbbellPress =
      'https://images.unsplash.com/photo-1534367507873-d2d7e24c797f?q=80&w=900&auto=format&fit=crop';
  static const String pushUpsCalisthenics =
      'https://images.unsplash.com/photo-1598971639058-fab3c3109a00?q=80&w=900&auto=format&fit=crop';
  static const String pullUps =
      'https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?q=80&w=900&auto=format&fit=crop';
  static const String crossfitRopes =
      'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?q=80&w=900&auto=format&fit=crop';
  static const String boxingBag =
      'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?q=80&w=900&auto=format&fit=crop';
  static const String runningMorning =
      'https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?q=80&w=900&auto=format&fit=crop';
  static const String yogaReformer =
      'https://images.unsplash.com/photo-1545205597-3d9d02c29597?q=80&w=900&auto=format&fit=crop';
  static const String deadliftHeavy =
      'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?q=80&w=900&auto=format&fit=crop';
  static const String tennisPadel =
      'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=900&auto=format&fit=crop';

  // ─── Trainer Hero Portraits ───────────────────────────────────────────────
  static const String trainerChrisHeria =
      'https://images.unsplash.com/photo-1568602471122-7832951cc4c5?q=80&w=800&auto=format&fit=crop';
  static const String trainerAnnaCrossfit =
      'https://images.unsplash.com/photo-1594381898411-846e7d193883?q=80&w=800&auto=format&fit=crop';
  static const String trainerMaxBoxing =
      'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=800&auto=format&fit=crop';
  static const String trainerElenaYoga =
      'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';
  static const String trainerRichardSmith =
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?q=80&w=800&auto=format&fit=crop';
  static const String trainerKasandraLilo =
      'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?q=80&w=800&auto=format&fit=crop';

  // ─── Club & Gym Venues ───────────────────────────────────────────────────
  static const String gymApexArena =
      'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?q=80&w=1200&auto=format&fit=crop';
  static const String gymBoxingRing =
      'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?q=80&w=1200&auto=format&fit=crop';
  static const String gymCrossfitBox =
      'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?q=80&w=1200&auto=format&fit=crop';
  static const String gymYogaStudio =
      'https://images.unsplash.com/photo-1506126613408-eca07ce68773?q=80&w=1200&auto=format&fit=crop';

  // ─── Exercise Drills Thumbnails ──────────────────────────────────────────
  static const List<Map<String, String>> exercises = [
    {
      'title': 'Push Ups (Отжимания)',
      'reps': '20 повторений • 3 сета',
      'image': 'https://images.unsplash.com/photo-1598971639058-fab3c3109a00?q=80&w=400&auto=format&fit=crop',
    },
    {
      'title': '90° L-Sit Hold (Уголок)',
      'reps': '20 сек • 3 сета',
      'image': 'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?q=80&w=400&auto=format&fit=crop',
    },
    {
      'title': 'Push Ups in a Circle',
      'reps': '6 повторов по кругу',
      'image': 'https://images.unsplash.com/photo-1534367507873-d2d7e24c797f?q=80&w=400&auto=format&fit=crop',
    },
    {
      'title': 'Explosive Negative Push Ups',
      'reps': '10 повторений',
      'image': 'https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?q=80&w=400&auto=format&fit=crop',
    },
  ];

  // ─── Curated Workouts for Discovery ──────────────────────────────────────
  static const List<Map<String, dynamic>> featuredWorkouts = [
    {
      'title': 'Home Chest Workout (No Equipment)',
      'level': 'AAA Hard',
      'duration': '45 мин',
      'calories': '380 ккал',
      'category': 'Калистеника',
      'image': chestWorkout,
      'trainer': 'Chris Heria',
      'rating': 4.9,
    },
    {
      'title': 'Complete Home Leg Workout Without Weights',
      'level': 'AA Middle',
      'duration': '40 мин',
      'calories': '320 ккал',
      'category': 'Ноги & Баланс',
      'image': dumbbellPress,
      'trainer': 'Анна Смирнова',
      'rating': 4.8,
    },
    {
      'title': 'Total Body Strength Burnout',
      'level': 'AAA Hard',
      'duration': '55 мин',
      'calories': '510 ккал',
      'category': 'Кроссфит',
      'image': crossfitRopes,
      'trainer': 'Дмитрий Волков',
      'rating': 4.95,
    },
    {
      'title': 'Perfect Home Shoulder & Back Workout',
      'level': 'A Easy',
      'duration': '35 мин',
      'calories': '260 ккал',
      'category': 'Плечи & Осанка',
      'image': deadliftHeavy,
      'trainer': 'Елена Морозова',
      'rating': 4.85,
    },
  ];
}

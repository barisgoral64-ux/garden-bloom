import '../models/garden_models.dart';

/// Handcrafted Gardenscapes-style progressive levels + endless generator.
abstract final class LevelCatalog {
  static const List<GardenTask> gardenTasks = [
    GardenTask(
      id: 'fountain',
      title: 'Merkez Çeşmeyi Onar',
      storyIntro: 'Hoş geldin! Önce malikânenin kalbi olan çeşmeyi yeniden canlandıralım.',
      storyComplete: 'Su sesi bahçeye hemen hayat verdi! Harika bir seçim.',
      starCost: 1,
      mapX: 0.50,
      mapY: 0.53,
      styles: [
        GardenStyleOption(name: 'Klasik Mermer', primaryHex: 0xFFE2E8F0, accentHex: 0xFF38BDF8),
        GardenStyleOption(name: 'Altın Lotus', primaryHex: 0xFFFDE047, accentHex: 0xFFF472B6),
        GardenStyleOption(name: 'Zümrüt Havuz', primaryHex: 0xFF6EE7B7, accentHex: 0xFF059669),
      ],
    ),
    GardenTask(
      id: 'flowers',
      title: 'Gül & Çiçek Tarhı Ek',
      storyIntro: 'Çeşmenin etrafındaki toprak bomboş. Rengârenk çiçekler ekelim!',
      storyComplete: 'Kelebekler şimdiden bahçemize geri dönmeye başladı!',
      starCost: 1,
      mapX: 0.24,
      mapY: 0.62,
      styles: [
        GardenStyleOption(name: 'Kırmızı Güller', primaryHex: 0xFFFB7185, accentHex: 0xFFFECDD3),
        GardenStyleOption(name: 'Lavanta', primaryHex: 0xFFA78BFA, accentHex: 0xFFDDD6FE),
        GardenStyleOption(name: 'Ayçiçeği', primaryHex: 0xFFFACC15, accentHex: 0xFF92400E),
      ],
    ),
    GardenTask(
      id: 'bench',
      title: 'Dinlenme Bankı Yerleştir',
      storyIntro: 'Misafirlerimizin bahçeyi izleyebileceği şık bir bank koyalım.',
      storyComplete: 'Akşam çayları için mükemmel bir köşe oldu!',
      starCost: 2,
      mapX: 0.77,
      mapY: 0.61,
      styles: [
        GardenStyleOption(name: 'Ceviz Ahşap', primaryHex: 0xFFB45309, accentHex: 0xFF78350F),
        GardenStyleOption(name: 'Beyaz Ferforje', primaryHex: 0xFFF8FAFC, accentHex: 0xFF64748B),
        GardenStyleOption(name: 'Nane Yeşili', primaryHex: 0xFF34D399, accentHex: 0xFF065F46),
      ],
    ),
    GardenTask(
      id: 'lanterns',
      title: 'Yol Fenerlerini Yenile',
      storyIntro: 'Taş yürüyüş yolunu sıcak parıltılı fenerlerle aydınlatalım.',
      storyComplete: 'Akşamları malikâne bahçesi artık bir masal diyarı gibi parlayacak!',
      starCost: 2,
      mapX: 0.38,
      mapY: 0.74,
      styles: [
        GardenStyleOption(name: 'Antik Altın', primaryHex: 0xFFFDE68A, accentHex: 0xFFF59E0B),
        GardenStyleOption(name: 'Gül Feneri', primaryHex: 0xFFFBCFE8, accentHex: 0xFFEC4899),
        GardenStyleOption(name: 'Kristal Mavi', primaryHex: 0xFFBAE6FD, accentHex: 0xFF0284C7),
      ],
    ),
    GardenTask(
      id: 'gazebo',
      title: 'Üst Teras Çardağını Kur',
      storyIntro: 'Son büyük adım: terastaki büyük çardağı yeniden inşa edelim!',
      storyComplete: 'Tebrikler! Malikâne bahçesi eski ihtişamına kavuştu!',
      starCost: 3,
      mapX: 0.73,
      mapY: 0.30,
      styles: [
        GardenStyleOption(name: 'Krem Klasik', primaryHex: 0xFFFEF3C7, accentHex: 0xFFD97706),
        GardenStyleOption(name: 'Sarmaşıklı', primaryHex: 0xFFBBF7D0, accentHex: 0xFF16A34A),
        GardenStyleOption(name: 'Kraliyet Kubbesi', primaryHex: 0xFFE0E7FF, accentHex: 0xFF4F46E5),
      ],
    ),
  ];

  static LevelDefinition getLevel(int levelNumber) {
    switch (levelNumber) {
      case 1:
        return LevelDefinition(
          levelNumber: 1,
          rows: 7,
          cols: 7,
          moves: 18,
          holes: {
            const GridPos(0, 0),
            const GridPos(0, 6),
            const GridPos(6, 0),
            const GridPos(6, 6),
          },
          goals: [
            LevelGoal(pieceType: PieceType.apple, target: 12),
            LevelGoal(pieceType: PieceType.flower, target: 12),
          ],
          tip: "4'lü eşleştirme Havai Fişek, 5'li veya T/L Bomba üretir!",
        );
      case 2:
        return LevelDefinition(
          levelNumber: 2,
          rows: 7,
          cols: 7,
          moves: 20,
          crates: {
            const GridPos(2, 2): 1,
            const GridPos(2, 3): 1,
            const GridPos(2, 4): 1,
            const GridPos(3, 2): 1,
            const GridPos(3, 3): 1,
            const GridPos(3, 4): 1,
            const GridPos(4, 2): 1,
            const GridPos(4, 3): 1,
            const GridPos(4, 4): 1,
          },
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: 9),
            LevelGoal(pieceType: PieceType.drop, target: 14),
          ],
          tip: 'Ahşap kasaların yanında eşleştirme yaparak onları kır!',
        );
      case 3:
        return LevelDefinition(
          levelNumber: 3,
          rows: 7,
          cols: 7,
          moves: 22,
          holes: {
            const GridPos(0, 0),
            const GridPos(0, 1),
            const GridPos(0, 5),
            const GridPos(0, 6),
            const GridPos(6, 0),
            const GridPos(6, 1),
            const GridPos(6, 5),
            const GridPos(6, 6),
          },
          initialGrass: {
            const GridPos(3, 2),
            const GridPos(3, 3),
            const GridPos(3, 4),
          },
          goals: [
            LevelGoal(isGrassGoal: true, target: 24),
          ],
          tip: 'Yeşil çimen üzerindeki taşları eşleştirerek çimeni tüm bahçeye yay!',
        );
      case 4:
        return LevelDefinition(
          levelNumber: 4,
          rows: 7,
          cols: 7,
          moves: 22,
          crates: {
            const GridPos(1, 1): 2,
            const GridPos(1, 5): 2,
            const GridPos(3, 3): 2,
            const GridPos(5, 1): 2,
            const GridPos(5, 5): 2,
            const GridPos(2, 3): 1,
            const GridPos(4, 3): 1,
          },
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: 7),
            LevelGoal(pieceType: PieceType.pear, target: 16),
            LevelGoal(pieceType: PieceType.leaf, target: 14),
          ],
          tip: 'Çift katlı sağlam kasalar 2 vuruşta kırılır — Bomba çok etkilidir!',
        );
      default:
        // Endless procedural scaling for levels 5+
        final crateCount = (6 + (levelNumber % 6)).clamp(6, 12);
        final crates = <GridPos, int>{};
        for (int i = 0; i < crateCount; i++) {
          final r = 1 + (i * 2 + levelNumber) % 5;
          final c = 1 + (i * 3 + levelNumber) % 5;
          crates[GridPos(r, c)] = (i % 3 == 0) ? 2 : 1;
        }
        return LevelDefinition(
          levelNumber: levelNumber,
          rows: 7,
          cols: 7,
          moves: (21 + (levelNumber % 4)).clamp(19, 25),
          crates: crates,
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: crates.length),
            LevelGoal(
              pieceType: PieceType.values[levelNumber % 5],
              target: 14 + (levelNumber % 8),
            ),
            LevelGoal(
              pieceType: PieceType.values[(levelNumber + 2) % 5],
              target: 12 + (levelNumber % 6),
            ),
          ],
          tip: 'İki güç taşını yan yana değiştirerek dev kombo patlaması yap!',
        );
    }
  }
}

import '../models/garden_models.dart';

/// Handcrafted Gardenscapes-style Levels 1–10 (Tutorial, Firecracker, Crates,
/// Rainbow Blast, Ice, Hidden Gnomes, Lemonade Drops, and Boss Finale) + endless scaling.
abstract final class LevelCatalog {
  static const List<GardenTask> gardenTasks = [
    GardenTask(
      id: 'fountain',
      title: 'Merkez Çeşmeyi Onar',
      storyIntro: 'Hoş geldin! Önce malikânenin kalbi olan çeşmeyi yeniden canlandıralım.',
      storyComplete: 'Su sesi bahçeye hemen hayat verdi! Harika bir seçim.',
      starCost: 1,
      mapX: 0.50,
      mapY: 0.52,
      styles: [
        GardenStyleOption(name: 'Klasik Mermer', primaryHex: 0xFFE2E8F0, accentHex: 0xFF38BDF8),
        GardenStyleOption(name: 'Altın Lotus', primaryHex: 0xFFFDE047, accentHex: 0xFFF472B6),
        GardenStyleOption(name: 'Zümrüt Havuz', primaryHex: 0xFF6EE7B7, accentHex: 0xFF059669),
      ],
    ),
    GardenTask(
      id: 'flowers',
      title: 'Gül & Çiçek Tarhı Ek',
      storyIntro: 'Çeşmenin etrafındaki tarhlara rengârenk çiçekler ekelim!',
      storyComplete: 'Kelebekler şimdiden bahçemize geri dönmeye başladı!',
      starCost: 1,
      mapX: 0.25,
      mapY: 0.60,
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
      starCost: 1,
      mapX: 0.76,
      mapY: 0.58,
      styles: [
        GardenStyleOption(name: 'Ceviz Ahşap', primaryHex: 0xFFB45309, accentHex: 0xFF78350F),
        GardenStyleOption(name: 'Beyaz Ferforje', primaryHex: 0xFFF8FAFC, accentHex: 0xFF64748B),
        GardenStyleOption(name: 'Nane Yeşili', primaryHex: 0xFF34D399, accentHex: 0xFF065F46),
      ],
    ),
    GardenTask(
      id: 'gazebo',
      title: 'Üst Teras Çardağını Kur',
      storyIntro: 'Gün 1 finali: terastaki büyük çardağı yeniden inşa edelim!',
      storyComplete: 'Tebrikler! Gün 1 tamamlandı ve malikâne bahçesi parlıyor!',
      starCost: 2,
      mapX: 0.74,
      mapY: 0.31,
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
          cols: 8,
          moves: 16,
          holes: const {
            GridPos(0, 0), GridPos(0, 1), GridPos(0, 6), GridPos(0, 7),
            GridPos(6, 0), GridPos(6, 1), GridPos(6, 6), GridPos(6, 7),
          },
          goals: [
            LevelGoal(pieceType: PieceType.apple, target: 8),
            LevelGoal(pieceType: PieceType.flower, target: 8),
          ],
          tip: "Elma ve Çiçekleri 3'lü eşleştirerek başla!",
        );
      case 2:
        return LevelDefinition(
          levelNumber: 2,
          rows: 7,
          cols: 8,
          moves: 18,
          holes: const {
            GridPos(0, 0), GridPos(0, 7), GridPos(6, 0), GridPos(6, 7),
          },
          goals: [
            LevelGoal(pieceType: PieceType.pear, target: 12),
            LevelGoal(pieceType: PieceType.drop, target: 12),
          ],
          tip: "4'lü eşleştirme Havai Fişek, 5'li Bomba, 6'lı Dinamit üretir!",
        );
      case 3:
        return LevelDefinition(
          levelNumber: 3,
          rows: 7,
          cols: 8,
          moves: 20,
          crates: const {
            GridPos(2, 2): 1, GridPos(2, 3): 1, GridPos(2, 4): 1, GridPos(2, 5): 1,
            GridPos(3, 2): 1, GridPos(3, 3): 1, GridPos(3, 4): 1, GridPos(3, 5): 1,
          },
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: 8),
            LevelGoal(pieceType: PieceType.apple, target: 10),
          ],
          tip: 'Ahşap kasaların yanında eşleştirme yapıp onları kır!',
        );
      case 4:
        return LevelDefinition(
          levelNumber: 4,
          rows: 7,
          cols: 8,
          moves: 20,
          holes: const {
            GridPos(3, 0), GridPos(3, 7), GridPos(0, 3), GridPos(0, 4),
            GridPos(6, 3), GridPos(6, 4),
          },
          goals: [
            LevelGoal(pieceType: PieceType.leaf, target: 14),
            LevelGoal(pieceType: PieceType.flower, target: 14),
          ],
          tip: 'Güç taşları patladıkça soldaki Gökkuşağı Küresi dolar!',
        );
      case 5:
        return LevelDefinition(
          levelNumber: 5,
          rows: 7,
          cols: 8,
          moves: 20,
          holes: const {
            GridPos(0, 0), GridPos(0, 7), GridPos(6, 0), GridPos(6, 7),
          },
          iceCells: const {
            GridPos(2, 2), GridPos(2, 3), GridPos(2, 4), GridPos(2, 5),
            GridPos(3, 2), GridPos(3, 3), GridPos(3, 4), GridPos(3, 5),
            GridPos(4, 3), GridPos(4, 4),
          },
          goals: [
            LevelGoal(kind: GoalKind.ice, target: 10),
          ],
          tip: 'Buzlu taşları eşleştirerek buzları parçala!',
        );
      case 6:
        return LevelDefinition(
          levelNumber: 6,
          rows: 7,
          cols: 8,
          moves: 22,
          gnomeCells: const {
            GridPos(2, 2), GridPos(3, 5), GridPos(4, 3),
          },
          goals: [
            LevelGoal(kind: GoalKind.gnome, target: 3),
          ],
          tip: 'Çimenleri temizleyip altlarında saklı 3 Cüce Heykelini bul!',
        );
      case 7:
        return LevelDefinition(
          levelNumber: 7,
          rows: 7,
          cols: 8,
          moves: 22,
          holes: const {GridPos(0, 0), GridPos(0, 7)},
          crates: const {GridPos(4, 2): 1, GridPos(4, 5): 1},
          lemonadeCells: const {GridPos(0, 2), GridPos(0, 5)},
          goals: [
            LevelGoal(pieceType: PieceType.lemonade, target: 2),
          ],
          tip: 'Limonata bardaklarını en alttaki altın oklara indir!',
        );
      case 8:
        return LevelDefinition(
          levelNumber: 8,
          rows: 7,
          cols: 8,
          moves: 23,
          crates: const {
            GridPos(2, 3): 2, GridPos(2, 4): 2, GridPos(4, 3): 2, GridPos(4, 4): 2,
          },
          iceCells: const {
            GridPos(3, 2), GridPos(3, 3), GridPos(3, 4), GridPos(3, 5),
          },
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: 4),
            LevelGoal(kind: GoalKind.ice, target: 4),
          ],
          tip: 'Buzları ve çift katlı sağlam kasaları temizle!',
        );
      case 9:
        return LevelDefinition(
          levelNumber: 9,
          rows: 7,
          cols: 8,
          moves: 24,
          gnomeCells: const {GridPos(3, 1), GridPos(4, 6)},
          lemonadeCells: const {GridPos(0, 3), GridPos(0, 4)},
          goals: [
            LevelGoal(kind: GoalKind.gnome, target: 2),
            LevelGoal(pieceType: PieceType.lemonade, target: 2),
          ],
          tip: 'Hem Cüceleri bul hem Limonata bardaklarını aşağı indir!',
        );
      default:
        return LevelDefinition(
          levelNumber: levelNumber,
          rows: 7,
          cols: 8,
          moves: 25,
          holes: const {
            GridPos(0, 0), GridPos(0, 7), GridPos(6, 0), GridPos(6, 7),
          },
          crates: const {
            GridPos(3, 2): 2, GridPos(3, 5): 2, GridPos(4, 3): 1, GridPos(4, 4): 1,
          },
          iceCells: const {
            GridPos(2, 2), GridPos(2, 3), GridPos(2, 4), GridPos(2, 5),
          },
          lemonadeCells: const {GridPos(0, 3), GridPos(0, 4)},
          goals: [
            LevelGoal(pieceType: PieceType.crate, target: 4),
            LevelGoal(kind: GoalKind.ice, target: 4),
            LevelGoal(pieceType: PieceType.lemonade, target: 2),
          ],
          tip: 'Final Seviyesi: Kasalar, Buzlar ve Limonata!',
        );
    }
  }
}

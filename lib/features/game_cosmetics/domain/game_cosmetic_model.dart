/// A games-page cosmetic in the admin catalog.
///
/// `key` is what the player app matches against for its built-in looks
/// ("board.midnight"); the server generates one from the name for anything an
/// admin adds. It never changes once created, because people's purchases point
/// at it.
class GameCosmeticModel {
  const GameCosmeticModel({
    required this.id,
    required this.key,
    required this.kind,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.colors,
    required this.sortOrder,
    required this.active,
  });

  final String id;
  final String key;

  /// BOARD | BACKGROUND | BANNER
  final String kind;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  final List<String> colors;
  final int sortOrder;
  final bool active;

  factory GameCosmeticModel.fromJson(Map<String, dynamic> json) =>
      GameCosmeticModel(
        id: (json['id'] ?? '').toString(),
        key: (json['key'] ?? '').toString(),
        kind: (json['kind'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        price: (json['price'] as num?)?.toDouble() ?? 0,
        imageUrl: (json['imageUrl'] as String?)?.trim().isNotEmpty == true
            ? (json['imageUrl'] as String).trim()
            : null,
        colors: ((json['colors'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        active: json['active'] != false,
      );
}

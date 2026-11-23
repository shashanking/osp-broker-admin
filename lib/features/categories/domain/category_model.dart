/// One row of the shared category/industry list.
///
/// The forum, auctions and the business directory all draw from this one list;
/// [scopes] is what decides which of them a row shows up in. An empty list
/// means every scope — rows that predate the field read that way, and the
/// backend treats them the same.
class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.name,
    this.description = '',
    this.icon,
    this.scopes = const [],
    this.sortOrder = 0,
    this.isDeleted = false,
    this.parentId,
    this.children = const [],
  });

  final String id;
  final String name;
  final String description;

  /// Emoji, or an S3 URL under `category-icons/`.
  final String? icon;
  final List<String> scopes;
  final int sortOrder;
  final bool isDeleted;
  final String? parentId;
  final List<AdminCategory> children;

  bool get isSubCategory => (parentId ?? '').isNotEmpty;
  bool hasScope(String s) => scopes.isEmpty || scopes.contains(s);

  factory AdminCategory.fromJson(Map<String, dynamic> json) => AdminCategory(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        icon: (json['icon'] as String?)?.trim().isNotEmpty == true
            ? (json['icon'] as String).trim()
            : null,
        scopes: ((json['scopes'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        isDeleted: json['isDeleted'] == true,
        parentId: (json['parentId'] as String?)?.trim().isNotEmpty == true
            ? (json['parentId'] as String).trim()
            : null,
        children: ((json['children'] as List<dynamic>?) ?? const [])
            .whereType<Map>()
            .map((e) => AdminCategory.fromJson(e.cast<String, dynamic>()))
            .toList(),
      );
}

/// The modules a category can belong to. Mirrors CATEGORY_SCOPES on the API.
const kCategoryScopes = <String>['FORUM', 'AUCTION', 'BUSINESS'];

const kCategoryScopeLabels = <String, String>{
  'FORUM': 'Forum',
  'AUCTION': 'Auctions',
  'BUSINESS': 'Directory',
};

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/core/infrastructure/base_api_service.dart';
import 'package:osp_broker_admin/features/categories/domain/category_model.dart';

/// Drives the one Categories screen against `/category`, the canonical door
/// onto the shared list. The per-module endpoints (`/forum/categories`,
/// `/business/category`, `/auction/category`) still exist and read the same
/// rows, but only this one can see and set `scopes`.
class CategoriesState {
  const CategoriesState({
    this.categories = const [],
    this.isLoading = false,
    this.error,
    this.scopeFilter,
    this.showDeleted = false,
    this.query = '',
  });

  final List<AdminCategory> categories;
  final bool isLoading;
  final String? error;

  /// Null = show every row, whatever module it belongs to.
  final String? scopeFilter;
  final bool showDeleted;
  final String query;

  List<AdminCategory> get visible {
    final q = query.trim().toLowerCase();
    return categories.where((c) {
      if (!showDeleted && c.isDeleted) return false;
      if (scopeFilter != null && !c.hasScope(scopeFilter!)) return false;
      if (q.isNotEmpty && !c.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  CategoriesState copyWith({
    List<AdminCategory>? categories,
    bool? isLoading,
    String? error,
    String? scopeFilter,
    bool clearScopeFilter = false,
    bool? showDeleted,
    String? query,
  }) =>
      CategoriesState(
        categories: categories ?? this.categories,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        scopeFilter: clearScopeFilter ? null : (scopeFilter ?? this.scopeFilter),
        showDeleted: showDeleted ?? this.showDeleted,
        query: query ?? this.query,
      );
}

class CategoriesNotifier extends StateNotifier<CategoriesState> {
  CategoriesNotifier(this._api) : super(const CategoriesState()) {
    load();
  }

  final BaseApiService _api;

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      // includeDeleted so the table can show them behind a toggle rather than
      // making an admin guess why a name can't be reused.
      final res = await _api.get('/category?includeDeleted=true');
      final rows = ((res.data['data']?['categories'] as List<dynamic>?) ?? [])
          .whereType<Map>()
          .map((e) => AdminCategory.fromJson(e.cast<String, dynamic>()))
          .toList();
      state = state.copyWith(categories: rows, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setScopeFilter(String? scope) => state = scope == null
      ? state.copyWith(clearScopeFilter: true)
      : state.copyWith(scopeFilter: scope);

  void setShowDeleted(bool v) => state = state.copyWith(showDeleted: v);
  void setQuery(String q) => state = state.copyWith(query: q);

  Future<String?> save({
    String? id,
    required String name,
    required String description,
    required List<String> scopes,
    String? icon,
    String? parentId,
    int sortOrder = 0,
  }) async {
    final body = {
      'name': name,
      'description': description,
      'scopes': scopes,
      'icon': icon,
      'sortOrder': sortOrder,
      if (parentId != null) 'parentId': parentId,
    };
    try {
      if (id == null) {
        await _api.post('/category', data: body);
      } else {
        await _api.put('/category/$id', data: body);
      }
      await load();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> softDelete(String id) => _act('/category/softDelete/$id');
  Future<String?> restore(String id) => _act('/category/restore/$id');

  Future<String?> hardDelete(String id) async {
    try {
      await _api.delete('/category/$id');
      await load();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> _act(String path) async {
    try {
      await _api.post(path);
      await load();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// The API's own message is the useful one ("Category is still used by 3
  /// item(s)"), not Dio's stringified exception.
  String _message(Object e) {
    final s = e.toString();
    final m = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(s);
    return m?.group(1) ?? s;
  }
}

final categoriesNotifierProvider =
    StateNotifierProvider<CategoriesNotifier, CategoriesState>(
  (ref) => CategoriesNotifier(ref.watch(baseApiServiceProvider)),
);

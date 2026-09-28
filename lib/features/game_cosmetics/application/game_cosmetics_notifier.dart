import 'package:dio/dio.dart' show FormData, MultipartFile, DioMediaType;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/core/infrastructure/base_api_service.dart';

import '../domain/game_cosmetic_model.dart';

class GameCosmeticsState {
  const GameCosmeticsState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  final List<GameCosmeticModel> items;
  final bool isLoading;
  final String? error;

  GameCosmeticsState copyWith({
    List<GameCosmeticModel>? items,
    bool? isLoading,
    String? error,
  }) =>
      GameCosmeticsState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

final gameCosmeticsNotifierProvider =
    StateNotifierProvider<GameCosmeticsNotifier, GameCosmeticsState>((ref) {
  return GameCosmeticsNotifier(ref.watch(baseApiServiceProvider));
});

/// The games cosmetics catalog, managed the same way pins and badges are.
class GameCosmeticsNotifier extends StateNotifier<GameCosmeticsState> {
  GameCosmeticsNotifier(this._api) : super(const GameCosmeticsState());

  final BaseApiService _api;

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.get('/games/cosmetics/admin', requireAuth: true);
      final raw = (res.data['data'] as List?) ?? const [];
      state = state.copyWith(
        items: raw
            .whereType<Map>()
            .map(
                (e) => GameCosmeticModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _message(e));
    }
  }

  Future<String?> save({
    String? id,
    required String kind,
    required String name,
    required String description,
    required double price,
    String? imageUrl,
    List<String> colors = const [],
    int sortOrder = 0,
    bool active = true,
  }) async {
    final body = {
      'kind': kind,
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'colors': colors,
      'sortOrder': sortOrder,
      'active': active,
    };
    try {
      if (id == null) {
        await _api.post('/games/cosmetics/admin',
            data: body, requireAuth: true);
      } else {
        // The admin client has no patch(); the route accepts PUT for the
        // same update.
        await _api.put('/games/cosmetics/admin/$id',
            data: body, requireAuth: true);
      }
      await fetch();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// Soft delete — anybody who already bought it keeps it.
  Future<String?> remove(String id) async {
    try {
      await _api.delete('/games/cosmetics/admin/$id', requireAuth: true);
      await fetch();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// Uploads art to the cosmetics S3 prefix and returns its public URL.
  Future<String?> uploadImage({
    required List<int> bytes,
    required String fileName,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    final subtype = ext == 'png'
        ? 'png'
        : ext == 'webp'
            ? 'webp'
            : 'jpeg';
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType('image', subtype),
      ),
    });
    final res = await _api.post('/games/cosmetics/admin/upload-image',
        data: form, requireAuth: true);
    return (res.data['data']?['url'] ?? '').toString();
  }

  String _message(Object e) {
    final m = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(e.toString());
    return m?.group(1) ?? 'That did not work. Try again.';
  }
}

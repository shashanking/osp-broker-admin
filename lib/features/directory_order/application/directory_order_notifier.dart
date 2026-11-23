import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/core/infrastructure/base_api_service.dart';

/// The landing page's directory rows, top to bottom, with the names an admin
/// knows them by. The key is what the API and the app store.
const directoryRows = <(String key, String label)>[
  ('stadium', 'Stadium'),
  ('skyscraper', 'Skyscraper'),
  ('office', 'Office'),
  ('shop', 'Shop'),
  ('store', 'Store'),
  ('kiosk', 'Kiosk'),
];

String rowLabel(String? key) => directoryRows
    .firstWhere((r) => r.$1 == key, orElse: () => (key ?? '', key ?? '—'))
    .$2;

class PinnedBusiness {
  const PinnedBusiness({
    required this.id,
    required this.name,
    this.logoUrl,
    this.industry,
    this.isBanned = false,
    this.pinRow,
    this.pinRank,
    this.currentRow,
  });

  final String id;
  final String name;
  final String? logoUrl;
  final String? industry;
  final bool isBanned;
  final String? pinRow;
  final int? pinRank;

  /// The row this business actually lands in today, from its admin's plan.
  final String? currentRow;

  factory PinnedBusiness.fromJson(Map<String, dynamic> j) => PinnedBusiness(
        id: (j['id'] ?? '').toString(),
        name: (j['businessName'] ?? '').toString(),
        logoUrl: (j['logoUrl'] as String?)?.trim().isNotEmpty == true
            ? j['logoUrl'] as String
            : null,
        industry: j['industry'] as String?,
        isBanned: j['isBanned'] == true,
        pinRow: j['pinRow'] as String?,
        pinRank: (j['pinRank'] as num?)?.toInt(),
        currentRow: j['currentRow'] as String?,
      );
}

class DirectoryOrderState {
  const DirectoryOrderState({
    this.row = 'stadium',
    this.pins = const [],
    this.rowPlans = const {},
    this.maxPins = 100,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.query = '',
    this.results = const [],
    this.isSearching = false,
  });

  final String row;
  final List<PinnedBusiness> pins;

  /// Plan names held by each row, e.g. stadium → [Platinum].
  final Map<String, List<String>> rowPlans;
  final int maxPins;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final String query;
  final List<PinnedBusiness> results;
  final bool isSearching;

  bool get isFull => pins.length >= maxPins;
  int? positionOf(String id) {
    final i = pins.indexWhere((p) => p.id == id);
    return i < 0 ? null : i;
  }

  DirectoryOrderState copyWith({
    String? row,
    List<PinnedBusiness>? pins,
    Map<String, List<String>>? rowPlans,
    int? maxPins,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearError = false,
    String? query,
    List<PinnedBusiness>? results,
    bool? isSearching,
  }) =>
      DirectoryOrderState(
        row: row ?? this.row,
        pins: pins ?? this.pins,
        rowPlans: rowPlans ?? this.rowPlans,
        maxPins: maxPins ?? this.maxPins,
        isLoading: isLoading ?? this.isLoading,
        isSaving: isSaving ?? this.isSaving,
        error: clearError ? null : (error ?? this.error),
        query: query ?? this.query,
        results: results ?? this.results,
        isSearching: isSearching ?? this.isSearching,
      );
}

/// Drives `/business/admin/pins`: one row at a time, never the directory.
///
/// Every edit — pin, unpin, drag — sends the row's whole pinned list. The
/// screen updates first and the server's answer replaces it, so a failed save
/// puts the row back exactly as the server has it.
class DirectoryOrderNotifier extends StateNotifier<DirectoryOrderState> {
  DirectoryOrderNotifier(this._api) : super(const DirectoryOrderState()) {
    load();
  }

  final BaseApiService _api;
  Timer? _debounce;
  int _searchSeq = 0;

  Future<void> load() async {
    final row = state.row;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res =
          await _api.get('/business/admin/pins', queryParameters: {'row': row});
      if (state.row != row) return; // the admin switched rows meanwhile
      _apply(res.data['data']);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _message(e));
    }
  }

  void selectRow(String row) {
    if (row == state.row) return;
    state = state.copyWith(row: row, pins: const []);
    load();
  }

  Future<void> pin(PinnedBusiness b) async {
    if (state.isFull || state.positionOf(b.id) != null) return;
    await _save([...state.pins, b]);
  }

  Future<void> unpin(String id) =>
      _save(state.pins.where((p) => p.id != id).toList());

  Future<void> move(int from, int to) {
    final next = [...state.pins];
    final item = next.removeAt(from);
    next.insert(to, item);
    return _save(next);
  }

  Future<void> _save(List<PinnedBusiness> next) async {
    final row = state.row;
    state = state.copyWith(pins: next, isSaving: true, clearError: true);
    try {
      final res = await _api.put('/business/admin/pins', data: {
        'row': row,
        'businessIds': [for (final p in next) p.id],
      });
      if (state.row != row) return;
      _apply(res.data['data']);
      state = state.copyWith(isSaving: false);
      _refreshResults();
    } catch (e) {
      state = state.copyWith(isSaving: false, error: _message(e));
      await load();
    }
  }

  void search(String q) {
    state = state.copyWith(query: q);
    _debounce?.cancel();
    if (q.trim().isEmpty) {
      state = state.copyWith(results: const [], isSearching: false);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), _refreshResults);
  }

  Future<void> _refreshResults() async {
    final q = state.query.trim();
    if (q.isEmpty) return;
    final seq = ++_searchSeq;
    state = state.copyWith(isSearching: true);
    try {
      final res = await _api
          .get('/business/admin/pin-candidates', queryParameters: {'q': q});
      if (seq != _searchSeq) return; // a newer search has started
      final list = ((res.data['data']?['businesses'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => PinnedBusiness.fromJson(e.cast<String, dynamic>()))
          .toList();
      state = state.copyWith(results: list, isSearching: false);
    } catch (e) {
      if (seq != _searchSeq) return;
      state = state.copyWith(isSearching: false, error: _message(e));
    }
  }

  void _apply(dynamic data) {
    final pins = ((data?['pins'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => PinnedBusiness.fromJson(e.cast<String, dynamic>()))
        .toList();
    final plans = <String, List<String>>{};
    (data?['rowPlans'] as Map?)?.forEach((k, v) {
      plans[k.toString()] = [for (final n in (v as List? ?? [])) n.toString()];
    });
    state = state.copyWith(
      pins: pins,
      rowPlans: plans.isEmpty ? null : plans,
      maxPins: (data?['maxPins'] as num?)?.toInt(),
    );
  }

  /// The API's own message ("Not pinnable: …"), not Dio's stringified error.
  String _message(Object e) {
    final s = e.toString();
    final m = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(s);
    return m?.group(1) ?? s;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

final directoryOrderNotifierProvider = StateNotifierProvider.autoDispose<
    DirectoryOrderNotifier, DirectoryOrderState>(
  (ref) => DirectoryOrderNotifier(ref.watch(baseApiServiceProvider)),
);

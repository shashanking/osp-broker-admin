import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/features/directory_order/application/directory_order_notifier.dart';

/// The order of each business row on the landing page.
///
/// Pin the businesses that should lead a row and drag them into order. Nobody
/// has to rank the rest: everyone not pinned follows behind, highest plan
/// first, then oldest first. That keeps this screen the size of a row's
/// front, however large the directory grows.
class DirectoryOrderPage extends ConsumerWidget {
  const DirectoryOrderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(directoryOrderNotifierProvider);
    final notifier = ref.read(directoryOrderNotifierProvider.notifier);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Directory order',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 12),
                if (state.isLoading || state.isSaving)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                if (state.isSaving) ...[
                  const SizedBox(width: 8),
                  const Text('Saving…',
                      style: TextStyle(color: Colors.black54, fontSize: 13)),
                ],
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Pin the businesses that lead each row on the landing page, then '
              'drag them into order. Changes save as you make them. Everyone '
              'you have not pinned follows behind: highest plan first, then '
              'longest-standing.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _RowPicker(state: state, onSelect: notifier.selectRow),
            const SizedBox(height: 12),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(state.error!,
                    style: const TextStyle(color: Colors.red)),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final pinned = _Panel(
                    title:
                        'Pinned in ${rowLabel(state.row)} · ${state.pins.length}/${state.maxPins}',
                    child: _PinnedList(state: state, notifier: notifier),
                  );
                  final add = _Panel(
                    title: 'Add a business',
                    child: _Search(state: state, notifier: notifier),
                  );
                  if (c.maxWidth < 900) {
                    return Column(children: [
                      Expanded(child: pinned),
                      const SizedBox(height: 16),
                      Expanded(child: add),
                    ]);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: pinned),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: add),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowPicker extends StatelessWidget {
  const _RowPicker({required this.state, required this.onSelect});

  final DirectoryOrderState state;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (key, label) in directoryRows)
          ChoiceChip(
            selected: state.row == key,
            onSelected: (_) => onSelect(key),
            label: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                // Which members a row holds is the thing an admin knows it
                // by, and it comes from the plans themselves.
                if ((state.rowPlans[key] ?? const []).isNotEmpty)
                  TextSpan(
                    text: '  ${state.rowPlans[key]!.join(', ')}',
                    style: const TextStyle(color: Colors.black54),
                  ),
              ]),
            ),
          ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          const Divider(height: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _PinnedList extends StatelessWidget {
  const _PinnedList({required this.state, required this.notifier});

  final DirectoryOrderState state;
  final DirectoryOrderNotifier notifier;

  @override
  Widget build(BuildContext context) {
    if (state.pins.isEmpty && !state.isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Nothing pinned in ${rowLabel(state.row)}. The row shows its '
            'automatic order. Search on the right to pin a business to the front.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ),
      );
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: state.pins.length,
      onReorder: (from, to) {
        // ReorderableListView reports the slot *before* removal.
        if (to > from) to -= 1;
        if (to != from) notifier.move(from, to);
      },
      itemBuilder: (context, i) {
        final b = state.pins[i];
        return _BusinessTile(
          key: ValueKey(b.id),
          business: b,
          leading: ReorderableDragStartListener(
            index: i,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.drag_indicator, color: Colors.black38),
                SizedBox(
                  width: 28,
                  child: Text('${i + 1}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          warning: _warning(b, state.row),
          trailing: IconButton(
            tooltip: 'Unpin',
            icon: const Icon(Icons.close),
            onPressed: state.isSaving ? null : () => notifier.unpin(b.id),
          ),
        );
      },
    );
  }

  /// A pin that the landing page will not show, and why.
  String? _warning(PinnedBusiness b, String row) {
    if (b.isBanned) return 'Banned, so hidden from the directory';
    if (b.currentRow != null && b.currentRow != row) {
      return 'Now in ${rowLabel(b.currentRow)} (plan changed), so not shown here';
    }
    return null;
  }
}

class _Search extends StatelessWidget {
  const _Search({required this.state, required this.notifier});

  final DirectoryOrderState state;
  final DirectoryOrderNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: notifier.search,
            decoration: InputDecoration(
              hintText: 'Search businesses by name',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: state.isSearching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: state.query.trim().isEmpty
              ? const Center(
                  child: Text('Type a name to find a business.',
                      style: TextStyle(color: Colors.black54)),
                )
              : state.results.isEmpty && !state.isSearching
                  ? const Center(
                      child: Text('No business matches that name.',
                          style: TextStyle(color: Colors.black54)),
                    )
                  : ListView.builder(
                      itemCount: state.results.length,
                      itemBuilder: (context, i) => _candidate(state.results[i]),
                    ),
        ),
      ],
    );
  }

  Widget _candidate(PinnedBusiness b) {
    final position = state.positionOf(b.id);
    final otherRow = b.currentRow != null && b.currentRow != state.row;

    Widget action;
    String? note;
    if (position != null) {
      action = Text('Pinned #${position + 1}',
          style: const TextStyle(color: Colors.black54));
    } else if (otherRow) {
      // Pinning it here would do nothing on the landing page, so say where it
      // actually is instead of offering a button that silently fails.
      action = const SizedBox.shrink();
      note = 'In ${rowLabel(b.currentRow)}. Pin it from that row.';
    } else {
      if (b.pinRow != null && b.pinRow != state.row) {
        note = 'Pinned in ${rowLabel(b.pinRow)}; pinning here moves it.';
      }
      action = FilledButton.tonal(
        onPressed:
            state.isSaving || state.isFull ? null : () => notifier.pin(b),
        child: Text(state.isFull ? 'Row full' : 'Pin'),
      );
    }

    return _BusinessTile(
      key: ValueKey('c-${b.id}'),
      business: b,
      warning: note,
      trailing: action,
    );
  }
}

class _BusinessTile extends StatelessWidget {
  const _BusinessTile({
    super.key,
    required this.business,
    required this.trailing,
    this.leading,
    this.warning,
  });

  final PinnedBusiness business;
  final Widget? leading;
  final Widget trailing;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final b = business;
    final initial = b.name.isNotEmpty ? b.name[0].toUpperCase() : '?';
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF0F1F4))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFEFF2FA),
            foregroundImage:
                b.logoUrl == null ? null : NetworkImage(b.logoUrl!),
            child: Text(initial,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Color(0xFF24439B))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if ((b.industry ?? '').isNotEmpty)
                  Text(b.industry!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 12)),
                if (warning != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(warning!,
                        style: const TextStyle(
                            color: Color(0xFFB45309), fontSize: 12)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

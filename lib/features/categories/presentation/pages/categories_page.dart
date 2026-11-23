import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/features/categories/application/categories_notifier.dart';
import 'package:osp_broker_admin/features/categories/domain/category_model.dart';
import 'package:osp_broker_admin/features/categories/presentation/widgets/category_edit_dialog.dart';

/// The one place categories and industries are maintained.
///
/// Before this, the same taxonomy was kept three times — forum categories,
/// auction categories and directory industries — and "Telecom" existed three
/// times with three different ids. One row now serves all three; the Modules
/// column is where you say which of them it appears in.
class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(categoriesNotifierProvider);
    final notifier = ref.read(categoriesNotifierProvider.notifier);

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
                  'Categories & Industries',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 12),
                if (state.isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => showCategoryEditDialog(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Add category'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'One list for the forum, auctions and the business directory. '
              'A category shows up in a module only if that module is ticked.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _Filters(state: state, notifier: notifier),
            const SizedBox(height: 12),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  state.error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _Table(state: state, notifier: notifier),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state, required this.notifier});

  final CategoriesState state;
  final CategoriesNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 240,
          child: TextField(
            onChanged: notifier.setQuery,
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search, size: 18),
              hintText: 'Search',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ),
        ChoiceChip(
          label: const Text('All modules'),
          selected: state.scopeFilter == null,
          onSelected: (_) => notifier.setScopeFilter(null),
        ),
        for (final s in kCategoryScopes)
          ChoiceChip(
            label: Text(kCategoryScopeLabels[s] ?? s),
            selected: state.scopeFilter == s,
            onSelected: (_) => notifier.setScopeFilter(s),
          ),
        const SizedBox(width: 8),
        FilterChip(
          label: const Text('Show deleted'),
          selected: state.showDeleted,
          onSelected: notifier.setShowDeleted,
        ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.state, required this.notifier});

  final CategoriesState state;
  final CategoriesNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final rows = state.visible;
    if (rows.isEmpty && !state.isLoading) {
      return const Center(child: Text('No categories'));
    }

    return Column(
      children: [
        Container(
          color: const Color(0xFFF9FAFB),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: const Row(
            children: [
              SizedBox(width: 36),
              Expanded(flex: 3, child: _H('Name')),
              Expanded(flex: 4, child: _H('Description')),
              Expanded(flex: 3, child: _H('Modules')),
              SizedBox(width: 120, child: _H('Actions')),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: Color(0xFFEEF0F4)),
            itemBuilder: (context, i) => _Row(
              category: rows[i],
              notifier: notifier,
            ),
          ),
        ),
      ],
    );
  }
}

class _H extends StatelessWidget {
  const _H(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
          color: Colors.black54,
        ),
      );
}

class _Row extends ConsumerWidget {
  const _Row({required this.category, required this.notifier});

  final AdminCategory category;
  final CategoriesNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = category;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              // An S3 icon URL is not worth a network image in a dense table;
              // the emoji ones are the common case.
              (c.icon != null && !c.icon!.startsWith('http')) ? c.icon! : '•',
              style: const TextStyle(fontSize: 18),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    c.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: c.isDeleted ? TextDecoration.lineThrough : null,
                      color: c.isDeleted ? Colors.black38 : null,
                    ),
                  ),
                ),
                if (c.isSubCategory)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Text('sub',
                        style: TextStyle(fontSize: 10, color: Colors.black38)),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              c.description,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 3,
            child: Wrap(
              spacing: 6,
              children: [
                for (final s in kCategoryScopes)
                  if (c.hasScope(s))
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF3FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        kCategoryScopeLabels[s] ?? s,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF24439B),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          SizedBox(
            width: 120,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () =>
                      showCategoryEditDialog(context, ref, category: c),
                ),
                if (c.isDeleted)
                  IconButton(
                    tooltip: 'Restore',
                    icon: const Icon(Icons.restore, size: 18),
                    onPressed: () => _run(context, notifier.restore(c.id)),
                  )
                else
                  IconButton(
                    tooltip: 'Soft delete',
                    icon: const Icon(Icons.visibility_off_outlined, size: 18),
                    onPressed: () => _run(context, notifier.softDelete(c.id)),
                  ),
                IconButton(
                  tooltip: 'Delete permanently',
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: Colors.redAccent),
                  onPressed: () => _confirmHardDelete(context, notifier, c),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _run(BuildContext context, Future<String?> op) async {
    final messenger = ScaffoldMessenger.of(context);
    final err = await op;
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }

  static Future<void> _confirmHardDelete(
    BuildContext context,
    CategoriesNotifier notifier,
    AdminCategory c,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete "${c.name}" permanently?'),
        content: const Text(
          'This row is shared by the forum, auctions and the directory. '
          'It can only be deleted while nothing uses it — otherwise soft '
          'delete it, which hides it from the pickers but leaves existing '
          'items intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, notifier.hardDelete(c.id));
  }
}

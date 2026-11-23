import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/features/categories/application/categories_notifier.dart';
import 'package:osp_broker_admin/features/categories/domain/category_model.dart';

/// Create or edit one row of the shared list.
///
/// The Modules tickboxes are the only genuinely new idea here: they decide
/// which pickers this category turns up in. All three ticked — the default —
/// is one list for everything.
Future<void> showCategoryEditDialog(
  BuildContext context,
  WidgetRef ref, {
  AdminCategory? category,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CategoryEditDialog(category: category),
  );
}

class _CategoryEditDialog extends ConsumerStatefulWidget {
  const _CategoryEditDialog({this.category});

  final AdminCategory? category;

  @override
  ConsumerState<_CategoryEditDialog> createState() =>
      _CategoryEditDialogState();
}

class _CategoryEditDialogState extends ConsumerState<_CategoryEditDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.category?.name ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.category?.description ?? '');
  late final TextEditingController _icon =
      TextEditingController(text: widget.category?.icon ?? '');
  late final TextEditingController _sortOrder = TextEditingController(
      text: (widget.category?.sortOrder ?? 0).toString());

  late final Set<String> _scopes = {
    // A row with no scopes counts as all of them, which is how the backend
    // reads it too — show that honestly rather than as "none ticked".
    ...(widget.category == null || widget.category!.scopes.isEmpty
        ? kCategoryScopes
        : widget.category!.scopes),
  };

  late String? _parentId = widget.category?.parentId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _icon.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesNotifierProvider).categories;
    final parents = all
        .where((c) => !c.isSubCategory && !c.isDeleted && c.id != widget.category?.id)
        .toList();

    return AlertDialog(
      title: Text(widget.category == null ? 'Add category' : 'Edit category'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _icon,
                      decoration: const InputDecoration(
                        labelText: 'Icon (emoji or image URL)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _sortOrder,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Order',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Modules',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const Text(
                'Where this category appears.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in kCategoryScopes)
                    FilterChip(
                      label: Text(kCategoryScopeLabels[s] ?? s),
                      selected: _scopes.contains(s),
                      onSelected: (v) => setState(() {
                        v ? _scopes.add(s) : _scopes.remove(s);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                value: _parentId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Parent (optional — makes this a subcategory)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('None (top level)'),
                  ),
                  for (final p in parents)
                    DropdownMenuItem<String?>(value: p.id, child: Text(p.name)),
                ],
                onChanged: (v) => setState(() => _parentId = v),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    if (_scopes.isEmpty) {
      setState(() => _error = 'Pick at least one module');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final err = await ref.read(categoriesNotifierProvider.notifier).save(
          id: widget.category?.id,
          name: name,
          description: _description.text.trim(),
          scopes: _scopes.toList(),
          icon: _icon.text.trim().isEmpty ? null : _icon.text.trim(),
          parentId: _parentId,
          sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
        );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context);
  }
}

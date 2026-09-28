import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/game_cosmetics_notifier.dart';
import '../../domain/game_cosmetic_model.dart';

/// Manage what is for sale on the games pages: boards, page backgrounds and
/// name-tag banners.
///
/// Same shape as the pins and badges screens — a list with an editor — because
/// this is the same job and the app already taught admins how it works.
class GameCosmeticsPage extends ConsumerStatefulWidget {
  const GameCosmeticsPage({super.key});

  @override
  ConsumerState<GameCosmeticsPage> createState() => _GameCosmeticsPageState();
}

class _GameCosmeticsPageState extends ConsumerState<GameCosmeticsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(gameCosmeticsNotifierProvider.notifier).fetch());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameCosmeticsNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New cosmetic'),
      ),
      body: state.isLoading && state.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.error != null && state.items.isEmpty
              ? Center(child: Text(state.error!))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Games Shop',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Boards, backgrounds and name-tag banners players buy '
                      'with Kudo Coins. Price 0 makes something free for '
                      'everyone.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 18),
                    for (final kind in const ['BOARD', 'BACKGROUND', 'BANNER'])
                      _KindSection(
                        kind: kind,
                        items:
                            state.items.where((i) => i.kind == kind).toList(),
                        onEdit: _openEditor,
                        onDelete: _confirmDelete,
                      ),
                  ],
                ),
    );
  }

  Future<void> _confirmDelete(GameCosmeticModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${item.name}?'),
        content: const Text(
          'It disappears from the shop. Anyone who already bought it keeps it '
          'and can still wear it.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    final error =
        await ref.read(gameCosmeticsNotifierProvider.notifier).remove(item.id);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _openEditor([GameCosmeticModel? existing]) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _Editor(existing: existing),
    );
  }
}

class _KindSection extends StatelessWidget {
  const _KindSection({
    required this.kind,
    required this.items,
    required this.onEdit,
    required this.onDelete,
  });

  final String kind;
  final List<GameCosmeticModel> items;
  final void Function(GameCosmeticModel) onEdit;
  final void Function(GameCosmeticModel) onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kind,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 1,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Text('Nothing here yet.',
                style: TextStyle(color: Colors.black38)),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final i in items)
                SizedBox(
                  width: 260,
                  child: _Row(item: i, onEdit: onEdit, onDelete: onDelete),
                ),
            ],
          ),
        const SizedBox(height: 22),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final GameCosmeticModel item;
  final void Function(GameCosmeticModel) onEdit;
  final void Function(GameCosmeticModel) onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: item.active ? const Color(0xFFE3E7EC) : Colors.orange),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _Swatch(item: item),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    item.price <= 0
                        ? 'Free for everyone'
                        : '${item.price.toStringAsFixed(0)} Kudo',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  Text(
                    item.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.black38),
                  ),
                  if (!item.active)
                    const Text('Hidden',
                        style: TextStyle(fontSize: 11, color: Colors.orange)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined, size: 18),
              onPressed: () => onEdit(item),
            ),
            IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: () => onDelete(item),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.item});

  final GameCosmeticModel item;

  Color? _hex(String raw) {
    var v = raw.trim().replaceFirst('#', '');
    if (v.length == 6) v = 'FF$v';
    final n = int.tryParse(v, radix: 16);
    return n == null ? null : Color(n);
  }

  @override
  Widget build(BuildContext context) {
    final colours = item.colors.map(_hex).whereType<Color>().toList();
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: colours.isEmpty ? const Color(0xFFEDEFF3) : null,
        gradient: colours.length >= 2 ? LinearGradient(colors: colours) : null,
        image: item.imageUrl == null
            ? null
            : DecorationImage(
                image: NetworkImage(item.imageUrl!), fit: BoxFit.cover),
      ),
      child: (item.imageUrl == null && colours.isEmpty)
          ? const Icon(Icons.palette_outlined, size: 18, color: Colors.black26)
          : null,
    );
  }
}

/// Create or edit one cosmetic.
class _Editor extends ConsumerStatefulWidget {
  const _Editor({this.existing});

  final GameCosmeticModel? existing;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _colors;
  late final TextEditingController _sortOrder;
  late String _kind;
  late bool _active;
  String? _imageUrl;
  bool _uploading = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _price = TextEditingController(text: (e?.price ?? 0).toStringAsFixed(0));
    _colors = TextEditingController(text: (e?.colors ?? const []).join(', '));
    _sortOrder = TextEditingController(text: (e?.sortOrder ?? 0).toString());
    _kind = e?.kind ?? 'BANNER';
    _active = e?.active ?? true;
    _imageUrl = e?.imageUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _colors.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = picked?.files.firstOrNull;
    if (file?.bytes == null) return;
    setState(() => _uploading = true);
    try {
      final url = await ref
          .read(gameCosmeticsNotifierProvider.notifier)
          .uploadImage(bytes: file!.bytes!, fileName: file.name);
      setState(() {
        _imageUrl = url;
        _uploading = false;
      });
    } catch (e) {
      setState(() {
        _uploading = false;
        _error = 'Upload failed.';
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref.read(gameCosmeticsNotifierProvider.notifier).save(
          id: widget.existing?.id,
          kind: _kind,
          name: _name.text.trim(),
          description: _description.text.trim(),
          price: double.tryParse(_price.text.trim()) ?? 0,
          imageUrl: _imageUrl,
          colors: _colors.text
              .split(',')
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
              .toList(),
          sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
          active: _active,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New cosmetic' : 'Edit cosmetic'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Kind'),
                items: const [
                  DropdownMenuItem(value: 'BOARD', child: Text('Board')),
                  DropdownMenuItem(
                      value: 'BACKGROUND', child: Text('Page background')),
                  DropdownMenuItem(
                      value: 'BANNER', child: Text('Name tag banner')),
                ],
                onChanged: (v) => setState(() => _kind = v ?? _kind),
              ),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Price in Kudo Coins',
                  helperText: '0 makes it free for everyone',
                ),
              ),
              TextField(
                controller: _colors,
                decoration: const InputDecoration(
                  labelText: 'Gradient colours',
                  helperText: 'Hex, comma separated — #B8860B, #F2D27A',
                ),
              ),
              TextField(
                controller: _sortOrder,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sort order'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_imageUrl != null)
                    Container(
                      width: 54,
                      height: 54,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                            image: NetworkImage(_imageUrl!), fit: BoxFit.cover),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _uploading ? null : _pickImage,
                    icon: _uploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload, size: 16),
                    label: Text(_imageUrl == null ? 'Upload art' : 'Replace'),
                  ),
                  if (_imageUrl != null)
                    TextButton(
                      onPressed: () => setState(() => _imageUrl = null),
                      child: const Text('Remove'),
                    ),
                ],
              ),
              const Text(
                'Uploaded art wins over the gradient. A background or banner '
                'needs one or the other, or players see nothing.',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: const Text('Visible in the shop'),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }
}

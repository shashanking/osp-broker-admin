import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/features/forums/application/forum_admin_notifier.dart';
import 'package:osp_broker_admin/features/forums/domain/forum_models.dart';

/// Create or edit a forum (Channel). allowedLevels empty = legacy rule.
class ChannelDialog extends ConsumerStatefulWidget {
  final Channel? channel;
  const ChannelDialog({super.key, this.channel});

  @override
  ConsumerState<ChannelDialog> createState() => _ChannelDialogState();
}

class _ChannelDialogState extends ConsumerState<ChannelDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.channel?.name);
  late final _desc = TextEditingController(text: widget.channel?.description);
  late final Set<int> _levels = {...?widget.channel?.allowedLevels};
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(forumAdminNotifierProvider.notifier).saveChannel(
            id: widget.channel?.id,
            name: _name.text.trim(),
            description: _desc.text.trim(),
            allowedLevels: _levels.toList()..sort(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to save forum: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = [...ref.watch(forumAdminNotifierProvider).membershipPlans]
      ..sort((a, b) => (a.level).compareTo(b.level));
    return AlertDialog(
      title: Text(widget.channel == null ? 'Add Forum' : 'Edit Forum'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: 'Name', border: OutlineInputBorder()),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true),
                ),
                const SizedBox(height: 16),
                Text('Allowed membership levels',
                    style: Theme.of(context).textTheme.titleSmall),
                const Text('None selected = legacy rule (level and above).',
                    style: TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final p in plans)
                      FilterChip(
                        label: Text('${p.name} (L${p.level})'),
                        selected: _levels.contains(p.level),
                        onSelected: (on) => setState(
                            () => on ? _levels.add(p.level) : _levels.remove(p.level)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL')),
        ElevatedButton(
            onPressed: _saving ? null : _save, child: const Text('SAVE')),
      ],
    );
  }
}

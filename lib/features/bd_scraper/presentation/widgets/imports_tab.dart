// Imports tab: upload a CSV/XLSX (GMB export or client sheet), watch each
// batch enrich live (5s polling while PROCESSING), resume stuck batches,
// download the column template.
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/core/utils/csv_export.dart';
import 'package:osp_broker_admin/features/bd_scraper/application/scraper_notifier.dart';
import 'package:osp_broker_admin/features/bd_scraper/domain/scraper_models.dart';

class ImportsTab extends ConsumerStatefulWidget {
  const ImportsTab({super.key});
  @override
  ConsumerState<ImportsTab> createState() => _ImportsTabState();
}

class _ImportsTabState extends ConsumerState<ImportsTab> {
  Future<void> _pickAndUpload() async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    if (file.bytes == null) return;
    try {
      final batch = await ref
          .read(scraperImportsProvider.notifier)
          .upload(bytes: file.bytes!, fileName: file.name);
      messenger.showSnackBar(SnackBar(
        content: Text('Import received — ${batch.queuedRows} companies queued for enrichment'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _downloadTemplate() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final csv = await ref.read(scraperImportsProvider.notifier).downloadTemplate();
      saveCsvString(fileName: 'bd-import-template.csv', csv: csv);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Template download failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scraperImportsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              FilledButton.icon(
                onPressed: state.uploading ? null : _pickAndUpload,
                icon: state.uploading
                    ? const SizedBox(
                        width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.upload_file),
                label: Text(state.uploading ? 'Uploading…' : 'Upload CSV / Excel'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _downloadTemplate,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Column template'),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'GMB scraper exports work as-is (title/emails/address columns are recognised). '
                  'Rows with a website get crawled for emails & company details.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.read(scraperImportsProvider.notifier).load(),
              ),
            ],
          ),
        ),
        if (state.loading && state.batches.isEmpty)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (state.error != null && state.batches.isEmpty)
          Expanded(
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(state.error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.read(scraperImportsProvider.notifier).load(),
                  child: const Text('Retry'),
                ),
              ]),
            ),
          )
        else if (state.batches.isEmpty)
          const Expanded(
            child: Center(child: Text('No imports yet. Upload a CSV to enrich companies in bulk.')),
          )
        else
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(scraperImportsProvider.notifier).load(),
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: state.batches.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _ImportCard(
                  batch: state.batches[i],
                  progress: state.progress[state.batches[i].id],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ImportCard extends ConsumerWidget {
  final ScrapeImportBatch batch;
  final ImportProgress? progress;
  const _ImportCard({required this.batch, this.progress});

  Color _statusColor() {
    switch (batch.status) {
      case ScrapeImportStatus.completed:
        return Colors.green;
      case ScrapeImportStatus.failed:
        return Colors.red;
      case ScrapeImportStatus.processing:
        return Colors.blue;
      case ScrapeImportStatus.pending:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final active = batch.status == ScrapeImportStatus.processing ||
        batch.status == ScrapeImportStatus.pending;
    final done = p != null ? p.jobsCompleted + p.jobsFailed : 0;
    final emailPct = p != null && p.recordsSaved > 0
        ? ((p.recordsWithEmail / p.recordsSaved) * 100).round()
        : null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.table_view, size: 20, color: Colors.black54),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    batch.fileName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (active)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Tooltip(
                      message: 'Use if progress is stuck (e.g. after a server restart)',
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            final n = await ref
                                .read(scraperImportsProvider.notifier)
                                .resume(batch.id);
                            messenger.showSnackBar(SnackBar(
                              content: Text(n > 0
                                  ? 'Resumed $n unfinished jobs'
                                  : 'Nothing to resume — batch marked completed'),
                            ));
                          } catch (e) {
                            messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                        icon: const Icon(Icons.restart_alt, size: 16),
                        label: const Text('Resume'),
                      ),
                    ),
                  ),
                Chip(
                  label: Text(batch.status.name.toUpperCase()),
                  backgroundColor: _statusColor().withOpacity(0.12),
                  labelStyle: TextStyle(color: _statusColor()),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _stat('Rows', '${batch.totalRows}'),
                _stat('Queued', '${batch.queuedRows}'),
                _stat('Duplicates', '${batch.duplicateRows}'),
                _stat('Invalid', '${batch.invalidRows}'),
                if (p != null) _stat('Enriched', '$done / ${p.jobsTotal}'),
                if (p != null) _stat('Saved', '${p.recordsSaved}'),
                if (emailPct != null)
                  _stat('With email', '${p!.recordsWithEmail} ($emailPct%)'),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: batch.status == ScrapeImportStatus.completed ? 1.0 : (p?.fraction ?? 0),
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
              ),
            ),
            if (batch.error != null) ...[
              const SizedBox(height: 8),
              Text(batch.error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ],
            if (batch.errorReport.isNotEmpty) ...[
              const SizedBox(height: 4),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
                  title: Text(
                    '${batch.errorReport.length} skipped rows',
                    style: const TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                  children: batch.errorReport
                      .take(15)
                      .map((e) => Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              e.row > 0
                                  ? 'Row ${e.row}${e.companyName != null ? " (${e.companyName})" : ""}: ${e.reason}'
                                  : e.reason,
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Uploaded ${_relative(batch.createdAt)}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }
}

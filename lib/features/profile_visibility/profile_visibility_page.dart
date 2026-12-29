import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osp_broker_admin/core/infrastructure/base_api_service.dart';

// Field keys must match what the API strips (SiteContent "profileVisibility").
// Missing key = visible. `financials` is owner/admin/rep-only server-side, so omitted.
const _individualFields = {
  'headLine': 'Headline',
  'location': 'Location',
  'about': 'About',
  'skills': 'Skills',
  'education': 'Education',
  'experience': 'Experience',
  'phone': 'Phone',
  'socialLinks': 'Social links',
  'userBadges': 'Badges',
  'userMembership': 'Membership',
};
const _companyFields = {
  'slogan': 'Slogan',
  'mission': 'Mission',
  'industry': 'Industry',
  'companyType': 'Company type',
  'foundedYear': 'Founded year',
  'history': 'History',
  'hqLocation': 'HQ location',
  'servingAreas': 'Serving areas',
  'products': 'Products',
  'services': 'Services',
  'keyPeople': 'Key people',
  'ownership': 'Ownership',
  'lastYearRevenue': 'Last year revenue',
  'employeeCount': 'Employee count',
  'acquisitions': 'Acquisitions',
  'strategicPartners': 'Strategic partners',
  'websiteLinks': 'Website links',
  'businessEmail': 'Business email',
  'representative': 'Representatives',
  'orgContacts': 'Org contacts',
  'licensesCertifications': 'Licenses & certifications',
  'businessReferences': 'References',
  'insurance': 'Insurance',
  'equipment': 'Equipment',
  'teamSizes': 'Team sizes',
};

class ProfileVisibilityPage extends ConsumerStatefulWidget {
  const ProfileVisibilityPage({super.key});

  @override
  ConsumerState<ProfileVisibilityPage> createState() =>
      _ProfileVisibilityPageState();
}

class _ProfileVisibilityPageState extends ConsumerState<ProfileVisibilityPage> {
  static const _endpoint = '/site-content/profileVisibility';
  // true = hidden, keyed by kind then field
  final Map<String, Set<String>> _hidden = {'individual': {}, 'company': {}};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res =
          await ref.read(baseApiServiceProvider).get(_endpoint, requireAuth: false);
      var data = res.data is Map ? res.data['data'] : null;
      if (data is Map && data['value'] is Map) data = data['value'];
      if (data is Map) {
        for (final kind in _hidden.keys) {
          final m = data[kind];
          if (m is Map) {
            _hidden[kind] = {
              for (final e in m.entries)
                if (e.value == false) e.key.toString()
            };
          }
        }
      }
    } catch (_) {
      // No row yet (404) = everything visible.
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(baseApiServiceProvider).put(_endpoint, requireAuth: true, data: {
        'value': {
          for (final k in _hidden.keys) k: {for (final f in _hidden[k]!) f: false}
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile visibility saved')));
      }
    } catch (e) {
      _error = 'Failed to save: $e';
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _section(String kind, String title, Map<String, String> fields) {
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const Text('On = shown to other users. Owners and admins always see everything.',
                style: TextStyle(fontSize: 12)),
            for (final f in fields.entries)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(f.value),
                value: !_hidden[kind]!.contains(f.key),
                onChanged: (show) => setState(
                    () => show ? _hidden[kind]!.remove(f.key) : _hidden[kind]!.add(f.key)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(children: [
          Expanded(
              child: Text('Profile Visibility',
                  style: Theme.of(context).textTheme.headlineSmall)),
          ElevatedButton(
              onPressed: _saving ? null : _save, child: const Text('SAVE')),
        ]),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 16),
        _section('individual', 'Individual profile fields', _individualFields),
        _section('company', 'Company profile fields', _companyFields),
      ],
    );
  }
}

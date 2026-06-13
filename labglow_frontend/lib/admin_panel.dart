import 'package:flutter/material.dart';
import 'api_service.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();

  List<dynamic> _requests = [];
  List<dynamic> _labs = [];
  Map<int, List<dynamic>> _assets = {}; // labId → assets
  bool _loading = true;

  late final TabController _tabCtrl;

  static const _accent = Color(0xFF00E5CC);
  static const _surface = Color(0xFF1A1A2E);
  static const _card = Color(0xFF16213E);
  static const _border = Color(0xFF2A2A42);

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _refresh();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final reqs = await _api.getAdminBookings();
      final labs = await _api.getLabs();

      // Load assets for every lab
      final Map<int, List<dynamic>> assetsMap = {};
      for (final lab in labs) {
        final id = lab['id'] as int;
        assetsMap[id] = await _api.getAssets(id);
      }

      if (!mounted) return;
      setState(() {
        _requests = reqs;
        _labs = labs;
        _assets = assetsMap;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Failed to load data: $e', error: true);
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFFFF6B6B) : _accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ─────────────────────────── LAB DIALOG ───────────────────────────

  void _showLabDialog({Map<String, dynamic>? lab}) {
    final nameCtrl = TextEditingController(text: lab?['lab_name'] ?? '');
    final locCtrl = TextEditingController(text: lab?['location'] ?? '');
    final isEdit = lab != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          left: 20, right: 20, top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(isEdit ? 'Edit Lab' : 'Add Lab',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            const SizedBox(height: 16),
            _field(nameCtrl, 'Lab Name', Icons.science_outlined),
            const SizedBox(height: 12),
            _field(locCtrl, 'Location', Icons.location_on_outlined),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    locCtrl.text.trim().isEmpty) {
                  _snack('All fields are required', error: true);
                  return;
                }
                try {
                  if (isEdit) {
                    await _api.updateLab(
                        lab['id'], nameCtrl.text.trim(), locCtrl.text.trim());
                    _snack('Lab updated');
                  } else {
                    await _api.addLab(
                        nameCtrl.text.trim(), locCtrl.text.trim());
                    _snack('Lab added');
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  _refresh();
                } catch (e) {
                  _snack(e.toString().replaceFirst('Exception: ', ''),
                      error: true);
                }
              },
              child: Text(isEdit ? 'Update Lab' : 'Add Lab'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────── ASSET DIALOG ───────────────────────────

  void _showAssetDialog(int labId, {Map<String, dynamic>? asset}) {
    final nameCtrl =
    TextEditingController(text: asset?['name'] ?? '');
    final typeCtrl =
    TextEditingController(text: asset?['item_type'] ?? '');
    final tagCtrl =
    TextEditingController(text: asset?['asset_tag'] ?? '');
    int clearance = asset?['required_clearance'] ?? 1;
    String status = asset?['status'] ?? 'Available';
    final isEdit = asset != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            left: 20, right: 20, top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isEdit ? 'Edit Equipment' : 'Add Equipment',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              const SizedBox(height: 16),

              // Tag only shown when adding
              if (!isEdit) ...[
                _field(tagCtrl, 'Asset Tag (unique)', Icons.tag),
                const SizedBox(height: 12),
              ],

              _field(nameCtrl, 'Equipment Name', Icons.inventory_2_outlined),
              const SizedBox(height: 12),
              _field(typeCtrl, 'Type (e.g. Microscope)',
                  Icons.category_outlined),
              const SizedBox(height: 16),

              // Clearance level picker
              const Text('Required Clearance Level',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Row(
                children: [1, 2, 3, 4].map((lvl) {
                  final labels = {
                    1: 'Student',
                    2: 'Teacher',
                    3: 'Faculty',
                    4: 'Admin'
                  };
                  final selected = clearance == lvl;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setS(() => clearance = lvl),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? _accent.withOpacity(0.15)
                              : _card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: selected ? _accent : _border),
                        ),
                        child: Column(children: [
                          Text('$lvl',
                              style: TextStyle(
                                  color: selected ? _accent : Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          Text(labels[lvl]!,
                              style: TextStyle(
                                  color: selected
                                      ? _accent.withOpacity(0.8)
                                      : Colors.white38,
                                  fontSize: 9)),
                        ]),
                      ),
                    ),
                  );
                }).toList(),
              ),

              // Status picker (edit only)
              if (isEdit) ...[
                const SizedBox(height: 16),
                const Text('Status',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: ['Available', 'Reserved', 'Maintenance']
                      .map((s) {
                    final selected = status == s;
                    final color = s == 'Available'
                        ? Colors.green
                        : s == 'Reserved'
                        ? Colors.orange
                        : Colors.red;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setS(() => status = s),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withOpacity(0.15)
                                : _card,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: selected ? color : _border),
                          ),
                          child: Text(s,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: selected ? color : Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty ||
                      typeCtrl.text.trim().isEmpty ||
                      (!isEdit && tagCtrl.text.trim().isEmpty)) {
                    _snack('All fields are required', error: true);
                    return;
                  }
                  try {
                    if (isEdit) {
                      await _api.updateAsset(
                        asset['id'],
                        nameCtrl.text.trim(),
                        typeCtrl.text.trim(),
                        clearance,
                        status,
                      );
                      _snack('Equipment updated');
                    } else {
                      await _api.addAsset(
                        labId,
                        tagCtrl.text.trim(),
                        nameCtrl.text.trim(),
                        typeCtrl.text.trim(),
                        clearance,
                      );
                      _snack('Equipment added');
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    _refresh();
                  } catch (e) {
                    _snack(
                        e.toString().replaceFirst('Exception: ', ''),
                        error: true);
                  }
                },
                child: Text(isEdit ? 'Update Equipment' : 'Add Equipment'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────── DELETE CONFIRM ───────────────────────────

  Future<bool> _confirmDelete(String what) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        title: Text('Delete $what?',
            style: const TextStyle(color: Colors.white)),
        content: Text('This action cannot be undone.',
            style: TextStyle(color: Colors.white.withOpacity(0.6))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Color(0xFFFF6B6B)))),
        ],
      ),
    ) ??
        false;
  }

  // ─────────────────────────── APPROVAL ───────────────────────────

  Future<void> _approve(int id, String action) async {
    try {
      await _api.processApproval(id, action, 'Admin decision');
      _snack('Reservation $action');
      _refresh();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  // ─────────────────────────── BUILD ───────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: _surface,
        title: const Text('Admin Panel',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: _accent,
          labelColor: _accent,
          unselectedLabelColor: Colors.white38,
          tabs: const [
            Tab(text: 'Labs & Equipment'),
            Tab(text: 'Booking Requests'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : TabBarView(
        controller: _tabCtrl,
        children: [_buildLabsTab(), _buildRequestsTab()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _accent,
        foregroundColor: Colors.black,
        onPressed: () => _showLabDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Lab', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  // ─────────────────────────── LABS TAB ───────────────────────────

  Widget _buildLabsTab() {
    if (_labs.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.science_outlined, size: 64, color: Colors.white12),
          SizedBox(height: 16),
          Text('No labs yet. Tap + to add one.',
              style: TextStyle(color: Colors.white38)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _labs.length,
        itemBuilder: (_, i) {
          final lab = _labs[i] as Map<String, dynamic>;
          final labId = lab['id'] as int;
          final labAssets = _assets[labId] ?? [];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: ExpansionTile(
              tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: Text(lab['lab_name'] ?? '',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15)),
              subtitle: Text(lab['location'] ?? '',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 13)),
              leading: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.science_outlined,
                    color: _accent, size: 20),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Edit lab
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        color: Colors.white38, size: 20),
                    tooltip: 'Edit lab',
                    onPressed: () => _showLabDialog(lab: lab),
                  ),
                  // Delete lab
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Color(0xFFFF6B6B), size: 20),
                    tooltip: 'Delete lab',
                    onPressed: () async {
                      if (await _confirmDelete('lab "${lab['lab_name']}"')) {
                        try {
                          await _api.deleteLab(labId);
                          _snack('Lab deleted');
                          _refresh();
                        } catch (e) {
                          _snack(
                              e
                                  .toString()
                                  .replaceFirst('Exception: ', ''),
                              error: true);
                        }
                      }
                    },
                  ),
                  const Icon(Icons.expand_more,
                      color: Colors.white38, size: 20),
                ],
              ),
              children: [
                // Assets list
                ...labAssets.map((asset) => _buildAssetTile(asset, labId)),

                // Add equipment button
                ListTile(
                  onTap: () => _showAssetDialog(labId),
                  leading: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: _accent.withOpacity(0.3),
                          style: BorderStyle.solid),
                    ),
                    child: const Icon(Icons.add,
                        color: _accent, size: 18),
                  ),
                  title: const Text('Add Equipment',
                      style: TextStyle(color: _accent, fontSize: 14)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAssetTile(Map<String, dynamic> asset, int labId) {
    final status = asset['status'] as String? ?? 'Available';
    final statusColor = status == 'Available'
        ? Colors.green
        : status == 'Reserved'
        ? Colors.orange
        : Colors.red;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asset['name'] ?? '',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                    '${asset['item_type'] ?? ''} · Tag: ${asset['asset_tag'] ?? ''}',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 4),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(status,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                        'Level ${asset['required_clearance'] ?? 1}',
                        style: const TextStyle(
                            color: _accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
              ],
            ),
          ),
          // Edit asset
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                color: Colors.white38, size: 18),
            onPressed: () => _showAssetDialog(labId, asset: asset),
          ),
          // Delete asset
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Color(0xFFFF6B6B), size: 18),
            onPressed: () async {
              if (await _confirmDelete('equipment "${asset['name']}"')) {
                try {
                  await _api.deleteAsset(asset['id'] as int);
                  _snack('Equipment deleted');
                  _refresh();
                } catch (e) {
                  _snack(
                      e.toString().replaceFirst('Exception: ', ''),
                      error: true);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── REQUESTS TAB ───────────────────────────

  Widget _buildRequestsTab() {
    if (_requests.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.inbox_outlined, size: 64, color: Colors.white12),
          const SizedBox(height: 16),
          const Text('No booking requests yet.',
              style: TextStyle(color: Colors.white38)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _requests.length,
        itemBuilder: (_, i) {
          final r = _requests[i] as Map<String, dynamic>;
          final status = r['status'] as String? ?? '';
          final isPending = status == 'Pending_Approval';

          final statusColor = status == 'Approved'
              ? Colors.green
              : status == 'Rejected'
              ? const Color(0xFFFF6B6B)
              : Colors.orange;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(r['asset_name'] ?? '',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                        status == 'Pending_Approval'
                            ? 'Pending'
                            : status,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 6),
                _infoRow(Icons.person_outline,
                    '${r['user_name'] ?? ''} (${r['user_role'] ?? ''})'),
                _infoRow(Icons.science_outlined,
                    '${r['lab_name'] ?? ''} · ${r['item_type'] ?? ''}'),
                _infoRow(Icons.calendar_today_outlined,
                    r['reservation_date']?.toString().split('T')[0] ?? ''),
                _infoRow(Icons.access_time_outlined,
                    '${r['start_time'] ?? ''} – ${r['end_time'] ?? ''}'),

                if (isPending) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _approve(r['id'] as int, 'Rejected'),
                        icon: const Icon(Icons.close,
                            size: 16, color: Color(0xFFFF6B6B)),
                        label: const Text('Reject',
                            style: TextStyle(color: Color(0xFFFF6B6B))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFFF6B6B)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _approve(r['id'] as int, 'Approved'),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  ]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(children: [
        Icon(icon, size: 13, color: Colors.white38),
        const SizedBox(width: 6),
        Text(text,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ]),
    );
  }

  Widget _field(
      TextEditingController ctrl, String label, IconData icon) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, size: 18, color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF0F0F1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2A2A42)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2A2A42)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
          const BorderSide(color: Color(0xFF00E5CC), width: 1.5),
        ),
      ),
    );
  }
}
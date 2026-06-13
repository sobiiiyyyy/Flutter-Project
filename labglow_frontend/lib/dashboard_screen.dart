import 'package:flutter/material.dart';
import 'api_service.dart';
import 'login_screen.dart';
import 'admin_panel.dart';

class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const DashboardScreen({super.key, required this.userData});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();

  List<dynamic> _labs = [];
  Map<int, List<dynamic>> _assets = {}; // labId → assets
  List<dynamic> _myBookings = [];
  bool _loading = true;

  static const _accent = Color(0xFF00E5CC);
  static const _surface = Color(0xFF1A1A2E);
  static const _card = Color(0xFF16213E);
  static const _border = Color(0xFF2A2A42);

  bool get _isAdmin {
    final lvl = widget.userData['clearance_level'];
    return lvl == 4 || lvl == '4' || widget.userData['role'] == 'Admin';
  }

  int get _clearance {
    final lvl = widget.userData['clearance_level'];
    if (lvl is int) return lvl;
    return int.tryParse(lvl.toString()) ?? 1;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final labs = await _api.getLabs();
      final bookings = await _api.getUserBookings();

      // Load assets for every lab so customer can browse and book
      final Map<int, List<dynamic>> assetsMap = {};
      for (final lab in labs) {
        final id = lab['id'] as int;
        assetsMap[id] = await _api.getAssets(id);
      }

      if (!mounted) return;
      setState(() {
        _labs = labs;
        _assets = assetsMap;
        _myBookings = bookings;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _logout() async {
    await _api.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFFFF6B6B) : _accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ─────────────────────────── BOOKING DIALOG ───────────────────────────

  void _showBookingDialog(Map<String, dynamic> asset) {
    final requiredClearance = asset['required_clearance'] as int? ?? 1;

    // Clearance check before opening dialog
    if (_clearance < requiredClearance) {
      _snack(
          'You need clearance Level $requiredClearance to book this equipment. Your level: $_clearance',
          error: true);
      return;
    }

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 10, minute: 0);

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
              // Header
              Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.calendar_today_outlined,
                      color: _accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(asset['name'] ?? '',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        Text(asset['item_type'] ?? '',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 12)),
                      ]),
                ),
              ]),
              const SizedBox(height: 20),

              // Date picker row
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate:
                    DateTime.now().add(const Duration(days: 90)),
                    builder: (c, child) => Theme(
                      data: Theme.of(c).copyWith(
                        colorScheme: const ColorScheme.dark(
                            primary: _accent,
                            surface: Color(0xFF1A1A2E)),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) setS(() => selectedDate = picked);
                },
                child: _pickerTile(
                  Icons.calendar_today_outlined,
                  'Date',
                  '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                ),
              ),
              const SizedBox(height: 10),

              // Start time
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: startTime,
                    builder: (c, child) => Theme(
                      data: Theme.of(c).copyWith(
                        colorScheme: const ColorScheme.dark(
                            primary: _accent,
                            surface: Color(0xFF1A1A2E)),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) setS(() => startTime = picked);
                },
                child: _pickerTile(
                  Icons.access_time_outlined,
                  'Start Time',
                  startTime.format(ctx),
                ),
              ),
              const SizedBox(height: 10),

              // End time
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: endTime,
                    builder: (c, child) => Theme(
                      data: Theme.of(c).copyWith(
                        colorScheme: const ColorScheme.dark(
                            primary: _accent,
                            surface: Color(0xFF1A1A2E)),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) setS(() => endTime = picked);
                },
                child: _pickerTile(
                  Icons.access_time_filled_outlined,
                  'End Time',
                  endTime.format(ctx),
                ),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: () async {
                  // Validate times
                  final startMinutes =
                      startTime.hour * 60 + startTime.minute;
                  final endMinutes =
                      endTime.hour * 60 + endTime.minute;
                  if (endMinutes <= startMinutes) {
                    _snack('End time must be after start time',
                        error: true);
                    return;
                  }

                  final dateStr =
                      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
                  final startStr =
                      '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}:00';
                  final endStr =
                      '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}:00';

                  try {
                    await _api.requestBooking(
                        asset['id'] as int, dateStr, startStr, endStr);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack(
                        'Booking request submitted! Awaiting admin approval.');
                    _loadData();
                  } catch (e) {
                    _snack(
                        e.toString().replaceFirst('Exception: ', ''),
                        error: true);
                  }
                },
                child: const Text('Submit Booking Request'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: Colors.white38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style:
                const TextStyle(color: Colors.white38, fontSize: 11)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15)),
          ]),
        ),
        const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
      ]),
    );
  }

  // ─────────────────────────── SCAFFOLD ───────────────────────────

  @override
  Widget build(BuildContext context) {
    final name = widget.userData['name'] as String? ?? 'User';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F1A),
        appBar: AppBar(
          backgroundColor: _surface,
          title: const Text('LabGlow',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
          leading: Padding(
            padding: const EdgeInsets.all(10),
            child: CircleAvatar(
              backgroundColor: _accent.withOpacity(0.12),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                style: const TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
            ),
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'Admin Panel',
                icon: const Icon(Icons.shield_outlined, color: _accent),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminPanel()),
                ).then((_) => _loadData()),
              ),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded, color: Colors.white54),
              onPressed: _logout,
            ),
          ],
          bottom: const TabBar(
            indicatorColor: _accent,
            labelColor: _accent,
            unselectedLabelColor: Colors.white38,
            tabs: [
              Tab(text: 'Browse Labs'),
              Tab(text: 'My Bookings'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
            child: CircularProgressIndicator(color: _accent))
            : TabBarView(children: [
          _buildLabsTab(),
          _buildBookingsTab(),
        ]),
      ),
    );
  }

  // ─────────────────────────── LABS TAB ───────────────────────────

  Widget _buildLabsTab() {
    if (_labs.isEmpty) {
      return const Center(
          child: Text('No labs available.',
              style: TextStyle(color: Colors.white38)));
    }

    return RefreshIndicator(
      onRefresh: _loadData,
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
              tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 4),
              leading: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.science_outlined,
                    color: _accent, size: 20),
              ),
              title: Text(lab['lab_name'] ?? '',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15)),
              subtitle: Text(lab['location'] ?? '',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 12)),
              children: labAssets.isEmpty
                  ? [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No equipment in this lab.',
                      style:
                      TextStyle(color: Colors.white38)),
                )
              ]
                  : labAssets
                  .map((a) => _buildEquipmentTile(
                  a as Map<String, dynamic>))
                  .toList(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEquipmentTile(Map<String, dynamic> asset) {
    final status = asset['status'] as String? ?? 'Available';
    final requiredClearance =
        asset['required_clearance'] as int? ?? 1;
    final isAvailable = status == 'Available';
    final hasAccess = _clearance >= requiredClearance;

    final statusColor = isAvailable
        ? Colors.green
        : status == 'Reserved'
        ? Colors.orange
        : Colors.red;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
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
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 3),
                Text(asset['item_type'] ?? '',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 6),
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
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: hasAccess
                          ? _accent.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('Level $requiredClearance',
                        style: TextStyle(
                            color: hasAccess ? _accent : Colors.red,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
              ],
            ),
          ),
          if (isAvailable && hasAccess)
            ElevatedButton(
              onPressed: () => _showBookingDialog(asset),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Book',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13)),
            )
          else if (!hasAccess)
            const Icon(Icons.lock_outline,
                color: Colors.red, size: 20)
          else
            Text(status,
                style: const TextStyle(
                    color: Colors.white38, fontSize: 12)),
        ],
      ),
    );
  }

  // ─────────────────────────── BOOKINGS TAB ───────────────────────────

  Widget _buildBookingsTab() {
    if (_myBookings.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.history_outlined,
              size: 64, color: Colors.white12),
          const SizedBox(height: 16),
          const Text('No bookings yet.',
              style: TextStyle(color: Colors.white38)),
          const SizedBox(height: 6),
          const Text(
              'Browse the Labs tab to book equipment.',
              style: TextStyle(color: Colors.white24, fontSize: 13)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _myBookings.length,
        itemBuilder: (_, i) {
          final b = _myBookings[i] as Map<String, dynamic>;
          final status = b['status'] as String? ?? '';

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
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    status == 'Approved'
                        ? Icons.check_circle_outline
                        : status == 'Rejected'
                        ? Icons.cancel_outlined
                        : Icons.hourglass_empty_outlined,
                    color: statusColor, size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b['asset_name'] ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(
                          '${b['lab_name'] ?? ''} · ${b['item_type'] ?? ''}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                          '${b['reservation_date']?.toString().split('T')[0] ?? ''}  ${b['start_time'] ?? ''} – ${b['end_time'] ?? ''}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      if ((b['admin_notes'] as String?)?.isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 4),
                        Text('Note: ${b['admin_notes']}',
                            style: TextStyle(
                                color: statusColor.withOpacity(0.8),
                                fontSize: 11,
                                fontStyle: FontStyle.italic)),
                      ]
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                      status == 'Pending_Approval' ? 'Pending' : status,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
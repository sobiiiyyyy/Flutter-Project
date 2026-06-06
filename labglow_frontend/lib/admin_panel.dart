import 'package:flutter/material.dart';
import 'api_service.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({Key? key}) : super(key: key);
  @override
  _AdminPanelState createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  final _api = ApiService();
  List<dynamic> _requests = [];
  List<dynamic> _labs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _refreshData(); }

  void _refreshData() async {
    setState(() => _loading = true);
    final reqs = await _api.getAdminBookings();
    final labsData = await _api.getLabs();
    setState(() {
      _requests = reqs ?? [];
      _labs = labsData ?? [];
      _loading = false;
    });
  }

  void _showLabDialog({Map<String, dynamic>? lab}) {
    final nameCtrl = TextEditingController(text: lab != null ? lab['lab_name'] : "");
    final locCtrl = TextEditingController(text: lab != null ? lab['location'] : "");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lab == null ? "Initialize New Lab Space" : "Modify Lab Parameters"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Lab Name ID Code")),
            TextField(controller: locCtrl, decoration: const InputDecoration(labelText: "Campus Geographic Room")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Drop")),
          ElevatedButton(
            onPressed: () async {
              bool ok = lab == null ? await _api.addLab(nameCtrl.text, locCtrl.text) : await _api.updateLab(lab['id'], nameCtrl.text, locCtrl.text);
              if (ok) { Navigator.pop(context); _refreshData(); }
            },
            child: const Text("Commit Changes"),
          )
        ],
      ),
    );
  }

  void _showAssetDialog(int labId, {Map<String, dynamic>? asset}) {
    final nameCtrl = TextEditingController(text: asset != null ? asset['name'] : "");
    final typeCtrl = TextEditingController(text: asset != null ? asset['item_type'] : "");
    final tagCtrl = TextEditingController(text: asset != null ? asset['asset_tag'] : "");
    int selectClear = asset != null ? asset['required_clearance'] : 1;
    String selectStatus = asset != null ? asset['status'] : "Available";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(asset == null ? "Register Core Asset" : "Modify Inventory Signature"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (asset == null) TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: "Unique Serial Asset Tag")),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "System Identification Name")),
                TextField(controller: typeCtrl, decoration: const InputDecoration(labelText: "Equipment Cluster Category")),
                DropdownButtonFormField<int>(
                  value: selectClear,
                  decoration: const InputDecoration(labelText: "Required Clearance Threshold"),
                  items: [1, 2, 3, 4].map((l) => DropdownMenuItem(value: l, child: Text("Level $l"))).toList(),
                  onChanged: (v) => setDialogState(() => selectClear = v!),
                ),
                DropdownButtonFormField<String>(
                  value: selectStatus,
                  decoration: const InputDecoration(labelText: "Operational Lifecycle Status"),
                  items: ['Available', 'Reserved', 'Maintenance'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setDialogState(() => selectStatus = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
            ElevatedButton(
              onPressed: () async {
                bool ok = asset == null ? await _api.addAsset(labId, tagCtrl.text, nameCtrl.text, typeCtrl.text, selectClear) : await _api.updateAsset(asset['id'], nameCtrl.text, typeCtrl.text, selectClear, selectStatus);
                if (ok) { Navigator.pop(context); Navigator.pop(context); _refreshData(); }
              },
              child: const Text("Save Metrics"),
            )
          ],
        ),
      ),
    );
  }

  void _manageLabAssets(int labId, String labName) async {
    final assets = await _api.getAssets(labId) ?? [];
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24), height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(labName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.add_circle, color: Colors.green, size: 28), onPressed: () => _showAssetDialog(labId)),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: assets.length,
                itemBuilder: (context, i) {
                  final a = assets[i];
                  return ListTile(
                    title: Text(a['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("Lvl ${a['required_clearance']} | ${a['status']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showAssetDialog(labId, asset: a)),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async { if (await _api.deleteAsset(a['id'])) { Navigator.pop(context); _refreshData(); } }),
                      ],
                    ),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        appBar: AppBar(
          title: const Text("Master Systems Administration Panel", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          backgroundColor: const Color(0xFF111827), foregroundColor: Colors.white,
          bottom: const TabBar(indicatorColor: Colors.white, labelColor: Colors.white, tabs: [Tab(text: "Approval Pipeline"), Tab(text: "Infrastructure CRUD Modules")]),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(children: [_buildRequestsTab(), _buildLabsCrudTab()]),
      ),
    );
  }

  Widget _buildRequestsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16), itemCount: _requests.length,
      itemBuilder: (context, idx) {
        final r = _requests[idx];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(r['asset_name'], style: const TextStyle(fontWeight: FontWeight.bold)), _buildBadge(r['status'])]),
              Text("User Profile ID: ${r['user_name']} (${r['user_email']})"),
              Text("Target Hub: ${r['lab_name']} — ${r['location']}"),
              Text("Time Block: ${r['reservation_date'].substring(0, 10)} @ ${r['start_time']} - ${r['end_time']}"),
              if (r['status'] == 'Pending_Approval') ...[
                const SizedBox(height: 12),
                Row(children: [
                  ElevatedButton(onPressed: () => _updateBooking(r['id'], 'Approved'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green), child: const Text("Approve")),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: () => _updateBooking(r['id'], 'Rejected'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text("Reject")),
                ])
              ]
            ]),
          ),
        );
      },
    );
  }

  Widget _buildLabsCrudTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _showLabDialog(), backgroundColor: const Color(0xFF111827), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Lab Module", style: TextStyle(color: Colors.white))),
      body: ListView.builder(
        padding: const EdgeInsets.all(16), itemCount: _labs.length,
        itemBuilder: (context, i) {
          final lab = _labs[i];
          return Card(
            child: ListTile(
              title: Text(lab['lab_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(lab['location']),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.settings, color: Colors.indigo), onPressed: () => _manageLabAssets(lab['id'], lab['lab_name'])),
                IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showLabDialog(lab: lab)),
                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async { if (await _api.deleteLab(lab['id'])) _refreshData(); }),
              ]),
            ),
          );
        },
      ),
    );
  }

  void _updateBooking(int id, String status) async { if (await _api.updateStatus(id, status, "Admin Action Confirmed")) _refreshData(); }
  Widget _buildBadge(String s) { return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: (s == 'Approved' ? Colors.green : (s == 'Rejected' ? Colors.red : Colors.orange)).withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(s, style: TextStyle(color: s == 'Approved' ? Colors.green : (s == 'Rejected' ? Colors.red : Colors.orange), fontWeight: FontWeight.bold, fontSize: 11))); }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login_screen.dart';
import 'session_manager.dart';

class AdminScreen extends StatefulWidget {
  final String userName;
  const AdminScreen({super.key, required this.userName});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<dynamic> topBorrowers = [];
  List<dynamic> topItems = [];
  List<dynamic> loanHistory = [];
  List<dynamic> attendants = [];
  List<dynamic> equipmentDirectory = [];

  bool isLoading = true;
  String? errorMessage;
  String selectedStatusFilter = 'ALL';

  static const String _analyticsUrl =
      'https://lab-backend-production-ae722767.up.railway.app/adminanalytics.php';
  static const String _equipmentUrl =
      'https://lab-backend-production-ae722767.up.railway.app/getequipment.php';

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  Future<void> _fetchAdminData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(Uri.parse(_analyticsUrl));
      if (response.statusCode != 200) {
        if (!mounted) return;
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
          isLoading = false;
        });
        return;
      }

      final data = jsonDecode(response.body);
      if (data['status'] != 'success') {
        if (!mounted) return;
        setState(() {
          errorMessage = data['message'] ?? 'Failed to load analytics';
          isLoading = false;
        });
        return;
      }

      final parsedBorrowers = (data['top_borrowers'] as List?) ?? [];
      final parsedItems = (data['top_items'] as List?) ?? [];
      final parsedLoans = (data['loan_history'] as List?) ?? [];
      var parsedAttendants = (data['attendants'] as List?) ?? [];
      var parsedEquipment = (data['equipment'] as List?) ?? [];

      // Fallback if adminanalytics.php doesn't return equipment list yet
      if (parsedEquipment.isEmpty) {
        try {
          final eqRes = await http.get(Uri.parse(_equipmentUrl));
          if (eqRes.statusCode == 200) {
            final eqData = jsonDecode(eqRes.body);
            if (eqData is List) {
              parsedEquipment = eqData;
            } else if (eqData is Map && eqData['equipment'] is List) {
              parsedEquipment = eqData['equipment'];
            } else if (eqData is Map && eqData['items'] is List) {
              parsedEquipment = eqData['items'];
            }
          }
        } catch (_) {
          // Keep empty fallback safely
        }
      }

      // Fallback attendant entry if backend doesn't return attendants directory
      if (parsedAttendants.isEmpty) {
        parsedAttendants = [
          {
            'full_name': 'attendant',
            'email': 'attendant@lab.com',
            'role': 'attendant',
          }
        ];
      }

      if (!mounted) return;
      setState(() {
        topBorrowers = parsedBorrowers;
        topItems = parsedItems;
        loanHistory = parsedLoans;
        attendants = parsedAttendants;
        equipmentDirectory = parsedEquipment;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Connection error: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    await SessionManager.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  Widget _buildBarChart(
      String title, List<dynamic> items, String labelKey, Color barColor) {
    if (items.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('$title: No data yet'),
        ),
      );
    }

    int maxVal = 1;
    for (final item in items) {
      final count = int.tryParse(item['total_loans'].toString()) ?? 0;
      if (count > maxVal) maxVal = count;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...items.map((item) {
              final name = item[labelKey]?.toString() ?? 'Unknown';
              final count = int.tryParse(item['total_loans'].toString()) ?? 0;
              final ratio = count / maxVal;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text(name, overflow: TextOverflow.ellipsis)),
                        Text('$count loans',
                            style:
                            const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 10,
                      color: barColor,
                      backgroundColor: Colors.grey.shade200,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    final filteredLoans = selectedStatusFilter == 'ALL'
        ? loanHistory
        : loanHistory
        .where((l) =>
    (l['status'] ?? '').toString().toUpperCase() ==
        selectedStatusFilter)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildBarChart(
            'Top Borrowers', topBorrowers, 'full_name', Colors.blue),
        const SizedBox(height: 10),
        _buildBarChart(
            'Top Equipment Items', topItems, 'name', Colors.green),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Loan History',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: selectedStatusFilter,
              items: const [
                DropdownMenuItem(value: 'ALL', child: Text('ALL')),
                DropdownMenuItem(value: 'PENDING', child: Text('PENDING')),
                DropdownMenuItem(value: 'APPROVED', child: Text('APPROVED')),
                DropdownMenuItem(value: 'RETURNED', child: Text('RETURNED')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => selectedStatusFilter = val);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (filteredLoans.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No loans matching this filter.'),
            ),
          )
        else
          ...filteredLoans.map((loan) {
            return Card(
              child: ListTile(
                title: Text(
                    '${loan['equipment_name'] ?? 'Item'} — ${loan['borrower_name'] ?? 'User'}'),
                subtitle: Text(
                  '${loan['category_name'] ?? ''} • ${loan['lab_name'] ?? ''}\n'
                      '${loan['pickup_time'] ?? ''} → ${loan['return_time'] ?? ''}',
                ),
                trailing: Text(
                  (loan['status'] ?? '').toString().toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildDirectoryTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('Lab Attendants',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...attendants.map((att) {
          final name = att['full_name']?.toString() ?? 'Attendant';
          final email = att['email']?.toString() ?? '';
          return Card(
            child: ListTile(
              leading: const Icon(Icons.badge),
              title: Text(name),
              subtitle: Text(email.isEmpty ? 'Role: attendant' : email),
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text('Equipment & Availability Windows',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (equipmentDirectory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No equipment directory data available.'),
            ),
          )
        else
          ...equipmentDirectory.map((item) {
            final name = item['name']?.toString() ?? 'Equipment';
            final category = item['category_name']?.toString() ?? '';
            final lab = item['lab_name']?.toString() ?? '';
            final stock = item['total_stock'] ?? item['stock'] ?? '-';
            final windowText = item['availability_window']?.toString() ??
                'Standard Lab Hours';

            return Card(
              child: ListTile(
                leading: const Icon(Icons.precision_manufacturing),
                title: Text(name),
                subtitle: Text(
                  '${category.isNotEmpty ? '$category • ' : ''}$lab\n'
                      'Window: $windowText',
                ),
                trailing: Text(
                  'Stock: $stock',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Admin (${widget.userName})'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchAdminData,
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: _logout,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
              Tab(icon: Icon(Icons.inventory_2), text: 'Directory'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(
            child: Text(errorMessage!,
                style: const TextStyle(color: Colors.red)))
            : TabBarView(
          children: [
            _buildAnalyticsTab(),
            _buildDirectoryTab(),
          ],
        ),
      ),
    );
  }
}
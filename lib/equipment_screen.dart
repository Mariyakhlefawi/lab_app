import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login_screen.dart';
import 'my_loans_screen.dart';
import 'session_manager.dart';

class EquipmentScreen extends StatefulWidget {
  final String? userName;
  final int? userId;

  const EquipmentScreen({super.key, this.userName, this.userId});

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen> {
  List<dynamic> equipmentList = [];
  List<dynamic> filteredList = [];
  bool isLoading = true;
  String? errorMessage;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchEquipment();
  }

  Future<void> fetchEquipment() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    const String url =
        'https://lab-backend-production-ae722767.up.railway.app/getequipment.php';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            equipmentList = data['equipment'];
            filteredList = equipmentList;
            isLoading = false;
          });
        } else {
          setState(() {
            errorMessage = 'Failed to load data from server';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Connection error: $e';
        isLoading = false;
      });
    }
  }

  void _filterEquipment(String query) {
    final q = query.toLowerCase();
    setState(() {
      filteredList = equipmentList.where((item) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        final category =
        (item['category_name'] ?? '').toString().toLowerCase();
        final lab = (item['lab_name'] ?? '').toString().toLowerCase();
        return name.contains(q) || category.contains(q) || lab.contains(q);
      }).toList();
    });
  }

  Future<void> _showLoanDialog(Map<String, dynamic> item) async {
    if (widget.userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first to request a loan.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final pickupController = TextEditingController(
      text: _formatDateTime(now.add(const Duration(hours: 1))),
    );
    final returnController = TextEditingController(
      text: _formatDateTime(now.add(const Duration(hours: 5))),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request Loan: ${item['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pickupController,
              decoration: const InputDecoration(
                labelText: 'Pickup Time (YYYY-MM-DD HH:MM:SS)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: returnController,
              decoration: const InputDecoration(
                labelText: 'Return Time (YYYY-MM-DD HH:MM:SS)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _submitLoan(
                equipmentId: int.parse('${item['id']}'),
                borrowerId: widget.userId!,
                pickupTime: pickupController.text.trim(),
                returnTime: returnController.text.trim(),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:00';
  }

  Future<void> _submitLoan({
    required int equipmentId,
    required int borrowerId,
    required String pickupTime,
    required String returnTime,
  }) async {
    const String url =
        'https://lab-backend-production-ae722767.up.railway.app/requestloan.php';
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'equipment_id': equipmentId,
          'borrower_id': borrowerId,
          'pickup_time': pickupTime,
          'return_time': returnTime,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isSuccess = data['status'] == 'success';
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ??
                  (isSuccess ? 'Loan requested!' : 'Request failed'),
            ),
            backgroundColor: isSuccess ? Colors.green : Colors.red,
          ),
        );
        if (isSuccess) {
          fetchEquipment();
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server error: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: $e'),
          backgroundColor: Colors.red,
        ),
      );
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.userName != null
              ? 'Equipment (${widget.userName})'
              : 'Lab Equipment',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.userId != null)
            IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'My Loans',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyLoansScreen(userId: widget.userId!),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchEquipment,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              onChanged: _filterEquipment,
              decoration: InputDecoration(
                hintText: 'Search equipment, category, or lab...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: fetchEquipment,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
                : filteredList.isEmpty
                ? const Center(child: Text('No equipment found'))
                : ListView.builder(
              itemCount: filteredList.length,
              itemBuilder: (context, index) {
                final item = filteredList[index];
                final int stock =
                    int.tryParse('${item['remaining_stock']}') ??
                        0;

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: stock > 0
                          ? Colors.green.shade100
                          : Colors.red.shade100,
                      child: Icon(
                        Icons.biotech,
                        color:
                        stock > 0 ? Colors.green : Colors.red,
                      ),
                    ),
                    title: Text(
                      item['name'] ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item['category_name']} •${item['lab_name']}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Stock: $stock',
                          style: TextStyle(
                            color: stock > 0
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          stock > 0 ? 'Tap to loan' : 'Out',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    onTap: stock > 0
                        ? () => _showLoanDialog(item)
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login_screen.dart';
import 'session_manager.dart';

class AttendantScreen extends StatefulWidget {
  final int attendantId;
  final String userName;
  const AttendantScreen({
    super.key,
    required this.attendantId,
    required this.userName,
  });

  @override
  State<AttendantScreen> createState() => _AttendantScreenState();
}

class _AttendantScreenState extends State<AttendantScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _catIdCtrl = TextEditingController(text: '1');
  final _labIdCtrl = TextEditingController(text: '1');
  final _stockCtrl = TextEditingController();

  final _eqIdCtrl = TextEditingController();
  final _newStockCtrl = TextEditingController();

  bool isLoading = false;
  final String _url =
      'https://lab-backend-production-ae722767.up.railway.app/mngequipment.php';

  Future<void> _sendRequest(Map<String, dynamic> body) async {
    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse(_url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      final data = jsonDecode(response.body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data['message'] ?? 'Done'),
          backgroundColor:
          data['status'] == 'success' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _addEquipment() {
    _sendRequest({
      'action': 'add',
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'category_id': int.tryParse(_catIdCtrl.text.trim()) ?? 1,
      'lab_id': int.tryParse(_labIdCtrl.text.trim()) ?? 1,
      'attendant_id': widget.attendantId,
      'total_stock': int.tryParse(_stockCtrl.text.trim()) ?? 0,
    });
  }

  void _updateStock() {
    _sendRequest({
      'action': 'update',
      'equipment_id': int.tryParse(_eqIdCtrl.text.trim()) ?? 0,
      'total_stock': int.tryParse(_newStockCtrl.text.trim()) ?? -1,
    });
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
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _catIdCtrl.dispose();
    _labIdCtrl.dispose();
    _stockCtrl.dispose();
    _eqIdCtrl.dispose();
    _newStockCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Attendant (${widget.userName})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add New Equipment',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Equipment Name', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                    labelText: 'Description', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: _catIdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Category ID',
                          border: OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                      controller: _labIdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Lab ID', border: OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Stock', border: OutlineInputBorder())),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: isLoading ? null : _addEquipment,
              child: const Text('Add Equipment'),
            ),
            const Divider(height: 36),
            const Text('Update Equipment Stock',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: _eqIdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Equipment ID',
                          border: OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                      controller: _newStockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'New Stock',
                          border: OutlineInputBorder())),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: isLoading ? null : _updateStock,
              child: const Text('Update Stock'),
            ),
          ],
        ),
      ),
    );
  }
}
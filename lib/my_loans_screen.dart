import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class MyLoansScreen extends StatefulWidget {
  final int userId;
  const MyLoansScreen({super.key, required this.userId});

  @override
  State<MyLoansScreen> createState() => _MyLoansScreenState();
}

class _MyLoansScreenState extends State<MyLoansScreen> {
  List<dynamic> loans = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchMyLoans();
  }

  Future<void> _fetchMyLoans() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final url =
        'https://lab-backend-production-ae722767.up.railway.app/getmyloans.php?user_id=${widget.userId}';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            loans = data['loans'] ?? [];
            isLoading = false;
          });
        } else {
          setState(() {
            errorMessage = data['message'] ?? 'Failed to load loans';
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

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'upcoming':
        return Colors.blue;
      case 'returned':
      case 'completed':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Loans'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchMyLoans,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
          child: Text(errorMessage!,
              style: const TextStyle(color: Colors.red)))
          : loans.isEmpty
          ? const Center(child: Text('No loans found yet.'))
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: loans.length,
        itemBuilder: (context, index) {
          final loan = loans[index];
          final status = (loan['status'] ?? 'upcoming').toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _statusColor(status),
                child: const Icon(Icons.inventory_2,
                    color: Colors.white, size: 20),
              ),
              title: Text(
                loan['equipment_name'] ?? 'Equipment',
                style:
                const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${loan['category_name'] ?? ''} • ${loan['lab_name'] ?? ''}\n'
                    'From: ${loan['pickup_time'] ?? ''}\n'
                    'To: ${loan['return_time'] ?? ''}',
              ),
              isThreeLine: true,
              trailing: Chip(
                label: Text(
                  status.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11),
                ),
                backgroundColor: _statusColor(status),
              ),
            ),
          );
        },
      ),
    );
  }
}
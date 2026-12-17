import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:convert';

class TestBettingAPIScreen extends StatefulWidget {
  const TestBettingAPIScreen({Key? key}) : super(key: key);

  @override
  State<TestBettingAPIScreen> createState() => _TestBettingAPIScreenState();
}

class _TestBettingAPIScreenState extends State<TestBettingAPIScreen> {
  bool _loading = false;
  String? _results;
  String _apiProvider = 'vtung'; // 'vtung' or 'payscribe'

  Future<void> _testAPI(String testType) async {
    setState(() {
      _loading = true;
      _results = null;
    });

    try {
      final api = RailwayApiService();
      final functionName = _apiProvider == 'vtung' ? 'testVTUngAPI' : 'testBettingAPI';
      
      final result = await api.call('testing/$functionName', data: {
        'test_type': testType,
        if (testType == 'verify' || testType == 'fund') 'customer_id': '422984',
        if (testType == 'verify' || testType == 'fund') 'service_id': 'Bet9ja',
        if (testType == 'fund') 'amount': 100,
        // For Payscribe
        if (_apiProvider == 'payscribe' && (testType == 'lookup' || testType == 'vend')) 'bet_id': 'bet9ja',
        if (_apiProvider == 'payscribe' && (testType == 'lookup' || testType == 'vend')) 'customer_id': '422984',
        if (_apiProvider == 'payscribe' && testType == 'vend') 'customer_name': 'Test User',
        if (_apiProvider == 'payscribe' && testType == 'vend') 'amount': 100,
      });

      setState(() {
        _results = JsonEncoder.withIndent('  ').convert(result);
      });
    } catch (e) {
      setState(() {
        _results = 'Error: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Betting API'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'API Provider:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'vtung', label: Text('VTU.ng')),
                    ButtonSegment(value: 'payscribe', label: Text('Payscribe')),
                  ],
                  selected: {_apiProvider},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _apiProvider = newSelection.first;
                      _results = null;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _apiProvider == 'vtung' 
                ? 'Test VTU.ng Betting Endpoints' 
                : 'Test Payscribe Betting Endpoints',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_apiProvider == 'vtung') ...[
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('verify'),
                child: const Text('Test: Verify Customer (Bet9ja:422984)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('fund'),
                child: const Text('Test: Fund Betting Account (₦100)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('requery'),
                child: const Text('Test: Requery Last Order'),
              ),
            ] else ...[
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('list'),
                child: const Text('Test: List Providers'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('lookup'),
                child: const Text('Test: Validate Account (bet9ja:422984)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _loading ? null : () => _testAPI('vend'),
                child: const Text('Test: Fund Wallet (₦100)'),
              ),
            ],
            const SizedBox(height: 24),
            if (_loading)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (_results != null)
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      _results!,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

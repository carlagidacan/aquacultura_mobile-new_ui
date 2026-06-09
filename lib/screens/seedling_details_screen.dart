import 'package:flutter/material.dart';

class SeedlingDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> seedling;

  const SeedlingDetailsScreen({Key? key, required this.seedling}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Seedling Details'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              seedling['batchName'] ?? 'Unknown Batch',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 16),
            _buildDetailItem('Quantity', '${seedling['quantity'] ?? 0}'),
            _buildDetailItem('Status', '${seedling['status'] ?? 'Unknown'}'),
            if (seedling['expectedTransplantDate'] != null)
              _buildDetailItem('Expected Transplant Date', seedling['expectedTransplantDate']),
            if (seedling['notes'] != null)
              _buildDetailItem('Notes', seedling['notes']),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}

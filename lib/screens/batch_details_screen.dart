import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/batch_provider.dart';

class BatchDetailsScreen extends StatelessWidget {
  final String batchId;

  const BatchDetailsScreen({
    super.key,
    required this.batchId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Details'),
      ),
      body: Consumer<BatchProvider>(
        builder: (context, provider, _) {
          final batch = provider.batches.firstWhere(
            (b) => b.id == batchId,
            orElse: () => throw Exception('Batch not found'),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batch.name,
                  style: textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  batch.description,
                  style: textTheme.bodyLarge,
                ),
                const Divider(height: 32),
                _buildInfoSection(
                  context,
                  title: 'Status',
                  content: Text(
                    batch.status,
                    style: textTheme.bodyLarge?.copyWith(
                      color: _getStatusColor(theme, batch.status),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                _buildInfoSection(
                  context,
                  title: 'Duration',
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start: ${_formatDate(batch.startDate)}',
                        style: textTheme.bodyLarge,
                      ),
                      if (batch.endDate != null)
                        Text(
                          'End: ${_formatDate(batch.endDate!)}',
                          style: textTheme.bodyLarge,
                        ),
                    ],
                  ),
                ),
                if (batch.members.isNotEmpty)
                  _buildInfoSection(
                    context,
                    title: 'Team Members',
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: batch.members
                          .map((member) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4.0),
                                child: Text(
                                  member,
                                  style: textTheme.bodyLarge,
                                ),
                              ))
                          .toList(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoSection(
    BuildContext context, {
    required String title,
    required Widget content,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }

  Color _getStatusColor(ThemeData theme, String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'canceled':
        return Colors.red;
      default:
        return theme.colorScheme.onSurface;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/seedling_provider.dart';

class SeedlingListScreen extends StatefulWidget {
  const SeedlingListScreen({super.key});

  @override
  State<SeedlingListScreen> createState() => _SeedlingListScreenState();
}

class _SeedlingListScreenState extends State<SeedlingListScreen> {
  final _batchCodeController = TextEditingController();
  final _plantTypeController = TextEditingController();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<SeedlingProvider>(context, listen: false)
            .loadSeedlingCropBatches(context);
      }
    });
  }

  @override
  void dispose() {
    _batchCodeController.dispose();
    _plantTypeController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showCreateDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Create New Seedling',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _batchCodeController,
                decoration: const InputDecoration(
                  labelText: 'Batch Code',
                  hintText: 'Enter batch code',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _plantTypeController,
                decoration: const InputDecoration(
                  labelText: 'Plant Type',
                  hintText: 'Enter plant type',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _quantityController,
                decoration: const InputDecoration(
                  labelText: 'Quantity',
                  hintText: 'Enter quantity',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Enter notes (optional)',
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _clearControllers();
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                if (_batchCodeController.text.isEmpty || 
                    _plantTypeController.text.isEmpty || 
                    _quantityController.text.isEmpty) {
                  throw Exception('Please fill in all required fields');
                }

                final quantity = int.tryParse(_quantityController.text);
                if (quantity == null || quantity <= 0) {
                  throw Exception('Please enter a valid quantity');
                }

                await Provider.of<SeedlingProvider>(context, listen: false)
                    .createCropBatch(
                  context,
                  batchCode: _batchCodeController.text.trim(),
                  plantType: _plantTypeController.text.trim(),
                  healthStatus: 'healthy',
                  notes: _notesController.text.trim(),
                  plantedDate: DateTime.now(),
                  quantity: quantity,
                );

                if (mounted) {
                  Navigator.pop(context);
                  _clearControllers();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: Theme.of(context).colorScheme.error,
                    ),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _clearControllers() {
    _batchCodeController.clear();
    _plantTypeController.clear();
    _quantityController.clear();
    _notesController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seedlings'),
      ),
      body: Consumer<SeedlingProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.cropBatches.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.agriculture_outlined,
                    size: 60,
                    color: Theme.of(context).disabledColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No seedlings found',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      'Create a new seedling batch using the + button below.',
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.loadSeedlingCropBatches(context),
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: provider.cropBatches.length,
              itemBuilder: (context, index) {
                final seedling = provider.cropBatches[index];
                String plantedDate = seedling['plantedDate'] != null
                    ? DateTime.parse(seedling['plantedDate'])
                        .toString()
                        .split('T')[0]
                    : 'N/A';

                return Card(
                  margin: const EdgeInsets.only(bottom: 16.0),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    title: Text(
                      seedling['batchCode'] ?? 'N/A',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Text('Type: ${seedling['plantType'] ?? 'N/A'}'),
                        Text('Planted: $plantedDate'),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        seedling['healthStatus'] ?? 'N/A',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            seedling['batchCode'] ?? 'N/A',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Type: ${seedling['plantType'] ?? 'N/A'}',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Status: ${seedling['healthStatus'] ?? 'N/A'}',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                Text(
                                  'Planting Date: $plantedDate',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                Text(
                                  'Quantity: ${seedling['quantity'] ?? 0}',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Notes:',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  seedling['notes'] ?? 'No notes',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}

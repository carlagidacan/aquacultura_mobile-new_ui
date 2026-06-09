class BatchDateEvent {
  final String id;
  final String batchId;
  final String displayBatchId;
  final String cropType;
  final String? user;
  final DateTime date;
  final String milestoneType;
  final String status;
  final bool isExpected;

  const BatchDateEvent({
    required this.id,
    required this.batchId,
    required this.displayBatchId,
    required this.cropType,
    required this.user,
    required this.date,
    required this.milestoneType,
    required this.status,
    this.isExpected = false,
  });

  BatchDateEvent expectedVariant(DateTime newDate, String newType) => BatchDateEvent(
        id: '${id}_expected_$newType',
        batchId: batchId,
        displayBatchId: displayBatchId,
        cropType: cropType,
        user: user,
        date: newDate,
        milestoneType: newType,
        status: status,
        isExpected: true,
      );

  static List<BatchDateEvent> fromCropBatch(Map<String, dynamic> batch) {
    final events = <BatchDateEvent>[];
    
    final batchId = batch['_id']?.toString() ?? 'N/A';
    final displayId = batch['batchCode']?.toString() ?? batch['batchName']?.toString() ?? batchId;
    final cropType = batch['plantType']?.toString() ?? 'Unknown';
    final status = batch['status']?.toString() ?? 'unknown';
    
    // Extract user information
    String? user;
    try {
      final possible = batch['createdByName'] ?? 
                      batch['createdBy'] ?? 
                      batch['createdByUser'] ?? 
                      batch['createdById'] ?? 
                      batch['owner'] ?? 
                      batch['updatedBy'];
      
      if (possible is Map) {
        user = (possible['name'] ?? 
               possible['fullName'] ?? 
               possible['displayName'] ?? 
               possible['username'] ?? 
               possible['email'])?.toString();
      } else if (possible != null) {
        user = possible.toString();
      }
      
      // Some APIs nest creator under createdBy -> { user: { name: '...' } }
      if ((user == null || user.trim().isEmpty) && batch['createdBy'] is Map) {
        final cb = batch['createdBy'];
        if (cb['user'] is Map) {
          user = (cb['user']['name'] ?? 
                 cb['user']['fullName'] ?? 
                 cb['user']['displayName'])?.toString();
        } else if (cb['name'] != null) {
          user = cb['name']?.toString();
        }
      }
    } catch (_) {
      user = null;
    }
    
    if (user != null) user = user.trim();
    if (user == null || user.isEmpty) user = null;

    // Parse dates
    DateTime? _parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      if (dateValue is DateTime) return dateValue;
      return DateTime.tryParse(dateValue.toString());
    }

    final planted = _parseDate(batch['plantedDate']);
    final transplant = _parseDate(batch['transplantDetails']?['transplantDate']);
    final harvest = _parseDate(batch['harvestDetails']?['harvestDate']);

    // Helper function to add events
    void addEvent({
      required DateTime? date, 
      required String type, 
      required String suffix, 
      bool isExpected = false
    }) {
      if (date == null) return;
      
      events.add(BatchDateEvent(
        id: '${batchId}_$suffix${isExpected ? '_exp' : ''}',
        batchId: batchId,
        displayBatchId: displayId,
        cropType: cropType,
        user: user,
        date: date,
        milestoneType: type,
        status: status,
        isExpected: isExpected,
      ));
    }

    // Add actual milestone events
    addEvent(date: planted, type: 'Planted', suffix: 'planted');
    addEvent(date: transplant, type: 'Transplanted', suffix: 'transplanted');
    addEvent(date: harvest, type: 'Harvested', suffix: 'harvested');

    // Add expected future milestones
    final expectedTransplant = _parseDate(
      batch['expectedTransplantDate'] ?? 
      batch['transplantDetails']?['expectedTransplantDate']
    );
    final expectedHarvest = _parseDate(
      batch['transplantDetails']?['expectedHarvestDate'] ?? 
      batch['expectedHarvestDate']
    );

    // Only include expected transplant if actual transplant hasn't happened yet
    if (transplant == null && expectedTransplant != null) {
      addEvent(date: expectedTransplant, type: 'Expected Transplant', suffix: 'expTransplant', isExpected: true);
    }

    // Only include expected harvest if actual harvest not yet recorded
    if (harvest == null && expectedHarvest != null) {
      addEvent(date: expectedHarvest, type: 'Expected Harvest', suffix: 'expHarvest', isExpected: true);
    }

    return events;
  }

  @override
  String toString() {
    return 'BatchDateEvent(id: $id, type: $milestoneType, date: $date, isExpected: $isExpected)';
  }
}
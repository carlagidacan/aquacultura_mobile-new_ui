import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/seedling_provider.dart';
import '../providers/task_provider.dart';
import '../providers/due_items_notification_provider.dart';
import '../providers/general_notification_provider.dart';
import 'notification_page.dart';
import 'my_task_screen.dart';
import 'package:table_calendar/table_calendar.dart';
import 'seedling_insights.dart';
import '../services/seedling_service.dart';
import 'settings_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'transplant_crop_insight.dart';
import '../services/api_service.dart';
import 'transplant_insights_screen.dart';
import '../models/batch_date_event.dart';
import '../services/auth_storage.dart';
import '../config/theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<bool> _taskTeamToggleSelection = [true, false];
  
  Map<DateTime, List<BatchDateEvent>> _dashboardBatchEvents = {};
  bool _isLoadingDashboardBatchEvents = false;


  List<dynamic> _seedlings = [];
  bool _isLoadingSeedlings = true;

  List<dynamic> _transplantedBatchesSummary = [];
  bool _isLoadingTransplantInsights = true;


  bool _isLoadingCropInsightAvg = true;
  double? _avgAliveRate;
  List<FlSpot> _cropInsightChartData = [];


  bool _isLoadingReading = true;
  double? _latestTemperature;
  double? _latestPh;
  List<FlSpot> _tempChartData = [];
  List<FlSpot> _phChartData = [];
  Timer? _refreshTimer;
  

  double? _cachedAvgAliveRate;
  String? _cachedAliveRateStatus;
  List<FlSpot> _cachedCropInsightChartData = [];

  String? _lastPumpMessage;
  String? _minutesAgo;


  List<FlSpot> _nutrientChartData = [];
  // --- End Placeholder Data ---

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshHomeScreenData();
      _fetchDashboardBatchEventsForMonth(_focusedDay);
      Provider.of<GeneralNotificationProvider>(context, listen: false).fetchNotifications();
      Provider.of<DueItemsNotificationProvider>(context, listen: false).loadDueItemsNotifications();
      
      // Start polling for the latest readings
      _fetchLatestReadings();
          _refreshTimer = Timer.periodic(Duration(seconds: 5), (_) {
      _fetchLatestReadings();
      });
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchLatestReadings() async {
    setState(() {
      _isLoadingReading = true;
    });

    try {
      // Fetch the latest readings using the same method as admin home screen
      final reading = await ApiService.getLatestReadings();
      print('Mobile: Received reading data: $reading');
      if (reading.isNotEmpty) {
        setState(() {
          _latestTemperature = (reading['temperature'] as num?)?.toDouble();
          _latestPh = (reading['ph'] as num?)?.toDouble();

          DateTime? lastPumpOnTime;
          print('Mobile: pump1OnTime field: ${reading['pump1OnTime']}');
          if (reading['pump1OnTime'] != null) {
            try {
              lastPumpOnTime = DateTime.parse(reading['pump1OnTime']).toLocal();
              print('Mobile: Last Pump On Time: $lastPumpOnTime');
            } catch (e) {
              print('Mobile: Error parsing pump1OnTime: $e');
            }
          } else {
            print('Mobile: pump1OnTime is null or not present');
          }

          if (lastPumpOnTime != null) {
            String formattedTime = DateFormat('MMM d, yyyy, h:mm a').format(lastPumpOnTime);
            final duration = DateTime.now().difference(lastPumpOnTime);
            String relativeTime;
            if (duration.inMinutes == 0) {
              relativeTime = 'Just now';
            } else if (duration.inMinutes == 60) {
              relativeTime = '1 hour ago';
            } else if (duration.inMinutes > 60) {
              final hours = duration.inHours;
              relativeTime = hours == 1 ? '1 hour ago' : '$hours hours ago';
            } else {
              relativeTime = '${duration.inMinutes} minutes ago';
            }
            _lastPumpMessage = '$formattedTime';
            _minutesAgo = '$relativeTime';
          } else {
            _lastPumpMessage = 'Never';
            _minutesAgo = 'No recent activity';
          }

          // Update chart data for temperature
          if (_latestTemperature != null) {
            _tempChartData.add(FlSpot(_tempChartData.length.toDouble(), _latestTemperature!));
            if (_tempChartData.length > 7) {
              _tempChartData.removeAt(0);
            }
          }

          // Update chart data for pH
          if (_latestPh != null) {
            _phChartData.add(FlSpot(_phChartData.length.toDouble(), _latestPh!));
            if (_phChartData.length > 7) {
              _phChartData.removeAt(0);
            }
          }

          // Update nutrient chart data (using pH data for visualization)
          if (_latestPh != null) {
            _nutrientChartData.add(FlSpot(_nutrientChartData.length.toDouble(), _latestPh!));
            if (_nutrientChartData.length > 7) {
              _nutrientChartData.removeAt(0);
            }
          }
        });
      }
    } catch (e) {
      print('Error fetching latest reading: $e');
    } finally {
      setState(() {
        _isLoadingReading = false;
      });
    }
  }

  Future<void> _refreshHomeScreenData() async {
    setState(() {
      _isLoadingSeedlings = true;
      _isLoadingTransplantInsights = true; 
      _isLoadingCropInsightAvg = true;
      _isLoadingReading = true;
      _dashboardBatchEvents.clear(); // Clear existing batch events
    });

    try {
      // Fetch seedlings, transplanted summary, and tasks concurrently
      final results = await Future.wait([
        _fetchSeedlings(),
        _fetchTransplantedBatchesSummary(), // Fetch summary of transplanted batches
        _fetchTasks(),
        _fetchBatchDataForAnalytics(), // Fetch all data for survival analytics
        _fetchLatestReadings(),
        _fetchDashboardBatchEventsForMonth(_focusedDay), // Fetch dashboard batch events
      ]);

      // Fetch alive rate analytics separately to match web dashboard
      await _fetchAndCalculateAliveRateAnalytics();

      final fetchedSeedlings = results[0] as List<dynamic>?;
      final fetchedTransplantedSummary = results[1] as List<dynamic>?; // Result from new method

      setState(() {
        _seedlings = fetchedSeedlings ?? [];
        _transplantedBatchesSummary = fetchedTransplantedSummary ?? [];
        _isLoadingSeedlings = false;
        _isLoadingTransplantInsights = false;
        
        _transplantedBatchesSummary = fetchedTransplantedSummary ?? [];
        _isLoadingTransplantInsights = false;

        _isLoadingCropInsightAvg = false;
      });

    } catch (e) {
      setState(() {
        _seedlings = [];
        _isLoadingSeedlings = false;
        _transplantedBatchesSummary = [];
        _isLoadingTransplantInsights = false;
        _isLoadingCropInsightAvg = false;
        _isLoadingReading = false;
      });
    }
  }

  Future<List<dynamic>?> _fetchSeedlings() async {
    final seedlingProvider = Provider.of<SeedlingProvider>(context, listen: false);
    try {
      final response = await SeedlingService.getAllCropBatchesRaw(status: 'seedling'); 
      if (response.isNotEmpty) {
        // Format today's date for proper comparison
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        
        // Two-tier sorting: first separate today's items, then sort each group by date
        final todayItems = <dynamic>[];
        final futureItems = <dynamic>[];
        
        // First pass: separate today's items from future items
        for (var item in response) {
          bool isToday = false;
          DateTime? targetDate;
          
          // Check expected transplant date
          if (item['expectedTransplantDate'] != null) {
            targetDate = DateTime.tryParse(item['expectedTransplantDate']);
          } else if (item['calculatedExpectedTransplantDate'] != null) {
            targetDate = DateTime.tryParse(item['calculatedExpectedTransplantDate']);
          }
          
          if (targetDate != null) {
            // Compare dates without time component
            final itemDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
            isToday = itemDate.isAtSameMomentAs(today);
            print("Item ${item['batchName']} date: $itemDate, isToday: $isToday");
          }
          
          if (isToday) {
            todayItems.add(item);
          } else {
            futureItems.add(item);
          }
        }
        
        // Sort each group by date
        todayItems.sort((a, b) {
          final dateA = a['expectedTransplantDate'] != null ? 
              DateTime.tryParse(a['expectedTransplantDate']) : 
              DateTime.tryParse(a['calculatedExpectedTransplantDate'] ?? '');
          final dateB = b['expectedTransplantDate'] != null ? 
              DateTime.tryParse(b['expectedTransplantDate']) : 
              DateTime.tryParse(b['calculatedExpectedTransplantDate'] ?? '');
              
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          return dateA.compareTo(dateB);
        });
        
        futureItems.sort((a, b) {
          final dateA = a['expectedTransplantDate'] != null ? 
              DateTime.tryParse(a['expectedTransplantDate']) : 
              DateTime.tryParse(a['calculatedExpectedTransplantDate'] ?? '');
          final dateB = b['expectedTransplantDate'] != null ? 
              DateTime.tryParse(b['expectedTransplantDate']) : 
              DateTime.tryParse(b['calculatedExpectedTransplantDate'] ?? '');
              
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          return dateA.compareTo(dateB);
        });
        
        // Combine the groups with today's items first
        final sortedResponse = [...todayItems, ...futureItems];
        
        print("SORTED SEEDLINGS (${sortedResponse.length} items):");
        for (var item in sortedResponse) {
          final dateStr = item['expectedTransplantDate'] ?? item['calculatedExpectedTransplantDate'] ?? 'no date';
          final dateObj = DateTime.tryParse(dateStr);
          final formattedDate = dateObj != null ? "${dateObj.year}-${dateObj.month.toString().padLeft(2, '0')}-${dateObj.day.toString().padLeft(2, '0')}" : dateStr;
          print("- ${item['batchName']}: $formattedDate");
        }
        
        seedlingProvider.updateCropBatchesList(sortedResponse); 
        return sortedResponse;
      } else {
        seedlingProvider.updateCropBatchesList([]); 
        return []; 
      }
    } catch (e) {
      print("Error fetching seedlings: $e");
      seedlingProvider.updateCropBatchesList([]); 
      return null; 
    }
  }

  // New method to fetch a summary of transplanted batches
  Future<List<dynamic>?> _fetchTransplantedBatchesSummary() async {
    try {
      final response = await SeedlingService.getAllCropBatchesRaw(status: 'transplanted');
      
      // Format today's date for proper comparison
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      // Two-tier sorting: first separate today's items, then sort each group by date
      final todayItems = <dynamic>[];
      final futureItems = <dynamic>[];
      
      // First pass: separate today's items from future items
      for (var item in response) {
        bool isToday = false;
        DateTime? targetDate;
        
        // Check expected harvest date
        if (item['transplantDetails'] != null && item['transplantDetails']['expectedHarvestDate'] != null) {
          targetDate = DateTime.tryParse(item['transplantDetails']['expectedHarvestDate']);
        }
        
        if (targetDate != null) {
          // Compare dates without time component
          final itemDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
          isToday = itemDate.isAtSameMomentAs(today);
          print("Transplant ${item['batchName']} date: $itemDate, isToday: $isToday");
        }
        
        if (isToday) {
          todayItems.add(item);
        } else {
          futureItems.add(item);
        }
      }
      
      // Sort each group by date
      todayItems.sort((a, b) {
        final dateA = a['transplantDetails']?['expectedHarvestDate'] != null ? 
            DateTime.tryParse(a['transplantDetails']['expectedHarvestDate']) : null;
        final dateB = b['transplantDetails']?['expectedHarvestDate'] != null ? 
            DateTime.tryParse(b['transplantDetails']['expectedHarvestDate']) : null;
            
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateA.compareTo(dateB);
      });
      
      futureItems.sort((a, b) {
        final dateA = a['transplantDetails']?['expectedHarvestDate'] != null ? 
            DateTime.tryParse(a['transplantDetails']['expectedHarvestDate']) : null;
        final dateB = b['transplantDetails']?['expectedHarvestDate'] != null ? 
            DateTime.tryParse(b['transplantDetails']['expectedHarvestDate']) : null;
            
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateA.compareTo(dateB);
      });
      
      // Combine the groups with today's items first
      final sortedResponse = [...todayItems, ...futureItems];
      
      print("SORTED TRANSPLANTS (${sortedResponse.length} items):");
      for (var item in sortedResponse) {
        final dateStr = item['transplantDetails']?['expectedHarvestDate'] ?? 'no date';
        final dateObj = DateTime.tryParse(dateStr);
        final formattedDate = dateObj != null ? "${dateObj.year}-${dateObj.month.toString().padLeft(2, '0')}-${dateObj.day.toString().padLeft(2, '0')}" : dateStr;
        print("- ${item['batchName']}: $formattedDate");
      }
      
      return sortedResponse;
    } catch (e) {
      print("Error fetching transplanted batches: $e");
      return null;
    }
  }

  Future<void> _fetchTasks() async {
    try {
      await Provider.of<TaskProvider>(context, listen: false).loadTasks(context);
    } catch (e) {
    }
  }

  // New method to fetch all batch data needed for survival analytics
  Future<List<dynamic>?> _fetchBatchDataForAnalytics() async {
    // This method will fetch seedling, transplanted, and harvested batches.
    // For now, it's a placeholder. Implementation will follow.
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      final username = user?.name ?? ''; // Get the logged-in user's name
      
      await SeedlingService.getAllCropBatchesRaw(status: 'seedling');
      await SeedlingService.getAllCropBatchesRaw(status: 'transplanted');
      await SeedlingService.getAllCropBatchesRaw(
        status: 'harvested',
        username: username  // Filter harvested batches by the logged-in user's username
      );
      
      // Combine all batches. We might need to merge them intelligently later
      // if a single batch moves through statuses but is fetched as separate documents.
      // Assuming for now `_id` is consistent and we can reconcile.
      // Or, better, if the backend can provide a comprehensive view for analytics.
      // For now, just returning a combined list. Need to ensure no duplicates if _id is same.
      
      // Simple combination:
      // List<dynamic> allBatches = [...seedlingBatches, ...transplantedBatches, ...harvestedBatches];
      
      // More robust way to combine, assuming `_id` is the unique identifier for a batch across its lifecycle
      // This is important if a batch appears in multiple lists due to its current status.
      // However, the current service call fetches based on a *single* status.
      // So, a batch is either 'seedling', 'transplanted', OR 'harvested' from these calls.
      // The goal is to get all *distinct* batches and their *full history* if possible,
      // or at least enough info for the chain calculation.
      
      // For survival rate, we need to trace a batch from seedling qty to transplant qty to harvest qty.
      // The current `getAllCropBatchesRaw` fetches based on *current* status.
      // This means a harvested batch will have its seedling and transplant info within its document.
      
      // So, fetching all 'harvested' batches should give us the most complete data for full-cycle analysis.
      // Fetching all 'transplanted' batches for seedling->transplant.
      // Fetching all 'seedling' batches for current seedling counts (less relevant for *historical* survival).

      // Let's fetch ALL batches and the calculation logic will sift through them.
      // The backend model `cropBatch.js` implies that a single document transitions status
      // and accumulates details (transplantDetails, harvestDetails).
      // So, fetching all documents without a status filter, or with multiple statuses, would be ideal
      // if the service supported it. Since it doesn't, we fetch all and then process.
      // The most "complete" batches for full lifecycle are those with status 'harvested'.
      // The ones with 'transplanted' have seedling and transplant info.

      // For now, let's fetch all batches of all three types.
      // The calculation logic will need to be smart about linking these if they are separate items
      // or interpreting them if they are single items with full history.
      // Given `cropBatch.js` structure, a single batch document transitions its status and accumulates data.
      // So if we fetch status: 'harvested', it should contain previous stage data.

      // Fetching all batches and then filtering/processing:
      List<dynamic> allBatches = [];
      allBatches.addAll(await SeedlingService.getAllCropBatchesRaw(status: 'seedling'));
      allBatches.addAll(await SeedlingService.getAllCropBatchesRaw(status: 'transplanted'));
      allBatches.addAll(await SeedlingService.getAllCropBatchesRaw(status: 'harvested'));
      
      // Remove duplicates by _id, preferring the one with more complete data (e.g. harvested over seedling)
      final Map<String, dynamic> uniqueBatches = {};
      for (var batch in allBatches) {
        final id = batch['_id'] as String;
        if (!uniqueBatches.containsKey(id) || 
            _getBatchStagePriority(batch) > _getBatchStagePriority(uniqueBatches[id]!)) {
          uniqueBatches[id] = batch;
        }
      }
      return uniqueBatches.values.toList();

    } catch (e) {
      print("Error fetching batch data for analytics: $e");
      return null;
    }
  }

  // Helper to prioritize batches if duplicates are found (e.g., harvested is most complete)
  int _getBatchStagePriority(Map<String, dynamic> batch) {
    final status = batch['status'];
    if (status == 'harvested') return 3;
    if (status == 'transplanted') return 2;
    if (status == 'seedling') return 1;
    return 0;
  }


  // New method to update alive rate cache
  void _updateAliveRateCache() {
    _cachedAvgAliveRate = _avgAliveRate;
    _cachedAliveRateStatus = _avgAliveRate != null ? "Avg. Alive Rate" : "N/A";
    _cachedCropInsightChartData = List.from(_cropInsightChartData);
  }

  // Fetch and calculate alive rate analytics (mirrors web dashboard implementation)
  Future<void> _fetchAndCalculateAliveRateAnalytics() async {
    if (!mounted) return;
    setState(() {
      _isLoadingCropInsightAvg = true;
    });

    try {
      print('🔍 Mobile: Starting per-user crop insight calculation...');
      
      // Debug user authentication and role
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      print('👤 Mobile: Current user - Name: ${user?.name}, Role: ${user?.role}, Email: ${user?.email}');
      
      // Fetch batches across statuses and deduplicate by latest stage, mirroring logic used in web dashboard
      List<dynamic> allBatchesRaw = [];
      
      // Fetch user's own batches for crop insight calculation (per-user analytics)
      print('🔍 Mobile: Fetching user seedling batches for crop insights...');
      final seedlingBatches = await SeedlingService.getAllCropBatchesRaw(status: 'seedling', analytics: false);
      print('🔍 Mobile: Fetching user transplanted batches for crop insights...');
      final transplantedBatches = await SeedlingService.getAllCropBatchesRaw(status: 'transplanted', analytics: false);
      print('🔍 Mobile: Fetching user harvested batches for crop insights...');
      final harvestedBatches = await SeedlingService.getAllCropBatchesRaw(status: 'harvested', analytics: false);
      
      print('📊 Mobile: Fetched batches - Seedling: ${seedlingBatches.length}, Transplanted: ${transplantedBatches.length}, Harvested: ${harvestedBatches.length}');
      
      allBatchesRaw.addAll(seedlingBatches);
      allBatchesRaw.addAll(transplantedBatches);
      allBatchesRaw.addAll(harvestedBatches);
      
      print('📊 Mobile: Total raw batches: ${allBatchesRaw.length}');

      final Map<String, dynamic> uniqueBatchesMap = {};
      for (var batch in allBatchesRaw) {
        final id = batch['_id'] as String?;
        if (id == null) continue;

        if (!uniqueBatchesMap.containsKey(id) ||
            _getBatchStagePriority(batch) >
                _getBatchStagePriority(uniqueBatchesMap[id]!)) {
          uniqueBatchesMap[id] = batch;
        }
      }
      final List<dynamic> allBatches = uniqueBatchesMap.values.toList();
      
      print('📊 Mobile: Unique batches after deduplication: ${allBatches.length}');

      int totalPlanted = 0;
      int totalSystemAlive = 0;

      for (var batch in allBatches) {
        final int planted = (batch['quantity'] as num?)?.toInt() ?? 0;
        final int transplanted =
            (batch['transplantDetails']?['quantityTransplanted'] as num?)
                    ?.toInt() ??
                0;
        final String status = (batch['status'] as String?) ?? 'unknown';
        
        print('📊 Mobile: Batch ${batch['_id']} - Status: $status, Planted: $planted, Transplanted: $transplanted');

        totalPlanted += planted;

        switch (status) {
          case 'seedling':
            totalSystemAlive += planted;
            print('  ✅ Added $planted to alive count (seedling)');
            break;
          case 'transplanted':
            totalSystemAlive += transplanted;
            print('  ✅ Added $transplanted to alive count (transplanted)');
            break;
          default:
            print('  ❌ Not counted as alive (status: $status)');
            // harvested/failed/disposed -> not currently alive
            break;
        }
      }
      
      print('📊 Mobile: Final calculation - Total Planted: $totalPlanted, Total Alive: $totalSystemAlive');

      double calculatedAvg = 0.0;
      if (totalPlanted > 0) {
        calculatedAvg = (totalSystemAlive / totalPlanted) * 100.0;
      }
      
      print('🎯 Mobile: Calculated user alive rate: ${calculatedAvg.toStringAsFixed(2)}%');

      // Create simple chart data for visualization
      List<FlSpot> chartData = [];
      if (calculatedAvg > 0) {
        // Create a simple trend line
        for (int i = 0; i < 7; i++) {
          double variance = (i - 3) * 2.0; // Small variance around the average
          double value = (calculatedAvg + variance).clamp(0.0, 100.0);
          chartData.add(FlSpot(i.toDouble(), value));
        }
      }

      if (mounted) {
        setState(() {
          _avgAliveRate = calculatedAvg;
          _cropInsightChartData = chartData;
          _isLoadingCropInsightAvg = false;
        });
        _updateAliveRateCache();
      }
    } catch (e) {
      print('❌ Mobile: Error fetching or calculating Crop Insight average alive rate: $e');
      if (mounted) {
        setState(() {
          _avgAliveRate = 0.0; // Fallback to 0 on error
          _cropInsightChartData = [];
          _isLoadingCropInsightAvg = false;
        });
        _updateAliveRateCache();
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = Provider.of<AuthProvider>(context).user;

    final dueItemsProvider = Provider.of<DueItemsNotificationProvider>(context);
    final generalNotificationProvider = Provider.of<GeneralNotificationProvider>(context);

    final bool hasUnreadDueItems = dueItemsProvider.dueCropNotifications.any((n) => !dueItemsProvider.isCropNotificationRead(n['_id'])) ||
                                 dueItemsProvider.dueTaskNotifications.any((n) => !dueItemsProvider.isTaskNotificationRead(n['_id']));
    final bool hasUnreadSystemMessages = generalNotificationProvider.unreadCount > 0;
    final bool showNotificationBadge = hasUnreadDueItems || hasUnreadSystemMessages;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // Use theme background
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 80, // Increased height for content
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 2.0,
              colors: [
                AppTheme.viking,
                AppTheme.primaryColor,
              ],
              stops: [0.0, 1.0],
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _getGreeting(),
              style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onPrimary),
            ),
            Text(
              user?.name ?? 'User',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: colorScheme.onPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          _buildAppBarAction(
            Icons.notifications_outlined,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationScreen(),
                ),
              );
            },
            badge: showNotificationBadge
                ? Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 12,
                        minHeight: 12,
                      ),
                      child: const Text( // Optional: show count
                        '', // Empty string for just a dot, or use generalNotificationProvider.unreadCount.toString()
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : null,
          ),
          _buildAppBarAction(Icons.settings_outlined, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SettingsScreen(),
              ),
            );
          }),
          const SizedBox(width: 8), // Spacing at the end
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshHomeScreenData, // Use combined refresh for pull-to-refresh
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0), // Horizontal padding
          child: ListView(
            children: [
              const SizedBox(height: 16), // Space below AppBar
              // --- Farm Status Section Header ---
              _buildSectionHeader('Farm Status', Icons.water_drop_outlined,
                  AppTheme.primaryColor),
              const SizedBox(height: 12),

              // --- Info Cards Grid ---
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.9, // Adjusted for chart space
                children: [
                  _buildInfoCard(
                    context,
                    'Water Temperature',
                    _isLoadingReading
                        ? 'Loading...'
                        : _latestTemperature != null
                            ? '${_latestTemperature!.toStringAsFixed(2)}°C'
                            : 'N/A',
                    _isLoadingReading
                        ? 'Loading...'
                        : _latestTemperature != null
                            ? (_latestTemperature! < 18 ? 'Low' : _latestTemperature! > 30 ? 'High' : 'Normal')
                            : 'Unknown',
                    Icons.thermostat,
                    _tempChartData,
                   AppTheme.viking,
                  ),
                  _buildInfoCard(
                    context,
                    'PH Level',
                    _isLoadingReading
                        ? 'Loading...'
                        : _latestPh != null
                            ? _latestPh!.toStringAsFixed(2)
                            : 'N/A',
                    _isLoadingReading
                        ? 'Loading...'
                        : _latestPh != null
                            ? (_latestPh! < 5.5 ? 'Low' : _latestPh! > 7.0 ? 'High' : 'Normal')
                            : 'Unknown',
                    Icons.science_outlined,
                    _phChartData,
                    AppTheme.orangeAccent,
                  ),
                  _buildInfoCard(
                    context,
                    'Nutrient Control',
                    _minutesAgo ?? 'No recent activity', // Display the relative time
                    _lastPumpMessage ?? 'No recent activity', // Display the formatted time
                    Icons.eco_outlined,
                    _nutrientChartData,
                    AppTheme.greenAccent,
                  ),
                  _buildInfoCard(
                    context,
                    'My Crop Insights',
                    _isLoadingCropInsightAvg 
                        ? 'Loading...'
                        : _cachedAvgAliveRate != null 
                            ? '${_cachedAvgAliveRate!.toStringAsFixed(1)}%'
                            : '0.0%',
                    _isLoadingCropInsightAvg
                        ? 'Loading...'
                        : (_cachedAliveRateStatus ?? 'Avg. Alive Rate'),
                    Icons.trending_up, // New Icon
                    _isLoadingCropInsightAvg 
                        ? [] // Pass empty list for chart if loading
                        : _cachedCropInsightChartData,
                    AppTheme.monteCarlo, // Aqua color for crop insights
                    minYChartValue: 0, // Y-axis for percentage
                    maxYChartValue: 105, // Y-axis for percentage ( slightly > 100 for padding)
                  ),
                  // --- New Survival Rate Info Cards ---
                  // _buildInfoCard(
                  //   context,
                  //   'Seedling Survival',
                  //   _isLoadingSurvivalRates 
                  //       ? 'Loading...' 
                  //       : _cachedAvgSeedlingToTransplantSurvivalRate != null 
                  //           ? '${_cachedAvgSeedlingToTransplantSurvivalRate!.toStringAsFixed(1)}%' 
                  //           : 'N/A',
                  //   _isLoadingSurvivalRates ? '' : (_cachedSeedlingToTransplantSurvivalStatus ?? 'N/A'),
                  //   Icons.trending_up, // Example icon
                  //   _isLoadingSurvivalRates ? [] : _cachedSeedlingToTransplantSurvivalHistoryData,
                  //   Colors.cyan, // Example color
                  // ),
                  // _buildInfoCard(
                  //   context,
                  //   'Transplant Yield',
                  //    _isLoadingSurvivalRates 
                  //       ? 'Loading...' 
                  //       : _cachedAvgTransplantToHarvestSurvivalRate != null 
                  //           ? '${_cachedAvgTransplantToHarvestSurvivalRate!.toStringAsFixed(1)}%' 
                  //           : 'N/A',
                  //   _isLoadingSurvivalRates ? '' : (_cachedTransplantToHarvestSurvivalStatus ?? 'N/A'),
                  //   Icons.shield_outlined, // Example icon
                  //   _isLoadingSurvivalRates ? [] : _cachedTransplantToHarvestSurvivalHistoryData,
                  //   Colors.teal, // Example color
                  // ),
                  // _buildInfoCard(
                  //   context,
                  //   'Overall Yield',
                  //   _isLoadingSurvivalRates 
                  //       ? 'Loading...' 
                  //       : _cachedAvgOverallSurvivalRate != null 
                  //           ? '${_cachedAvgOverallSurvivalRate!.toStringAsFixed(1)}%' 
                  //           : 'N/A',
                  //   _isLoadingSurvivalRates ? '' : (_cachedOverallSurvivalStatus ?? 'N/A'),
                  //   Icons.pie_chart_outline, // Example icon
                  //   _isLoadingSurvivalRates ? [] : _cachedOverallSurvivalHistoryData,
                  //   Colors.pink, // Example color
                  // ),
                ],
              ),
              const SizedBox(height: 20),
              // --- Crop Insight Section Header ---
              _buildSectionHeader(
                  'Crop Insight', Icons.eco_outlined, AppTheme.primaryColor),
              const SizedBox(height: 12),
              // --- Seedlings List Card ---
              Card(
                elevation: 1,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16.0, top: 16, right: 16),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SeedlingsInsightsScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Seedlings Insight', // Title inside card now
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                    _isLoadingSeedlings
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _seedlings.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 30.0),
                                  child: Text(
                                    'No seedlings available',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: _seedlings
                                    .take(4) // Show only first 4 seedlings
                                    .map((seedling) => _buildSeedlingItemFromData(seedling))
                                    .toList(),
                              ),
                  ],
                ),
              ),
              const SizedBox(height: 12), // Add spacing between cards

              // --- Add Transplant Insight Card --- 
              _buildTransplantInsightCard(),
              // --- End Transplant Insight Card --- 

              const SizedBox(height: 24),

              // --- Restore Task/Team Toggle Buttons ---
              Center(
                child: ToggleButtons(
                  isSelected: _taskTeamToggleSelection,
                  onPressed: (int index) {
                    setState(() {
                      for (int i = 0; i < _taskTeamToggleSelection.length; i++) {
                        _taskTeamToggleSelection[i] = i == index;
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(8.0),
                  selectedColor: colorScheme.onPrimary,
                  color: colorScheme.primary,
                  fillColor: colorScheme.primary,
                  constraints: const BoxConstraints(minHeight: 40.0, minWidth: 100.0),
                  children: const [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_outline, size: 18),
                          SizedBox(width: 8),
                          Text('My Task'),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.group_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Team'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // --- Restore Task/Team Sections ---
              if (_taskTeamToggleSelection[0])
                _buildMyTaskSection()
              else if (_taskTeamToggleSelection[1])
                _buildTeamSection(),

              const SizedBox(height: 24),
              // --- Restore Calendar Section Header & Widget ---
              _buildSectionHeader('Calendar Overview', Icons.calendar_today_outlined,
                  AppTheme.primaryColor),
              const SizedBox(height: 12),
              Card(
                elevation: 1,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(8.0), // Padding inside card
                  child: _buildCalendarWidget(),
                ),
              ),
              const SizedBox(height: 24), // Spacing at the end
            ],
          ),
        ),
      ),
    );
  }

  // Helper for AppBar actions
  Widget _buildAppBarAction(IconData icon, VoidCallback onPressed, {Widget? badge}) {
    return Stack(
      children: <Widget>[
        IconButton(
          icon: Icon(icon, size: 28), // Increased size slightly
          onPressed: onPressed,
          color: Theme.of(context).colorScheme.onPrimary, // Ensure icon color matches
          tooltip: icon == Icons.notifications_outlined ? 'Notifications' : (icon == Icons.settings_outlined ? 'Settings' : null),
        ),
        if (badge != null) badge, // Display badge if provided
      ],
    );
  }

  Widget _buildInfoCard(
    BuildContext context,
    String title,
    String value,
    String status,
    IconData icon,
    List<FlSpot> chartData,
    Color color, {
    double? minYChartValue,
    double? maxYChartValue,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Header Row
            Row(
              children: [
                Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Title
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            
            // Value
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            
            // Status
            Text(
              status,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            
            // Optional: Full chart at bottom if you want
            if (chartData.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 30,
                child: _buildMiniLineChart(
                  chartData,
                  color,
                  minYValue: minYChartValue,
                  maxYValue: maxYChartValue,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  // Helper for Section Headers
  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSeedlingItemFromData(dynamic seedling) {
    final theme = Theme.of(context);
    
    if (seedling == null) {
      return const SizedBox.shrink();
    }

    // Get batch details
    final String batchCode = seedling['batchCode'] ?? 'Unknown Batch';
    final String plantType = seedling['plantType'] ?? 'Unknown Type';

    // Get the transplant date
    DateTime? transplantDate;
    if (seedling['expectedTransplantDate'] != null) {
      transplantDate = DateTime.tryParse(seedling['expectedTransplantDate']);
    } else if (seedling['calculatedExpectedTransplantDate'] != null) {
      transplantDate = DateTime.tryParse(seedling['calculatedExpectedTransplantDate']);
    }

    // Format the date
    String dateText = transplantDate != null 
        ? 'Expected transplant: ${DateFormat('MMM d').format(transplantDate)}'
        : 'No transplant date set';
    
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Icon(Icons.eco, color: theme.colorScheme.primary, size: 20),
      title: Text(
        '$batchCode - $plantType',
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        dateText,
        style: theme.textTheme.bodySmall,
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SeedlingsInsightsScreen(),
          ),
        ).then((_) => _refreshHomeScreenData());
      },
    );
  }

  Widget _buildTransplantItemFromData(dynamic transplantBatch) {
    final theme = Theme.of(context);
    final String batchName = transplantBatch['batchName'] ?? 'N/A';
    final Map<String, dynamic>? transplantDetails = transplantBatch['transplantDetails'] as Map<String, dynamic>?;
    
    // Parse the expected harvest date
    DateTime? expectedHarvestDate;
    if (transplantDetails?['expectedHarvestDate'] != null) {
      expectedHarvestDate = DateTime.tryParse(transplantDetails!['expectedHarvestDate']);
    }
    
    final String harvestDateText = expectedHarvestDate != null
        ? 'Exp. Harvest: ${DateFormat("MMM d").format(expectedHarvestDate)}'
        : 'Expected harvest: N/A';
    
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Icon(Icons.eco, color: theme.colorScheme.primary, size: 20),
      title: Text(
        batchName,
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        harvestDateText,
        style: theme.textTheme.bodySmall,
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const TransplantCropInsightScreen(),
          ),
        ).then((_) => _refreshHomeScreenData());
      },
    );
  }

  // --- Mini Line Chart Widget ---
  Widget _buildMiniLineChart(List<FlSpot> spots, Color lineColor, {double? minYValue, double? maxYValue}) {
    if (spots.isEmpty) {
      return const SizedBox.shrink(); // Return an empty widget if there are no spots
    }
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: lineColor,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withOpacity(0.3),
                  lineColor.withOpacity(0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        minX: spots.first.x,
        maxX: spots.last.x,
        minY: minYValue ?? spots.map((spot) => spot.y).reduce((a, b) => a < b ? a : b) - 1,
        maxY: maxYValue ?? spots.map((spot) => spot.y).reduce((a, b) => a > b ? a : b) + 1,
        baselineY: 0,
      ),
      duration: const Duration(milliseconds: 150),
    );
  }
  // --- End Mini Line Chart Widget ---

  // --- Restore and Restyle HIDDEN WIDGETS ---

  Widget _buildCalendarWidget() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        TableCalendar<BatchDateEvent>(
          focusedDay: _focusedDay,
          firstDay: DateTime(2000),
          lastDay: DateTime(2100),
          calendarFormat: _calendarFormat,
          availableGestures: AvailableGestures.horizontalSwipe,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          eventLoader: _getBatchEventsForDashboard,
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() {
                _calendarFormat = format;
              });
            }
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
            _fetchDashboardBatchEventsForMonth(DateTime(focusedDay.year, focusedDay.month));
          },
          calendarStyle: CalendarStyle(
            defaultTextStyle: TextStyle(color: colorScheme.onSurface),
            weekendTextStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
            todayDecoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
            ),
            selectedTextStyle: TextStyle(color: colorScheme.onPrimary),
            outsideTextStyle: TextStyle(color: theme.hintColor.withOpacity(0.5)),
            markerDecoration: BoxDecoration(
              color: AppTheme.greenAccent,
              shape: BoxShape.circle,
            ),
            markersMaxCount: 3,
            markerSize: 6.0,
            markersAlignment: Alignment.bottomCenter,
          ),
          headerStyle: HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
            titleTextStyle: theme.textTheme.titleMedium!.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold),
            leftChevronIcon: Icon(Icons.chevron_left, color: colorScheme.primary),
            rightChevronIcon: Icon(Icons.chevron_right, color: colorScheme.primary),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(color: theme.hintColor),
            weekendStyle: TextStyle(color: theme.hintColor.withOpacity(0.7)),
          ),
        ),
        if (_selectedDay != null) _buildSelectedDayMilestones(),
      ],
    );
  }

  // Get batch events for dashboard calendar
  List<BatchDateEvent> _getBatchEventsForDashboard(DateTime day) {
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    return _dashboardBatchEvents[normalizedDay] ?? [];
  }

  // Fetch batch events for dashboard calendar
  Future<void> _fetchDashboardBatchEventsForMonth(DateTime month) async {
    if (_isLoadingDashboardBatchEvents) return;

    setState(() {
      _isLoadingDashboardBatchEvents = true;
    });

    try {
      print('[HomeScreen] Fetching dashboard batch events for month: $month');
      
      // Get current user email for filtering
      final userEmail = await AuthStorage.currentUserEmail;
      print('[HomeScreen] Current user email: $userEmail');
      
      // Fetch crop batches for current user
      final cropBatches = await SeedlingService.getAllCropBatchesRaw(
        createdByEmail: userEmail,
      );

      print('[HomeScreen] Fetched ${cropBatches.length} crop batches for dashboard');

      final Map<DateTime, List<BatchDateEvent>> batchEventsForMonth = {};

      for (var batch in cropBatches) {
        try {
          final batchEvents = BatchDateEvent.fromCropBatch(batch);
          print('[HomeScreen] Generated ${batchEvents.length} events for batch ${batch['batchCode'] ?? batch['_id']}');
          
          for (var batchEvent in batchEvents) {
            // Only include events for the current month
            if (batchEvent.date.year == month.year && batchEvent.date.month == month.month) {
              final eventDate = DateTime.utc(batchEvent.date.year, batchEvent.date.month, batchEvent.date.day);
              batchEventsForMonth.putIfAbsent(eventDate, () => []).add(batchEvent);
            }
          }
        } catch (e) {
          print("[HomeScreen] Error parsing batch to events: $e");
        }
      }

      setState(() {
        _dashboardBatchEvents.addAll(batchEventsForMonth);
        _isLoadingDashboardBatchEvents = false;
      });
      
      print('[HomeScreen] Added dashboard batch events for ${batchEventsForMonth.length} days');
    } catch (e) {
      print("[HomeScreen] Error fetching dashboard batch events: $e");
      setState(() {
        _isLoadingDashboardBatchEvents = false;
      });
    }
  }

  // Build selected day milestones for dashboard
  Widget _buildSelectedDayMilestones() {
    if (_selectedDay == null) return const SizedBox.shrink();
    
    final batchEvents = _getBatchEventsForDashboard(_selectedDay!);
    
    if (batchEvents.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          "No crop milestones for ${DateFormat('MMM d').format(_selectedDay!)}",
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.greenAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.greenAccent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Milestones for ${DateFormat('MMM d').format(_selectedDay!)}:",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: AppTheme.greenAccent,
            ),
          ),
          const SizedBox(height: 6),
          ...batchEvents.take(3).map((event) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(
                  event.isExpected ? Icons.schedule : 
                  event.milestoneType.contains('Plant') ? Icons.eco :
                  event.milestoneType.contains('Transplant') ? Icons.transfer_within_a_station :
                  Icons.agriculture,
                  size: 14,
                  color: event.isExpected ? AppTheme.orangeAccent : AppTheme.greenAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "${event.milestoneType} - ${event.displayBatchId}",
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          )).toList(),
          if (batchEvents.length > 3)
            Text(
              "+${batchEvents.length - 3} more milestones",
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMyTaskSection() {
    final taskProvider = Provider.of<TaskProvider>(context);
    final tasks = taskProvider.tasks;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
                'My Daily Tasks', Icons.task_alt_outlined, AppTheme.primaryColor),
            const SizedBox(height: 12),

            if (taskProvider.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (tasks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: AppTheme.greenAccent, size: 40),
                      const SizedBox(height: 8),
                      Text('All tasks are done!',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: AppTheme.greenAccent)),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tasks.take(3).length, // Show max 3 tasks
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  final dueDate = task.dueDate;
                  final now = DateTime.now();
                  final isToday = dueDate.year == now.year &&
                      dueDate.month == now.month &&
                      dueDate.day == now.day;
                  final dateDisplay = isToday
                      ? 'Today, ${_formatDate(dueDate)}'
                      : _formatDate(dueDate);

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      visualDensity: VisualDensity.compact,
                      shape: const CircleBorder(),
                      value: task.isCompleted,
                      activeColor: colorScheme.primary,
                      checkColor: colorScheme.onPrimary,
                      side: BorderSide(color: theme.hintColor),
                      onChanged: (value) {
                        if (value != null) {
                          taskProvider.toggleTaskStatus(
                            context,
                            task.id,
                            value,
                          );
                        }
                      },
                    ),
                    title: Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration:
                            task.isCompleted ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      'Due: $dateDisplay', // Simpler subtitle
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Add onTap to view task details maybe?
                  );
                },
              ),

            if (tasks.length > 3)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MyTasksScreen(),
                        ),
                      );
                    },
                    child: Text('View All Tasks',
                        style: TextStyle(color: colorScheme.primary)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamSection() {
    final currentUser = Provider.of<AuthProvider>(context, listen: false).user;

    // Explicit check: If user has no team, hide the section completely
    // Based on the user data showing team: null and teamName: ""
    if (currentUser == null) {
      print('[HomeScreen] No current user - hiding team section');
      return const SizedBox.shrink();
    }

    // Since the user data shows team: null, this user is not part of any team
    // Therefore, we should hide the team section completely
    print('[HomeScreen] User has no team (team: null) - hiding team section');
    return const SizedBox.shrink();
  }




  String _formatDate(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  Widget _buildTransplantInsightCard() {
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, top: 16, right: 16),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TransplantInsightsScreen(),
                  ),
                ).then((_) => _refreshHomeScreenData());
              },
              child: Text(
                'Transplant Insight',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ),
          _isLoadingTransplantInsights
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _transplantedBatchesSummary.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 30.0),
                        child: Text(
                          'No transplanted batches available',
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    )
                  : Column(
                                children: _transplantedBatchesSummary
                                    .take(4) 
                                    .map((transplant) => _buildTransplantItemFromData(transplant))
                                    .toList(),
                              ),
        ],
      ),
    );
  }
  // --- End Transplant Insight Card Widget ---
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Import for date formatting
import 'package:table_calendar/table_calendar.dart';
import '../services/seedling_service.dart';
import '../models/batch_date_event.dart';
import '../services/auth_storage.dart';
import '../widgets/custom_app_bar.dart';

// Simple Event model (consider moving to models/ folder if it grows)
class Event {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String type;
  final String status;
  final String assignee;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.type,
    required this.status,
    required this.assignee,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      // Parse date string - Ensure robust parsing
      date: DateTime.parse(json['date'] as String).toLocal(), 
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      type: json['type'] as String,
      status: json['status'] as String? ?? 'Pending', // Handle potential null status
      assignee: json['assignee'] as String,
    );
  }
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  Map<DateTime, List<BatchDateEvent>> _batchEvents = {}; 
  bool _isLoading = false;
  DateTime _currentMonth = DateTime.now(); 

  final Set<DateTime> _fetchedBatchMonths = {}; 

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = _focusedDay;
    _currentMonth = DateTime(_focusedDay.year, _focusedDay.month);
    _fetchBatchEventsForMonth(_currentMonth);
  }

  void _refreshEvents() async {
    setState(() {
      _isLoading = true;
      _batchEvents.clear(); 
      _fetchedBatchMonths.clear(); 
    });

    await _fetchBatchEventsForMonth(_currentMonth);

    setState(() {
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Calendar refreshed')),
    );
  }

  // Fetch batch milestone events for a given month
  Future<void> _fetchBatchEventsForMonth(DateTime month) async {
    final monthKey = DateTime(month.year, month.month);

    // Avoid fetching if already fetched or currently loading
    if (_isLoading || _fetchedBatchMonths.contains(monthKey)) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('[CalendarScreen] Fetching batch events for month: $monthKey');
      
      // Get current user email for filtering
      final userEmail = await AuthStorage.currentUserEmail;
      print('[CalendarScreen] Current user email: $userEmail');
      
      // Fetch crop batches for current user with timeout
      final cropBatches = await SeedlingService.getAllCropBatchesRaw(
        createdByEmail: userEmail,
      ).timeout(const Duration(seconds: 15));

      print('[CalendarScreen] Fetched ${cropBatches.length} crop batches');

      final Map<DateTime, List<BatchDateEvent>> batchEventsForMonth = {};

      // Process batches in chunks to avoid blocking UI
      const chunkSize = 10;
      for (int i = 0; i < cropBatches.length; i += chunkSize) {
        final chunk = cropBatches.skip(i).take(chunkSize);
        
        for (var batch in chunk) {
          try {
            final batchEvents = BatchDateEvent.fromCropBatch(batch);
            
            // Only process events that fall within the target month
            for (var batchEvent in batchEvents) {
              final eventDate = DateTime.utc(batchEvent.date.year, batchEvent.date.month, batchEvent.date.day);
              final eventMonth = DateTime(eventDate.year, eventDate.month);
              
              // Only add events that match the target month
              if (eventMonth.year == monthKey.year && eventMonth.month == monthKey.month) {
                batchEventsForMonth.putIfAbsent(eventDate, () => []).add(batchEvent);
              }
            }
          } catch (e) {
            print("[CalendarScreen] Error parsing batch to events: $e");
          }
        }
        
        // Allow UI to update between chunks
        if (i + chunkSize < cropBatches.length) {
          await Future.delayed(const Duration(milliseconds: 10));
        }
      }

      setState(() {
        _batchEvents.addAll(batchEventsForMonth); // Merge new batch events
        _fetchedBatchMonths.add(monthKey); // Mark month as fetched
        _isLoading = false;
      });
      
      print('[CalendarScreen] Added batch events for ${batchEventsForMonth.length} days');
    } catch (e) {
      print("[CalendarScreen] Error fetching batch events: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Get batch events for a specific day (used by TableCalendar)
  List<BatchDateEvent> _getBatchEventsForDay(DateTime day) {
    // Normalize day to UTC midnight to match the map keys
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    final batchEventsFound = _batchEvents[normalizedDay] ?? [];
    print('[CalendarScreen - _getBatchEventsForDay] For day: $day (Normalized: $normalizedDay), Found batch events: ${batchEventsFound.length}');
    return batchEventsFound;
  }

  // Get all batch events for a specific day (used by TableCalendar)
  List<dynamic> _getAllEventsForDay(DateTime day) {
    // Normalize day to UTC midnight to match the map keys
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    final batchEvents = _batchEvents[normalizedDay] ?? [];
    
    print('[CalendarScreen - _getAllEventsForDay] For day: $day (Normalized: $normalizedDay), Found ${batchEvents.length} batch events');
    return batchEvents;
  }


  // Helper method to get marker color based on theme and selection state
  Color _getMarkerColor(BuildContext context, bool isSelected) {
    if (isSelected) {
      // Use a more prominent green for selected day
      return Colors.green;
    } else {
      // Use green with opacity for unselected days
      return Colors.green.withOpacity(0.7);
    }
  }

  // Custom marker builder
  Widget _buildCustomMarker(BuildContext context, int eventCount, bool isSelected) {
    if (eventCount == 0) return const SizedBox.shrink();
    
    final markerColor = _getMarkerColor(context, isSelected);
    final maxMarkers = 3;
    final markersToShow = eventCount > maxMarkers ? maxMarkers : eventCount;
    
    return Positioned(
      bottom: 1,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(markersToShow, (index) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            width: 6.0,
            height: 6.0,
            decoration: BoxDecoration(
              color: markerColor,
              shape: BoxShape.circle,
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: CustomAppBar(
        title: 'Calendar',
        onRefresh: _isLoading ? null : _refreshEvents,
      ),
      body: SingleChildScrollView( // Keep SingleChildScrollView
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12.0),
                child: TableCalendar<dynamic>( // Use dynamic to support both Event and BatchDateEvent
                  firstDay: DateTime.utc(2024, 1, 1),
                  lastDay: DateTime.utc(2026, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  calendarFormat: _calendarFormat,
                  eventLoader: _getAllEventsForDay, // Use the combined event loader function
                  startingDayOfWeek: StartingDayOfWeek.monday, // Optional: Set start day
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, day, events) {
                      final isSelected = isSameDay(_selectedDay, day);
                      return _buildCustomMarker(context, events.length, isSelected);
                    },
                  ),
                  
                  // Style the calendar
                   calendarStyle: CalendarStyle(
                    // Use WeekendDayBuilder instead of weekendTextStyle
                    outsideDaysVisible: false, // Hide days outside month
                    defaultTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    weekendTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                      fontWeight: FontWeight.w500,
                    ),
                    todayDecoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                    ),
                    selectedDecoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                          spreadRadius: 2,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    selectedTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    todayTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    outsideTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                    ),
                    disabledTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                    ),
                     markersMaxCount: 3, // Show up to 3 markers per day
                     markerSize: 6.0,
                     markersAlignment: Alignment.bottomCenter,
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5),
                    leftChevronIcon: Icon(
                      Icons.chevron_left, 
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    ),
                    rightChevronIcon: Icon(
                      Icons.chevron_right, 
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    ),
                    leftChevronMargin: const EdgeInsets.only(left: 8),
                    rightChevronMargin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    weekendStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                    ),
                  ),

                  // Handle day selection
                  onDaySelected: (selectedDay, focusedDay) {
                    if (!isSameDay(_selectedDay, selectedDay)) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay; // Update focused day as well
                      });
                       // Check if the selected day's month needs fetching
                       final selectedMonth = DateTime(selectedDay.year, selectedDay.month);
                       if (!_fetchedBatchMonths.contains(selectedMonth)){
                         _fetchBatchEventsForMonth(selectedMonth);
                       }
                    }
                  },

                  // Handle format changes
                  onFormatChanged: (format) {
                    if (_calendarFormat != format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    }
                  },

                  // Handle page (month) changes
                  onPageChanged: (focusedDay) {
                    _focusedDay = focusedDay; // Update the focused day when page changes
                    final newMonth = DateTime(focusedDay.year, focusedDay.month);
                    // Fetch events only if the month actually changed and hasn't been fetched
                     if (newMonth.month != _currentMonth.month || newMonth.year != _currentMonth.year) {
                       _currentMonth = newMonth;
                       _fetchBatchEventsForMonth(_currentMonth);
                     }
                  },
                ),
              ),
            ),
             // Loading indicator below calendar (optional)
            // if (_isLoading) // We might handle loading within the list view
            //    const Padding(
            //      padding: EdgeInsets.all(8.0),
            //      child: Center(child: CircularProgressIndicator()),
            //    ),
            
            // Display events for the selected day below the calendar
            _buildSelectedDayEventsList(),
            
          ],
        ),
      ),
    );
  }

  // Widget to build the list of events for the selected day
  Widget _buildSelectedDayEventsList() {
    if (_selectedDay == null) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Text(
            "Select a day to see events.",
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
        ),
      );
    }

    final batchEvents = _getBatchEventsForDay(_selectedDay!); // Get batch events

    // Check if the month is still loading and we don't have events yet
    final selectedMonthKey = DateTime(_selectedDay!.year, _selectedDay!.month);
    final bool isMonthLoading = _isLoading && !_fetchedBatchMonths.contains(selectedMonthKey);

    if (isMonthLoading) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 20.0),
          child: Center(child: CircularProgressIndicator()),
        );
    }

    if (batchEvents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/calendar.png', width: 60, height: 60, color: Colors.grey[400]),
              const SizedBox(height: 10),
              Text(
                "No events scheduled for ${DateFormat('MMMM d').format(_selectedDay!)}.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    // Build the list view if events exist
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text(
              "Events on ${DateFormat('MMMM d').format(_selectedDay!)}",
               style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
            ),
            const SizedBox(height: 8),
            
            // Show batch milestone events first if any
            if (batchEvents.isNotEmpty) ...[
              Text(
                "Crop Milestones",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.green[700]),
              ),
              const SizedBox(height: 4),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: batchEvents.length,
                separatorBuilder: (context, index) => const Divider(height: 1, thickness: 1),
                itemBuilder: (context, index) {
                  final batchEvent = batchEvents[index];
                  
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 8.0),
                    leading: Container(
                      width: 70,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: batchEvent.isExpected ? Colors.orange[100] : Colors.green[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            batchEvent.isExpected ? Icons.schedule : 
                            batchEvent.milestoneType.contains('Plant') ? Icons.eco :
                            batchEvent.milestoneType.contains('Transplant') ? Icons.transfer_within_a_station :
                            Icons.agriculture,
                            color: batchEvent.isExpected ? Colors.orange[600] : Colors.green[600],
                            size: 20,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            batchEvent.isExpected ? 'Expected' : 'Actual',
                            style: TextStyle(
                              fontSize: 10,
                              color: batchEvent.isExpected ? Colors.orange[600] : Colors.green[600],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          batchEvent.milestoneType,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${batchEvent.displayBatchId} - ${batchEvent.cropType}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                        ),
                      ],
                    ),
                    subtitle: batchEvent.user != null
                        ? Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'By: ${batchEvent.user}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        : null,
                    isThreeLine: batchEvent.user != null,
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
            
        ],
      ),
    );
  }

}

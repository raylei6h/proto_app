import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proto_app/services/firebase_service.dart';
import 'package:proto_app/schedule_model.dart';
import 'package:intl/intl.dart';
import 'package:proto_app/pages/create_page.dart';

class SchedPage extends StatefulWidget {
  final List<Schedule> schedules;
  const SchedPage({super.key, required this.schedules});

  @override
  State<SchedPage> createState() => _SchedPageState();
}

class _SchedPageState extends State<SchedPage> {
  Timer? _timer;
  late Future<List<Schedule>> _futureSchedules;
  String _filterOption = 'All'; // All, Upcoming, Past

  @override
  void initState() {
    super.initState();
    _loadSchedules();
    // Update countdown every minute
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      setState(() {});
    });
  }

  void _loadSchedules() {
    setState(() {
      _futureSchedules = FirebaseService.readAllSchedules();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _getCountdownText(DateTime dateTime) {
    final now = DateTime.now();
    final diff = dateTime.difference(now);

    if (diff.isNegative) {
      return "Feeding time passed!";
    } else if (diff.inMinutes < 60) {
      return "Feeding in ${diff.inMinutes} min";
    } else if (diff.inHours < 24) {
      final hours = diff.inHours;
      final minutes = diff.inMinutes.remainder(60);
      return "Feeding in ${hours}h ${minutes}m";
    } else {
      final days = diff.inDays;
      return "Feeding in $days day${days > 1 ? 's' : ''}";
    }
  }

  List<Schedule> _filterSchedules(List<Schedule> schedules) {
    final now = DateTime.now();
    switch (_filterOption) {
      case 'Upcoming':
        return schedules.where((s) => s.dateTime.isAfter(now)).toList();
      case 'Past':
        return schedules.where((s) => s.dateTime.isBefore(now)).toList();
      default:
        return schedules;
    }
  }

  Future<void> _deleteSchedule(Schedule schedule) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Schedule'),
        content: Text('Are you sure you want to delete the feeding schedule for ${schedule.petName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && schedule.firestoreId != null) {
      await FirebaseService.deleteSchedule(schedule.firestoreId!);
      _loadSchedules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Schedule deleted'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _editSchedule(Schedule schedule) async {
    if (schedule.firestoreId == null) return;

    final result = await Navigator.push<Schedule>(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePage(
          onSave: (updatedSchedule) {},
          schedules: widget.schedules,
          editMode: true,
          scheduleToEdit: schedule,
        ),
      ),
    );

    if (result != null && result.firestoreId != null) {
      await FirebaseService.updateSchedule(result.firestoreId!, result);
      _loadSchedules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Schedule updated'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0XFF637AB9),
      appBar: AppBar(
        backgroundColor: const Color(0XFFF4EBD3),
        title: const Text(
          'Feeding History',
          style: TextStyle(color: Color(0xFF2C3E6F), fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C3E6F)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF2C3E6F)),
            onPressed: _loadSchedules,
            tooltip: 'Refresh',
          ),
        ],
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0x40F4EBD3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.history,
                      size: 40,
                      color: Color(0XFFF4EBD3),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Schedule History',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0XFFF4EBD3),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'View all your pet feeding schedules',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0XFFD9D9D9),
                    ),
                  ),
                ],
              ),
            ),

            // Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildFilterChip('All'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Upcoming'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Past'),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Schedule List
            Expanded(
              child: FutureBuilder<List<Schedule>>(
                future: _futureSchedules,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0XFFF4EBD3)),
                      ),
                    );
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 64, color: Color(0XFFF4EBD3)),
                          const SizedBox(height: 16),
                          Text(
                            "Error: ${snapshot.error}",
                            style: const TextStyle(color: Color(0XFFF4EBD3)),
                          ),
                        ],
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.pets_outlined,
                            size: 80,
                            color: const Color(0XFFF4EBD3).withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "No schedules yet!",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0XFFF4EBD3),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Create your first feeding schedule",
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0XFFD9D9D9),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    final allSchedules = snapshot.data!
                      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
                    final filteredSchedules = _filterSchedules(allSchedules);

                    if (filteredSchedules.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: const Color(0XFFF4EBD3).withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No $_filterOption schedules',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Color(0XFFF4EBD3),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: filteredSchedules.length,
                      itemBuilder: (context, index) {
                        final s = filteredSchedules[index];
                        final isPast = s.dateTime.isBefore(DateTime.now());
                        final formatted = DateFormat('MMM dd, yyyy • hh:mm a').format(s.dateTime);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: isPast
                                      ? [Colors.grey.shade300, Colors.grey.shade200]
                                      : [Colors.white, const Color(0xFFF8F9FA)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: isPast
                                                ? Colors.grey.withOpacity(0.3)
                                                : Colors.teal.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            Icons.pets,
                                            color: isPast ? Colors.grey : Colors.teal,
                                            size: 28,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s.petName,
                                                style: TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold,
                                                  color: isPast ? Colors.grey.shade600 : const Color(0xFF2C3E6F),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    _getFoodIcon(s.option),
                                                    size: 16,
                                                    color: isPast ? Colors.grey : Colors.orange,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      s.option,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        color: isPast ? Colors.grey.shade600 : Colors.grey.shade700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isPast)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                                onPressed: () => _editSchedule(s),
                                                tooltip: 'Edit',
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                                onPressed: () => _deleteSchedule(s),
                                                tooltip: 'Delete',
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isPast
                                            ? Colors.grey.shade100
                                            : const Color(0xFFF0F8FF),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.access_time,
                                            size: 18,
                                            color: isPast ? Colors.grey : Colors.blue,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              formatted,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                                color: isPast ? Colors.grey.shade600 : Colors.blue.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isPast
                                            ? Colors.red.shade50
                                            : Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isPast ? Colors.red.shade200 : Colors.green.shade200,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isPast ? Icons.check_circle : Icons.upcoming,
                                            size: 16,
                                            color: isPast ? Colors.red : Colors.green,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _getCountdownText(s.dateTime),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: isPast ? Colors.red.shade700 : Colors.green.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterOption == label;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterOption = label;
        });
      },
      backgroundColor: const Color(0x40F4EBD3),
      selectedColor: const Color(0XFFF4EBD3),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF2C3E6F) : const Color(0XFFD9D9D9),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      checkmarkColor: const Color(0xFF2C3E6F),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  IconData _getFoodIcon(String option) {
    switch (option) {
      case 'Dry food w/ water':
        return Icons.restaurant_menu;
      case 'Dry food w/o water':
        return Icons.restaurant;
      case 'Water':
        return Icons.water_drop;
      default:
        return Icons.fastfood;
    }
  }
}
import 'package:flutter/material.dart';
import 'package:proto_app/pages/sched_page.dart';
import 'package:proto_app/schedule_model.dart';
import 'package:proto_app/services/firebase_service.dart';
import 'package:proto_app/services/notification_service.dart';
import 'package:intl/intl.dart';


class CreatePage extends StatefulWidget {
  final Function(Schedule) onSave;
  final List<Schedule> schedules;
  final bool editMode;
  final Schedule? scheduleToEdit;

  const CreatePage({
    super.key,
    required this.onSave,
    required this.schedules,
    this.editMode = false,
    this.scheduleToEdit,
  });

  @override 
  State<CreatePage> createState() => _CreatePageState();
}


class _CreatePageState extends State<CreatePage> {
  final _titleController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _selectedOption = 'Dry food w/ water';
  bool _isSaving = false;

  final List<String> _options = [
    'Dry food w/ water',
    'Dry food w/o water',
    'Water',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.editMode && widget.scheduleToEdit != null) {
      _titleController.text = widget.scheduleToEdit!.petName;
      _selectedDate = widget.scheduleToEdit!.dateTime;
      _selectedTime = TimeOfDay.fromDateTime(widget.scheduleToEdit!.dateTime);
      _selectedOption = widget.scheduleToEdit!.option;
    }
  }


  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      );

      if (picked != null) setState(() => _selectedDate = picked);

  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      );
      if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _saveSchedule() async {
    if (_selectedDate == null || _selectedTime == null || _titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final DateTime dateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    if (widget.editMode && widget.scheduleToEdit != null) {
      // Update existing schedule
      final updatedSchedule = Schedule(
        id: widget.scheduleToEdit!.id,
        petName: _titleController.text,
        option: _selectedOption,
        dateTime: dateTime,
        firestoreId: widget.scheduleToEdit!.firestoreId,
      );
      
      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.pop(context, updatedSchedule);
      }
    } else {
      // Create new schedule
      try {
        print('💾 Creating new schedule for ${_titleController.text}...');
        final newSchedule = Schedule(
          petName: _titleController.text,
          option: _selectedOption,
          dateTime: dateTime,
        );

        print('📤 Saving to Firestore...');
        final firestoreId = await FirebaseService.addSchedule(newSchedule);
        print('✅ Saved to Firestore with ID: $firestoreId');
        
        // Generate a unique integer ID for notifications from the firestore ID
        // Use smaller range to allow multiplication by 100 for notification variants
        final notificationId = firestoreId.hashCode.abs() % 10000000; // Max 10 million, allows *100
        
        // Schedule notification
        final scheduleWithIds = Schedule(
          id: notificationId,
          petName: newSchedule.petName,
          option: newSchedule.option,
          dateTime: newSchedule.dateTime,
          firestoreId: firestoreId,
        );
        
        print('Scheduling notification with ID: $notificationId for ${newSchedule.petName} at ${newSchedule.dateTime}');
        
        await NotificationService.scheduleNotification(scheduleWithIds);
        
        if (mounted) {
          setState(() => _isSaving = false);
          Navigator.pop(context, true); // Return true to indicate success
        }
      } catch (e) {
        print('❌ Error saving schedule: $e');
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error saving schedule: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
        // Still pop back even on error, but return false
        if (mounted) {
          Navigator.pop(context, false);
        }
      }
    }
  } 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0XFF637AB9),
       appBar: AppBar(
        backgroundColor: const Color(0XFFF4EBD3),
        title: Text(
          widget.editMode ? 'Edit Schedule' : 'Create Schedule',
          style: const TextStyle(color: Color(0xFF2C3E6F), fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C3E6F)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (!widget.editMode)
            IconButton(
              icon: const Icon(Icons.list, color: Color(0xFF2C3E6F)),
              onPressed: () {
                Navigator.push(
                  context, 
                  MaterialPageRoute(
                    builder: (context) => SchedPage(schedules: widget.schedules)),
                  );
              },
              tooltip: 'View All Schedules',
            ),
        ],
        elevation: 0,
       ),

       body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Section
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0x40F4EBD3),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.pets,
                          size: 50,
                          color: Color(0XFFF4EBD3),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.editMode ? "Edit Feeding Schedule" : "Create Feeding Schedule",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0XFFF4EBD3),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.editMode ? "Update your pet's meal time" : "Set up a meal time for your furry friend",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0XFFD9D9D9),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Pet Name Card
                _buildSectionCard(
                  title: "Pet Name",
                  icon: Icons.pets,
                  child: TextField(
                    controller: _titleController,
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      hintText: 'Enter your pet\'s name',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      prefixIcon: const Icon(Icons.edit, color: Colors.teal),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Date and Time Card
                _buildSectionCard(
                  title: "Feeding Date & Time",
                  icon: Icons.schedule,
                  child: Column(
                    children: [
                      // Date Picker
                      InkWell(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.teal.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.calendar_today, color: Colors.teal, size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Date',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedDate == null
                                          ? 'Select date'
                                          : DateFormat('EEEE, MMMM dd, yyyy').format(_selectedDate!),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Time Picker
                      InkWell(
                        onTap: _pickTime,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.access_time, color: Colors.orange, size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Time',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedTime == null
                                          ? 'Select time'
                                          : _selectedTime!.format(context),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Feeding Option Card
                _buildSectionCard(
                  title: "Feeding Option",
                  icon: Icons.restaurant,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonFormField<String>(
                      value: _selectedOption,
                      items: _options.map((opt) {
                        IconData icon;
                        Color iconColor;
                        switch (opt) {
                          case 'Dry food w/ water':
                            icon = Icons.restaurant_menu;
                            iconColor = Colors.brown;
                            break;
                          case 'Dry food w/o water':
                            icon = Icons.restaurant;
                            iconColor = Colors.orange;
                            break;
                          case 'Water':
                            icon = Icons.water_drop;
                            iconColor = Colors.blue;
                            break;
                          default:
                            icon = Icons.fastfood;
                            iconColor = Colors.grey;
                        }
                        return DropdownMenuItem(
                          value: opt,
                          child: Row(
                            children: [
                              Icon(icon, color: iconColor, size: 20),
                              const SizedBox(width: 12),
                              Text(opt),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedOption = val!),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.teal),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Save/Update Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveSchedule,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0XFFF4EBD3),
                      foregroundColor: const Color(0xFF2C3E6F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator()
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                widget.editMode ? Icons.check_circle : Icons.save,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                widget.editMode ? 'Update Schedule' : 'Save Schedule',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
       ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0XFFF4EBD3), size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0XFFF4EBD3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}
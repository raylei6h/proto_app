import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:proto_app/pages/create_page.dart';
import 'package:proto_app/pages/camera_page.dart';
import 'package:proto_app/schedule_database.dart';
import 'package:proto_app/schedule_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:proto_app/services/firebase_service.dart';
import 'package:proto_app/services/notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Schedule>> _futureSchedules;
  final List<Schedule> _schedules = [];

  void _addSchedule(Schedule schedule) {
    if (mounted) {
      setState(() {
        _schedules.add(schedule);
        _loadSchedules(); // Refresh the list
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSchedules();
  }

  void _loadSchedules() {
    if (mounted) {
      setState(() {
        _futureSchedules = FirebaseService.readAllSchedules();
      });
    }
  }

  Future<void> _deleteSchedule(Schedule schedule) async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
      print('🗑️ Deleting schedule for ${schedule.petName}...');
      await FirebaseService.deleteSchedule(schedule.firestoreId!);
      print('✅ Deleted from Firestore');
      
      if (schedule.id != null) {
        await NotificationService.cancelNotification(schedule.id!);
      }
      
      // Force reload with new Future
      if (mounted) {
        print('🔄 Refreshing schedule list...');
        setState(() {
          _futureSchedules = FirebaseService.readAllSchedules();
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Schedule deleted successfully!'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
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
          onSave: (updatedSchedule) {
            // This will be handled differently for edit mode
          },
          schedules: _schedules,
          editMode: true,
          scheduleToEdit: schedule,
        ),
      ),
    );

    if (result != null && result.firestoreId != null) {
      await FirebaseService.updateSchedule(result.firestoreId!, result);
      // Cancel old notification and schedule new one
      if (result.id != null) {
        await NotificationService.cancelNotification(result.id!);
        await NotificationService.scheduleNotification(result);
      }
      _loadSchedules(); // Refresh the list
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Schedule updated successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // waiting for auth
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;
        // if not signed in, show auth form
        if (user == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFF4EBD3),
            body: SafeArea(
              child: SingleChildScrollView(child: AuthForm()),
            ),
          );
        }

        // Signed in: show existing home UI
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0XFF637AB9),
                  Color(0XFF7B8EC8),
                  Color(0XFF637AB9),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Modern App Bar
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Icon(
                          Icons.pets,
                          color: Color(0XFFF4EBD3),
                          size: 32,
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.refresh, color: Color(0XFFF4EBD3)),
                              onPressed: _loadSchedules,
                              tooltip: 'Refresh',
                              iconSize: 28,
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: Color(0XFFF4EBD3)),
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CreatePage(onSave: _addSchedule, schedules: _schedules)),
                                );
                                
                                print('Result from create page: $result');
                                
                                if (result == true && mounted) {
                                  setState(() {
                                    _futureSchedules = FirebaseService.readAllSchedules();
                                  });
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Schedule created successfully!'),
                                      backgroundColor: Colors.green,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                              tooltip: 'Add Schedule',
                              iconSize: 28,
                            ),
                            IconButton(
                              icon: const Icon(Icons.logout, color: Color(0XFFF4EBD3)),
                              onPressed: () async {
                                await FirebaseService.signOut();
                              },
                              tooltip: 'Logout',
                              iconSize: 28,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Welcome Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Color(0XFFF4EBD3),
                              Colors.white,
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            "Welcome Back!",
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0XFFF4EBD3).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.favorite, color: Color(0XFFF4EBD3), size: 18),
                              SizedBox(width: 8),
                              Text(
                                "Happy bellies, healthier paws!",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Color(0XFFF4EBD3),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Feature Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0XFFF4EBD3),
                            const Color(0XFFF4EBD3).withOpacity(0.9),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0XFF637AB9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome,
                                  color: Color(0XFFF4EBD3),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                "Smart Timing & Alerts",
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0XFF555879),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Set meal times, control portions, and get reminders to keep your pet fed and happy!",
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: Color(0XFF555879),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildFeatureTag(Icons.schedule, "Scheduling"),
                              const SizedBox(width: 8),
                              _buildFeatureTag(Icons.notifications_active, "Alerts"),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Upcoming Schedules Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.event_note, color: Color(0XFFF4EBD3), size: 28),
                            SizedBox(width: 10),
                            Text(
                              "Upcoming Schedules",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0XFFF4EBD3),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Schedules List
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.only(top: 8),
                    child: FutureBuilder<List<Schedule>>(
                  key: ValueKey(_futureSchedules.hashCode),
                  future: _futureSchedules,
                  builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting){
              return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No upcoming schedules!"));
              } else {
                final schedules = snapshot.data!;
                final upcoming = schedules
                  .where((s) => s.dateTime.isAfter(DateTime.now()))
                  .toList()
                ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

                if (upcoming.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 80,
                          color: const Color(0XFFF4EBD3).withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "No upcoming schedules!",
                          style: TextStyle(
                            fontSize: 18,
                            color: Color(0XFFF4EBD3),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: upcoming.length,
                  itemBuilder: (context, index) {
                    final s = upcoming[index];
                    final formatted = DateFormat('MMM dd, yyyy • hh:mm a').format(s.dateTime);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [Colors.white, Color(0xFFF8F9FA)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.pets,
                                    color: Colors.teal,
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
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2C3E6F),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            _getFoodIcon(s.option),
                                            size: 14,
                                            color: Colors.orange,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            s.option,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.access_time,
                                            size: 14,
                                            color: Colors.blue,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            formatted,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: Colors.green.shade200,
                                          ),
                                        ),
                                        child: LiveCountdown(dateTime: s.dateTime),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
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
                ),
              ],
            ),
          ),
        ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CameraPage()),
              );
            },
            backgroundColor: const Color(0XFF2C3E6F),
            child: const Icon(Icons.camera_alt, color: Color(0XFFF4EBD3)),
          ),
      );
      },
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

  Widget _buildFeatureTag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0XFF637AB9).withOpacity(0.2),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0XFF637AB9)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0XFF637AB9),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class AuthForm extends StatefulWidget {
  const AuthForm({super.key});

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  void _showMessage(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      if (mounted) {
        _showMessage('Please enter email and password');
      }
      return;
    }

    if (mounted) setState(() => _loading = true);
    try {
      if (_isLogin) {
        await FirebaseService.signIn(email, pass);
        if (mounted) _showMessage('Signed in');
      } else {
        await FirebaseService.register(email, pass);
        if (mounted) _showMessage('Account created');
      }
    } on Exception catch (e) {
      if (mounted) _showMessage('Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF4EBD3),
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          
          // Logo at top
          Image.asset(
            'assets/images/app_logo.png',
            height: 80,
          ),
          
          const SizedBox(height: 40),
          
          // Cat and dog illustration
          Image.asset(
            'assets/images/get_started_pic.png',
            height: 180,
          ),
          
          const SizedBox(height: 40),
          
          // Welcome text
          Text(
            _isLogin ? 'Welcome\nBack, Friend!' : 'Create Your\nAccount!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2C3E6F),
              height: 1.2,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            _isLogin ? "Let's get your Furfect day started!" : "Join the Furfect family today!",
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF6B7AA1),
            ),
          ),
          
          const SizedBox(height: 40),
          
          // Email input
          TextField(
            controller: _emailCtrl,
            decoration: InputDecoration(
              hintText: 'Email Address',
              hintStyle: const TextStyle(color: Color(0xFFB8BDD0)),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          
          const SizedBox(height: 16),
          
          // Password input
          TextField(
            controller: _passCtrl,
            decoration: InputDecoration(
              hintText: 'Password',
              hintStyle: const TextStyle(color: Color(0xFFB8BDD0)),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            ),
            obscureText: true,
          ),
          
          const SizedBox(height: 12),
          
          // Forgot password (only show on login)
          if (_isLogin)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () {
                  // TODO: Implement forgot password
                  _showMessage('Password reset coming soon!');
                },
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(color: Color(0xFFB8BDD0)),
                ),
              ),
            ),
          
          const SizedBox(height: 16),
          
          // Submit button or loading
          _loading 
            ? const CircularProgressIndicator()
            : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C3E6F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    _isLogin ? 'Sign In' : 'Sign Up',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          
          const SizedBox(height: 4),
          
          // Toggle between login and signup
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isLogin ? "Don't have account?" : "Already have an account?",
                style: const TextStyle(color: Color(0xFF2C3E6F)),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  _isLogin ? 'Sign Up' : 'Sign In',
                  style: const TextStyle(
                    color: Color(0xFF2C3E6F),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// Separate widget for live countdown that updates every second
class LiveCountdown extends StatefulWidget {
  final DateTime dateTime;

  const LiveCountdown({super.key, required this.dateTime});

  @override
  State<LiveCountdown> createState() => _LiveCountdownState();
}

class _LiveCountdownState extends State<LiveCountdown> {
  Timer? _timer;
  String _countdownText = '';

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _updateCountdown();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final diff = widget.dateTime.difference(now);
    
    setState(() {
      if (diff.isNegative) {
        _countdownText = "Feeding time passed!";
      } else if (diff.inMinutes < 1) {
        _countdownText = "Feeding in ${diff.inSeconds}s";
      } else if (diff.inMinutes < 60) {
        final m = diff.inMinutes;
        final s = diff.inSeconds.remainder(60);
        _countdownText = "Feeding in ${m}m ${s}s";
      } else if (diff.inHours < 24) {
        final h = diff.inHours;
        final m = diff.inMinutes.remainder(60);
        final s = diff.inSeconds.remainder(60);
        _countdownText = "Feeding in ${h}h ${m}m ${s}s";
      } else {
        final d = diff.inDays;
        _countdownText = "Feeding in $d day${d > 1 ? 's' : ''}";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _countdownText,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.green.shade700,
      ),
    );
  }
}
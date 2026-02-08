import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/class.dart';
import '../../models/profile.dart';
import '../../models/student.dart';
import '../../models/attendance_record.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import 'mark_attendance_screen.dart';

class AttendanceTab extends StatefulWidget {
  const AttendanceTab({super.key});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  final _databaseService = DatabaseService();
  final _authService = AuthService();
  List<Class> _classes = [];
  Class? _selectedClass;
  List<AttendanceRecord> _records = [];
  Map<String, Student> _studentMap = {};
  Profile? _profile;
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Ensure selected date is not in the future
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (_selectedDate.isAfter(today)) {
        _selectedDate = today;
      }

      final profile = await _authService.getCurrentProfile();
      final classes = await _databaseService.getClasses();
      final students = await _databaseService.getStudents();

      final studentMap = <String, Student>{};
      for (var student in students) {
        studentMap[student.id] = student;
      }

      setState(() {
        _profile = profile;
        _classes = classes;
        _studentMap = studentMap;
        if (_classes.isNotEmpty && _selectedClass == null) {
          _selectedClass = _classes.first;
        }
        _isLoading = false;
      });

      if (_selectedClass != null) {
        _loadAttendanceRecords();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadAttendanceRecords() async {
    if (_selectedClass == null) return;

    try {
      final records = await _databaseService.getAttendanceRecords(
        classId: _selectedClass!.id,
        date: _selectedDate,
      );

      setState(() => _records = records);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading records: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _navigateToMarkAttendance() async {
    if (_selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a class first')),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MarkAttendanceScreen(
          classItem: _selectedClass!,
          date: _selectedDate,
        ),
      ),
    );

    if (result == true) {
      _loadAttendanceRecords();
    }
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(today) ? today : _selectedDate,
      firstDate: DateTime(2020),
      lastDate: today, // Attendance only for today and before (no future)
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadAttendanceRecords();
    }
  }

  Color _getStatusColor(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return Colors.green;
      case AttendanceStatus.absent:
        return Colors.red;
      case AttendanceStatus.late:
        return Colors.orange;
      case AttendanceStatus.excused:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_classes.isEmpty) {
      body = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.class_outlined, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No classes available',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a class first to mark attendance',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    } else {
      body = Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<Class>(
                  initialValue: _selectedClass,
                  decoration: const InputDecoration(
                    labelText: 'Select Class',
                    prefixIcon: Icon(Icons.class_),
                  ),
                  items: _classes.map((classItem) {
                    return DropdownMenuItem(
                      value: classItem,
                      child: Text(classItem.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedClass = value);
                    _loadAttendanceRecords();
                  },
                ),
                if (_profile?.subjectName != null && _profile!.subjectName!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Subject: ${_profile!.subjectName}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                InkWell(
                  onTap: _selectDate,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat(
                            'EEEE, MMMM d, yyyy',
                          ).format(_selectedDate),
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _records.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No attendance records',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap the button below to mark attendance',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadAttendanceRecords,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _records.length,
                      itemBuilder: (context, index) {
                        final record = _records[index];
                        final student = _studentMap[record.studentId];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            onTap: () => _navigateToMarkAttendance(), // Edit: open same screen to change status
                            leading: CircleAvatar(
                              backgroundColor: _getStatusColor(
                                record.status,
                              ).withValues(alpha: 0.2),
                              child: Icon(
                                record.status == AttendanceStatus.present
                                    ? Icons.check
                                    : record.status == AttendanceStatus.absent
                                    ? Icons.close
                                    : record.status == AttendanceStatus.late
                                    ? Icons.access_time
                                    : Icons.event_busy,
                                color: _getStatusColor(record.status),
                              ),
                            ),
                            title: Text(
                              student?.name ?? 'Unknown Student',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(
                                      record.status,
                                    ).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    record.status.displayName,
                                    style: TextStyle(
                                      color: _getStatusColor(record.status),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                if (record.notes != null &&
                                    record.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('Note: ${record.notes}'),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      );
    }

    return Scaffold(
      body: body,
      floatingActionButton: _classes.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _navigateToMarkAttendance,
              icon: const Icon(Icons.edit),
              label: const Text('Mark Attendance'),
            )
          : null,
    );
  }
}

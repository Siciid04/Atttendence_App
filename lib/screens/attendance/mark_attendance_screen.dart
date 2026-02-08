import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/class.dart';
import '../../models/student.dart';
import '../../models/attendance_record.dart';
import '../../services/database_service.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final Class classItem;
  final DateTime date;

  const MarkAttendanceScreen({
    super.key,
    required this.classItem,
    required this.date,
  });

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final _databaseService = DatabaseService();
  List<Student> _students = [];
  Map<String, AttendanceStatus> _attendanceMap = {};
  Map<String, String> _notesMap = {};
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Only students in this class (for this teacher)
      final students = await _databaseService.getStudentsByClass(widget.classItem.id);
      final existingRecords = await _databaseService.getAttendanceRecords(
        classId: widget.classItem.id,
        date: widget.date,
      );

      final attendanceMap = <String, AttendanceStatus>{};
      final notesMap = <String, String>{};

      for (var record in existingRecords) {
        attendanceMap[record.studentId] = record.status;
        if (record.notes != null) {
          notesMap[record.studentId] = record.notes!;
        }
      }

      for (var student in students) {
        if (!attendanceMap.containsKey(student.id)) {
          attendanceMap[student.id] = AttendanceStatus.present;
        }
      }

      setState(() {
        _students = students;
        _attendanceMap = attendanceMap;
        _notesMap = notesMap;
        _isLoading = false;
      });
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

  Future<void> _saveAttendance() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (widget.date.isAfter(today)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance can only be recorded for today or past dates.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      for (var student in _students) {
        final status = _attendanceMap[student.id] ?? AttendanceStatus.present;
        final notes = _notesMap[student.id];

        await _databaseService.markAttendance(
          studentId: student.id,
          classId: widget.classItem.id,
          date: widget.date,
          status: status,
          notes: notes,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance saved successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving attendance: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showNotesDialog(Student student) {
    final controller = TextEditingController(text: _notesMap[student.id] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Notes for ${student.name}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'Enter any notes...',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                if (controller.text.trim().isEmpty) {
                  _notesMap.remove(student.id);
                } else {
                  _notesMap[student.id] = controller.text.trim();
                }
              });
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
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
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.classItem.name),
            Text(
              DateFormat('MMM d, yyyy').format(widget.date),
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          if (!_isLoading)
            TextButton(
              onPressed: _isSaving ? null : _saveAttendance,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _students.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 80,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No students available',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add students to mark attendance',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _students.length,
              itemBuilder: (context, index) {
                final student = _students[index];
                final status =
                    _attendanceMap[student.id] ?? AttendanceStatus.present;
                final hasNotes = _notesMap.containsKey(student.id);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Text(
                                student.name.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'ID: ${student.studentId}',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                hasNotes ? Icons.note : Icons.note_add_outlined,
                                color: hasNotes
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey,
                              ),
                              onPressed: () => _showNotesDialog(student),
                              tooltip: 'Add notes',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AttendanceStatus.values.map((s) {
                            final isSelected = status == s;
                            return FilterChip(
                              label: Text(s.displayName),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _attendanceMap[student.id] = s;
                                });
                              },
                              selectedColor: _getStatusColor(
                                s,
                              ).withValues(alpha: 0.3),
                              checkmarkColor: _getStatusColor(s),
                            );
                          }).toList(),
                        ),
                        if (hasNotes) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.note,
                                  size: 16,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _notesMap[student.id]!,
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

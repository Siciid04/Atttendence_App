import 'package:flutter/material.dart';
import '../../models/class.dart';
import '../../models/student.dart';
import '../../services/database_service.dart';
import 'add_student_dialog.dart';

class StudentsTab extends StatefulWidget {
  final bool canEdit;

  const StudentsTab({super.key, this.canEdit = true});

  @override
  State<StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<StudentsTab> {
  final _databaseService = DatabaseService();
  List<Student> _students = [];
  List<Class> _classes = [];
  Class? _filterClass;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final students = await _databaseService.getStudents();
      final classes = await _databaseService.getClasses();
      setState(() {
        _students = students;
        _classes = classes;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading students: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  List<Student> get _filteredStudents {
    if (_filterClass == null) return _students;
    return _students.where((s) => s.classId == _filterClass!.id).toList();
  }

  String _className(String? classId) {
    if (classId == null) return '—';
    return _classes.where((c) => c.id == classId).map((c) => c.name).firstOrNull ?? '—';
  }

  Future<void> _showAddStudentDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const AddStudentDialog(),
    );

    if (result == true) {
      _loadData();
    }
  }

  Future<void> _showEditStudentDialog(Student student) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AddStudentDialog(existingStudent: student),
    );

    if (result == true) {
      _loadData();
    }
  }

  Future<void> _deleteStudent(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Are you sure you want to delete ${student.name}?'),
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

    if (confirmed == true) {
      try {
        await _databaseService.deleteStudent(student.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Student deleted successfully')),
          );
          _loadData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting student: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredStudents;

    return Scaffold(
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
                    'No students yet',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create a class first, then add students and assign a class to each.',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                if (_classes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: DropdownButtonFormField<Class?>(
                      initialValue: _filterClass,
                      decoration: const InputDecoration(
                        labelText: 'Filter by class',
                        prefixIcon: Icon(Icons.filter_list),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All classes'),
                        ),
                        ..._classes.map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.name),
                            )),
                      ],
                      onChanged: (value) {
                        setState(() => _filterClass = value);
                      },
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: list.isEmpty
                        ? Center(
                            child: Text(
                              _filterClass == null
                                  ? 'No students'
                                  : 'No students in ${_filterClass!.name}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final student = list[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  leading: CircleAvatar(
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
                                  title: Text(
                                    student.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text('ID: ${student.studentId}'),
                                      Text(
                                        'Class: ${_className(student.classId)}',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      if (student.email != null)
                                        Text('Email: ${student.email}'),
                                      if (student.phone != null)
                                        Text('Phone: ${student.phone}'),
                                    ],
                                  ),
                                  isThreeLine: true,
                                  trailing: widget.canEdit
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.edit_outlined),
                                              onPressed: () =>
                                                  _showEditStudentDialog(
                                                      student),
                                              tooltip: 'Edit student',
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline),
                                              color: Colors.red,
                                              onPressed: () =>
                                                  _deleteStudent(student),
                                              tooltip: 'Delete student',
                                            ),
                                          ],
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
      floatingActionButton: widget.canEdit
          ? FloatingActionButton(
              onPressed: _showAddStudentDialog,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

import 'supabase_service.dart';
import '../models/student.dart';
import '../models/class.dart';
import '../models/attendance_record.dart';

class DatabaseService {
  final _client = SupabaseService.client;

  String? get _currentUserId => SupabaseService.currentUserId;

  /// All students (shared across all users).
  Future<List<Student>> getStudents() async {
    final response = await _client
        .from('students')
        .select()
        .order('name', ascending: true);

    return (response as List).map((json) => Student.fromJson(json)).toList();
  }

  /// Students in a specific class (shared, for marking attendance).
  Future<List<Student>> getStudentsByClass(String classId) async {
    final response = await _client
        .from('students')
        .select()
        .eq('class_id', classId)
        .order('name', ascending: true);

    return (response as List).map((json) => Student.fromJson(json)).toList();
  }

  Future<Student> createStudent({
    required String name,
    required String studentId,
    required String classId,
    String? email,
    String? phone,
  }) async {
    final response = await _client
        .from('students')
        .insert({
          'name': name,
          'student_id': studentId,
          'class_id': classId,
          'email': email,
          'phone': phone,
          'created_by': SupabaseService.currentUserId,
        })
        .select()
        .single();

    return Student.fromJson(response);
  }

  Future<void> updateStudent(Student student) async {
    await _client
        .from('students')
        .update({
          'name': student.name,
          'student_id': student.studentId,
          'email': student.email,
          'phone': student.phone,
          'class_id': student.classId,
        })
        .eq('id', student.id);
  }

  Future<void> deleteStudent(String studentId) async {
    await _client.from('students').delete().eq('id', studentId);
  }

  /// All classes (shared across all users).
  Future<List<Class>> getClasses() async {
    final response = await _client
        .from('classes')
        .select()
        .order('name', ascending: true);

    return (response as List).map((json) => Class.fromJson(json)).toList();
  }

  Future<Class> createClass({
    required String name,
    String? description,
    String? schedule,
  }) async {
    final response = await _client
        .from('classes')
        .insert({
          'name': name,
          'description': description,
          'schedule': schedule,
          'teacher_id': SupabaseService.currentUserId,
        })
        .select()
        .single();

    return Class.fromJson(response);
  }

  Future<void> updateClass(Class classItem) async {
    await _client
        .from('classes')
        .update({
          'name': classItem.name,
          'description': classItem.description,
          'schedule': classItem.schedule,
        })
        .eq('id', classItem.id);
  }

  Future<void> deleteClass(String classId) async {
    await _client.from('classes').delete().eq('id', classId);
  }

  /// Attendance records. When marking by current teacher, filter by marked_by so each subject is separate.
  Future<List<AttendanceRecord>> getAttendanceRecords({
    String? classId,
    String? studentId,
    DateTime? date,
    bool onlyCurrentTeacher = true,
  }) async {
    var query = _client.from('attendance_records').select();

    if (classId != null) {
      query = query.eq('class_id', classId);
    }
    if (studentId != null) {
      query = query.eq('student_id', studentId);
    }
    if (date != null) {
      query = query.eq('date', date.toIso8601String().split('T')[0]);
    }
    if (onlyCurrentTeacher) {
      final userId = _currentUserId;
      if (userId != null) {
        query = query.eq('marked_by', userId);
      }
    }

    final response = await query.order('date', ascending: false);

    return (response as List)
        .map((json) => AttendanceRecord.fromJson(json))
        .toList();
  }

  /// Upsert one attendance record (per subject: same student/class/date can have different status per teacher).
  Future<AttendanceRecord> markAttendance({
    required String studentId,
    required String classId,
    required DateTime date,
    required AttendanceStatus status,
    String? notes,
  }) async {
    final markedBy = SupabaseService.currentUserId!;
    final dateStr = date.toIso8601String().split('T')[0];

    final response = await _client
        .from('attendance_records')
        .upsert(
          {
            'student_id': studentId,
            'class_id': classId,
            'date': dateStr,
            'status': status.name,
            'notes': notes,
            'marked_by': markedBy,
          },
          onConflict: 'student_id,class_id,date,marked_by',
        )
        .select()
        .single();

    return AttendanceRecord.fromJson(response);
  }

  /// Update a single attendance record (e.g. correct present/absent by mistake).
  Future<void> updateAttendanceStatus(String recordId, AttendanceStatus status, {String? notes}) async {
    await _client
        .from('attendance_records')
        .update({'status': status.name, 'notes': notes})
        .eq('id', recordId);
  }

  Future<void> deleteAttendanceRecord(String recordId) async {
    await _client.from('attendance_records').delete().eq('id', recordId);
  }

  Future<Map<String, int>> getAttendanceStats({
    required String classId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return {'present': 0, 'absent': 0, 'late': 0, 'excused': 0};

    var query = _client
        .from('attendance_records')
        .select('status')
        .eq('class_id', classId)
        .eq('marked_by', userId);

    if (startDate != null) {
      query = query.gte('date', startDate.toIso8601String().split('T')[0]);
    }
    if (endDate != null) {
      query = query.lte('date', endDate.toIso8601String().split('T')[0]);
    }

    final response = await query;

    final stats = <String, int>{
      'present': 0,
      'absent': 0,
      'late': 0,
      'excused': 0,
    };

    for (var record in response) {
      final status = record['status'] as String;
      stats[status] = (stats[status] ?? 0) + 1;
    }

    return stats;
  }
}

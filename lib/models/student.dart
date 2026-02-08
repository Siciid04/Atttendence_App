class Student {
  final String id;
  final String name;
  final String? email;
  final String studentId;
  final String? phone;
  final String? classId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Student({
    required this.id,
    required this.name,
    this.email,
    required this.studentId,
    this.phone,
    this.classId,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      studentId: json['student_id'] as String,
      phone: json['phone'] as String?,
      classId: json['class_id'] as String?,
      createdBy: json['created_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'student_id': studentId,
      'phone': phone,
      'class_id': classId,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

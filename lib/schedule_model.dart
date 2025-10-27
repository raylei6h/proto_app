
class Schedule {
  final int? id;
  final String petName;
  final String option;
  final DateTime dateTime;
  final String? firestoreId; // For Firebase document ID

  Schedule({
    this.id,
    required this.petName,
    required this.option,
    required this.dateTime,
    this.firestoreId,
  });

  //convert sched to map (for database)
  Map<String, dynamic> toMap() {
    return {
      'id' : id,
      'petName' : petName,
      'option' : option,
      'dateTime' : dateTime.toIso8601String(),
    };
  } 

  //convert map from database back to sched
    factory Schedule.fromMap(Map<String, dynamic> map) {
      return Schedule(
        id: map['id'],
        petName: map['petName'],
        option: map['option'],
        dateTime: DateTime.parse(map['dateTime']),
      );
  }
}
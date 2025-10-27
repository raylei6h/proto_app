import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:proto_app/schedule_model.dart';

class FirebaseService {
  static final FirebaseAuth auth = FirebaseAuth.instance;
  static final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Auth
  static Future<UserCredential> register(String email, String password) async {
    return await auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  static Future<UserCredential> signIn(String email, String password) async {
    return await auth.signInWithEmailAndPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await auth.signOut();
  }

  // Firestore schedules collection helpers - user specific
  static CollectionReference? get schedulesCollection {
    final user = auth.currentUser;
    if (user == null) return null;
    return firestore.collection('users').doc(user.uid).collection('schedules');
  }

  static Future<String> addSchedule(Schedule s) async {
    final collection = schedulesCollection;
    if (collection == null) throw Exception('User not logged in');
    
    final docRef = await collection.add({
      'petName': s.petName,
      'option': s.option,
      'dateTime': Timestamp.fromDate(s.dateTime),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  static Future<List<Schedule>> readAllSchedules() async {
    final collection = schedulesCollection;
    if (collection == null) return [];
    
    final snap = await collection.orderBy('dateTime').get();
    return snap.docs.map((d) {
      final data = d.data() as Map<String, dynamic>;
      final dt = (data['dateTime'] is Timestamp)
          ? (data['dateTime'] as Timestamp).toDate()
          : DateTime.parse(data['dateTime'].toString());
      
      // Generate consistent integer ID from firestore ID
      // Use smaller range to allow multiplication by 100 for notification variants
      final notificationId = d.id.hashCode.abs() % 10000000; // Max 10 million
      
      return Schedule(
        id: notificationId,
        petName: data['petName'] ?? '',
        option: data['option'] ?? '',
        dateTime: dt,
        firestoreId: d.id,
      );
    }).toList();
  }

  static Future<void> updateSchedule(String docId, Schedule s) async {
    final collection = schedulesCollection;
    if (collection == null) throw Exception('User not logged in');
    
    await collection.doc(docId).update({
      'petName': s.petName,
      'option': s.option,
      'dateTime': Timestamp.fromDate(s.dateTime),
    });
  }

  static Future<void> deleteSchedule(String docId) async {
    final collection = schedulesCollection;
    if (collection == null) throw Exception('User not logged in');
    
    await collection.doc(docId).delete();
  }
}

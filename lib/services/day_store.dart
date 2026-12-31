import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

/// Where the events and the journal of a day are saved.
class DayStore {
  static CollectionReference<Map<String, dynamic>> events(DateTime day) =>
      _collection('events', day);

  static DocumentReference<Map<String, dynamic>> journal(DateTime day) =>
      _collection('journals', day).doc('journal');

  static String keyOf(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

  static CollectionReference<Map<String, dynamic>> _collection(
    String name,
    DateTime day,
  ) => FirebaseFirestore.instance
      .collection(name)
      .doc(FirebaseAuth.instance.currentUser?.uid)
      .collection(keyOf(day));
}

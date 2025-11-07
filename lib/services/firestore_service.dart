import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';
import '../models/message_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Tasks
  Stream<List<Task>> tasksStream(String userId) {
    return _db.collection('tasks').doc(userId).collection('items')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Task.fromMap(d.id, d.data())).toList());
  }

  Future<DocumentReference> addTask(String userId, Task task) {
    final ref = _db.collection('tasks').doc(userId).collection('items').doc();
    return ref.set(task.toMap()).then((_) => ref);
  }

  Future<void> updateTask(String userId, Task task) {
    return _db.collection('tasks').doc(userId).collection('items').doc(task.id).update(task.toMap());
  }

  Future<void> deleteTask(String userId, String taskId) {
    return _db.collection('tasks').doc(userId).collection('items').doc(taskId).delete();
  }

  // Messages (global chat)
  Stream<List<Message>> messagesStream() {
    return _db.collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Message.fromMap(d.id, d.data())).toList());
  }

  Future<void> sendMessage(Message message) {
    final col = _db.collection('messages').doc();
    return col.set(message.toMap());
  }
}

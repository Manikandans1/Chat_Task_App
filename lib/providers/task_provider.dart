
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import '../models/task_model.dart';
import 'auth_provider.dart';

final firestoreServiceProvider = Provider((ref) => FirestoreService());

final tasksStreamProvider = StreamProvider.autoDispose<List<Task>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) {
    return const Stream<List<Task>>.empty();
  }
  final fs = ref.watch(firestoreServiceProvider);
  return fs.tasksStream(user.uid);
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import '../providers/task_provider.dart';
import '../models/task_model.dart';
import '../widgets/task_card.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String searchQuery = '';

  Future<void> _showAddEdit(BuildContext context, WidgetRef ref, {Task? task}) async {
    final ctrl = TextEditingController(text: task?.title ?? '');
    final isEdit = task != null;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isEdit ? 'Edit Task' : 'Add Task',
          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Rubik'),
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Task Title',
            prefixIcon: Icon(Icons.edit_note_outlined),
            border: OutlineInputBorder(),
            labelStyle: TextStyle(fontFamily: 'Rubik'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Rubik'),
            ),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.save),
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser!;
              final fs = ref.read(firestoreServiceProvider);

              if (isEdit) {
                final updated = task!.copyWith(title: ctrl.text);
                await fs.updateTask(user.uid, updated);
              } else {
                final newTask = Task(
                  id: '',
                  title: ctrl.text,
                  isCompleted: false,
                  createdAt: Timestamp.now(),
                );
                await fs.addTask(user.uid, newTask);
              }
              Navigator.pop(ctx);
            },
            label: const Text(
              'Save',
              style: TextStyle(fontFamily: 'Rubik'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Your Tasks',
          style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Rubik', color: Colors.white),
        ),
        backgroundColor: const Color(0xFF001F54),
        centerTitle: true,
        elevation: 4,
      ),
      body: Column(
        children: [
          // 🔍 Search Bar
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                hintStyle: const TextStyle(fontFamily: 'Rubik'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => searchQuery = val),
            ),
          ),

          // 🧾 Tasks List
          Expanded(
            child: tasksAsync.when(
              data: (tasks) {
                final filtered = tasks
                    .where((t) => t.title.toLowerCase().contains(searchQuery.toLowerCase()))
                    .toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Lottie.asset('assets/lottie/empty.json', width: 150),
                        const SizedBox(height: 10),
                        const Text(
                          'No tasks found.',
                          style: TextStyle(fontFamily: 'Rubik'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final t = filtered[i];
                    return TaskCard(
                      task: t,
                      onEdit: () => _showAddEdit(context, ref, task: t),
                      onDelete: () async {
                        final user = FirebaseAuth.instance.currentUser!;
                        final fs = ref.read(firestoreServiceProvider);
                        await fs.deleteTask(user.uid, t.id);
                      },
                      onToggleComplete: () async {
                        final user = FirebaseAuth.instance.currentUser!;
                        final fs = ref.read(firestoreServiceProvider);
                        final updated = t.copyWith(isCompleted: !t.isCompleted);
                        await fs.updateTask(user.uid, updated);

                        if (updated.isCompleted) {
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Lottie.asset(
                                    'assets/lottie/success.json',
                                    repeat: false,
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Task Completed 🎉',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      fontFamily: 'Rubik',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                          await Future.delayed(const Duration(seconds: 2));
                          if (mounted) Navigator.pop(context);
                        }
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(
                  child: Text(
                    'Error: $e',
                    style: const TextStyle(fontFamily: 'Rubik'),
                  )),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEdit(context, ref),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Task',
          style: TextStyle(fontFamily: 'Rubik', fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.blue[900], // button background
        foregroundColor: Colors.white,     // icon & text color
      ),
    );
  }
}

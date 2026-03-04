import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttler_app_de_notas/services/ai_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool isLoadingAI = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Notas'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addNote(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = userSnapshot.data!;

          return StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('notes')
                .where('userId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No tienes notas aún. Agrega una.',
                    style: TextStyle(fontSize: 18),
                  ),
                );
              }

              final docs = snapshot.data!.docs;

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;

                  DateTime? reminder;
                  if (data['reminder'] != null &&
                      data['reminder'].toString().isNotEmpty) {
                    reminder = DateTime.tryParse(data['reminder']);
                  }

                  return ListTile(
                    title: Text(data['title'] ?? ''),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (data['content'] != null) Text(data['content']),
                        if (data['summary'] != null)
                          Text(
                            "Resumen: ${data['summary']}",
                            style: const TextStyle(color: Colors.blue),
                          ),
                        if (reminder != null)
                          Text(
                            'Recordatorio: $reminder',
                            style: const TextStyle(color: Colors.red),
                          ),
                      ],
                    ),
                    trailing: isLoadingAI
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.auto_fix_high),
                                onPressed: () async {
                                  setState(() {
                                    isLoadingAI = true;
                                  });

                                  try {
                                    final resumen = await AIService()
                                        .resumirTexto(data['content'] ?? '');

                                    await _firestore
                                        .collection('notes')
                                        .doc(docs[index].id)
                                        .update({
                                      'summary': resumen,
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("Resumen generado ✅"),
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("Error al resumir ❌"),
                                      ),
                                    );
                                  }

                                  setState(() {
                                    isLoadingAI = false;
                                  });
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  await _firestore
                                      .collection('notes')
                                      .doc(docs[index].id)
                                      .delete();
                                },
                              ),
                            ],
                          ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _addNote(BuildContext context) async {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    DateTime? reminder;

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Nueva Nota'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(labelText: 'Contenido'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                      initialDate: DateTime.now(),
                    );

                    if (date == null) return;

                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );

                    if (time == null) return;

                    reminder = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    );
                  },
                  child: const Text('Agregar recordatorio'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;

                final user = FirebaseAuth.instance.currentUser;

                await _firestore.collection('notes').add({
                  'title': titleController.text.trim(),
                  'content': contentController.text.trim(),
                  'reminder': reminder?.toIso8601String(),
                  'createdAt': FieldValue.serverTimestamp(),
                  'userId': user!.uid,
                });

                Navigator.pop(context);
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageSubjectSchedulePage extends StatefulWidget {
  const ManageSubjectSchedulePage({super.key});

  @override
  State<ManageSubjectSchedulePage> createState() =>
      _ManageSubjectSchedulePageState();
}

class _ManageSubjectSchedulePageState
    extends State<ManageSubjectSchedulePage> {
  final FirebaseFirestore firestore =
      FirebaseFirestore.instance;

  final TextEditingController subjectNameController =
  TextEditingController();

  final TextEditingController subjectCodeController =
  TextEditingController();

  final TextEditingController facultyNameController =
  TextEditingController();

  static const Color burgundy = Color(0xFF702632);
  static const Color gold = Color(0xFFC6A15B);

  bool isSaving = false;

  Future<void> saveSubject({
    DocumentSnapshot? document,
  }) async {
    final subjectName = subjectNameController.text.trim();
    final subjectCode = subjectCodeController.text.trim();
    final facultyName = facultyNameController.text.trim();

    if (subjectName.isEmpty ||
        subjectCode.isEmpty ||
        facultyName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    final data = {
      'subjectName': subjectName,
      'subjectCode': subjectCode,
      'facultyName': facultyName,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      if (document == null) {
        await firestore
            .collection('subject_schedule')
            .add(data);
      } else {
        await firestore
            .collection('subject_schedule')
            .doc(document.id)
            .update(data);
      }

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            document == null
                ? 'Subject added successfully'
                : 'Subject updated successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save subject: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  void showForm({DocumentSnapshot? document}) {
    if (document != null) {
      final data = document.data() as Map<String, dynamic>;

      subjectNameController.text =
          data['subjectName']?.toString() ?? '';

      subjectCodeController.text =
          data['subjectCode']?.toString() ?? '';

      facultyNameController.text =
          data['facultyName']?.toString() ?? '';
    } else {
      subjectNameController.clear();
      subjectCodeController.clear();
      facultyNameController.clear();
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                document == null
                    ? 'Add Subject'
                    : 'Edit Subject',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subjectNameController,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.book),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: subjectCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Subject Code',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.code),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: facultyNameController,
                      decoration: const InputDecoration(
                        labelText: 'Faculty Name',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () => saveSubject(document: document),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: burgundy,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> deleteSubject(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject'),
        content: const Text(
          'Are you sure you want to delete this subject?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await firestore
          .collection('subject_schedule')
          .doc(id)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subject deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete subject'),
        ),
      );
    }
  }

  @override
  void dispose() {
    subjectNameController.dispose();
    subjectCodeController.dispose();
    facultyNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subject Schedule'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showForm(),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: firestore
            .collection('subject_schedule')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load subjects'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text('No subjects available'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final document = documents[index];
              final data = document.data();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 3,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: burgundy,
                    child: Icon(
                      Icons.menu_book,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    data['subjectName'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    'Code: ${data['subjectCode'] ?? ''}\n'
                        'Faculty: ${data['facultyName'] ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        showForm(document: document);
                      } else if (value == 'delete') {
                        deleteSubject(document.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
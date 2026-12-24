import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentSubjectSchedulePage extends StatelessWidget {
  const StudentSubjectSchedulePage({super.key});

  static const Color burgundy = Color(0xFF702632);
  static const Color gold = Color(0xFFC6A15B);
  static const Color beige = Color(0xFFF7F3ED);
  static const Color darkBrown = Color(0xFF332B2B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        title: const Text('Subject Schedule'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('subject_schedule')
            .orderBy('subjectName')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load subject schedule',
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: burgundy,
              ),
            );
          }

          final subjects = snapshot.data?.docs ?? [];

          if (subjects.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 70,
                    color: burgundy,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'No Subject Schedule Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: burgundy,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Subject details will appear here.',
                    style: TextStyle(
                      color: darkBrown,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: burgundy,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.school,
                      color: gold,
                      size: 35,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Subjects',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'View subject and faculty details',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              for (int i = 0; i < subjects.length; i++)
                _buildSubjectCard(
                  subjects[i].data(),
                  i + 1,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSubjectCard(
      Map<String, dynamic> data,
      int number,
      ) {
    final subjectName =
        data['subjectName']?.toString() ?? 'Not Available';

    final subjectCode =
        data['subjectCode']?.toString() ?? 'Not Available';

    final facultyName =
        data['facultyName']?.toString() ?? 'Not Available';

    return Card(
      color: Colors.white,
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: burgundy,
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    subjectName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: burgundy,
                    ),
                  ),
                ),
                const Icon(
                  Icons.menu_book,
                  color: gold,
                  size: 25,
                ),
              ],
            ),

            const SizedBox(height: 18),
            const Divider(),
            const SizedBox(height: 10),

            _buildDetailRow(
              Icons.confirmation_number,
              'Subject Code',
              subjectCode,
            ),

            const SizedBox(height: 15),

            _buildDetailRow(
              Icons.person,
              'Faculty Name',
              facultyName,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: burgundy,
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: darkBrown,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: burgundy,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
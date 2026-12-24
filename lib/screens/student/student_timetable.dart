import 'package:flutter/material.dart';
import '../../services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentTimetablePage extends StatelessWidget {
  const StudentTimetablePage({super.key});

  static const Color burgundy = Color(0xFF702632);
  static const Color gold = Color(0xFFC6A15B);
  static const Color beige = Color(0xFFF7F3ED);
  static const Color darkBrown = Color(0xFF332B2B);

  static const List<String> days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const List<Map<String, String>> schedule = [
    {
      'type': 'period',
      'number': '1',
      'start': '09:00 AM',
      'end': '09:50 AM',
    },
    {
      'type': 'period',
      'number': '2',
      'start': '09:50 AM',
      'end': '10:40 AM',
    },
    {
      'type': 'break',
      'name': 'Morning Break',
      'start': '10:40 AM',
      'end': '11:00 AM',
    },
    {
      'type': 'period',
      'number': '3',
      'start': '11:00 AM',
      'end': '11:50 AM',
    },
    {
      'type': 'period',
      'number': '4',
      'start': '11:50 AM',
      'end': '12:40 PM',
    },
    {
      'type': 'break',
      'name': 'Lunch Break',
      'start': '12:40 PM',
      'end': '01:20 PM',
    },
    {
      'type': 'period',
      'number': '5',
      'start': '01:20 PM',
      'end': '02:10 PM',
    },
    {
      'type': 'period',
      'number': '6',
      'start': '02:10 PM',
      'end': '03:00 PM',
    },
    {
      'type': 'break',
      'name': 'Evening Break',
      'start': '03:00 PM',
      'end': '03:20 PM',
    },
    {
      'type': 'period',
      'number': '7',
      'start': '03:20 PM',
      'end': '04:10 PM',
    },
  ];

  Widget buildBreakCard(Map<String, String> item) {
    return Card(
      color: const Color(0xFFFFF9EC),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: beige,
          child: Icon(
            Icons.free_breakfast,
            color: burgundy,
          ),
        ),
        title: Text(
          item['name']!,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: burgundy,
          ),
        ),
        subtitle: Text(
          '${item['start']} - ${item['end']}',
          style: const TextStyle(color: darkBrown),
        ),
      ),
    );
  }

  Widget buildPeriodCard(
      Map<String, String> item,
      Map<int, String> subjects,
      ) {
    final number = int.parse(item['number']!);

    final subject = subjects[number] ?? '';

    final isAssigned = subject.isNotEmpty;

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: CircleAvatar(
          backgroundColor: burgundy,
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          isAssigned ? subject : 'Not Assigned',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isAssigned ? burgundy : Colors.grey,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Period $number',
                style: const TextStyle(color: darkBrown),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 16,
                    color: gold,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${item['start']} - ${item['end']}',
                    style: const TextStyle(
                      color: darkBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: Icon(
          isAssigned
              ? Icons.check_circle
              : Icons.schedule,
          color: isAssigned ? Colors.green : gold,
        ),
      ),
    );
  }

  Widget buildDayTimetable(
      String day,
      List<QueryDocumentSnapshot> documents,
      ) {
    final Map<int, String> subjects = {};

    for (final document in documents) {
      final data = document.data() as Map<String, dynamic>;

      final number = int.tryParse(
        data['periodNumber'].toString(),
      ) ?? 0;

      if (number >= 1 && number <= 7) {
        subjects[number] =
            data['subject']?.toString().trim() ?? '';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(
            top: 18,
            bottom: 12,
          ),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: burgundy,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month,
                color: gold,
              ),
              const SizedBox(width: 12),
              Text(
                day.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        ...schedule.map((item) {
          if (item['type'] == 'break') {
            return buildBreakCard(item);
          }

          return buildPeriodCard(item, subjects);
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        title: const Text(
          'Weekly Timetable',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('timetable')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load timetable.'),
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

          final documents = snapshot.data?.docs ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: days.map((day) {
              final dayDocuments = documents.where((doc) {
                final data =
                doc.data() as Map<String, dynamic>;

                return (data['day'] ?? '')
                    .toString()
                    .toLowerCase() ==
                    day.toLowerCase();
              }).toList();

              return buildDayTimetable(
                day,
                dayDocuments,
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
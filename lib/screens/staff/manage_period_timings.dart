import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const Color burgundy = Color(0xFF702632);
const Color mutedGold = Color(0xFFC6A15B);
const Color beige = Color(0xFFF7F3ED);
const Color darkBrown = Color(0xFF332B2B);

class ManagePeriodTimingsPage extends StatefulWidget {
  const ManagePeriodTimingsPage({super.key});

  @override
  State<ManagePeriodTimingsPage> createState() =>
      _ManagePeriodTimingsPageState();
}

class _ManagePeriodTimingsPageState
    extends State<ManagePeriodTimingsPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final Map<int, Map<String, String>> defaultTimings = {
    1: {'startTime': '09:00 AM', 'endTime': '09:50 AM'},
    2: {'startTime': '09:50 AM', 'endTime': '10:40 AM'},
    3: {'startTime': '11:00 AM', 'endTime': '11:50 AM'},
    4: {'startTime': '11:50 AM', 'endTime': '12:40 PM'},
    5: {'startTime': '01:20 PM', 'endTime': '02:10 PM'},
    6: {'startTime': '02:10 PM', 'endTime': '03:00 PM'},
    7: {'startTime': '03:20 PM', 'endTime': '04:10 PM'},
  };

  // Convert 12-hour time string into TimeOfDay
  TimeOfDay parseTime(String value) {
    final parts = value.split(' ');
    final timeParts = parts[0].split(':');

    int hour = int.parse(timeParts[0]);
    int minute = int.parse(timeParts[1]);

    if (parts[1] == 'PM' && hour != 12) {
      hour += 12;
    } else if (parts[1] == 'AM' && hour == 12) {
      hour = 0;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  // Convert TimeOfDay into 12-hour string
  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  // Save selected time to Firestore
  Future<void> saveTime(
      int period,
      String field,
      String value,
      ) async {
    try {
      await firestore
          .collection('periodTimings')
          .doc('period_$period')
          .set({
        'periodNumber': period,
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Period $period time updated successfully!'),
          backgroundColor: burgundy,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving time: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Open time picker
  Future<void> selectTime(
      int period,
      String field,
      String currentTime,
      ) async {
    final TimeOfDay? selectedTime = await showTimePicker(
      context: context,
      initialTime: parseTime(currentTime),
    );

    if (selectedTime != null) {
      final formattedTime = formatTime(selectedTime);

      await saveTime(period, field, formattedTime);
    }
  }

  // Period card
  Widget periodCard(int period) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: firestore
          .collection('periodTimings')
          .doc('period_$period')
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();

        final startTime = data?['startTime']?.toString() ??
            defaultTimings[period]!['startTime']!;

        final endTime = data?['endTime']?.toString() ??
            defaultTimings[period]!['endTime']!;

        return Card(
          color: Colors.white,
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Period $period',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: burgundy,
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: timeButton(
                        title: 'Start Time',
                        time: startTime,
                        onTap: () {
                          selectTime(
                            period,
                            'startTime',
                            startTime,
                          );
                        },
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: timeButton(
                        title: 'End Time',
                        time: endTime,
                        onTap: () {
                          selectTime(
                            period,
                            'endTime',
                            endTime,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Time display button
  Widget timeButton({
    required String title,
    required String time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: beige,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: mutedGold),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: darkBrown,
              ),
            ),

            const SizedBox(height: 6),

            Row(
              children: [
                Expanded(
                  child: Text(
                    time,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: burgundy,
                    ),
                  ),
                ),
                const Icon(
                  Icons.edit,
                  size: 18,
                  color: burgundy,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        title: const Text('Manage Period Timings'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Edit Period Start and End Times',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: burgundy,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Select a time to edit it. Changes are saved automatically.',
            style: TextStyle(
              fontSize: 14,
              color: darkBrown,
            ),
          ),

          const SizedBox(height: 16),

          ...List.generate(7, (index) {
            final period = index + 1;
            return periodCard(period);
          }),
        ],
      ),
    );
  }
}
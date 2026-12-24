import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageTimetablePage extends StatefulWidget {
  const ManageTimetablePage({super.key});

  @override
  State<ManageTimetablePage> createState() =>
      _ManageTimetablePageState();
}

class _ManageTimetablePageState extends State<ManageTimetablePage> {
final FirebaseFirestore firestore = FirebaseFirestore.instance;

final TextEditingController subjectController =
TextEditingController();

static const Color burgundy = Color(0xFF702632);
static const Color gold = Color(0xFFC6A15B);

String selectedDay = 'Monday';
int selectedPeriod = 1;

TimeOfDay startTime =
const TimeOfDay(hour: 9, minute: 0);

TimeOfDay endTime =
const TimeOfDay(hour: 9, minute: 50);

bool isSaving = false;

final List<String> days = [
'Monday',
'Tuesday',
'Wednesday',
'Thursday',
'Friday',
'Saturday',
];

String formatTime(TimeOfDay time) {
final hour = time.hourOfPeriod == 0
? 12
: time.hourOfPeriod;

final minute = time.minute.toString().padLeft(2, '0');

final period = time.period == DayPeriod.am ? 'AM' : 'PM';

return '$hour:$minute $period';
}

TimeOfDay parseTime(String value) {
try {
final parts = value.split(' ');
final timeParts = parts[0].split(':');

int hour = int.parse(timeParts[0]);
int minute = int.parse(timeParts[1]);

if (parts.length > 1 && parts[1] == 'PM' && hour != 12) {
hour += 12;
} else if (parts.length > 1 &&
parts[1] == 'AM' &&
hour == 12) {
hour = 0;
}

return TimeOfDay(hour: hour, minute: minute);
} catch (_) {
return const TimeOfDay(hour: 9, minute: 0);
}
}

Future<void> selectStartTime(
StateSetter setDialogState) async {
final picked = await showTimePicker(
context: context,
initialTime: startTime,
);

if (picked != null) {
setDialogState(() {
startTime = picked;
});
}
}

Future<void> selectEndTime(
StateSetter setDialogState) async {
final picked = await showTimePicker(
context: context,
initialTime: endTime,
);

if (picked != null) {
setDialogState(() {
endTime = picked;
});
}
}

Future<void> saveTimetable({String? documentId}) async {
if (subjectController.text.trim().isEmpty) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Enter subject name')),
);
return;
}

final startMinutes = startTime.hour * 60 + startTime.minute;
final endMinutes = endTime.hour * 60 + endTime.minute;

if (endMinutes <= startMinutes) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('End time must be after start time'),
),
);
return;
}

if (isSaving) return;

setState(() => isSaving = true);

try {
final existing = await firestore
.collection('timetable')
.where('day', isEqualTo: selectedDay)
.where('periodNumber', isEqualTo: selectedPeriod)
.get();

final duplicate = existing.docs.any(
(doc) => doc.id != documentId,
);

if (duplicate) {
if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'This period already exists for this day',
),
),
);
return;
}

final data = {
'day': selectedDay,
'periodNumber': selectedPeriod,
'subject': subjectController.text.trim(),
'startTime': formatTime(startTime),
'endTime': formatTime(endTime),
};

if (documentId == null) {
await firestore.collection('timetable').add(data);
} else {
await firestore
.collection('timetable')
.doc(documentId)
.update(data);
}

if (!mounted) return;

Navigator.pop(context);

ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Timetable saved successfully'),
),
);
} catch (e) {
if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Unable to save timetable: $e')),
);
} finally {
if (mounted) {
setState(() => isSaving = false);
}
}
}
void showForm({DocumentSnapshot? document}) {
if (document != null) {
final data = document.data() as Map<String, dynamic>;

subjectController.text = data['subject'] ?? '';
selectedDay = data['day'] ?? 'Monday';

selectedPeriod =
int.tryParse(data['periodNumber'].toString()) ?? 1;

startTime = parseTime(data['startTime'] ?? '09:00 AM');
endTime = parseTime(data['endTime'] ?? '09:50 AM');
} else {
subjectController.clear();
selectedDay = 'Monday';
selectedPeriod = 1;
startTime = const TimeOfDay(hour: 9, minute: 0);
endTime = const TimeOfDay(hour: 9, minute: 50);
}

showDialog(
context: context,
builder: (dialogContext) {
return StatefulBuilder(
builder: (context, setDialogState) {
return AlertDialog(
title: Text(
document == null ? 'Add Period' : 'Edit Period',
),
content: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
DropdownButtonFormField<String>(
value: selectedDay,
decoration: const InputDecoration(
labelText: 'Select Day',
),
items: days.map((day) {
return DropdownMenuItem(
value: day,
child: Text(day),
);
}).toList(),
onChanged: (value) {
if (value != null) {
setDialogState(() {
selectedDay = value;
});
}
},
),

const SizedBox(height: 15),

DropdownButtonFormField<int>(
value: selectedPeriod,
decoration: const InputDecoration(
labelText: 'Period Number',
),
items: List.generate(7, (index) {
return DropdownMenuItem(
value: index + 1,
child: Text('Period ${index + 1}'),
);
}).toList(),
onChanged: (value) {
if (value != null) {
setDialogState(() {
selectedPeriod = value;
});
}
},
),

const SizedBox(height: 15),

TextField(
controller: subjectController,
decoration: const InputDecoration(
labelText: 'Period Name / Subject',
prefixIcon: Icon(Icons.book),
),
),

const SizedBox(height: 20),

// Start Time
ListTile(
contentPadding: EdgeInsets.zero,
leading: const Icon(
Icons.access_time,
color: burgundy,
),
title: const Text('Start Time'),
subtitle: Text(
formatTime(startTime),
style: const TextStyle(
fontWeight: FontWeight.bold,
),
),
trailing: const Icon(Icons.edit),
onTap: () {
selectStartTime(setDialogState);
},
),

const Divider(),

// End Time
ListTile(
contentPadding: EdgeInsets.zero,
leading: const Icon(
Icons.access_time_filled,
color: burgundy,
),
title: const Text('End Time'),
subtitle: Text(
formatTime(endTime),
style: const TextStyle(
fontWeight: FontWeight.bold,
),
),
trailing: const Icon(Icons.edit),
onTap: () {
selectEndTime(setDialogState);
},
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
: () => saveTimetable(
documentId: document?.id,
),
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
color: Colors.white,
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
Future<void> deleteTimetable(String id) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Delete Period'),
        content: const Text(
          'Are you sure you want to delete this period?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  if (confirm != true) return;

  try {
    await firestore.collection('timetable').doc(id).delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Period deleted')),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unable to delete period: $e')),
    );
  }
}

Widget buildBreak(String title, String time) {
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 5),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF3DD),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: gold),
    ),
    child: Row(
      children: [
        const Icon(Icons.coffee, color: burgundy),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: burgundy,
            ),
          ),
        ),
        Text(
          time,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

Widget buildPeriod(DocumentSnapshot document) {
  final data = document.data() as Map<String, dynamic>;

  return Card(
    color: Colors.white,
    margin: const EdgeInsets.symmetric(vertical: 5),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: burgundy,
        child: Icon(Icons.book, color: Colors.white),
      ),
      title: Text(
        'Period ${data['periodNumber']} - ${data['subject']}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${data['startTime'] ?? '--'} - ${data['endTime'] ?? '--'}',
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'edit') {
            showForm(document: document);
          } else if (value == 'delete') {
            deleteTimetable(document.id);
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
}

Widget buildDaySection(
    String day,
    List<QueryDocumentSnapshot> documents,
    ) {
  final dayTimetable = documents.where((document) {
    final data = document.data() as Map<String, dynamic>;
    return data['day'] == day;
  }).toList();

  dayTimetable.sort((a, b) {
    final dataA = a.data() as Map<String, dynamic>;
    final dataB = b.data() as Map<String, dynamic>;

    final periodA =
        int.tryParse(dataA['periodNumber'].toString()) ?? 0;

    final periodB =
        int.tryParse(dataB['periodNumber'].toString()) ?? 0;

    return periodA.compareTo(periodB);
  });

  final Map<int, QueryDocumentSnapshot> periodMap = {};

  for (final document in dayTimetable) {
    final data = document.data() as Map<String, dynamic>;
    final period =
        int.tryParse(data['periodNumber'].toString()) ?? 0;

    periodMap[period] = document;
  }

  return Card(
    margin: const EdgeInsets.only(bottom: 16),
    elevation: 2,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: burgundy,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              day,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 10),

          for (int period = 1; period <= 7; period++) ...[
            if (periodMap.containsKey(period))
              buildPeriod(periodMap[period]!)
            else
              Card(
                margin: const EdgeInsets.symmetric(vertical: 5),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.grey,
                    child: Icon(
                      Icons.book_outlined,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    'Period $period - Not Assigned',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  subtitle: const Text('Timing not assigned'),
                ),
              ),

            if (period == 2)
              buildBreak(
                'Morning Break',
                '10:40 AM - 11:00 AM',
              ),

            if (period == 4)
              buildBreak(
                'Lunch Break',
                '12:40 PM - 01:20 PM',
              ),

            if (period == 6)
              buildBreak(
                'Evening Break',
                '03:00 PM - 03:20 PM',
              ),
          ],
        ],
      ),
    ),
  );
}

@override
void dispose() {
  subjectController.dispose();
  super.dispose();
}

@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Manage Timetable'),
      backgroundColor: burgundy,
      foregroundColor: Colors.white,
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => showForm(),
      backgroundColor: burgundy,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add),
    ),
    body: StreamBuilder<QuerySnapshot>(
      stream: firestore.collection('timetable').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Error loading timetable'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final documents = snapshot.data?.docs ?? [];

        return ListView(
          padding: const EdgeInsets.all(12),
          children: days.map((day) {
            return buildDaySection(day, documents);
          }).toList(),
        );
      },
    ),
  );
}
}
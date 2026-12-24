import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../services/notification_service.dart';

const Color primaryColor = Color(0xFF702632);
const Color goldColor = Color(0xFFC6A15B);
const Color beigeColor = Color(0xFFF7F3ED);
const Color darkBrown = Color(0xFF332B2B);

const String cloudinaryCloudName = 'stxe2kwj';
const String cloudinaryUploadPreset = 'campus_mate_upload';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  final List<Widget> pages = const [
    StudentHomePage(),
    StudentTimetablePage(),
    StudentSubjectSchedulePage(),
    StudentProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleNotifications();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _scheduleNotifications() async {
    await NotificationService.initialize();

    final snapshot =
    await FirebaseFirestore.instance.collection('timetable').get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final day = data['day']?.toString() ?? '';
      final subject = data['subject']?.toString() ?? '';
      final startTime = data['startTime']?.toString() ?? '';

      if (day.isEmpty || subject.isEmpty || startTime.isEmpty) {
        continue;
      }

      await NotificationService.scheduleClassNotification(
        id: NotificationService.stableNotificationId(doc.id),
        subject: subject,
        day: day,
        startTime: startTime,
      );
    }

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book),
            label: 'Subject Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ---------------- STUDENT HOME PAGE ----------------

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      color: beigeColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            const Text(
              'Welcome to Campus Mate',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              user?.email ?? 'Student',
              style: const TextStyle(
                fontSize: 14,
                color: darkBrown,
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              "Today's Timetable",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkBrown,
              ),
            ),

            const SizedBox(height: 15),

            const TodayTimetable(),
          ],
        ),
      ),
    );

  }
}

// ---------------- TODAY TIMETABLE ----------------

class TodayTimetable extends StatelessWidget {
  const TodayTimetable({super.key});

  String _getToday() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return days[DateTime.now().weekday - 1];

  }

  @override
  Widget build(BuildContext context) {
    final today = _getToday();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('timetable')
          .where('day', isEqualTo: today)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Text('Unable to load timetable');
        }

        final docs = snapshot.data?.docs ?? [];

        docs.sort((a, b) {
          final aPeriod =
              (a.data() as Map<String, dynamic>)['periodNumber'] ?? 0;
          final bPeriod =
              (b.data() as Map<String, dynamic>)['periodNumber'] ?? 0;

          return (aPeriod as num).compareTo(bPeriod as num);
        });

        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Text(
              'No classes scheduled for today.',
              textAlign: TextAlign.center,
              style: TextStyle(color: darkBrown),
            ),
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final subject = data['subject']?.toString() ?? '';
            final startTime = data['startTime']?.toString() ?? '';
            final endTime = data['endTime']?.toString() ?? '';
            final period = data['periodNumber']?.toString() ?? '';

            return Card(
              color: Colors.white,
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: primaryColor,
                  child: Text(
                    period,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  subject,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),
                subtitle: Text('$startTime - $endTime'),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: goldColor,
                ),
              ),
            );
          }).toList(),
        );
      },
    );

  }
}
// ==========================================
// STUDENT TIMETABLE PAGE
// ==========================================

class StudentTimetablePage extends StatelessWidget {
  const StudentTimetablePage({super.key});

  static const List<String> days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: days.length,
      child: Scaffold(
        backgroundColor: beigeColor,

        appBar: AppBar(
          title: const Text('My Timetable'),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,

          bottom: TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: goldColor,

            tabs: days.map((day) {
              return Tab(text: day.substring(0, 3));
            }).toList(),
          ),
        ),

        body: TabBarView(
          children: days.map((day) {
            return DayTimetable(day: day);
          }).toList(),
        ),
      ),
    );
  }
}

// ==========================================
// DAY TIMETABLE
// ==========================================

class DayTimetable extends StatelessWidget {
  final String day;

  const DayTimetable({
    super.key,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('timetable')
          .where('day', isEqualTo: day)
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load timetable'),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No classes available'),
          );
        }

        final docs = snapshot.data!.docs.toList();

        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;

          final aPeriod =
          (aData['periodNumber'] ?? 0) as num;

          final bPeriod =
          (bData['periodNumber'] ?? 0) as num;

          return aPeriod.compareTo(bPeriod);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,

          itemBuilder: (context, index) {
            final data =
            docs[index].data() as Map<String, dynamic>;

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),

              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: primaryColor,

                  child: Text(
                    '${data['periodNumber'] ?? ''}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ),

                title: Text(
                  data['subject']?.toString() ?? 'Class',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                subtitle: Text(
                  '${data['startTime'] ?? ''} - '
                      '${data['endTime'] ?? ''}',
                ),

                trailing: const Icon(
                  Icons.book,
                  color: goldColor,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ==========================================
// STUDENT SUBJECT SCHEDULE PAGE
// ==========================================

class StudentSubjectSchedulePage extends StatelessWidget {
  const StudentSubjectSchedulePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beigeColor,

      appBar: AppBar(
        title: const Text('Subject Schedule'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),

      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('subject_schedule')
            .orderBy('subjectName')
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load subject schedule',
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
                    color: primaryColor,
                  ),

                  SizedBox(height: 15),

                  Text(
                    'No Subject Schedule Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Subject details will appear here.',
                    style: TextStyle(
                      color: darkBrown,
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
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(16),
                ),

                child: const Row(
                  children: [
                    Icon(
                      Icons.school,
                      color: goldColor,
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

  // SUBJECT CARD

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
                  backgroundColor: primaryColor,

                  child: Text(
                    '$number',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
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
                      color: primaryColor,
                    ),
                  ),
                ),

                const Icon(
                  Icons.menu_book,
                  color: goldColor,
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

  // SUBJECT DETAILS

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
          color: primaryColor,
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
                  color: primaryColor,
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
class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _registerController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploading = false;

  String _email = '';
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _registerController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!mounted) return;

      final data = doc.data() ?? {};

      setState(() {
        _nameController.text = data['name'] ?? '';
        _registerController.text = data['registerNumber'] ?? '';
        _email = user.email ?? '';
        _photoUrl = data['photoUrl'];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile: $e')),
      );
    }

  }

  Future<void> _uploadProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final picker = ImagePicker();

      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null) return;

      if (mounted) setState(() => _isUploading = true);

      final bytes = await image.readAsBytes();

      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/'
            '$cloudinaryCloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = cloudinaryUploadPreset
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: image.name,
          ),
        );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final result = jsonDecode(responseBody);

      if (response.statusCode == 200 && result['secure_url'] != null) {
        final photoUrl = result['secure_url'];

        await _firestore.collection('users').doc(user.uid).set({
          'photoUrl': photoUrl,
        }, SetOptions(merge: true));

        if (!mounted) return;

        setState(() {
          _photoUrl = photoUrl;
          _isUploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      } else {
        throw Exception(result['error']?['message'] ?? 'Upload failed');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isUploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo upload failed: $e')),
      );
    }

  }

  Future<void> _removeProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'photoUrl': FieldValue.delete(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      setState(() => _photoUrl = null);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo removed')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove photo: $e')),
      );
    }

  }

  Future<void> _saveProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (_nameController.text.trim().isEmpty ||
        _registerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'name': _nameController.text.trim(),
        'registerNumber': _registerController.text.trim(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save profile: $e')),
      );
    }

  }

  Future<void> _logout() async {
    await _auth.signOut();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/',
          (route) => false,
    );

  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      color: beigeColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            CircleAvatar(
              radius: 55,
              backgroundColor: goldColor,
              backgroundImage:
              _photoUrl != null && _photoUrl!.isNotEmpty
                  ? NetworkImage(_photoUrl!)
                  : null,
              child: _photoUrl == null || _photoUrl!.isEmpty
                  ? const Icon(
                Icons.person,
                size: 60,
                color: Colors.white,
              )
                  : null,
            ),

            const SizedBox(height: 12),

            TextButton.icon(
              onPressed: _isUploading ? null : _uploadProfilePhoto,
              icon: const Icon(Icons.camera_alt),
              label: Text(
                _isUploading ? 'Uploading...' : 'Change Profile Photo',
              ),
            ),

            if (_photoUrl != null && _photoUrl!.isNotEmpty)
              TextButton.icon(
                onPressed: _removeProfilePhoto,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
              ),

            const SizedBox(height: 25),

            _buildTextField(
              controller: _nameController,
              label: 'Student Name',
              icon: Icons.person_outline,
            ),

            const SizedBox(height: 16),

            _buildTextField(
              controller: _registerController,
              label: 'Register Number',
              icon: Icons.badge_outlined,
            ),

            const SizedBox(height: 16),

            TextFormField(
              initialValue: _email,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: const Icon(Icons.email_outlined),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save Profile',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );

  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

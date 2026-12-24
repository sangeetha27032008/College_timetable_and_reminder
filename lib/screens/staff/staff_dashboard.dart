import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../home_screen.dart';
import 'manage_timetable.dart';
import 'manage_subject_schedule.dart';

// CLOUDINARY DETAILS
const String cloudName = 'stxe2kwj';
const String uploadPreset = 'campus_mate_upload';

// APP COLORS
const Color burgundy = Color(0xFF702632);
const Color mutedGold = Color(0xFFC6A15B);
const Color beige = Color(0xFFF7F3ED);
const Color darkBrown = Color(0xFF332B2B);

// ================= STAFF DASHBOARD =================

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() =>
      _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    StaffHomePage(),
    ManageTimetablePage(),
    ManageSubjectSchedulePage(),
    StaffProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: burgundy,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Subject Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ================= STAFF HOME PAGE =================

class StaffHomePage extends StatelessWidget {
  const StaffHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: user == null
          ? const Center(
        child: Text('Please login again'),
      )
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final staffName =
              data['name']?.toString() ?? 'Staff';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $staffName!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: burgundy,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Welcome to Campus Mate Staff Portal',
                  style: TextStyle(
                    color: darkBrown,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Quick Access',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 15),

                // MANAGE TIMETABLE

                _staffMenuCard(
                  context,
                  icon: Icons.calendar_month,
                  title: 'Manage Timetable',
                  subtitle:
                  'View and manage class timetable',
                  onTap: () {
                    final state =
                    context.findAncestorStateOfType<
                        _StaffDashboardState>();

                    state?.setState(() {
                      state.selectedIndex = 1;
                    });
                  },
                ),

                // MANAGE SUBJECT SCHEDULE

                _staffMenuCard(
                  context,
                  icon: Icons.menu_book,
                  title: 'Manage Subject Schedule',
                  subtitle:
                  'Add and manage subject details',
                  onTap: () {
                    final state =
                    context.findAncestorStateOfType<
                        _StaffDashboardState>();

                    state?.setState(() {
                      state.selectedIndex = 2;
                    });
                  },
                ),

                // PROFILE

                _staffMenuCard(
                  context,
                  icon: Icons.person,
                  title: 'My Profile',
                  subtitle: 'View and edit your profile',
                  onTap: () {
                    final state =
                    context.findAncestorStateOfType<
                        _StaffDashboardState>();

                    state?.setState(() {
                      state.selectedIndex = 3;
                    });
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  "Today's Timetable",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 12),

                _todayTimetable(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _staffMenuCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: beige,
          child: Icon(
            icon,
            color: burgundy,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkBrown,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  // ================= TODAY'S TIMETABLE =================

  Widget _todayTimetable() {
    final today = _todayName();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('timetable')
          .where('day', isEqualTo: today)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Text(
            'Unable to load timetable',
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No timetable available for today',
              ),
            ),
          );
        }

        final sortedDocs = [...docs];

        sortedDocs.sort((a, b) {
          final periodA =
              (a.data()['periodNumber'] as num?) ?? 0;

          final periodB =
              (b.data()['periodNumber'] as num?) ?? 0;

          return periodA.compareTo(periodB);
        });

        return Column(
          children: sortedDocs.map((doc) {
            final data = doc.data();

            return Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(
                  Icons.access_time,
                  color: burgundy,
                ),
                title: Text(
                  data['subject']?.toString() ?? 'Subject',
                ),
                subtitle: Text(
                  '${data['startTime'] ?? ''} - '
                      '${data['endTime'] ?? ''}',
                ),
                trailing: Text(
                  'Period ${data['periodNumber'] ?? ''}',
                  style: const TextStyle(
                    color: burgundy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  String _todayName() {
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
}
class StaffProfilePage extends StatefulWidget {
  const StaffProfilePage({super.key});

  @override
  State<StaffProfilePage> createState() => _StaffProfilePageState();
}

class _StaffProfilePageState extends State<StaffProfilePage> {
  final TextEditingController nameController = TextEditingController();

  bool isUploading = false;
  bool isSaving = false;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> uploadProfilePhoto(String uid) async {
    try {
      final picker = ImagePicker();

      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 800,
      );

      if (image == null || !mounted) return;

      setState(() => isUploading = true);

      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', uri);
      request.fields['upload_preset'] = uploadPreset;

      request.files.add(
        await http.MultipartFile.fromPath('file', image.path),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode != 200) {
        throw Exception('Cloudinary upload failed: $responseBody');
      }

      final result = jsonDecode(responseBody) as Map<String, dynamic>;
      final photoUrl = result['secure_url'] as String?;

      if (photoUrl == null || photoUrl.isEmpty) {
        throw Exception('Photo URL not received');
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'photoUrl': photoUrl});

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  Future<void> deleteProfilePhoto(String uid) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Profile Photo?'),
        content: const Text(
          'Are you sure you want to delete your profile photo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'photoUrl': FieldValue.delete()});

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo deletion failed: $e')),
      );
    }
  }

  Future<void> saveProfile(String uid) async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'name': nameController.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login again'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        title: const Text('Staff Profile'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load profile'),
            );
          }

          final data = snapshot.data?.data() ?? {};

          final name = data['name']?.toString() ?? '';
          final email =
              data['email']?.toString() ?? user.email ?? '';
          final registerNumber =
              data['registerNumber']?.toString() ?? '';
          final photoUrl = data['photoUrl']?.toString() ?? '';

          if (nameController.text != name) {
            nameController.text = name;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                CircleAvatar(
                  radius: 65,
                  backgroundColor: Colors.white,
                  backgroundImage: photoUrl.isNotEmpty
                      ? NetworkImage(photoUrl)
                      : null,
                  child: photoUrl.isEmpty
                      ? const Icon(
                    Icons.person,
                    size: 70,
                    color: burgundy,
                  )
                      : null,
                ),

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: isUploading
                          ? null
                          : () => uploadProfilePhoto(user.uid),
                      icon: const Icon(
                        Icons.camera_alt,
                        color: burgundy,
                      ),
                      label: Text(
                        isUploading ? 'Uploading...' : 'Change Photo',
                        style: const TextStyle(color: burgundy),
                      ),
                    ),

                    if (photoUrl.isNotEmpty)
                      TextButton.icon(
                        onPressed: isUploading
                            ? null
                            : () => deleteProfilePhoto(user.uid),
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        label: const Text(
                          'Delete Photo',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),

                if (isUploading)
                  const CircularProgressIndicator(),

                const SizedBox(height: 25),

                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Staff Name',
                    prefixIcon: const Icon(
                      Icons.person,
                      color: burgundy,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                TextFormField(
                  initialValue: email,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: const Icon(
                      Icons.email,
                      color: burgundy,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                TextFormField(
                  initialValue: registerNumber,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Register Number',
                    prefixIcon: const Icon(
                      Icons.badge,
                      color: burgundy,
                    ),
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: burgundy,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: isSaving
                        ? null
                        : () => saveProfile(user.uid),
                    child: isSaving
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : const Text('Save Profile'),
                  ),
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();

                      if (!context.mounted) return;

                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                            (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
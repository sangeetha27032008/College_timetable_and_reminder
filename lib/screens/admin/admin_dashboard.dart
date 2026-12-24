import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../staff/manage_timetable.dart';
import '../staff/manage_subject_schedule.dart';

// COLORS
const Color burgundy = Color(0xFF702632);
const Color gold = Color(0xFFC6A15B);
const Color beige = Color(0xFFF7F3ED);
const Color darkBrown = Color(0xFF332B2B);

// CLOUDINARY
const String cloudName = 'stxe2kwj';
const String uploadPreset = 'campus_mate_upload';

// --------------------------------------------------
// ADMIN DASHBOARD
// --------------------------------------------------

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  final List<Widget> pages = [
    const AdminHomePage(),
    ManageTimetablePage(),
    ManageSubjectSchedulePage(),
    const ManageUsersPage(),
    const AdminProfilePage(),
  ];

  final List<String> titles = [
    'Admin Dashboard',
    'Manage Timetable',
    'Subject Schedule',
    'Manage Users',
    'Admin Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beige,

      appBar: AppBar(
        title: Text(
          titles[selectedIndex],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: burgundy,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),

      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: burgundy,
        unselectedItemColor: Colors.grey,

        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Subjects',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Users',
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

// --------------------------------------------------
// ADMIN HOME PAGE
// --------------------------------------------------

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  Widget statCard(
      String title,
      String count,
      IconData icon,
      ) {
    return Card(
      color: Colors.white,
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Row(
          children: [
            Icon(
              icon,
              size: 40,
              color: burgundy,
            ),

            const SizedBox(width: 20),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: burgundy,
                    ),
                  ),

                  Text(
                    title,
                    style: const TextStyle(
                      color: darkBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load users'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final users = snapshot.data!.docs;

        int students = 0;
        int staff = 0;
        int admins = 0;

        for (final doc in users) {
          final data = doc.data() as Map<String, dynamic>;

          final role = data['role'];

          if (role == 'student') {
            students++;
          } else if (role == 'staff') {
            staff++;
          } else if (role == 'admin') {
            admins++;
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [
              const Text(
                'Welcome, Admin!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: burgundy,
                ),
              ),

              const SizedBox(height: 20),

              statCard(
                'Total Users',
                users.length.toString(),
                Icons.people,
              ),

              statCard(
                'Students',
                students.toString(),
                Icons.school,
              ),

              statCard(
                'Staff',
                staff.toString(),
                Icons.person,
              ),

              statCard(
                'Admins',
                admins.toString(),
                Icons.admin_panel_settings,
              ),
            ],
          ),
        );
      },
    );
  }
}
// --------------------------------------------------
// MANAGE USERS PAGE
// --------------------------------------------------

class ManageUsersPage extends StatelessWidget {
  const ManageUsersPage({super.key});

  Future<void> changeRole(
      String userId,
      String role,
      ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({
      'role': role,
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentAdminId =
        FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load users'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final users = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: users.length,

          itemBuilder: (context, index) {
            final doc = users[index];

            final data =
            doc.data() as Map<String, dynamic>;

            final name = data['name'] ?? 'No Name';
            final email = data['email'] ?? 'No Email';
            final role = data['role'] ?? 'student';
            final photoUrl = data['photoUrl'];

            final isCurrentAdmin =
                doc.id == currentAdminId;

            final isAdminAccount = role == 'admin';

            return Card(
              color: Colors.white,
              elevation: 3,
              margin: const EdgeInsets.symmetric(
                vertical: 7,
              ),

              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: beige,

                  backgroundImage:
                  photoUrl != null &&
                      photoUrl.toString().isNotEmpty
                      ? NetworkImage(photoUrl.toString())
                      : null,

                  child:
                  photoUrl == null ||
                      photoUrl.toString().isEmpty
                      ? const Icon(
                    Icons.person,
                    color: burgundy,
                  )
                      : null,
                ),

                title: Text(
                  name.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                subtitle: Text(
                  '$email\nRole: $role',
                ),

                isThreeLine: true,

                trailing:
                isCurrentAdmin || isAdminAccount
                    ? const Icon(
                  Icons.lock,
                  color: Colors.grey,
                )
                    : PopupMenuButton<String>(
                  onSelected: (newRole) async {
                    try {
                      await changeRole(
                        doc.id,
                        newRole,
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        SnackBar(
                          content: Text(
                            'Role changed to $newRole',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        SnackBar(
                          content: Text(
                            'Error: $e',
                          ),
                        ),
                      );
                    }
                  },

                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'student',
                      child: Text('Make Student'),
                    ),

                    PopupMenuItem(
                      value: 'staff',
                      child: Text('Make Staff'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
// --------------------------------------------------
// ADMIN PROFILE PAGE
// --------------------------------------------------

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({super.key});

  @override
  State<AdminProfilePage> createState() =>
      _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final TextEditingController nameController =
  TextEditingController();

  final ImagePicker picker = ImagePicker();

  bool isEditing = false;
  bool isUploading = false;
  bool isSaving = false;
  bool isLoggingOut = false;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  // UPLOAD PROFILE PHOTO

  Future<void> uploadProfilePhoto(String uid) async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
      );

      if (image == null) return;

      setState(() {
        isUploading = true;
      });

      final request = http.MultipartRequest(
        'POST',
        Uri.parse(
          'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
        ),
      );

      request.fields['upload_preset'] = uploadPreset;

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          image.path,
        ),
      );

      final response = await request.send();

      final responseData =
      await response.stream.bytesToString();

      if (response.statusCode != 200) {
        throw Exception('Image upload failed');
      }

      final result = jsonDecode(responseData);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'photoUrl': result['secure_url'],
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  // DELETE PROFILE PHOTO

  Future<void> deleteProfilePhoto(String uid) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'photoUrl': FieldValue.delete(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo removed'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
          ),
        );
      }
    }
  }

  // SAVE PROFILE

  Future<void> saveProfile(String uid) async {
    final name = nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'name': name,
      });

      if (mounted) {
        setState(() {
          isEditing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // LOGOUT

  Future<void> logout() async {
    setState(() {
      isLoggingOut = true;
    });

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
            (route) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoggingOut = false;
        });
      }
    }
  }

  // PROFILE UI

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('User not logged in'),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load profile'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.data!.exists) {
          return const Center(
            child: Text('Profile not found'),
          );
        }

        final data =
        snapshot.data!.data() as Map<String, dynamic>;

        final name = data['name'] ?? '';
        final email = user.email ?? '';
        final photoUrl = data['photoUrl'];

        if (!isEditing &&
            nameController.text != name.toString()) {
          nameController.text = name.toString();
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [
              // PROFILE PHOTO

              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: beige,

                    backgroundImage:
                    photoUrl != null &&
                        photoUrl.toString().isNotEmpty
                        ? NetworkImage(photoUrl.toString())
                        : null,

                    child:
                    photoUrl == null ||
                        photoUrl.toString().isEmpty
                        ? const Icon(
                      Icons.person,
                      size: 65,
                      color: burgundy,
                    )
                        : null,
                  ),

                  IconButton(
                    onPressed: isUploading
                        ? null
                        : () => uploadProfilePhoto(user.uid),

                    icon: const Icon(Icons.camera_alt),

                    style: IconButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),

              if (isUploading) ...[
                const SizedBox(height: 10),

                const CircularProgressIndicator(
                  color: burgundy,
                ),
              ],

              if (photoUrl != null &&
                  photoUrl.toString().isNotEmpty)
                TextButton.icon(
                  onPressed: () =>
                      deleteProfilePhoto(user.uid),

                  icon: const Icon(Icons.delete_outline),

                  label: const Text(
                    'Remove Profile Photo',
                  ),

                  style: TextButton.styleFrom(
                    foregroundColor: burgundy,
                  ),
                ),

              const SizedBox(height: 25),

              // ADMIN INFORMATION

              Card(
                color: Colors.white,
                elevation: 3,

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),

                child: Padding(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Admin Information',

                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: burgundy,
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextFormField(
                        controller: nameController,
                        enabled: isEditing,

                        decoration: InputDecoration(
                          labelText: 'Name',

                          prefixIcon: const Icon(
                            Icons.person,
                            color: burgundy,
                          ),

                          filled: true,
                          fillColor: beige,

                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      TextFormField(
                        initialValue: email,
                        readOnly: true,
                        enabled: false,

                        decoration: InputDecoration(
                          labelText: 'Email',

                          prefixIcon: const Icon(
                            Icons.email,
                            color: burgundy,
                          ),

                          filled: true,
                          fillColor: beige,

                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // EDIT / SAVE BUTTON

                      SizedBox(
                        width: double.infinity,
                        height: 50,

                        child: ElevatedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () {
                            if (isEditing) {
                              saveProfile(user.uid);
                            } else {
                              setState(() {
                                isEditing = true;
                              });
                            }
                          },

                          icon: isSaving
                              ? const SizedBox(
                            width: 18,
                            height: 18,

                            child:
                            CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Icon(
                            isEditing
                                ? Icons.save
                                : Icons.edit,
                          ),

                          label: Text(
                            isSaving
                                ? 'Saving...'
                                : isEditing
                                ? 'SAVE PROFILE'
                                : 'EDIT PROFILE',
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: burgundy,
                            foregroundColor: Colors.white,

                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                      if (isEditing) ...[
                        const SizedBox(height: 10),

                        SizedBox(
                          width: double.infinity,

                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                isEditing = false;
                                nameController.text =
                                    name.toString();
                              });
                            },

                            child: const Text(
                              'CANCEL',
                              style: TextStyle(
                                color: burgundy,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // LOGOUT BUTTON

              SizedBox(
                width: double.infinity,
                height: 55,

                child: ElevatedButton.icon(
                  onPressed:
                  isLoggingOut ? null : logout,

                  icon: isLoggingOut
                      ? const SizedBox(
                    height: 20,
                    width: 20,

                    child:
                    CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.logout),

                  label: Text(
                    isLoggingOut
                        ? 'LOGGING OUT...'
                        : 'LOGOUT',

                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: burgundy,
                    foregroundColor: Colors.white,

                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        );
      },
    );
  }
}
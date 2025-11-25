import 'dart:convert';
import 'package:auth_app/BulletinForm.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login.dart';
import 'student_management.dart';
import 'classe_management_page.dart';
import 'AbsenceForm.dart';
import 'note.dart';
import 'package:http/http.dart' as http;

// ================= Dashboard =================
class Dashboard extends StatefulWidget {
  final String email;
  const Dashboard({Key? key, required this.email}) : super(key: key);

  @override
  _DashboardState createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final String baseUrl = "http://10.0.2.2:8090";

  int totalStudents = 0;
  int totalClasses = 0;
  int totalAbsences = 0;
  int totalNotes = 0;

  @override
  void initState() {
    super.initState();
    fetchStats();
  }

  Future<void> fetchStats() async {
    try {
      // Récupérer le total des étudiants
      final studentsResp = await http.get(Uri.parse('$baseUrl/etudiant/all'));
      if (studentsResp.statusCode == 200) {
        final List data = json.decode(studentsResp.body);
        totalStudents = data.length;
      }

      // Récupérer le total des classes
      final classesResp = await http.get(Uri.parse('$baseUrl/class/all'));
      if (classesResp.statusCode == 200) {
        final List data = json.decode(classesResp.body);
        totalClasses = data.length;
      }

      // Récupérer le total des absences
      final absencesResp = await http.get(Uri.parse('$baseUrl/absence/all'));
      if (absencesResp.statusCode == 200) {
        final List data = json.decode(absencesResp.body);
        totalAbsences = data.length;
      }

      // Récupérer le total des notes
      final notesResp = await http.get(Uri.parse('$baseUrl/note/all'));
      if (notesResp.statusCode == 200) {
        final List data = json.decode(notesResp.body);
        totalNotes = data.length;
      }

      setState(() {});
    } catch (e) {
      print("Erreur fetchStats: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Dashboard", style: GoogleFonts.poppins()),
        backgroundColor: Colors.blueAccent,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.blueAccent),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 40, color: Colors.blueAccent),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Welcome, ${widget.email} 👋',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            // --- Menu ---
            ListTile(
              leading: const Icon(Icons.school),
              title: Text("Student Management", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => StudentManagementPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.class_),
              title: Text("Class Management", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ClasseManagementPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.event_busy),
              title: Text("Absence Management", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => AbsenceForm()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.note),
              title: Text("Notes Management", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NoteManagementPage()));
              },
            ),
            ListTile(
  leading: const Icon(Icons.school_outlined),
  title: Text("Bulletin Management", style: GoogleFonts.poppins()),
  onTap: () {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const BulletinForm()));
  },
),

            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: Text("Logout", style: GoogleFonts.poppins(color: Colors.redAccent)),
              onTap: () {
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const Login()));
              },
            ),
          ],
        ),
      ),
      body: Container(
        padding: const EdgeInsets.all(16),
        color: Colors.grey[100],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Bienvenue, ${widget.email} 👋",
              style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent),
            ),
            const SizedBox(height: 20),

            // --- Stats banner ---
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  StatCard(title: "Étudiants", value: totalStudents, color: Colors.orangeAccent),
                  StatCard(title: "Classes", value: totalClasses, color: Colors.greenAccent),
                  StatCard(title: "Absences", value: totalAbsences, color: Colors.redAccent),
                  StatCard(title: "Notes", value: totalNotes, color: Colors.purpleAccent),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // --- Grid menu ---
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  DashboardCard(
                    icon: Icons.school,
                    title: "Student Management",
                    color: Colors.orangeAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => StudentManagementPage()),
                      );
                    },
                  ),
                  DashboardCard(
                    icon: Icons.class_,
                    title: "Class Management",
                    color: Colors.greenAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ClasseManagementPage()),
                      );
                    },
                  ),
                  DashboardCard(
                    icon: Icons.event_busy,
                    title: "Absence Management",
                    color: Colors.redAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AbsenceForm()),
                      );
                    },
                  ),
                  DashboardCard(
                    icon: Icons.note,
                    title: "Notes Management",
                    color: Colors.purpleAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NoteManagementPage()),
                      );
                    },
                  ),
                  DashboardCard(
  icon: Icons.receipt_long,
  title: "Bulletin Management",
  color: Colors.teal,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BulletinForm()),
    );
  },
),

                  DashboardCard(
                    icon: Icons.logout,
                    title: "Logout",
                    color: Colors.blueGrey,
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const Login()),
                      );
                    },
                  
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= Components =================
class DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const DashboardCard({
    Key? key,
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(2, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.white),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final int value;
  final Color color;

  const StatCard({Key? key, required this.title, required this.value, required this.color}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(2, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value.toString(),
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

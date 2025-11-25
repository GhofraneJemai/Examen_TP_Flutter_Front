import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// ======== MODELS ========
class Departement {
  final int id;
  final String nomDept;

  Departement({required this.id, required this.nomDept});

  factory Departement.fromJson(Map<String, dynamic> json) {
    return Departement(
      id: json['id'],
      nomDept: json['nomDept'],
    );
  }
}

class Classe {
  final int codClass;
  final String nomClass;
  final int? nbreEtud;
  final int deptId;

  Classe({
    required this.codClass,
    required this.nomClass,
    this.nbreEtud,
    required this.deptId,
  });

  factory Classe.fromJson(Map<String, dynamic> json) {
    return Classe(
      codClass: json['codClass'],
      nomClass: json['nomClass'],
      nbreEtud: json['nbreEtud'] ?? 0,
      deptId: json['departement']['id'],
    );
  }
}

class Etudiant {
  final int id;
  final String nom;
  final String prenom;
  final String dateNais;
  final int codClass;
  final int? departementId;

  Etudiant({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.dateNais,
    required this.codClass,
    this.departementId,
  });

  factory Etudiant.fromJson(Map<String, dynamic> json) {
    return Etudiant(
      id: json['id'],
      nom: json['nom'],
      prenom: json['prenom'],
      dateNais: json['dateNais'] ?? '',
      codClass: json['classe'] != null ? json['classe']['codClass'] : 0,
      departementId: json['departement'] != null ? json['departement']['id'] : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'dateNais': dateNais,
      'classe': {'codClass': codClass},
      'departement': {'id': departementId}
    };
  }
}


// ======== UI PAGE ========
class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({Key? key}) : super(key: key);

  @override
  _StudentManagementPageState createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  final String baseUrl = "http://10.0.2.2:8090";

  List<Departement> departements = [];
  Departement? selectedDepartement;

  List<Classe> allClasses = [];
  List<Classe> classes = [];
  Classe? selectedClasse;

  List<Etudiant> etudiants = [];

  @override
  void initState() {
    super.initState();
    fetchDepartements();
    fetchClasses();
  }

  // ======== FETCH ========
  Future<void> fetchDepartements() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/departement/all'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          departements = data.map((json) => Departement.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print("Erreur fetchDepartements: $e");
    }
  }

  Future<void> fetchClasses() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/class/all'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          allClasses = data.map((json) => Classe.fromJson(json)).toList();
          filterClasses();
        });
      }
    } catch (e) {
      print("Erreur fetchClasses: $e");
    }
  }

  void filterClasses() {
    if (selectedDepartement == null) {
      classes = [];
    } else {
      classes = allClasses.where((c) => c.deptId == selectedDepartement!.id).toList();
    }
  }

  Future<void> fetchEtudiantsByClasse(int classeId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/etudiant/byClass?classeId=$classeId'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          etudiants = data.map((json) => Etudiant.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print("Erreur fetchEtudiantsByClasse: $e");
    }
  }

  // ======== CRUD Étudiant ========
  Future<void> addEtudiant(String nom, String prenom, String dateNais) async {
    if (selectedClasse == null) return;
    final response = await http.post(
      Uri.parse('$baseUrl/etudiant/add'),
      headers: {'Content-Type': 'application/json'},
body: json.encode({
  'nom': nom,
  'prenom': prenom,
  'dateNais': dateNais,
  'classe': {'codClass': selectedClasse!.codClass},
  'departement': {'id': selectedClasse!.deptId}
}),

    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      fetchEtudiantsByClasse(selectedClasse!.codClass);
    }
  }

  Future<void> updateEtudiant(Etudiant e, String nom, String prenom, String dateNais) async {
    final response = await http.put(
      Uri.parse('$baseUrl/etudiant/update'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'nom': nom,
        'prenom': prenom,
        'dateNais': dateNais,
        'classe': {'codClass': selectedClasse!.codClass},
        'departement': {'id': selectedClasse!.deptId}
      }),


    );
    if (response.statusCode == 200) {
      fetchEtudiantsByClasse(selectedClasse!.codClass);
    }
  }

  Future<void> deleteEtudiant(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/etudiant/delete?id=$id'));
    if (response.statusCode == 200 || response.statusCode == 204) {
      fetchEtudiantsByClasse(selectedClasse!.codClass);
    }
  }

  // ======== DIALOG ========
  void openEtudiantDialog({Etudiant? etudiant}) {
    final nomController = TextEditingController(text: etudiant?.nom ?? '');
    final prenomController = TextEditingController(text: etudiant?.prenom ?? '');
    final dateController = TextEditingController(text: etudiant?.dateNais ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          etudiant == null ? 'Ajouter Étudiant' : 'Modifier Étudiant',
          style: GoogleFonts.poppins(),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomController,
              decoration: InputDecoration(labelText: 'Nom', labelStyle: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: prenomController,
              decoration: InputDecoration(labelText: 'Prénom', labelStyle: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dateController,
              decoration: InputDecoration(
                  labelText: 'Date de naissance (yyyy-MM-dd)',
                  labelStyle: GoogleFonts.poppins()),
              readOnly: true,
              onTap: () async {
                DateTime? pickedDate = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                );
                if (pickedDate != null) {
                  dateController.text = pickedDate.toIso8601String().split('T').first;
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: GoogleFonts.poppins(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () {
              if (etudiant == null) {
                addEtudiant(nomController.text, prenomController.text, dateController.text);
              } else {
                updateEtudiant(etudiant, nomController.text, prenomController.text, dateController.text);
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            child: Text('Valider', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ======== BUILD ========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Gestion des étudiants", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      floatingActionButton: selectedClasse == null
          ? null
          : FloatingActionButton(
              onPressed: () => openEtudiantDialog(),
              backgroundColor: Colors.blueAccent,
              child: const Icon(Icons.add),
            ),
      body: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Dropdown Departement
            DropdownButton<Departement>(
              value: selectedDepartement,
              hint: Text('Sélectionnez un département', style: GoogleFonts.poppins()),
              isExpanded: true,
              items: departements.map((d) {
                return DropdownMenuItem<Departement>(
                  value: d,
                  child: Text(d.nomDept, style: GoogleFonts.poppins()),
                );
              }).toList(),
              onChanged: (d) {
                setState(() {
                  selectedDepartement = d;
                  selectedClasse = null;
                  filterClasses();
                  etudiants = [];
                });
              },
            ),
            const SizedBox(height: 10),
            // Dropdown Classe
            DropdownButton<Classe>(
              value: selectedClasse,
              hint: Text('Sélectionnez une classe', style: GoogleFonts.poppins()),
              isExpanded: true,
              items: classes.map((c) {
                return DropdownMenuItem<Classe>(
                  value: c,
                  child: Text(c.nomClass, style: GoogleFonts.poppins()),
                );
              }).toList(),
              onChanged: (c) {
                setState(() {
                  selectedClasse = c;
                  etudiants = [];
                });
                if (selectedClasse != null) fetchEtudiantsByClasse(selectedClasse!.codClass);
              },
            ),
            const SizedBox(height: 20),
            Expanded(
              child: etudiants.isEmpty
                  ? Center(child: Text('Aucun étudiant trouvé', style: GoogleFonts.poppins(fontSize: 18)))
                  : ListView.builder(
                      itemCount: etudiants.length,
                      itemBuilder: (context, index) {
                        final e = etudiants[index];
                        return Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 6,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            title: Text("${e.nom} ${e.prenom}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                            subtitle: Text("Né(e) le : ${e.dateNais}", style: GoogleFonts.poppins()),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => openEtudiantDialog(etudiant: e),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => deleteEtudiant(e.id),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

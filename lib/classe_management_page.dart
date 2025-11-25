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
  final int nbreEtud;
  final int deptId;

  Classe({
    required this.codClass,
    required this.nomClass,
    required this.nbreEtud,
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

// ======== UI PAGE ========
class ClasseManagementPage extends StatefulWidget {
  const ClasseManagementPage({Key? key}) : super(key: key);

  @override
  State<ClasseManagementPage> createState() => _ClasseManagementPageState();
}

class _ClasseManagementPageState extends State<ClasseManagementPage> {
  final String baseUrl = "http://10.0.2.2:8090";

  List<Departement> departements = [];
  Departement? selectedDepartement;

  List<Classe> allClasses = [];
  List<Classe> classes = [];

  @override
  void initState() {
    super.initState();
    fetchDepartements();
    fetchClasses();
  }

  // ======== FETCH DATA ========
  Future<void> fetchDepartements() async {
    final response = await http.get(Uri.parse('$baseUrl/departement/all'));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      setState(() {
        departements = data.map((json) => Departement.fromJson(json)).toList();
      });
    }
  }

  Future<void> fetchClasses() async {
    final response = await http.get(Uri.parse('$baseUrl/class/all'));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      setState(() {
        allClasses = data.map((json) => Classe.fromJson(json)).toList();
        filterClasses();
      });
    }
  }

  // Filtre selon le département sélectionné
  void filterClasses() {
    if (selectedDepartement == null) {
      classes = allClasses;
    } else {
      classes = allClasses
          .where((c) => c.deptId == selectedDepartement!.id)
          .toList();
    }
  }

  // ======== DIALOG AJOUT/MODIF ========
  void openClasseDialog({Classe? classe}) {
    final nomController = TextEditingController(text: classe?.nomClass ?? '');
    final nbreController =
        TextEditingController(text: classe?.nbreEtud.toString() ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(classe == null ? "Ajouter Classe" : "Modifier Classe",
            style: GoogleFonts.poppins()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomController,
              decoration: InputDecoration(
                  labelText: "Nom de la classe", labelStyle: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nbreController,
              decoration: InputDecoration(
                  labelText: "Nombre d'étudiants", labelStyle: GoogleFonts.poppins()),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Annuler", style: GoogleFonts.poppins(color: Colors.red))),
          ElevatedButton(
              onPressed: () {
                final nom = nomController.text.trim();
                final nbre = int.tryParse(nbreController.text) ?? 0;
                if (classe == null) {
                  addClasse(nom, nbre, selectedDepartement?.id ?? 0);
                } else {
                  updateClasse(classe, nom, nbre);
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              child: Text("Valider", style: GoogleFonts.poppins(color: Colors.white))),
        ],
      ),
    );
  }

  // ======== CRUD ========
  Future<void> addClasse(String nom, int nbre, int deptId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/class/add'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'nomClass': nom,
        'nbreEtud': nbre,
        'departement': {'id': deptId}
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      fetchClasses();
    }
  }

  Future<void> updateClasse(Classe classe, String nom, int nbre) async {
    final response = await http.put(
      Uri.parse('$baseUrl/class/update'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'codClass': classe.codClass,
        'nomClass': nom,
        'nbreEtud': nbre,
        'departement': {'id': selectedDepartement?.id ?? 0}
      }),
    );
    if (response.statusCode == 200) fetchClasses();
  }

  Future<void> deleteClasse(int id) async {
    final response =
        await http.delete(Uri.parse('$baseUrl/class/delete?id=$id'));
    if (response.statusCode == 200 || response.statusCode == 204) fetchClasses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Gestion des classes", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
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
      floatingActionButton: selectedDepartement == null
          ? null
          : FloatingActionButton(
              onPressed: () => openClasseDialog(),
              backgroundColor: Colors.blueAccent,
              child: const Icon(Icons.add),
            ),
      body: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Dropdown Départements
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
                  filterClasses();
                });
              },
            ),
            const SizedBox(height: 20),
            Expanded(
              child: classes.isEmpty
                  ? Center(child: Text("Aucune classe trouvée", style: GoogleFonts.poppins(fontSize: 18)))
                  : ListView.builder(
                      itemCount: classes.length,
                      itemBuilder: (context, index) {
                        final c = classes[index];
                        return Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 6,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            title: Text(c.nomClass, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                            subtitle: Text("Nombre d'étudiants : ${c.nbreEtud}", style: GoogleFonts.poppins()),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => openClasseDialog(classe: c),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => deleteClasse(c.codClass),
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

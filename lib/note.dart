import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// ======== MODELS ========
class Departement {
  final int id;
  final String nomDept;
  Departement({required this.id, required this.nomDept});
  factory Departement.fromJson(Map<String, dynamic> json) =>
      Departement(id: json['id'], nomDept: json['nomDept']);
}

class Classe {
  final int codClass;
  final String nomClass;
  Classe({required this.codClass, required this.nomClass});
  factory Classe.fromJson(Map<String, dynamic> json) =>
      Classe(codClass: json['codClass'], nomClass: json['nomClass']);
}

class Etudiant {
  final int id;
  final String nom;
  final String prenom;
  final int codClass;
  final int? codDept;
  Etudiant({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.codClass,
    this.codDept,
  });

  factory Etudiant.fromJson(Map<String, dynamic> json) {
    return Etudiant(
      id: json['id'],
      nom: json['nom'],
      prenom: json['prenom'],
      codClass: json['classe'] != null ? json['classe']['codClass'] : 0,
      codDept: json['departement'] != null ? json['departement']['id'] : null,
    );
  }
}

class Matiere {
  final int id;
  final String nom;
  Matiere({required this.id, required this.nom});

  factory Matiere.fromJson(Map<String, dynamic> json) =>
      Matiere(id: json['codMat'], nom: json['intMat']);
}

class Note {
  final int id;
  final Etudiant etudiant;
  final Matiere matiere;
  final double valeur;
  Note({
    required this.id,
    required this.etudiant,
    required this.matiere,
    required this.valeur,
  });

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'],
        etudiant: Etudiant.fromJson(json['etudiant']),
        matiere: Matiere.fromJson(json['matiere']),
        valeur: (json['valeur'] as num).toDouble(),
      );
}

// ======== UI PAGE ========
class NoteManagementPage extends StatefulWidget {
  const NoteManagementPage({Key? key}) : super(key: key);
  @override
  State<NoteManagementPage> createState() => _NoteManagementPageState();
}

class _NoteManagementPageState extends State<NoteManagementPage> {
  final String baseUrl = "http://10.0.2.2:8090";

  List<Departement> departements = [];
  Departement? selectedDepartement;

  List<Classe> classes = [];
  Classe? selectedClasse;

  List<Etudiant> etudiants = [];
  Etudiant? selectedEtudiant;

  List<Matiere> matieres = [];
  Matiere? selectedMatiere;

  List<Note> notes = [];
  final TextEditingController noteController = TextEditingController();

  Note? editingNote; // Track the note being edited

  @override
  void initState() {
    super.initState();
    fetchDepartements();
    fetchMatieres();
  }

  // ======== API CALLS ========
  Future<void> fetchDepartements() async {
    final response = await http.get(Uri.parse('$baseUrl/departement/all'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        departements = data.map((e) => Departement.fromJson(e)).toList();
      });
    }
  }

  Future<void> fetchClassesByDepartement(int deptId) async {
    final response =
        await http.get(Uri.parse('$baseUrl/class/byDepartement?deptId=$deptId'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        classes = data.map((e) => Classe.fromJson(e)).toList();
        selectedClasse = null;
        etudiants = [];
        selectedEtudiant = null;
        notes = [];
      });
    }
  }

  Future<void> fetchEtudiantsByClasse(int classId) async {
    final response =
        await http.get(Uri.parse('$baseUrl/etudiant/byClass?classeId=$classId'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        etudiants = data
            .map((e) => Etudiant.fromJson(e))
            .where((e) =>
                selectedDepartement == null ||
                e.codDept == selectedDepartement!.id)
            .toList();
        selectedEtudiant = null;
        notes = [];
      });
    }
  }

  Future<void> fetchMatieres() async {
    final response = await http.get(Uri.parse('$baseUrl/matiere/all'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        matieres = data.map((e) => Matiere.fromJson(e)).toList();
      });
    }
  }

  Future<void> fetchNotesByEtudiant(int etudiantId) async {
    final response =
        await http.get(Uri.parse('$baseUrl/note/byEtudiant?etudiantId=$etudiantId'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        notes = data.map((e) => Note.fromJson(e)).toList();
      });
    }
  }

  Future<void> addOrUpdateNote() async {
  if (selectedEtudiant == null || selectedMatiere == null || noteController.text.isEmpty) return;
  final valeur = double.tryParse(noteController.text);
  if (valeur == null) return;

  final body = json.encode({
    'etudiant': {'id': selectedEtudiant!.id},
    'matiere': {'codMat': selectedMatiere!.id},
    'valeur': valeur,
  });

  if (editingNote != null) {
    // UPDATE existing note
    final response = await http.put(
      Uri.parse('$baseUrl/note/update/${editingNote!.id}'),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );
    if (response.statusCode == 200) {
      fetchNotesByEtudiant(selectedEtudiant!.id);
      noteController.clear();
      setState(() {
        editingNote = null;
      });
    }
  } else {
    // ADD new note
    final response = await http.post(
      Uri.parse('$baseUrl/note/add'),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      fetchNotesByEtudiant(selectedEtudiant!.id);
      noteController.clear();
    }
  }
}


  Future<void> deleteNote(int noteId) async {
    final response =
        await http.delete(Uri.parse('$baseUrl/note/delete?id=$noteId'));
    if (response.statusCode == 200 || response.statusCode == 204) {
      if (selectedEtudiant != null) fetchNotesByEtudiant(selectedEtudiant!.id);
    }
  }

  // ======== BUILD UI ========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Gestion des notes", style: GoogleFonts.poppins()),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<Departement>(
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: "Département", border: OutlineInputBorder()),
              value: selectedDepartement,
              items: departements
                  .map((d) =>
                      DropdownMenuItem(value: d, child: Text(d.nomDept)))
                  .toList(),
              onChanged: (d) {
                setState(() {
                  selectedDepartement = d;
                  selectedClasse = null;
                  selectedEtudiant = null;
                  classes = [];
                  etudiants = [];
                  notes = [];
                  editingNote = null;
                });
                fetchClassesByDepartement(d!.id);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<Classe>(
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: "Classe", border: OutlineInputBorder()),
              value: selectedClasse,
              items: classes
                  .map((c) =>
                      DropdownMenuItem(value: c, child: Text(c.nomClass)))
                  .toList(),
              onChanged: (c) {
                setState(() {
                  selectedClasse = c;
                  selectedEtudiant = null;
                  etudiants = [];
                  notes = [];
                  editingNote = null;
                });
                fetchEtudiantsByClasse(c!.codClass);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<Etudiant>(
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: "Etudiant", border: OutlineInputBorder()),
              value: selectedEtudiant,
              items: etudiants
                  .map((e) =>
                      DropdownMenuItem(value: e, child: Text("${e.nom} ${e.prenom}")))
                  .toList(),
              onChanged: (e) {
                setState(() {
                  selectedEtudiant = e;
                  notes = [];
                  editingNote = null;
                });
                fetchNotesByEtudiant(e!.id);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<Matiere>(
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: "Matière", border: OutlineInputBorder()),
              value: selectedMatiere,
              items: matieres
                  .map((m) => DropdownMenuItem(value: m, child: Text(m.nom)))
                  .toList(),
              onChanged: (m) => setState(() => selectedMatiere = m),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: noteController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: "Note", border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: addOrUpdateNote,
                  child: Text(editingNote != null ? "Modifier" : "Ajouter"),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: notes.isEmpty
                  ? Center(
                      child: Text("Aucune note",
                          style: GoogleFonts.poppins(fontSize: 18)))
                  : ListView.builder(
                      itemCount: notes.length,
                      itemBuilder: (context, index) {
                        final n = notes[index];
                        return Card(
                          child: ListTile(
                            title: Text("${n.matiere.nom}: ${n.valeur}"),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                               IconButton(
  icon: Icon(Icons.edit, color: Colors.orange),
  onPressed: () {
    setState(() {
      editingNote = n;

      selectedEtudiant = etudiants.firstWhere(
        (e) => e.id == n.etudiant.id,
        orElse: () => etudiants.first,
      );

      selectedMatiere = matieres.firstWhere(
        (m) => m.id == n.matiere.id,
        orElse: () => matieres.first,
      );

      noteController.text = n.valeur.toString();
    });
  },
),

                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => deleteNote(n.id),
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

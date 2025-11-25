import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// ======== MODELS ========
class Classe {
  final int codClass;
  final String nomClass;

  Classe({required this.codClass, required this.nomClass});

  factory Classe.fromJson(Map<String, dynamic> json) {
    return Classe(
      codClass: json['codClass'],
      nomClass: json['nomClass'],
    );
  }
}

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
  final int codMat;
  final String intMat;

  Matiere({required this.codMat, required this.intMat});

  factory Matiere.fromJson(Map<String, dynamic> json) {
    return Matiere(
      codMat: json['codMat'],
      intMat: json['intMat'],
    );
  }
}

class Absence {
  final int id;
  final Etudiant etudiant;
  final Matiere matiere;
  final String dateA;
  final int nha;

  Absence({
    required this.id,
    required this.etudiant,
    required this.matiere,
    required this.dateA,
    required this.nha,
  });

  factory Absence.fromJson(Map<String, dynamic> json) {
    return Absence(
      id: json['id'],
      etudiant: Etudiant.fromJson(json['etudiant']),
      matiere: Matiere.fromJson(json['matiere']),
      dateA: json['dateA'],
      nha: json['nha'] ?? 0,
    );
  }
}

// ======== UI PAGE ========
class AbsenceForm extends StatefulWidget {
  const AbsenceForm({Key? key}) : super(key: key);

  @override
  _AbsenceFormState createState() => _AbsenceFormState();
}

class _AbsenceFormState extends State<AbsenceForm> {
  final String baseUrl = "http://10.0.2.2:8090";

  List<Classe> classes = [];
  List<Departement> departements = [];
  List<Etudiant> etudiants = [];
  List<Matiere> matieres = [];
  List<Absence> absences = [];

  Departement? selectedDepartement;
  Classe? selectedClasse;
  Etudiant? selectedEtudiant;
  Matiere? selectedMatiere;
  DateTime? selectedDate;

  final TextEditingController txtNHA = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchDepartements();
    fetchMatieres();
  }

  // ======== DROPDOWN BUILDER ========
  Widget buildDropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required Function(T?) onChanged,
    required String Function(T) getText,
  }) {
    return DropdownButtonFormField<T>(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      value: value,
      isExpanded: true,
      onChanged: onChanged,
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(getText(item), style: GoogleFonts.poppins()),
              ))
          .toList(),
    );
  }

  // ======== API CALLS ========
  Future<void> fetchDepartements() async {
    final response = await http.get(Uri.parse('$baseUrl/departement/all'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List<dynamic>;
      setState(() {
        departements = data.map((json) => Departement.fromJson(json)).toList();
      });
    }
  }

  Future<void> fetchClassesByDepartement(int deptId) async {
    final response =
        await http.get(Uri.parse('$baseUrl/class/byDepartement?deptId=$deptId'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List<dynamic>;
      setState(() {
        classes = data.map((json) => Classe.fromJson(json)).toList();
        selectedClasse = null;
        etudiants = [];
        selectedEtudiant = null;
      });
    }
  }

 Future<void> fetchEtudiants() async {
  if (selectedClasse == null) return;

  final response = await http.get(
    Uri.parse('$baseUrl/etudiant/byClass?classeId=${selectedClasse!.codClass}'),
  );

  if (response.statusCode == 200) {
    final data = json.decode(response.body) as List<dynamic>;
    setState(() {
      etudiants = data.map((json) => Etudiant.fromJson(json)).toList();
      selectedEtudiant = null;
    });
  }
}


  Future<void> fetchMatieres() async {
    final response = await http.get(Uri.parse('$baseUrl/matiere/all'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List<dynamic>;
      setState(() {
        matieres = data.map((json) => Matiere.fromJson(json)).toList();
      });
    }
  }

  Future<void> fetchAbsencesByStudent(int studentId) async {
    final response = await http.get(Uri.parse('$baseUrl/absence/all'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List<dynamic>;
      setState(() {
        absences = data
            .map((json) => Absence.fromJson(json))
            .where((a) => a.etudiant.id == studentId)
            .toList();
      });
    }
  }

  Future<void> deleteAbsence(int id) async {
    final response =
        await http.delete(Uri.parse('$baseUrl/absence/delete?id=$id'));
    if (response.statusCode == 200) {
      setState(() {
        absences.removeWhere((a) => a.id == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Absence supprimée !")));
    }
  }

  Future<void> insertAbsence() async {
    if (selectedDepartement == null ||
        selectedClasse == null ||
        selectedEtudiant == null ||
        selectedMatiere == null ||
        selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez remplir tous les champs !")),
      );
      return;
    }

    final body = {
      "nce": selectedEtudiant!.id,
      "codMat": selectedMatiere!.codMat,
      "dateA": selectedDate!.toIso8601String().split('T')[0],
      "nha": int.tryParse(txtNHA.text) ?? 0
    };

    final response = await http.post(
      Uri.parse('$baseUrl/absence/add'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Absence ajoutée !")));
      txtNHA.clear();
      fetchAbsencesByStudent(selectedEtudiant!.id);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur insertion: ${response.statusCode}")),
      );
    }
  }

  // ======== BUILD UI ========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Gestion des Absences", style: GoogleFonts.poppins()),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            buildDropdown<Departement>(
              label: "Département",
              value: selectedDepartement,
              items: departements,
              onChanged: (d) {
                if (d == null) return;
                setState(() {
                  selectedDepartement = d;
                  classes = [];
                  selectedClasse = null;
                  etudiants = [];
                  selectedEtudiant = null;
                });
                fetchClassesByDepartement(d.id);
              },
              getText: (d) => d.nomDept,
            ),
            const SizedBox(height: 12),
            buildDropdown<Classe>(
              label: "Classe",
              value: selectedClasse,
              items: classes,
              onChanged: (c) {
                setState(() {
                  selectedClasse = c;
                  etudiants = [];
                  selectedEtudiant = null;
                });
                fetchEtudiants();
              },
              getText: (c) => c.nomClass,
            ),
            const SizedBox(height: 12),
            buildDropdown<Etudiant>(
              label: "Étudiant",
              value: selectedEtudiant,
              items: etudiants,
              onChanged: (e) => setState(() => selectedEtudiant = e),
              getText: (e) => "${e.nom} ${e.prenom}",
            ),
            const SizedBox(height: 12),
            if (selectedEtudiant != null)
              Row(
                children: [
                  Expanded(
                      child: Text(
                          "Nom: ${selectedEtudiant!.nom}, Prénom: ${selectedEtudiant!.prenom}",
                          style: GoogleFonts.poppins())),
                  if (selectedDepartement != null)
                    Expanded(
                        child: Text("Département: ${selectedDepartement!.nomDept}",
                            style: GoogleFonts.poppins())),
                ],
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: txtNHA,
                    decoration: InputDecoration(
                        labelText: "Nombre d'heures",
                        labelStyle: GoogleFonts.poppins(),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12))),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: buildDropdown<Matiere>(
                    label: "Matière",
                    value: selectedMatiere,
                    items: matieres,
                    onChanged: (m) => setState(() => selectedMatiere = m),
                    getText: (m) => m.intMat,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(selectedDate == null
                      ? "Sélectionner une date"
                      : selectedDate!.toLocal().toString().split(' ')[0],
                      style: GoogleFonts.poppins()),
                ),
                IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: () async {
                      DateTime? date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) setState(() => selectedDate = date);
                    })
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: insertAbsence,
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(45),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: Text("Insérer", style: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: selectedEtudiant != null
                  ? () => fetchAbsencesByStudent(selectedEtudiant!.id)
                  : null,
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(45),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: Text("Afficher les absences", style: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 20),
            absences.isEmpty
                ? Text(
                    "Aucune absence",
                    style:
                        GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
                  )
                : ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: absences.length,
                    itemBuilder: (context, index) {
                      final a = absences[index];
                      return Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Text(
                              "${a.etudiant.nom} ${a.etudiant.prenom} - ${a.matiere.intMat}",
                              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                          subtitle: Text("Date: ${a.dateA} | NHA: ${a.nha}",
                              style: GoogleFonts.poppins()),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () => deleteAbsence(a.id),
                          ),
                        ),
                      );
                    }),
          ],
        ),
      ),
    );
  }
}

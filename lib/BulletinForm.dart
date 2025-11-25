import 'dart:convert'; 
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// ===================== MODELS =====================
class Departement {
  final int id;
  final String nomDept;
  Departement({required this.id, required this.nomDept});
  factory Departement.fromJson(Map<String, dynamic> json) {
    return Departement(id: json['id'], nomDept: json['nomDept']);
  }
}

class Classe {
  final int codClass;
  final String nomClass;
  final int? nbreEtud;
  final int deptId;
  Classe({required this.codClass, required this.nomClass, this.nbreEtud, required this.deptId});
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
  Etudiant({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.dateNais,
    required this.codClass,
  });

  factory Etudiant.fromJson(Map<String, dynamic> json) {
    return Etudiant(
      id: json['id'],
      nom: json['nom'],
      prenom: json['prenom'],
      dateNais: json['dateNais'] ?? '',
      codClass: json['classe'] != null ? json['classe']['codClass'] : 0,
    );
  }
}

class Note {
  final String matiere;
  final double valeur;
  Note({required this.matiere, required this.valeur});
  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      matiere: json['matiere']['intMat'],
      valeur: (json['valeur'] as num).toDouble(),
    );
  }
}

// ===================== PAGE =====================
class BulletinForm extends StatefulWidget {
  const BulletinForm({Key? key}) : super(key: key);
  @override
  _BulletinFormState createState() => _BulletinFormState();
}

class _BulletinFormState extends State<BulletinForm> {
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

  // ===================== FETCH =====================
  Future<void> fetchDepartements() async {
    final response = await http.get(Uri.parse('$baseUrl/departement/all'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() => departements = data.map((e) => Departement.fromJson(e)).toList());
    }
  }

  Future<void> fetchClasses() async {
    final response = await http.get(Uri.parse('$baseUrl/class/all'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      allClasses = data.map((e) => Classe.fromJson(e)).toList();
      filterClasses();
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
    final response = await http.get(Uri.parse('$baseUrl/etudiant/byClass?classeId=$classeId'));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() => etudiants = data.map((e) => Etudiant.fromJson(e)).toList());
    }
  }

  // ===================== FETCH BULLETIN =====================
  Future<Map<String, dynamic>> fetchBulletin(int etudiantId) async {
  final response = await http.get(
    Uri.parse('$baseUrl/note/notes/bulletin/$etudiantId'),
  );

  if (response.statusCode == 200) {
    return json.decode(response.body);
  }

  throw Exception("Erreur lors de la récupération du bulletin");
}


  // ===================== AFFICHER BULLETIN =====================
  void showBulletinDialog(Etudiant e) async {
    final data = await fetchBulletin(e.id);
    final moyenne = (data["moyenne"] as num).toDouble();
    final notes = (data["notes"] as List).map((n) => Note.fromJson(n)).toList();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Bulletin de ${e.nom} ${e.prenom}", style: GoogleFonts.poppins()),
        content: SizedBox(
          width: 350,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Moyenne : ${moyenne.toStringAsFixed(2)}/20",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),

              const SizedBox(height: 15),

              SizedBox(
                height: 250,
                child: ListView.builder(
                  itemCount: notes.length,
                  itemBuilder: (_, index) {
                    return ListTile(
                      title: Text(notes[index].matiere),
                      trailing: Text(
                        notes[index].valeur.toString(),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("Fermer"))
        ],
      ),
    );
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Gestion des bulletins", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButton<Departement>(
              value: selectedDepartement,
              hint: Text("Sélectionner un département"),
              isExpanded: true,
              items: departements.map((d) {
                return DropdownMenuItem(value: d, child: Text(d.nomDept));
              }).toList(),
              onChanged: (d) {
                setState(() {
                  selectedDepartement = d;
                  selectedClasse = null;
                  etudiants = [];
                  filterClasses();
                });
              },
            ),

            const SizedBox(height: 10),

            DropdownButton<Classe>(
              value: selectedClasse,
              hint: Text("Sélectionner une classe"),
              isExpanded: true,
              items: classes.map((c) {
                return DropdownMenuItem(value: c, child: Text(c.nomClass));
              }).toList(),
              onChanged: (c) {
                setState(() {
                  selectedClasse = c;
                  etudiants = [];
                });
                if (c != null) fetchEtudiantsByClasse(c.codClass);
              },
            ),

            const SizedBox(height: 15),

            Expanded(
              child: etudiants.isEmpty
                  ? Center(child: Text("Aucun étudiant trouvé"))
                  : ListView.builder(
                      itemCount: etudiants.length,
                      itemBuilder: (_, index) {
                        final e = etudiants[index];
                        return Card(
                          elevation: 4,
                          child: ListTile(
                            title: Text("${e.nom} ${e.prenom}"),
                            subtitle: Text("Né le : ${e.dateNais}"),
                            trailing: IconButton(
                              icon: Icon(Icons.school, color: Colors.green),
                              onPressed: () => showBulletinDialog(e),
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

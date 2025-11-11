import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ======== MODELS ========

class Classe {
  final int codClass;
  final String nomClass;
  final int nbreEtud;
  final String etudiantsUrl;

  Classe({
    required this.codClass,
    required this.nomClass,
    required this.nbreEtud,
    required this.etudiantsUrl,
  });

  factory Classe.fromJson(Map<String, dynamic> json) {
    return Classe(
      codClass: json['codClass'],
      nomClass: json['nomClass'],
      nbreEtud: json['nbreEtud'],
      etudiantsUrl: json['_links']['etudiants']['href'],
    );
  }
}

class Etudiant {
  final int id;
  final String nom;
  final String prenom;

  Etudiant({
    required this.id,
    required this.nom,
    required this.prenom,
  });

  factory Etudiant.fromJson(Map<String, dynamic> json) {
    return Etudiant(
      id: json['id'],
      nom: json['nom'],
      prenom: json['prenom'],
    );
  }
}

// ======== UI PAGE ========

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({Key? key}) : super(key: key);

  @override
  _StudentManagementPageState createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  List<Classe> classes = [];
  Classe? selectedClasse;
  List<Etudiant> etudiants = [];

  final String baseUrl = "http://10.0.2.2:8090"; // pour Android Emulator

  @override
  void initState() {
    super.initState();
    fetchClasses();
  }

  // ======== FETCH CLASSES ========
  Future<void> fetchClasses() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/classes'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> embeddedClasses = data['_embedded']['classes'];

        setState(() {
          classes = embeddedClasses.map((json) => Classe.fromJson(json)).toList();
        });
      } else {
        print("Erreur récupération classes: ${response.statusCode}");
      }
    } catch (e) {
      print("Erreur HTTP fetchClasses: $e");
    }
  }

  // ======== FETCH ETUDIANTS (depuis le lien HAL) ========
  Future<void> fetchEtudiantsByClasse(Classe classe) async {
    try {
      final response = await http.get(Uri.parse(classe.etudiantsUrl));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> embeddedEtudiants = data['_embedded']['etudiants'];

        setState(() {
          etudiants = embeddedEtudiants.map((json) => Etudiant.fromJson(json)).toList();
        });
      } else {
        print("Erreur récupération étudiants: ${response.statusCode}");
      }
    } catch (e) {
      print("Erreur HTTP fetchEtudiantsByClasse: $e");
    }
  }

  // ======== BUILD UI ========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestion des étudiants")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<Classe>(
              value: selectedClasse,
              hint: const Text('Sélectionnez une classe'),
              isExpanded: true,
              items: classes.map((Classe c) {
                return DropdownMenuItem<Classe>(
                  value: c,
                  child: Text("${c.nomClass} (${c.nbreEtud} étudiants)"),
                );
              }).toList(),
              onChanged: (Classe? newValue) {
                setState(() {
                  selectedClasse = newValue;
                  etudiants = [];
                });
                if (selectedClasse != null) {
                  fetchEtudiantsByClasse(selectedClasse!);
                }
              },
            ),
            const SizedBox(height: 20),
            Expanded(
              child: etudiants.isEmpty
                  ? const Center(child: Text('Aucun étudiant trouvé'))
                  : ListView.builder(
                      itemCount: etudiants.length,
                      itemBuilder: (context, index) {
                        final e = etudiants[index];
                        return Card(
                          child: ListTile(
                            title: Text("${e.nom} ${e.prenom}"),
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

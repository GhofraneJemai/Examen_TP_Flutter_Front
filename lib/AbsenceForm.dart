import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AbsenceForm extends StatefulWidget {
  @override
  _AbsenceFormState createState() => _AbsenceFormState();
}

class _AbsenceFormState extends State<AbsenceForm> {
  List<dynamic> etudiants = [];
  List<dynamic> matieres = [];
  List<dynamic> absences = [];

  dynamic selectedEtudiant;
  dynamic selectedMatiere;
  DateTime? selectedDate;
  TextEditingController txtNom = TextEditingController();
  TextEditingController txtPrenom = TextEditingController();
  TextEditingController txtClasse = TextEditingController();
  TextEditingController txtNHA = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchEtudiants();
    fetchMatieres();
    fetchAbsences();
  }

  // Récupération des étudiants
  Future<void> fetchEtudiants() async {
    final response =
        await http.get(Uri.parse("http://10.0.2.2:8090/etudiant/all"));
    if (response.statusCode == 200) {
      setState(() {
        etudiants = json.decode(response.body) as List<dynamic>;
      });
    }
  }

  // Récupération des matières
  Future<void> fetchMatieres() async {
    final response =
        await http.get(Uri.parse("http://10.0.2.2:8090/matiere/all"));
    if (response.statusCode == 200) {
      setState(() {
        matieres = json.decode(response.body) as List<dynamic>;
      });
    }
  }

  // Récupération des absences
  Future<void> fetchAbsences() async {
    final response =
        await http.get(Uri.parse("http://10.0.2.2:8090/absence/all"));
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as List<dynamic>;
      setState(() {
        absences = data.map((e) {
          return {
            "id": e['id'],
            "nce": e['etudiant']?['id'],
            "nomEtudiant": e['etudiant']?['nom'] ?? '',
            "prenomEtudiant": e['etudiant']?['prenom'] ?? '',
            "codMat": e['matiere']?['codMat'],
            "matiere": e['matiere']?['intMat'] ?? '',
            "dateA": e['dateA'],
            "nha": e['nha'],
            "selected": false
          };
        }).toList();
      });
    }
  }

  void onEtudiantChanged(dynamic etu) {
    setState(() {
      selectedEtudiant = etu;
      txtNom.text = etu['nom'] ?? '';
      txtPrenom.text = etu['prenom'] ?? '';
      txtClasse.text = etu['classe']?['nomClass'] ?? '';
    });
  }

  // Insérer une absence
  Future<void> insertAbsence() async {
    if (selectedEtudiant == null ||
        selectedMatiere == null ||
        selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Veuillez remplir tous les champs !")),
      );
      return;
    }

    final body = {
      "nce": selectedEtudiant['id'],
      "codMat": selectedMatiere['codMat'],
      "dateA": selectedDate!.toIso8601String().split('T')[0],
      "nha": int.tryParse(txtNHA.text) ?? 0
    };

    final response = await http.post(
      Uri.parse("http://10.0.2.2:8090/absence/add"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Absence insérée avec succès !")),
      );
      txtNHA.clear();
      setState(() {
        selectedEtudiant = null;
        selectedMatiere = null;
        selectedDate = null;
      });
      fetchAbsences(); // rafraîchir la liste
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur insertion: ${response.statusCode}")),
      );
    }
  }

  // Supprimer les absences sélectionnées
  Future<void> deleteSelectedAbsences() async {
    final toDelete = absences.where((a) => a['selected'] == true).toList();

    for (var absence in toDelete) {
      try {
        final response = await http.delete(
          Uri.parse("http://10.0.2.2:8090/absence/delete?id=${absence['id']}"),
        );

        if (response.statusCode == 200 || response.statusCode == 204) {
          setState(() {
            absences.remove(absence);
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Erreur suppression ID ${absence['id']}")),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur réseau ID ${absence['id']}")),
        );
      }
    }
  }

  // Valider : afficher le nombre d'absences cochées
  void validateSelectedAbsences() {
    final selected = absences.where((a) => a['selected'] == true).toList();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("${selected.length} absence(s) validée(s)")),
    );
    // Ici, tu peux ajouter un appel backend pour valider réellement
  }

  // Annuler : réinitialiser formulaire et décocher toutes les absences
  void cancelForm() {
    setState(() {
      selectedEtudiant = null;
      selectedMatiere = null;
      selectedDate = null;
      txtNHA.clear();
      absences.forEach((a) => a['selected'] = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Gestion des Absences")),
      body: Column(
        children: [
          Expanded(
            flex: 1,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  DropdownButton<dynamic>(
                    hint: Text("Sélectionner un étudiant"),
                    value: selectedEtudiant,
                    isExpanded: true,
                    onChanged: onEtudiantChanged,
                    items: etudiants.map((e) {
                      return DropdownMenuItem(
                        value: e,
                        child: Text("${e['nom']} ${e['prenom']}"),
                      );
                    }).toList(),
                  ),
                  TextField(
                    controller: txtNom,
                    decoration: InputDecoration(labelText: "Nom"),
                    readOnly: true,
                  ),
                  TextField(
                    controller: txtPrenom,
                    decoration: InputDecoration(labelText: "Prénom"),
                    readOnly: true,
                  ),
                  TextField(
                    controller: txtClasse,
                    decoration: InputDecoration(labelText: "Classe"),
                    readOnly: true,
                  ),
                  DropdownButton<dynamic>(
                    hint: Text("Sélectionner une matière"),
                    value: selectedMatiere,
                    isExpanded: true,
                    onChanged: (val) => setState(() => selectedMatiere = val),
                    items: matieres.map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(m['intMat'] ?? ''),
                      );
                    }).toList(),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(selectedDate == null
                            ? "Sélectionner une date"
                            : selectedDate!.toLocal().toString().split(' ')[0]),
                      ),
                      IconButton(
                        icon: Icon(Icons.calendar_today),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (date != null) setState(() => selectedDate = date);
                        },
                      )
                    ],
                  ),
                  TextField(
                    controller: txtNHA,
                    decoration: InputDecoration(labelText: "Nombre d'heures"),
                    keyboardType: TextInputType.number,
                  ),
                  SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton(onPressed: insertAbsence, child: Text("Insérer")),
                      ElevatedButton(onPressed: deleteSelectedAbsences, child: Text("Supprimer")),
                      ElevatedButton(onPressed: validateSelectedAbsences, child: Text("Valider")),
                      ElevatedButton(onPressed: cancelForm, child: Text("Annuler")),
                      ElevatedButton(onPressed: () => Navigator.pop(context), child: Text("Stop")),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Divider(),
          Expanded(
            flex: 1,
            child: ListView.builder(
              itemCount: absences.length,
              itemBuilder: (context, index) {
                final absence = absences[index];
                return CheckboxListTile(
                  value: absence['selected'] ?? false,
                  onChanged: (val) {
                    setState(() {
                      absence['selected'] = val;
                    });
                  },
                  title: Row(
                    children: [
                      Expanded(child: Text(absence['dateA'].split('T')[0])),
                      SizedBox(width: 10),
                      Expanded(child: Text(absence['matiere'])),
                      SizedBox(width: 10),
                      Expanded(child: Text("${absence['nomEtudiant']} ${absence['prenomEtudiant']}")),
                      SizedBox(width: 10),
                      Text(absence['nha'].toString()),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

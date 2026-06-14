import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditarPublicacionPage extends StatefulWidget {
  final String truequeId;
  final String tituloActual;
  final String descripcionActual;

  const EditarPublicacionPage({
    super.key,
    required this.truequeId,
    required this.tituloActual,
    required this.descripcionActual,
  });

  @override
  State<EditarPublicacionPage> createState() => _EditarPublicacionPageState();
}

class _EditarPublicacionPageState extends State<EditarPublicacionPage> {
  late TextEditingController tituloController;
  late TextEditingController descripcionController;

  @override
  void initState() {
    super.initState();
    tituloController = TextEditingController(text: widget.tituloActual);
    descripcionController =
        TextEditingController(text: widget.descripcionActual);
  }

  @override
  void dispose() {
    tituloController.dispose();
    descripcionController.dispose();
    super.dispose();
  }

  Future<void> guardarCambios() async {
    await FirebaseFirestore.instance
        .collection('trueques')
        .doc(widget.truequeId)
        .update({
      'titulo': tituloController.text.trim(),
      'descripcion': descripcionController.text.trim(),
      'fechaEdicion': FieldValue.serverTimestamp(),
    });

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Publicación actualizada")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Editar publicación",
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: tituloController,
              decoration: const InputDecoration(
                labelText: "Título",
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: descripcionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Descripción",
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: guardarCambios,
                icon: const Icon(Icons.save),
                label: const Text("Guardar cambios"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
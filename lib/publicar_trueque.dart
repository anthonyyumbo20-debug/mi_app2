import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class PublicarTruequePage extends StatefulWidget {
  const PublicarTruequePage({super.key});

  @override
  State<PublicarTruequePage> createState() => _PublicarTruequePageState();
}

class _PublicarTruequePageState extends State<PublicarTruequePage> {
  final tituloController = TextEditingController();
  final descripcionController = TextEditingController();

  File? imagenSeleccionada;
  final picker = ImagePicker();
  bool publicando = false;

  Future<void> seleccionarGaleria() async {
    final imagen = await picker.pickImage(source: ImageSource.gallery);

    if (imagen != null) {
      setState(() {
        imagenSeleccionada = File(imagen.path);
      });
    }
  }

  Future<void> tomarFoto() async {
    final imagen = await picker.pickImage(source: ImageSource.camera);

    if (imagen != null) {
      setState(() {
        imagenSeleccionada = File(imagen.path);
      });
    }
  }

  Future<void> publicarTrueque() async {
    if (publicando) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (tituloController.text.trim().isEmpty ||
        descripcionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Completa título y descripción")),
      );
      return;
    }

    setState(() {
      publicando = true;
    });

    try {
      String? imageUrl;

      if (imagenSeleccionada != null) {
        final nombreArchivo = DateTime.now().millisecondsSinceEpoch.toString();

        final ref = FirebaseStorage.instance
            .ref()
            .child('trueques')
            .child('$nombreArchivo.jpg');

        await ref.putFile(imagenSeleccionada!);

        imageUrl = await ref.getDownloadURL();
      }

      final usuarioDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      final datosUsuario = usuarioDoc.data();

      await FirebaseFirestore.instance.collection('trueques').add({
        'titulo': tituloController.text.trim(),
        'descripcion': descripcionController.text.trim(),
        'usuario': user.email,
        'uidUsuario': user.uid,
        'nombreUsuario': datosUsuario?['nombre'] ?? 'Usuario',
        'fotoUsuario': datosUsuario?['foto'],
        'imagen': imageUrl,
        'fecha': Timestamp.now(),
        'estado': 'disponible',
        'activo': true,
        'interesadosCount': 0,
      });

      tituloController.clear();
      descripcionController.clear();

      setState(() {
        imagenSeleccionada = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trueque publicado ✅')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al publicar: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          publicando = false;
        });
      }
    }
  }

  @override
  void dispose() {
    tituloController.dispose();
    descripcionController.dispose();
    super.dispose();
  }

  InputDecoration campoDecoracion(String label, IconData icono) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icono),
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Publicar Trueque',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.swap_horiz,
                size: 55,
                color: Colors.deepPurple,
              ),

              const SizedBox(height: 8),

              const Text(
                "Comparte algo para truequear",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                "Sube una foto, agrega una descripción y encuentra a alguien interesado.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 22),

              Container(
                width: double.infinity,
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: imagenSeleccionada != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.file(
                          imagenSeleccionada!,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate,
                            size: 60,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Vista previa de la imagen",
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 15),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: seleccionarGaleria,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Galería'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: tomarFoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Cámara'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              TextField(
                controller: tituloController,
                decoration: campoDecoracion("Título del trueque", Icons.title),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: descripcionController,
                maxLines: 4,
                decoration: campoDecoracion(
                  "Descripción / qué buscas a cambio",
                  Icons.description,
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: publicando ? null : publicarTrueque,
                  icon: publicando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.rocket_launch),
                  label: Text(
                    publicando ? "Publicando..." : "Publicar Trueque",
                    style: const TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
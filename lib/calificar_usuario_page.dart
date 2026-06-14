import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CalificarUsuarioPage extends StatefulWidget {
  final String truequeId;
  final String usuarioCalificadoUid;
  final String usuarioCalificadoEmail;
  final String tituloTrueque;

  const CalificarUsuarioPage({
    super.key,
    required this.truequeId,
    required this.usuarioCalificadoUid,
    required this.usuarioCalificadoEmail,
    required this.tituloTrueque,
  });

  @override
  State<CalificarUsuarioPage> createState() => _CalificarUsuarioPageState();
}

class _CalificarUsuarioPageState extends State<CalificarUsuarioPage> {
  int estrellas = 5;
  final comentarioController = TextEditingController();

  Future<void> guardarCalificacion() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final calificacionId =
        "${widget.truequeId}_${user.uid}_${widget.usuarioCalificadoUid}";

    final ref = FirebaseFirestore.instance
        .collection('calificaciones')
        .doc(calificacionId);

    final existe = await ref.get();

    if (existe.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ya calificaste a este usuario")),
      );
      return;
    }

    await ref.set({
      'truequeId': widget.truequeId,
      'tituloTrueque': widget.tituloTrueque,
      'calificadorUid': user.uid,
      'calificadorEmail': user.email,
      'calificadoUid': widget.usuarioCalificadoUid,
      'calificadoEmail': widget.usuarioCalificadoEmail,
      'estrellas': estrellas,
      'comentario': comentarioController.text.trim(),
      'fecha': FieldValue.serverTimestamp(),
    });

    final userRef = FirebaseFirestore.instance
        .collection('usuarios')
        .doc(widget.usuarioCalificadoUid);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final doc = await transaction.get(userRef);
      final data = doc.data() ?? {};

      final totalActual = data['calificacionTotal'] ?? 0;
      final cantidadActual = data['calificacionesCantidad'] ?? 0;

      final nuevoTotal = totalActual + estrellas;
      final nuevaCantidad = cantidadActual + 1;
      final promedio = nuevoTotal / nuevaCantidad;

      transaction.set(userRef, {
        'calificacionTotal': nuevoTotal,
        'calificacionesCantidad': nuevaCantidad,
        'calificacionPromedio': promedio,
      }, SetOptions(merge: true));
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Calificación guardada ⭐")),
    );

    Navigator.pop(context);
  }

  @override
  void dispose() {
    comentarioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Calificar usuario",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.usuarioCalificadoEmail,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 15),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < estrellas
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 35,
                      ),
                      onPressed: () {
                        setState(() {
                          estrellas = index + 1;
                        });
                      },
                    );
                  }),
                ),

                const SizedBox(height: 15),

                TextField(
                  controller: comentarioController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: "Comentario opcional",
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: guardarCalificacion,
                    icon: const Icon(Icons.star),
                    label: const Text("Guardar calificación"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
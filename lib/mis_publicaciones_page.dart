import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'detalle_trueque.dart';
import 'editar_publicacion_page.dart';

class MisPublicacionesPage extends StatelessWidget {
  const MisPublicacionesPage({super.key});

  Future<void> cambiarEstado(
    BuildContext context,
    String truequeId,
    bool activo,
  ) async {
    await FirebaseFirestore.instance
        .collection('trueques')
        .doc(truequeId)
        .update({
      'activo': activo,
      'fechaEstado': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          activo ? "Publicación activada" : "Publicación despublicada",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Sin usuario")),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Mis publicaciones",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('trueques')
            .where('uidUsuario', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                "Aún no tienes publicaciones",
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final truequeId = docs[index].id;
              final activo = data['activo'] != false;

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: data['imagen'] != null &&
                            data['imagen'].toString().isNotEmpty
                        ? Image.network(
                            data['imagen'],
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[300],
                            child: const Icon(Icons.image),
                          ),
                  ),
                  title: Text(
                    data['titulo'] ?? 'Sin título',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    activo ? "Activa" : "Despublicada",
                    style: TextStyle(
                      color: activo ? Colors.green : Colors.red,
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'editar') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditarPublicacionPage(
                              truequeId: truequeId,
                              tituloActual: data['titulo'] ?? '',
                              descripcionActual: data['descripcion'] ?? '',
                            ),
                          ),
                        );
                      }

                      if (value == 'despublicar') {
                        cambiarEstado(context, truequeId, false);
                      }

                      if (value == 'activar') {
                        cambiarEstado(context, truequeId, true);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'editar',
                        child: Text("Editar"),
                      ),
                      PopupMenuItem(
                        value: activo ? 'despublicar' : 'activar',
                        child: Text(
                          activo ? "Despublicar" : "Volver a publicar",
                        ),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetalleTruequePage(
                          titulo: data['titulo'] ?? '',
                          descripcion: data['descripcion'] ?? '',
                          usuario: data['usuario'] ?? '',
                          imagen: data['imagen'],
                          truequeId: truequeId,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
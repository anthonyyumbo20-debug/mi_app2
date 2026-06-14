import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_screen.dart';

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});

  Future<Map<String, dynamic>?> obtenerUsuarioPorEmail(String email) async {
    if (email.isEmpty) return null;

    final snap = await FirebaseFirestore.instance
        .collection('usuarios')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return snap.docs.first.data();
  }

  int obtenerTiempo(Map<String, dynamic> data) {
    final fecha = data['fecha'];

    if (fecha is Timestamp) {
      return fecha.millisecondsSinceEpoch;
    }

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      return const Scaffold(
        body: Center(child: Text("Sin usuario")),
      );
    }

    final email = user.email!;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Chats",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('usuarios', arrayContains: email)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error cargando chats:\n${snapshot.error}",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final chats = snapshot.data!.docs;

          if (chats.isEmpty) {
            return const Center(
              child: Text(
                "No tienes chats todavía",
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          chats.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;

            return obtenerTiempo(dataB).compareTo(obtenerTiempo(dataA));
          });

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final data = chat.data() as Map<String, dynamic>;

              final usuarios = List<String>.from(data['usuarios'] ?? []);

              final otherEmail = usuarios.firstWhere(
                (u) => u != email,
                orElse: () => '',
              );

              return FutureBuilder<Map<String, dynamic>?>(
                future: obtenerUsuarioPorEmail(otherEmail),
                builder: (context, userSnapshot) {
                  final userData = userSnapshot.data;

                  final nombre = userData?['nombre'] ?? otherEmail;
                  final foto = userData?['foto'];

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 25,
                        backgroundImage:
                            foto != null && foto.toString().isNotEmpty
                                ? NetworkImage(foto)
                                : null,
                        child: foto == null || foto.toString().isEmpty
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(
                        nombre.isEmpty ? "Usuario" : nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        data['ultimoMensaje'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              chatId: chat.id,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
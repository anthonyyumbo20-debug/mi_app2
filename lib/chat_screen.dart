import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'image_view_page.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;

  const ChatScreen({
    super.key,
    required this.chatId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with WidgetsBindingObserver {
  final controller = TextEditingController();
  final picker = ImagePicker();

  bool enviandoImagen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    marcarEnLinea(true);
  }

  @override
  void dispose() {
    marcarEnLinea(false);
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      marcarEnLinea(true);
    } else {
      marcarEnLinea(false);
    }
  }

  Future<void> marcarEnLinea(bool estado) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(user.uid)
        .set({
      'enLinea': estado,
      'ultimaConexion': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String formatoHora(dynamic timestamp) {
    if (timestamp == null) return "";

    final fecha = (timestamp as Timestamp).toDate();

    return "${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}";
  }

  String formatoUltimaVez(dynamic timestamp) {
    if (timestamp == null) return "Última vez desconocida";

    final fecha = (timestamp as Timestamp).toDate();
    final ahora = DateTime.now();

    final mismaFecha = fecha.year == ahora.year &&
        fecha.month == ahora.month &&
        fecha.day == ahora.day;

    final ayer = ahora.subtract(const Duration(days: 1));
    final fueAyer = fecha.year == ayer.year &&
        fecha.month == ayer.month &&
        fecha.day == ayer.day;

    final hora =
        "${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}";

    if (mismaFecha) {
      return "Última vez hoy a las $hora";
    }

    if (fueAyer) {
      return "Última vez ayer a las $hora";
    }

    return "Última vez ${fecha.day}/${fecha.month}/${fecha.year} a las $hora";
  }

  Future<Map<String, dynamic>?> obtenerUsuarioPorEmail(String email) async {
    final snap = await FirebaseFirestore.instance
        .collection('usuarios')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;

    return snap.docs.first.data();
  }

  Stream<QuerySnapshot> streamUsuarioPorEmail(String email) {
    return FirebaseFirestore.instance
        .collection('usuarios')
        .where('email', isEqualTo: email)
        .limit(1)
        .snapshots();
  }

  Future<void> marcarMensajesComoLeidos(
    List<QueryDocumentSnapshot> mensajes,
    String miEmail,
  ) async {
    for (final doc in mensajes) {
      final data = doc.data() as Map<String, dynamic>;

      final senderEmail = data['senderEmail'];
      final readBy = List<String>.from(data['readBy'] ?? []);

      if (senderEmail != miEmail && !readBy.contains(miEmail)) {
        await doc.reference.update({
          'readBy': FieldValue.arrayUnion([miEmail]),
          'deliveredTo': FieldValue.arrayUnion([miEmail]),
        });
      }
    }
  }

  Future<void> enviarMensajeTexto(String miEmail) async {
    if (controller.text.trim().isEmpty) return;

    final texto = controller.text.trim();
    controller.clear();

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add({
      'senderEmail': miEmail,
      'text': texto,
      'imageUrl': null,
      'type': 'text',
      'time': Timestamp.now(),
      'readBy': [miEmail],
      'deliveredTo': [miEmail],
    });

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .update({
      'ultimoMensaje': texto,
      'fecha': FieldValue.serverTimestamp(),
    });
  }

  Future<void> enviarImagen(String miEmail) async {
    if (enviandoImagen) return;

    setState(() {
      enviandoImagen = true;
    });

    try {
      final imagen = await picker.pickImage(source: ImageSource.gallery);

      if (imagen == null) return;

      final archivo = File(imagen.path);

      final nombreArchivo =
          "${DateTime.now().millisecondsSinceEpoch}_${miEmail.replaceAll('@', '_')}.jpg";

      final ref = FirebaseStorage.instance
          .ref()
          .child("chats")
          .child(widget.chatId)
          .child(nombreArchivo);

      await ref.putFile(archivo);

      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .collection('messages')
          .add({
        'senderEmail': miEmail,
        'text': '',
        'imageUrl': url,
        'type': 'image',
        'time': Timestamp.now(),
        'readBy': [miEmail],
        'deliveredTo': [miEmail],
      });

      await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .update({
        'ultimoMensaje': '📷 Foto',
        'fecha': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error enviando imagen: $e");
    } finally {
      if (mounted) {
        setState(() {
          enviandoImagen = false;
        });
      }
    }
  }

  Widget checksMensaje({
    required bool isMe,
    required Map<String, dynamic> msg,
    required String otherEmail,
  }) {
    if (!isMe) return const SizedBox();

    final readBy = List<String>.from(msg['readBy'] ?? []);
    final deliveredTo = List<String>.from(msg['deliveredTo'] ?? []);

    final leido = readBy.contains(otherEmail);
    final entregado = deliveredTo.contains(otherEmail);

    if (leido) {
      return const Icon(
        Icons.done_all,
        size: 16,
        color: Colors.blue,
      );
    }

    if (entregado) {
      return Icon(
        Icons.done_all,
        size: 16,
        color: Colors.grey[600],
      );
    }

    return Icon(
      Icons.check,
      size: 16,
      color: Colors.grey[600],
    );
  }

  @override
  Widget build(BuildContext context) {
    final miEmail = FirebaseAuth.instance.currentUser!.email!;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .snapshots(),
      builder: (context, chatSnapshot) {
        if (!chatSnapshot.hasData || !chatSnapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final chatData =
            chatSnapshot.data!.data() as Map<String, dynamic>;

        final usuarios = List<String>.from(chatData['usuarios'] ?? []);

        final otherEmail = usuarios.firstWhere(
          (email) => email != miEmail,
          orElse: () => '',
        );

        return StreamBuilder<QuerySnapshot>(
          stream: streamUsuarioPorEmail(otherEmail),
          builder: (context, userSnapshot) {
            Map<String, dynamic>? userData;

            if (userSnapshot.hasData &&
                userSnapshot.data!.docs.isNotEmpty) {
              userData = userSnapshot.data!.docs.first.data()
                  as Map<String, dynamic>;
            }

            final nombre = userData?['nombre'] ?? otherEmail;
            final foto = userData?['foto'];
            final enLinea = userData?['enLinea'] == true;
            final ultimaConexion = userData?['ultimaConexion'];

            final estado = enLinea
                ? "en línea"
                : formatoUltimaVez(ultimaConexion);

            return Scaffold(
              appBar: AppBar(
                backgroundColor: const Color(0xFF075E54),
                title: Row(
                  children: [
                    CircleAvatar(
                      backgroundImage:
                          foto != null ? NetworkImage(foto) : null,
                      child: foto == null
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            estado,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              body: Container(
                color: Colors.grey[200],
                child: Column(
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('chats')
                            .doc(widget.chatId)
                            .collection('messages')
                            .orderBy('time')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final mensajes =
                              snapshot.data!.docs.reversed.toList();

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            marcarMensajesComoLeidos(
                              mensajes,
                              miEmail,
                            );
                          });

                          return ListView.builder(
                            reverse: true,
                            itemCount: mensajes.length,
                            itemBuilder: (context, index) {
                              final msg = mensajes[index].data()
                                  as Map<String, dynamic>;

                              final senderEmail = msg['senderEmail'];
                              final isMe = senderEmail == miEmail;

                              final tipo = msg['type'] ?? 'text';
                              final texto = msg['text'] ?? '';
                              final imageUrl = msg['imageUrl'];
                              final hora = formatoHora(msg['time']);

                              return Align(
                                alignment: isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  padding: const EdgeInsets.all(8),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width *
                                            0.75,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? const Color(0xFFDCF8C6)
                                        : Colors.white,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(18),
                                      topRight: const Radius.circular(18),
                                      bottomLeft:
                                          Radius.circular(isMe ? 18 : 0),
                                      bottomRight:
                                          Radius.circular(isMe ? 0 : 18),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (tipo == 'image' &&
                                          imageUrl != null)
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => ImageViewPage(
                                                  imageUrl: imageUrl,
                                                ),
                                              ),
                                            );
                                          },
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Image.network(
                                              imageUrl,
                                              width: 220,
                                              height: 220,
                                              fit: BoxFit.cover,
                                              loadingBuilder: (
                                                context,
                                                child,
                                                loadingProgress,
                                              ) {
                                                if (loadingProgress == null) {
                                                  return child;
                                                }

                                                return const SizedBox(
                                                  width: 220,
                                                  height: 220,
                                                  child: Center(
                                                    child:
                                                        CircularProgressIndicator(),
                                                  ),
                                                );
                                              },
                                              errorBuilder: (
                                                context,
                                                error,
                                                stackTrace,
                                              ) {
                                                return Container(
                                                  width: 220,
                                                  height: 220,
                                                  color: Colors.grey[300],
                                                  child: const Center(
                                                    child: Icon(
                                                      Icons.broken_image,
                                                      size: 50,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),

                                      if (tipo == 'text')
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            texto,
                                            style: const TextStyle(
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),

                                      const SizedBox(height: 4),

                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            hora,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          checksMensaje(
                                            isMe: isMe,
                                            msg: msg,
                                            otherEmail: otherEmail,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.all(8),
                      color: Colors.white,
                      child: Row(
                        children: [
                          IconButton(
                            icon: enviandoImagen
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.image,
                                    color: Color(0xFF075E54),
                                  ),
                            onPressed: enviandoImagen
                                ? null
                                : () {
                                    enviarImagen(miEmail);
                                  },
                          ),

                          Expanded(
                            child: TextField(
                              controller: controller,
                              decoration: InputDecoration(
                                hintText: "Mensaje",
                                filled: true,
                                fillColor: Colors.grey[100],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.green,
                            child: IconButton(
                              icon: const Icon(
                                Icons.send,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                enviarMensajeTexto(miEmail);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
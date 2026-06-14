import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_screen.dart';
import 'calificar_usuario_page.dart';

class DetalleTruequePage extends StatelessWidget {
  final String titulo;
  final String descripcion;
  final String usuario;
  final String? imagen;
  final String truequeId;

  const DetalleTruequePage({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.usuario,
    this.imagen,
    required this.truequeId,
  });

  String generarChatId(String a, String b) {
    final lista = [a, b];
    lista.sort();
    return lista.join("_");
  }

  Future<String?> obtenerUidPorEmail(String email) async {
    final snap = await FirebaseFirestore.instance
        .collection('usuarios')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }

  Future<String> obtenerNombreActual() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return "Usuario";

    final doc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(user.uid)
        .get();

    return doc.data()?['nombre'] ?? "Usuario";
  }

  Future<void> sumarPuntos(String uid) async {
    await FirebaseFirestore.instance.collection('usuarios').doc(uid).set({
      'puntosTrueque': FieldValue.increment(10),
      'truequesCompletados': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }

  Future<void> abrirChat(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    final miEmail = user.email!;
    final otroEmail = usuario;
    final chatId = generarChatId(miEmail, otroEmail);

    final chatRef =
        FirebaseFirestore.instance.collection('chats').doc(chatId);

    final chatDoc = await chatRef.get();

    if (!chatDoc.exists) {
      await chatRef.set({
        'truequeId': truequeId,
        'usuarios': [miEmail, otroEmail],
        'ultimoMensaje': '',
        'fecha': FieldValue.serverTimestamp(),
      });
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chatId),
      ),
    );
  }

  Future<void> solicitarCompletar(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    if (user.email == usuario) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No puedes solicitar completar tu propio trueque"),
        ),
      );
      return;
    }

    final solicitudId = "${truequeId}_${user.uid}";
    final ref = FirebaseFirestore.instance
        .collection('solicitudesTrueque')
        .doc(solicitudId);

    final existe = await ref.get();

    if (existe.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Ya enviaste una solicitud para este trueque"),
        ),
      );
      return;
    }

    final duenoUid = await obtenerUidPorEmail(usuario);
    final nombre = await obtenerNombreActual();

    await ref.set({
      'truequeId': truequeId,
      'titulo': titulo,
      'descripcion': descripcion,
      'imagen': imagen,
      'solicitanteUid': user.uid,
      'solicitanteEmail': user.email,
      'solicitanteNombre': nombre,
      'duenoEmail': usuario,
      'duenoUid': duenoUid,
      'estado': 'pendiente',
      'fechaSolicitud': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance
    .collection('trueques')
    .doc(truequeId)
    .set({
  'estado': 'en_proceso',
}, SetOptions(merge: true));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Solicitud enviada al dueño ✅"),
      ),
    );
  }

  Future<void> confirmarSolicitud({
    required BuildContext context,
    required String solicitudId,
    required Map<String, dynamic> data,
  }) async {
    final solicitanteUid = data['solicitanteUid'];
    final duenoUid = data['duenoUid'];

    final completadoRef = FirebaseFirestore.instance
        .collection('truequesCompletados')
        .doc(solicitudId);

    final completado = await completadoRef.get();

    if (completado.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Este trueque ya fue confirmado"),
        ),
      );
      return;
    }

    await completadoRef.set({
      'truequeId': truequeId,
      'titulo': titulo,
      'solicitanteUid': solicitanteUid,
      'solicitanteEmail': data['solicitanteEmail'],
      'duenoUid': duenoUid,
      'duenoEmail': data['duenoEmail'],
      'fecha': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance
        .collection('solicitudesTrueque')
        .doc(solicitudId)
        .update({
      'estado': 'aceptado',
      'fechaRespuesta': FieldValue.serverTimestamp(),
    });

await FirebaseFirestore.instance
    .collection('trueques')
    .doc(truequeId)
    .set({
  'estado': 'completado',
}, SetOptions(merge: true));
    await sumarPuntos(solicitanteUid);

    if (duenoUid != null && duenoUid != solicitanteUid) {
      await sumarPuntos(duenoUid);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Trueque confirmado ✅ Ambos ganaron +10 puntos"),
      ),
    );
  }

  Future<void> rechazarSolicitud({
    required BuildContext context,
    required String solicitudId,
  }) async {
    await FirebaseFirestore.instance
        .collection('solicitudesTrueque')
        .doc(solicitudId)
        .update({
      'estado': 'rechazado',
      'fechaRespuesta': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Solicitud rechazada"),
      ),
    );
  }

  Widget zonaInteresados() {
    final user = FirebaseAuth.instance.currentUser;
    final esDueno = user?.email == usuario;

    if (!esDueno) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('intereses')
          .where('truequeId', isEqualTo: truequeId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox();
        }

        final interesados = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            Text(
              "❤️ Interesados (${interesados.length})",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            ...interesados.map((doc) {
              final data = doc.data() as Map<String, dynamic>;

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  child: Icon(Icons.favorite),
                ),
                title: Text(data['interesadoNombre'] ?? 'Usuario'),
                subtitle: Text(data['interesadoEmail'] ?? ''),
              );
            }),
          ],
        );
      },
    );
  }

  Widget zonaSolicitudes(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      return const SizedBox();
    }

    final esDueno = user.email == usuario;

    if (!esDueno) {
      final solicitudId = "${truequeId}_${user.uid}";

      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('solicitudesTrueque')
            .doc(solicitudId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox();

          if (snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            final estado = data['estado'] ?? 'pendiente';

            if (estado == 'pendiente') {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "⏳ Esperando confirmación del dueño",
                  textAlign: TextAlign.center,
                ),
              );
            }

            if (estado == 'aceptado') {
              return Column(
  children: [
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        "✅ Trueque confirmado. Ganaste puntos.",
        textAlign: TextAlign.center,
      ),
    ),

    const SizedBox(height: 12),

    SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.star),
        label: const Text("Calificar usuario"),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CalificarUsuarioPage(
                truequeId: truequeId,
                usuarioCalificadoUid: data['duenoUid'],
                usuarioCalificadoEmail: data['duenoEmail'],
                tituloTrueque: titulo,
              ),
            ),
          );
        },
      ),
    ),
  ],
);
            }

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                "❌ El dueño rechazó esta solicitud",
                textAlign: TextAlign.center,
              ),
            );
          }

          return SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle),
              label: const Text("Solicitar completar trueque"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                solicitarCompletar(context);
              },
            ),
          );
        },
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('solicitudesTrueque')
          .where('truequeId', isEqualTo: truequeId)
          .where('duenoEmail', isEqualTo: usuario)
          .where('estado', isEqualTo: 'pendiente')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              "No hay solicitudes pendientes",
              textAlign: TextAlign.center,
            ),
          );
        }

        final solicitudes = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Solicitudes pendientes",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            ...solicitudes.map((doc) {
              final data = doc.data() as Map<String, dynamic>;

              return Card(
                color: Colors.grey[100],
                child: ListTile(
                  title: Text(
                    data['solicitanteNombre'] ?? 'Usuario',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(data['solicitanteEmail'] ?? ''),
                  trailing: Wrap(
                    spacing: 6,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () {
                          rechazarSolicitud(
                            context: context,
                            solicitudId: doc.id,
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () {
                          confirmarSolicitud(
                            context: context,
                            solicitudId: doc.id,
                            data: data,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final esDueno = user?.email == usuario;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Detalle del Trueque",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imagen != null && imagen!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.network(
                      imagen!,
                      height: 250,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),

                const SizedBox(height: 20),

                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  descripcion,
                  style: const TextStyle(fontSize: 16),
                ),

                const SizedBox(height: 20),

                Text(
                  "Publicado por: $usuario",
                  style: const TextStyle(color: Colors.grey),
                ),

                zonaInteresados(),

                const SizedBox(height: 25),

                if (!esDueno)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.chat),
                      label: const Text("Chatear"),
                      onPressed: () {
                        abrirChat(context);
                      },
                    ),
                  ),

                if (!esDueno) const SizedBox(height: 12),

                zonaSolicitudes(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
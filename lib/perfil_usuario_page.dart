import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'detalle_trueque.dart';

class PerfilUsuarioPage extends StatelessWidget {
  final String uidUsuario;
  final String emailUsuario;

  const PerfilUsuarioPage({
    super.key,
    required this.uidUsuario,
    required this.emailUsuario,
  });

  Map<String, dynamic> obtenerRango(int puntos) {
    final nivel = (puntos ~/ 50).clamp(0, 19);

    final rangos = [
      ["Truequero novato I", "🥉"],
      ["Truequero novato II", "🥉"],
      ["Truequero aprendiz I", "🥉"],
      ["Truequero aprendiz II", "🥉"],
      ["Truequero bronce I", "🥉"],
      ["Truequero bronce II", "🥉"],
      ["Truequero plata I", "🥈"],
      ["Truequero plata II", "🥈"],
      ["Truequero oro I", "🥇"],
      ["Truequero oro II", "🥇"],
      ["Truequero experto I", "🏅"],
      ["Truequero experto II", "🏅"],
      ["Truequero élite I", "💎"],
      ["Truequero élite II", "💎"],
      ["Truequero pro I", "💎"],
      ["Truequero pro II", "💎"],
      ["Truequero super pro I", "🔷"],
      ["Truequero super pro II", "🔷"],
      ["Truequero leyenda", "🟢"],
      ["Truequero super DIOS", "👑"],
    ];

    return {
      "nombre": rangos[nivel][0],
      "medalla": rangos[nivel][1],
      "nivel": nivel + 1,
    };
  }

  Widget estrellas(double promedio) {
    final redondeado = promedio.round();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return Icon(
          index < redondeado ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: 24,
        );
      }),
    );
  }

  Widget estrellasPequenas(int cantidad) {
    return Row(
      children: List.generate(5, (index) {
        return Icon(
          index < cantidad ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: 18,
        );
      }),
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
          "Perfil del usuario",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(uidUsuario)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(
              child: Text(
                "Usuario no encontrado",
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          final nombre = data['nombre'] ?? 'Usuario';
          final email = data['email'] ?? emailUsuario;
          final foto = data['foto'];

          final puntos = data['puntosTrueque'] ?? 0;
          final trueques = data['truequesCompletados'] ?? 0;

          final promedio =
              (data['calificacionPromedio'] ?? 0).toDouble();

          final cantidadCalificaciones =
              data['calificacionesCantidad'] ?? 0;

          final rango = obtenerRango(puntos);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.deepPurple,
                        backgroundImage: foto != null &&
                                foto.toString().isNotEmpty
                            ? NetworkImage(foto)
                            : null,
                        child: foto == null || foto.toString().isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 55,
                                color: Colors.white,
                              )
                            : null,
                      ),

                      const SizedBox(height: 15),

                      Text(
                        nombre,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        email,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 15),

                      Text(
                        "${rango['medalla']} ${rango['nombre']}",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        "Nivel ${rango['nivel']} de 20",
                        style: const TextStyle(color: Colors.white70),
                      ),

                      const SizedBox(height: 15),

                      Text(
                        "$puntos puntos · $trueques trueques completados",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),

                      const SizedBox(height: 18),

                      estrellas(promedio),

                      const SizedBox(height: 5),

                      Text(
                        "⭐ ${promedio.toStringAsFixed(1)} ($cantidadCalificaciones calificaciones)",
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Comentarios",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('calificaciones')
                      .where('calificadoUid', isEqualTo: uidUsuario)
                      .snapshots(),
                  builder: (context, calificacionesSnapshot) {
                    if (!calificacionesSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final comentarios =
                        calificacionesSnapshot.data!.docs.where((doc) {
                      final cal = doc.data() as Map<String, dynamic>;
                      final comentario =
                          (cal['comentario'] ?? '').toString().trim();
                      return comentario.isNotEmpty;
                    }).toList();

                    if (comentarios.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          "Este usuario aún no tiene comentarios",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: comentarios.length,
                      itemBuilder: (context, index) {
                        final cal = comentarios[index].data()
                            as Map<String, dynamic>;

                        final estrellas =
                            cal['estrellas'] ?? 0;
                        final comentario =
                            cal['comentario'] ?? '';
                        final calificador =
                            cal['calificadorEmail'] ?? 'Usuario';

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ListTile(
                            title: estrellasPequenas(estrellas),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 6),
                                Text(
                                  '"$comentario"',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Por: $calificador",
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 20),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Publicaciones activas",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('trueques')
                      .where('uidUsuario', isEqualTo: uidUsuario)
                      .snapshots(),
                  builder: (context, publicacionesSnapshot) {
                    if (!publicacionesSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final publicaciones =
                        publicacionesSnapshot.data!.docs.where((doc) {
                      final pub = doc.data() as Map<String, dynamic>;
                      return pub['activo'] != false;
                    }).toList();

                    if (publicaciones.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          "Este usuario no tiene publicaciones activas",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: publicaciones.length,
                      itemBuilder: (context, index) {
                        final doc = publicaciones[index];
                        final pub = doc.data() as Map<String, dynamic>;
                        final truequeId = doc.id;

                        final estado = pub['estado'] ?? 'disponible';

                        Color colorEstado = Colors.green;
                        String textoEstado = "Disponible";

                        if (estado == 'en_proceso') {
                          colorEstado = Colors.orange;
                          textoEstado = "En proceso";
                        } else if (estado == 'completado') {
                          colorEstado = Colors.blue;
                          textoEstado = "Completado";
                        } else if (pub['activo'] == false) {
                          colorEstado = Colors.grey;
                          textoEstado = "Despublicado";
                        }

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: pub['imagen'] != null &&
                                      pub['imagen'].toString().isNotEmpty
                                  ? Image.network(
                                      pub['imagen'],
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
                              pub['titulo'] ?? 'Sin título',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pub['descripcion'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorEstado.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    textoEstado,
                                    style: TextStyle(
                                      color: colorEstado,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetalleTruequePage(
                                    titulo: pub['titulo'] ?? '',
                                    descripcion: pub['descripcion'] ?? '',
                                    usuario: pub['usuario'] ?? '',
                                    imagen: pub['imagen'],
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
              ],
            ),
          );
        },
      ),
    );
  }
}
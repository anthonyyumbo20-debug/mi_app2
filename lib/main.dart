import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'firebase_options.dart';
import 'login.dart';
import 'publicar_trueque.dart';
import 'detalle_trueque.dart';
import 'chats_page.dart';
import 'mis_publicaciones_page.dart';
import 'perfil_usuario_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LoginPage(),
    );
  }
}

class MainScreen extends StatefulWidget {
  final String username;

  const MainScreen({super.key, required this.username});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int index = 0;

  final pages = const [
    HomePage(),
    NotificationsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (value) {
          setState(() {
            index = value;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Inicio"),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "Notificaciones",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Perfil"),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final buscarController = TextEditingController();
  String busqueda = '';

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }

  Future<void> guardarInteres({
    required BuildContext context,
    required String truequeId,
    required Map<String, dynamic> data,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    if (user.email == data['usuario']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No puedes marcar interés en tu propio trueque"),
        ),
      );
      return;
    }

    final usuarioDoc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(user.uid)
        .get();

    final nombre = usuarioDoc.data()?['nombre'] ?? 'Usuario';

    final interesId = "${user.uid}_$truequeId";

    final ref =
        FirebaseFirestore.instance.collection('intereses').doc(interesId);

    final existe = await ref.get();

    if (existe.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Ya marcaste interés en este trueque"),
        ),
      );
      return;
    }

    await ref.set({
      'truequeId': truequeId,
      'titulo': data['titulo'] ?? '',
      'descripcion': data['descripcion'] ?? '',
      'imagen': data['imagen'],
      'duenoEmail': data['usuario'],
      'duenoNombre': data['nombreUsuario'],
      'interesadoEmail': user.email,
      'interesadoUid': user.uid,
      'interesadoNombre': nombre,
      'fecha': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('trueques').doc(truequeId).set({
      'interesadosCount': FieldValue.increment(1),
    }, SetOptions(merge: true));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Interés guardado ❤️")),
    );
  }

  bool coincideBusqueda(Map<String, dynamic> data) {
    final texto = busqueda.toLowerCase().trim();

    if (texto.isEmpty) return true;

    final titulo = (data['titulo'] ?? '').toString().toLowerCase();
    final descripcion = (data['descripcion'] ?? '').toString().toLowerCase();
    final usuario = (data['nombreUsuario'] ?? '').toString().toLowerCase();

    return titulo.contains(texto) ||
        descripcion.contains(texto) ||
        usuario.contains(texto);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Trueques",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatsPage()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PublicarTruequePage()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: buscarController,
              style: const TextStyle(color: Colors.white),
              onChanged: (value) {
                setState(() {
                  busqueda = value;
                });
              },
              decoration: InputDecoration(
                hintText: "Buscar trueques...",
                hintStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Colors.white70,
                ),
                suffixIcon: busqueda.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white70,
                        ),
                        onPressed: () {
                          buscarController.clear();
                          setState(() {
                            busqueda = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF1E1E1E),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('trueques')
                  .orderBy('fecha', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final activo = data['activo'] != false;
                  return activo && coincideBusqueda(data);
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No se encontraron trueques",
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final truequeId = docs[index].id;

                    return Card(
                      color: Colors.white,
                      elevation: 5,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                              child: data['imagen'] != null &&
                                      data['imagen'].toString().isNotEmpty
                                  ? Image.network(
                                      data['imagen'],
                                      height: 180,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      height: 180,
                                      color: Colors.grey[300],
                                      child: const Center(
                                        child: Icon(Icons.image, size: 60),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['titulo'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    data['descripcion'] ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                  const SizedBox(height: 10),
                                  InkWell(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PerfilUsuarioPage(
          uidUsuario: data['uidUsuario'] ?? '',
          emailUsuario: data['usuario'] ?? '',
        ),
      ),
    );
  },
  child: Row(
    children: [
      FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(data['uidUsuario'])
            .get(),
        builder: (context, userSnapshot) {
          String? foto;

          if (data['fotoUsuario'] != null &&
              data['fotoUsuario'].toString().isNotEmpty) {
            foto = data['fotoUsuario'];
          } else if (userSnapshot.hasData &&
              userSnapshot.data!.exists) {
            final userData =
                userSnapshot.data!.data() as Map<String, dynamic>;
            foto = userData['foto'];
          }

          return CircleAvatar(
            radius: 20,
            backgroundColor: Colors.deepPurple,
            backgroundImage:
                foto != null && foto.toString().isNotEmpty
                    ? NetworkImage(foto)
                    : null,
            child: foto == null || foto.toString().isEmpty
                ? Text(
                    (data['nombreUsuario'] ?? 'U')
                        .toString()
                        .substring(0, 1)
                        .toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          );
        },
      ),

      const SizedBox(width: 10),

      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['nombreUsuario'] ?? 'Usuario',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              data['usuario'] ?? '',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),

      const Icon(
        Icons.chevron_right,
        color: Colors.grey,
      ),
    ],
  ),
),
                                  const SizedBox(height: 15),
                                  StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('intereses')
                                        .where('truequeId',
                                            isEqualTo: truequeId)
                                        .snapshots(),
                                    builder: (context, snapshot) {
                                      final cantidad =
                                          snapshot.data?.docs.length ?? 0;

                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.favorite,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              "$cantidad interesados",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.favorite),
                                      label: const Text("Me interesa"),
                                      onPressed: () {
                                        guardarInteres(
                                          context: context,
                                          truequeId: truequeId,
                                          data: data,
                                        );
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
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      return const Center(
        child: Text("Sin usuario"),
      );
    }

    final email = user.email!;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Notificaciones",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: ListView(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('intereses')
                .where('duenoEmail', isEqualTo: email)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const SizedBox();
              }

              final docs = snapshot.data!.docs;

              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.red,
                        child: Icon(Icons.favorite, color: Colors.white),
                      ),
                      title: Text(
                        "${data['interesadoNombre'] ?? 'Un usuario'} está interesado en tu trueque",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(data['titulo'] ?? ''),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('solicitudesTrueque')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;

                return data['duenoEmail'] == email ||
                    data['solicitanteEmail'] == email;
              }).toList();

              if (docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      "No tienes más notificaciones",
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  final esDueno = data['duenoEmail'] == email;
                  final estado = data['estado'] ?? 'pendiente';

                  IconData icono = Icons.notifications;
                  Color color = Colors.blue;
                  String titulo = "";
                  String subtitulo = "";

                  if (esDueno && estado == 'pendiente') {
                    icono = Icons.hourglass_top;
                    color = Colors.orange;
                    titulo =
                        "${data['solicitanteNombre'] ?? 'Un usuario'} quiere completar un trueque";
                    subtitulo = data['titulo'] ?? '';
                  } else if (!esDueno && estado == 'aceptado') {
                    icono = Icons.check_circle;
                    color = Colors.green;
                    titulo = "Tu solicitud fue aceptada ✅";
                    subtitulo = "Ganaste puntos por: ${data['titulo'] ?? ''}";
                  } else if (!esDueno && estado == 'rechazado') {
                    icono = Icons.cancel;
                    color = Colors.red;
                    titulo = "Tu solicitud fue rechazada";
                    subtitulo = data['titulo'] ?? '';
                  } else {
                    icono = Icons.info;
                    color = Colors.grey;
                    titulo = "Solicitud enviada";
                    subtitulo = data['titulo'] ?? '';
                  }

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color,
                        child: Icon(icono, color: Colors.white),
                      ),
                      title: Text(
                        titulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(subtitulo),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? fotoUrl;
  File? imagenSeleccionada;

  @override
  void initState() {
    super.initState();
    cargarFoto();
  }

  Future<void> cargarFoto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc =
        await FirebaseFirestore.instance.collection("usuarios").doc(user.uid).get();

    if (doc.exists) {
      setState(() {
        fotoUrl = doc.data()?["foto"];
      });
    }
  }

  Future<void> seleccionarImagen() async {
    final picker = ImagePicker();
    final imagen = await picker.pickImage(source: ImageSource.gallery);

    if (imagen == null) return;

    final archivo = File(imagen.path);

    setState(() {
      imagenSeleccionada = archivo;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref = FirebaseStorage.instance
        .ref()
        .child("perfiles")
        .child("${user.uid}.jpg");

    await ref.putFile(archivo);

    final url = await ref.getDownloadURL();

    await FirebaseFirestore.instance.collection("usuarios").doc(user.uid).set({
      "foto": url,
      "email": user.email,
    }, SetOptions(merge: true));

    setState(() {
      fotoUrl = url;
    });
  }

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
      "progreso": puntos % 50,
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text("Sin usuario"));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance.collection("usuarios").doc(user.uid).snapshots(),
        builder: (context, snapshot) {
          final userData = snapshot.data?.data() as Map<String, dynamic>?;

          final puntos = userData?["puntosTrueque"] ?? 0;
          final trueques = userData?["truequesCompletados"] ?? 0;
          final rango = obtenerRango(puntos);

          final promedio =
              (userData?["calificacionPromedio"] ?? 0).toDouble();

          final cantidadCalificaciones =
              userData?["calificacionesCantidad"] ?? 0;

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.blue,
                    backgroundImage: fotoUrl != null
                        ? NetworkImage(fotoUrl!)
                        : imagenSeleccionada != null
                            ? FileImage(imagenSeleccionada!) as ImageProvider
                            : null,
                    child: fotoUrl == null && imagenSeleccionada == null
                        ? const Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(height: 15),
                  ElevatedButton.icon(
                    onPressed: seleccionarImagen,
                    icon: const Icon(Icons.photo),
                    label: const Text("Cambiar foto"),
                  ),
                  const SizedBox(height: 15),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MisPublicacionesPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.inventory),
                    label: const Text("Mis publicaciones"),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    user.email ?? "Sin usuario",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          "${rango['medalla']} ${rango['nombre']}",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Nivel ${rango['nivel']} de 20",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (rango['progreso'] as int) / 50,
                          minHeight: 8,
                          backgroundColor: Colors.white24,
                          color: Colors.amber,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "$puntos puntos de trueque",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "$trueques trueques completados",
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                "⭐ ${promedio.toStringAsFixed(1)}",
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "$cantidadCalificaciones calificaciones",
                                style: const TextStyle(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();

                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const LoginPage(),
                        ),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text("Cerrar sesión"),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
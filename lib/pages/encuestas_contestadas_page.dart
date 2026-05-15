import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';

class EncuestasContestadasPage extends StatefulWidget {
  const EncuestasContestadasPage({super.key});

  @override
  State<EncuestasContestadasPage> createState() =>
      _EncuestasContestadasPageState();
}

class _EncuestasContestadasPageState extends State<EncuestasContestadasPage> {
  final TextEditingController _busquedaController = TextEditingController();
  String busqueda = '';
  String _filtroGrupo = 'Todos';
  String _ordenamiento = 'Riesgo (Alto - Bajo)';

  bool _areaAfin(String elegida, List<String> topTres) {
    if (elegida.isEmpty || topTres.isEmpty) return false;
    List<List<String>> areas = [
       ['desarrollo', 'software', 'sistemas', 'computación', 'informática', 'inteligencia', 'artificial', 'datos'],
       ['mecatrónica', 'automatización', 'robótica', 'electrónica', 'energía', 'turbo', 'solar', 'industrial', 'mecánica', 'mantenimiento'],
       ['negocios', 'administración', 'contaduría', 'finanzas', 'mercadotecnia', 'comercio'],
       ['salud', 'enfermería', 'medicina', 'terapia', 'química', 'farmacia'],
       ['derecho', 'leyes', 'criminalística', 'seguridad', 'abogado'],
    ];
    String elegidaLower = elegida.toLowerCase();
    List<String>? areaElegida;
    for (var area in areas) {
      if (area.any((palabra) => elegidaLower.contains(palabra))) {
        areaElegida = area;
        break;
      }
    }
    if (areaElegida == null) return false;
    for (String carreraItem in topTres) {
      String carreraLower = carreraItem.toLowerCase();
      if (areaElegida.any((palabra) => carreraLower.contains(palabra))) {
        return true;
      }
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> _procesarDatos(List<QueryDocumentSnapshot> respuestas) async {
    Map<String, List<QueryDocumentSnapshot>> respuestasPorUsuario = {};
    for (var doc in respuestas) {
      final data = doc.data() as Map<String, dynamic>;
      final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();
      respuestasPorUsuario.putIfAbsent(usuarioId, () => []).add(doc);
    }

    List<Map<String, dynamic>> listaFinal = [];
    for (var entry in respuestasPorUsuario.entries) {
      String uId = entry.key;
      final respuestasUsuario = entry.value;
      var userData = await _getDatosUsuario(uId);
      
      Map<String, double> acumulador = {};
      Map<String, List<Map<String, dynamic>>> respuestasPorCarrera = {};
      
      for (var doc in respuestasUsuario) {
        final data = doc.data() as Map<String, dynamic>;
        final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;
        if (puntajesPorCarrera != null) {
          puntajesPorCarrera.forEach((carrera, puntaje) {
            final valorDouble = (puntaje is num) ? puntaje.toDouble() : 0.0;
            acumulador[carrera] = (acumulador[carrera] ?? 0) + valorDouble;

            final respCrudas = data[carrera];
            if (respCrudas != null && respCrudas is List) {
              respuestasPorCarrera[carrera] = respuestasPorCarrera[carrera] ?? [];
              respuestasPorCarrera[carrera]!.addAll(List<Map<String, dynamic>>.from(respCrudas));
            }
          });
        }
      }

      final top3Afinidades = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top3 = top3Afinidades.take(3).toList();
      List<String> userTop3 = top3.map((e) => e.key.trim()).toList();

      String grupoUsuario = userData['grupo']?.toString().trim() ?? '';
      int rUsuario = 3;
      if (grupoUsuario.isNotEmpty && userTop3.contains(grupoUsuario)) {
        rUsuario = 1;
      } else if (_areaAfin(grupoUsuario, userTop3)) {
        rUsuario = 2;
      }

      listaFinal.add({
        'uId': uId,
        'nombre': userData['nombre'] ?? 'Desconocido',
        'grupo': grupoUsuario,
        'rango': rUsuario,
        'respuestas': respuestasUsuario,
        'top3': top3,
        'acumulador': acumulador,
        'respuestasPorCarrera': respuestasPorCarrera,
      });
    }
    return listaFinal;
  }




  Future<Map<String, String>> _getDatosUsuario(String usuarioId) async {
    final doc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(usuarioId)
        .get();
    if (doc.exists && doc.data() != null) {
      return {
        'nombre': doc.data()!['nombre'] ?? 'Usuario sin nombre',
        'correo': doc.data()!['correo'] ?? 'Sin correo',
        'grupo': doc.data()!['grupo'] ?? 'No especificado',
        'folio': doc.data()!['folio']?.toString() ?? 'Sin folio',
      };
    }
    return {
      'nombre': 'Usuario no encontrado',
      'correo': 'Sin correo',
      'grupo': 'No especificado',
      'folio': 'Sin folio',
    };
  }

  Future<void> borrarRespuestas() async {
    final collection = FirebaseFirestore.instance.collection('respuestas');
    final snapshot = await collection.get();
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> borrarUsuarios() async {
    final collection = FirebaseFirestore.instance.collection('usuarios');
    final snapshot = await collection.get();
    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['tipoUsuario'] != 'admin') {
        await doc.reference.delete();
      }
    }
  }

  Future<void> _exportarDatos() async {
    try {
      final querySnapshot =
          await FirebaseFirestore.instance.collection('respuestas').get();
      final excel = Excel.createExcel();
      final sheet = excel['Datos'];

      // Encabezados
      sheet.appendRow([
        "Folio",
        "Nombre",
        "Correo",
        "Grupo",
        "Fecha",
        "Hora",
        "Carrera agrupada",
        "Puntaje",
        "Primera afinidad",
        "Puntaje 1",
        "Segunda afinidad",
        "Puntaje 2",
        "Tercera afinidad",
        "Puntaje 3",
        "Rango",
        "Mensaje Rango",
        "Pronóstico de Deserción",
        "Otras carreras y puntajes"
      ]);

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();
        final puntajesPorCarrera =
            data['puntajesPorCarrera'] as Map<String, dynamic>? ?? {};

        final datosUsuario = await _getDatosUsuario(usuarioId);

        final timestamp = data['fecha'] ?? doc['fecha'] ?? Timestamp.now();
        final dateTime = (timestamp is Timestamp)
            ? timestamp.toDate()
            : DateTime.now();
        final fecha = "${dateTime.year}-${dateTime.month}-${dateTime.day}";
        final hora = "${dateTime.hour}:${dateTime.minute}:${dateTime.second}";

        final Map<String, double> acumulador = {};
        puntajesPorCarrera.forEach((carrera, puntaje) {
          final valor = (puntaje is num) ? puntaje.toDouble() : 0.0;
          acumulador[carrera] = (acumulador[carrera] ?? 0) + valor;
        });

        final ordenadas = acumulador.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final primera = ordenadas.isNotEmpty ? ordenadas[0] : null;
        final segunda = ordenadas.length > 1 ? ordenadas[1] : null;
        final tercera = ordenadas.length > 2 ? ordenadas[2] : null;

        List<String> otrasCarrerasList = [];
        if (ordenadas.length > 3) {
          final resto = ordenadas.sublist(3);
          for (var e in resto) {
            otrasCarrerasList.add(e.key);
            otrasCarrerasList.add(e.value.toStringAsFixed(1));
          }
        }

        // === Determinar Rango y Mensaje ===
        String carreraElegida = (datosUsuario['grupo'] ?? '').toString().trim();
        List<String> top3 = [];
        if (primera != null) top3.add(primera.key.trim());
        if (segunda != null) top3.add(segunda.key.trim());
        if (tercera != null) top3.add(tercera.key.trim());

        int rangoUsuario = 3;
        String mensajeUsuario = "Tus resultados indican que tu perfil presenta algunas diferencias respecto a la carrera seleccionada. Sin embargo, esto no determina tu capacidad de éxito.\n\nEn breve, recibirás retroalimentación personalizada por parte del Director de la carrera.";

        if (carreraElegida.isNotEmpty && top3.contains(carreraElegida)) {
          rangoUsuario = 1;
          mensajeUsuario = "¡Excelente elección!\n\nDe acuerdo con tus resultados, tu perfil de intereses y aptitudes es altamente congruente con la carrera que seleccionaste. Esto indica que cuentas con características que favorecen tu desempeño y desarrollo profesional en esta área.\n\nTe animamos a continuar con entusiasmo este camino formativo.";
        } else if (_areaAfin(carreraElegida, top3)) {
          rangoUsuario = 2;
          mensajeUsuario = "Tu perfil se encuentra alineado al área profesional que elegiste.\n\nLos resultados muestran que tus intereses y aptitudes se relacionan con esta carrera y con otras del mismo campo disciplinar. Esto significa que estás considerando un ámbito acorde con tus fortalezas.\n\nSi lo deseas, podrás explorar las distintas opciones disponibles dentro de esta área para tomar una decisión informada.";
        }

        String pronosticoDesercion = rangoUsuario == 1 ? "Bajo" : (rangoUsuario == 2 ? "Medio" : "Alto");

        puntajesPorCarrera.forEach((carrera, puntaje) {
          final valor = (puntaje is num) ? puntaje.toDouble() : 0.0;
          final fila = [
            datosUsuario['folio'],
            datosUsuario['nombre'],
            datosUsuario['correo'],
            datosUsuario['grupo'],
            fecha,
            hora,
            carrera,
            valor,
            primera?.key ?? '',
            primera?.value.toStringAsFixed(1) ?? '',
            segunda?.key ?? '',
            segunda?.value.toStringAsFixed(1) ?? '',
            tercera?.key ?? '',
            tercera?.value.toStringAsFixed(1) ?? '',
            "Rango $rangoUsuario",
            mensajeUsuario,
            pronosticoDesercion,
          ];
          fila.addAll(otrasCarrerasList);
          sheet.appendRow(fila);
        });
      }

      final bytes = excel.encode();

      if (Platform.isWindows) {
        final dir =
            Directory("${Platform.environment['USERPROFILE']}\\Documents\\");
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        final filePath = p.join(dir.path, "datos_encuestas.xlsx");
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivo guardado en: $filePath')),
        );
      } else if (Platform.isAndroid) {
        final tempDir = await getTemporaryDirectory();
        final filePath = "${tempDir.path}/datos_encuestas.xlsx";
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!);

        await Share.shareXFiles([XFile(filePath)],
            text: 'Datos de encuestas exportados');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al exportar: $e')),
      );
    }
  }

  Future<void> _confirmarBorrarRespuestas() async {
    final confirmacion = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar"),
        content: const Text("¿En verdad quieres borrar todos los datos?"),
        actions: [
          TextButton(
            child: const Text("No"),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: const Text("Sí"),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirmacion == true) {
      await borrarRespuestas();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Todos los registros fueron borrados")),
      );
    }
  }

  Future<void> _confirmarBorrarUsuarios() async {
    final confirmacion = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar"),
        content: const Text(
            "¿En verdad quieres borrar los usuarios (excepto admins)?"),
        actions: [
          TextButton(
            child: const Text("No"),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: const Text("Sí"),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirmacion == true) {
      await borrarUsuarios();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Usuarios borrados (excepto admins)")),
      );
    }
  }

  Widget _buildTopHeader(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top < 24 ? 45.0 : MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF4BA0F0),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Encuestas Contestadas',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Column(
        children: [
          _buildTopHeader(context),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: TextField(
              controller: _busquedaController,
              onChanged: (value) {
                setState(() {
                  busqueda = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Color(0xFF1565C0)),
                hintText: 'Buscar por nombre de usuario...',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: Color(0xFF27096E)),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _exportarDatos,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF4BA0F0),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.download),
                    label: const Text(
                      "Exportar\nDatos",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirmarBorrarRespuestas,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      "Borrar\nDatos",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirmarBorrarUsuarios,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      "Borrar\nUsuarios",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('respuestas').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: _procesarDatos(snapshot.data!.docs),
                  builder: (context, asyncSnapshot) {
                    if (!asyncSnapshot.hasData) return const Center(child: CircularProgressIndicator());

                    List<Map<String, dynamic>> datosBase = asyncSnapshot.data!;

                    Set<String> gruposSet = {'Todos'};
                    for (var d in datosBase) {
                      if ((d['grupo'] as String).isNotEmpty) gruposSet.add(d['grupo'] as String);
                    }
                    List<String> gruposDisponibles = gruposSet.toList()..sort();
                    if (!gruposDisponibles.contains(_filtroGrupo)) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() { _filtroGrupo = 'Todos'; });
                      });
                    }

                    List<Map<String, dynamic>> filtrados = datosBase;
                    if (busqueda.isNotEmpty) {
                      filtrados = filtrados.where((d) => (d['nombre'] as String).toLowerCase().contains(busqueda)).toList();
                    }
                    if (_filtroGrupo != 'Todos') {
                      filtrados = filtrados.where((d) => (d['grupo'] as String) == _filtroGrupo).toList();
                    }

                    if (_ordenamiento == 'Nombre (A-Z)') {
                      filtrados.sort((a, b) => (a['nombre'] as String).compareTo(b['nombre'] as String));
                    } else if (_ordenamiento == 'Nombre (Z-A)') {
                      filtrados.sort((a, b) => (b['nombre'] as String).compareTo(a['nombre'] as String));
                    } else if (_ordenamiento == 'Riesgo (Alto - Bajo)') {
                      filtrados.sort((a, b) => (a['rango'] as int).compareTo(b['rango'] as int));
                    } else if (_ordenamiento == 'Riesgo (Bajo - Alto)') {
                      filtrados.sort((a, b) => (b['rango'] as int).compareTo(a['rango'] as int));
                    }

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _filtroGrupo,
                                      isExpanded: true,
                                      icon: const Icon(Icons.filter_list, color: Color(0xFF4BA0F0)),
                                      items: gruposDisponibles.map((g) {
                                        return DropdownMenuItem(value: g, child: Text(g, overflow: TextOverflow.ellipsis));
                                      }).toList(),
                                      onChanged: (v) { if (v != null) setState(() { _filtroGrupo = v; }); },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _ordenamiento,
                                      isExpanded: true,
                                      icon: const Icon(Icons.sort, color: Color(0xFF4BA0F0)),
                                      items: ['Riesgo (Alto - Bajo)', 'Riesgo (Bajo - Alto)', 'Nombre (A-Z)', 'Nombre (Z-A)'].map((o) {
                                        return DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis));
                                      }).toList(),
                                      onChanged: (v) { if (v != null) setState(() { _ordenamiento = v; }); },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (filtrados.isEmpty)
                          const Expanded(child: Center(child: Text('No hay alumnos que coincidan.')))
                        else
                          Expanded(
                            child: ListView.builder(
                              itemCount: filtrados.length,
                              itemBuilder: (context, index) {
                                final d = filtrados[index];
                                final rUsuario = d['rango'] as int;
                                final pronostico = rUsuario == 1 ? "Bajo" : (rUsuario == 2 ? "Medio" : "Alto");
                                final pronosticoColor = rUsuario == 1 ? Colors.greenAccent : (rUsuario == 2 ? Colors.orangeAccent : Colors.redAccent);
                                final top3 = d['top3'] as List<MapEntry<String, double>>;
                                final acumulador = d['acumulador'] as Map<String, double>;
                                final respuestasPorCarrera = d['respuestasPorCarrera'] as Map<String, List<Map<String, dynamic>>>;
                                final nombre = d['nombre'];
                                final respuestasUsuario = d['respuestas'] as List<QueryDocumentSnapshot>;

                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5)),
                                    ],
                                  ),
                                  child: ExpansionTile(
                                    key: PageStorageKey<String>(d['uId']),
                                    title: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${nombre}', style: const TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 17)),
                                        Text('${respuestasUsuario.length} respuestas', style: const TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.w600, fontSize: 14)),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.warning_amber_rounded, size: 18, color: pronosticoColor),
                                            const SizedBox(width: 6),
                                            Text('Pronóstico Deserción: ${pronostico}', style: TextStyle(color: pronosticoColor, fontWeight: FontWeight.bold, fontSize: 14)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    iconColor: const Color(0xFF4BA0F0),
                                    collapsedIconColor: const Color(0xFF4BA0F0),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                        child: const Text('Top 3 afinidades', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 18)),
                                      ),
                                      ...top3.map((entry) {
                                        final i = top3.indexOf(entry);
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                CircleAvatar(
                                                  backgroundColor: i == 0 ? const Color(0xFFFFD700) : (i == 1 ? const Color(0xFFC0C0C0) : const Color(0xFFCD7F32)),
                                                  child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(entry.key, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1565C0))),
                                                      const SizedBox(height: 4),
                                                      Text('${entry.value.toStringAsFixed(1)} pts', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0), fontSize: 15)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      const Divider(height: 30, color: Colors.transparent),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                        child: const Text('Detalle por Categoría', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 18)),
                                      ),
                                      ...(acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((entry) {
                                        final carrera = entry.key;
                                        final puntaje = entry.value;
                                        final respuestas = respuestasPorCarrera[carrera] ?? [];

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(color: const Color(0xFFF4F7FC), borderRadius: BorderRadius.circular(15)),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${carrera} (${puntaje.toStringAsFixed(1)} pts)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF27096E))),
                                                const SizedBox(height: 6),
                                                if (respuestas.isEmpty)
                                                  const Text('No hay respuestas para esta categoría', style: TextStyle(color: Colors.black54))
                                                else
                                                  ...respuestas.map((resp) => ListTile(
                                                    title: Text('${resp['pregunta'] ?? 'Pregunta desconocida'} (Valor: ${resp['valor'] ?? 0})', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                    subtitle: Text('${resp['respuesta'] ?? 'Sin respuesta'} '),
                                                  )),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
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

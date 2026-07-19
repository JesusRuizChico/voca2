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

  int _currentPage = 0;
  final int _itemsPerPage = 10;

  String normalizeCarrera(String c) {
    return c.toLowerCase().replaceAll(RegExp(r'[^a-z0-9áéíóúüñ]'), '');
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.trim().toLowerCase().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  Future<List<Map<String, dynamic>>> _procesarDatos(List<QueryDocumentSnapshot> respuestas) async {
    Map<String, List<QueryDocumentSnapshot>> respuestasPorUsuario = {};
    for (var doc in respuestas) {
      final data = doc.data() as Map<String, dynamic>;
      final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();
      respuestasPorUsuario.putIfAbsent(usuarioId, () => []).add(doc);
    }

    final usuariosMap = await _getAllUsuariosMap();

    final carrerasSnap = await FirebaseFirestore.instance.collection('carreras').get();
    int totalCarreras = carrerasSnap.docs.isNotEmpty ? carrerasSnap.docs.length : 30;

    final docEstratos = await FirebaseFirestore.instance.collection('configuracion').doc('estratos_config').get();
    List<dynamic> estratos = [];
    if (docEstratos.exists && docEstratos.data() != null && docEstratos.data()!['estratos'] != null) {
      estratos = docEstratos.data()!['estratos'];
    }

    List<Map<String, dynamic>> listaFinal = [];
    for (var entry in respuestasPorUsuario.entries) {
      String uId = entry.key;
      final respuestasUsuario = entry.value;
      var userData = usuariosMap[uId] ?? {
        'nombre': 'Usuario no encontrado',
        'correo': 'Sin correo',
        'grupo': 'No especificado',
        'folio': 'Sin folio',
      };
      
      Map<String, double> acumulador = {};
      Map<String, List<Map<String, dynamic>>> respuestasPorCarrera = {};
      
      // Ordenar las respuestas por fecha descendente (más reciente primero)
      respuestasUsuario.sort((a, b) {
        final dataA = a.data() as Map<String, dynamic>;
        final dataB = b.data() as Map<String, dynamic>;
        final fechaA = dataA['fecha'] as Timestamp?;
        final fechaB = dataB['fecha'] as Timestamp?;
        if (fechaA == null || fechaB == null) return 0;
        return fechaB.compareTo(fechaA);
      });

      // Buscar el documento válido más reciente (que no tenga la falla de preguntas duplicadas)
      QueryDocumentSnapshot? docValido;
      for (var doc in respuestasUsuario) {
        final data = doc.data() as Map<String, dynamic>;
        bool tieneDuplicados = false;
        final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;
        
        if (puntajesPorCarrera != null) {
          for (var carrera in puntajesPorCarrera.keys) {
            final respCrudas = data[carrera];
            if (respCrudas != null && respCrudas is List) {
              Set<String> preguntasVistas = {};
              for (var r in respCrudas) {
                if (r is Map) {
                  final p = r['pregunta']?.toString() ?? '';
                  if (preguntasVistas.contains(p)) {
                    tieneDuplicados = true;
                    break;
                  }
                  preguntasVistas.add(p);
                }
              }
            }
            if (tieneDuplicados) break;
          }
        }
        
        if (!tieneDuplicados) {
          docValido = doc;
          break;
        }
      }

      // Si por alguna razón todos tienen duplicados, usamos el más reciente
      docValido ??= respuestasUsuario.first;

      final data = docValido.data() as Map<String, dynamic>;
      final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;
      
      if (puntajesPorCarrera != null) {
        puntajesPorCarrera.forEach((originalCarrera, puntaje) {
          String carrera = originalCarrera.replaceAll('Mecatrónica- Área', 'Mecatrónica, Área');
          final valorDouble = (puntaje is num) ? puntaje.toDouble() : 0.0;
          acumulador[carrera] = (acumulador[carrera] ?? 0.0) + valorDouble;

          final respCrudas = data[originalCarrera];
          if (respCrudas != null && respCrudas is List) {
            respuestasPorCarrera[carrera] = List<Map<String, dynamic>>.from(respCrudas);
          }
        });
      }

      final top3Afinidades = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top3 = top3Afinidades.take(3).toList();

      String grupoUsuario = userData['grupo']?.toString().trim() ?? '';
      
      int posicionCarrera = 999;
      String grupoNormalizado = normalizeCarrera(grupoUsuario);
      for (int i = 0; i < top3Afinidades.length; i++) {
        if (normalizeCarrera(top3Afinidades[i].key) == grupoNormalizado) {
          posicionCarrera = i + 1;
          break;
        }
      }

      if (posicionCarrera == 999) {
        posicionCarrera = totalCarreras;
      }

      int rUsuario = estratos.isNotEmpty ? estratos.length : 3;
      String mensajeUsuario = "Tu carrera no figuró entre los primeros resultados. En breve, el asesor se comunicará contigo para brindarte retroalimentación.";
      
      if (estratos.isNotEmpty) {
        estratos.sort((a, b) => (a['limitePorcentaje'] as num).compareTo(b['limitePorcentaje'] as num));
        for (int i = 0; i < estratos.length; i++) {
          double limite = (estratos[i]['limitePorcentaje'] as num).toDouble();
          int posMax = ((limite / 100) * totalCarreras).ceil();
          if (posicionCarrera <= posMax) {
            rUsuario = i + 1;
            mensajeUsuario = estratos[i]['mensaje'] ?? mensajeUsuario;
            break;
          }
        }
      } else {
        if (posicionCarrera <= 3) rUsuario = 1;
        else if (posicionCarrera <= 10) rUsuario = 2;
      }

      listaFinal.add({
        'uId': uId,
        'nombre': _toTitleCase(userData['nombre'] ?? 'Desconocido'),
        'correo': userData['correo'] ?? 'Sin correo',
        'folio': userData['folio'] ?? 'Sin folio',
        'grupo': grupoUsuario,
        'rango': rUsuario,
        'mensajeUsuario': mensajeUsuario,
        'tiempoSegundos': data['tiempoSegundos'] ?? 0,
        'docValido': docValido,
        'respuestas': respuestasUsuario,
        'top3': top3,
        'acumulador': acumulador,
        'respuestasPorCarrera': respuestasPorCarrera,
      });
    }
    return listaFinal;
  }




  Future<Map<String, Map<String, String>>> _getAllUsuariosMap() async {
    final doc = await FirebaseFirestore.instance.collection('usuarios').get();
    Map<String, Map<String, String>> usuariosData = {};
    for (var d in doc.docs) {
      final data = d.data();
      usuariosData[d.id] = {
        'nombre': data['nombre'] ?? 'Usuario sin nombre',
        'correo': data['correo'] ?? 'Sin correo',
        'grupo': data['grupo'] ?? 'No especificado',
        'folio': data['folio']?.toString() ?? 'Sin folio',
      };
    }
    return usuariosData;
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
    
    var batch = FirebaseFirestore.instance.batch();
    int count = 0;
    
    for (var doc in snapshot.docs) {
      batch.delete(doc.reference);
      count++;
      if (count == 400) {
        await batch.commit();
        batch = FirebaseFirestore.instance.batch();
        count = 0;
      }
    }
    if (count > 0) {
      await batch.commit();
    }
  }

  Future<void> borrarUsuarios() async {
    final collection = FirebaseFirestore.instance.collection('usuarios');
    final snapshot = await collection.get();
    
    var batch = FirebaseFirestore.instance.batch();
    int count = 0;
    
    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['tipoUsuario'] != 'admin') {
        batch.delete(doc.reference);
        count++;
        if (count == 400) {
          await batch.commit();
          batch = FirebaseFirestore.instance.batch();
          count = 0;
        }
      }
    }
    if (count > 0) {
      await batch.commit();
    }
  }

  List<Map<String, dynamic>>? _cachedDatos;

  Future<void> _exportarDatos() async {
    try {
      if (_cachedDatos == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Por favor espera a que carguen los datos en la pantalla...')),
        );
        return;
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generando archivo Excel instantáneamente...')),
      );

      final datosLimpios = _cachedDatos!;

      final excel = Excel.createExcel();
      final sheet = excel['Datos'];

      List<List<dynamic>> rowsData = [];
      int maxAfinidades = 0;

      for (var dato in datosLimpios) {
        final docValido = dato['docValido'] as QueryDocumentSnapshot?;
        final timestamp = (docValido?.data() as Map<String, dynamic>?)?['fecha'] ?? Timestamp.now();
        final dateTime = (timestamp is Timestamp) ? timestamp.toDate() : DateTime.now();
        final fecha = "${dateTime.year}-${dateTime.month}-${dateTime.day}";
        final hora = "${dateTime.hour}:${dateTime.minute}:${dateTime.second}";

        final acumulador = dato['acumulador'] as Map<String, double>;
        final ordenadas = acumulador.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        
        if (ordenadas.length > maxAfinidades) {
          maxAfinidades = ordenadas.length;
        }

        int rangoUsuario = dato['rango'] as int;
        String mensajeUsuario = dato['mensajeUsuario'] ?? "Tu carrera no figuró entre los primeros resultados. En breve, el asesor se comunicará contigo para brindarte retroalimentación.";

        int tiempoSegundos = dato['tiempoSegundos'] as int;
        String tiempoFormateado = tiempoSegundos > 0 
            ? '${(tiempoSegundos ~/ 60).toString().padLeft(2, '0')}:${(tiempoSegundos % 60).toString().padLeft(2, '0')}'
            : 'N/A';

        String pronosticoDesercion = rangoUsuario == 1 ? "Bajo" : (rangoUsuario == 2 ? "Medio" : "Alto");

        List<dynamic> fila = [
          dato['folio'],
          dato['nombre'],
          dato['correo'],
          dato['grupo'],
          fecha,
          hora,
          tiempoFormateado,
          "Rango $rangoUsuario",
          pronosticoDesercion,
          mensajeUsuario,
        ];

        for (var entry in ordenadas) {
          fila.add(entry.key);
          fila.add(entry.value.toStringAsFixed(1));
        }

        rowsData.add(fila);
      }

      // Headers dinámicos
      List<String> headers = [
        "Folio",
        "Nombre",
        "Correo",
        "Grupo",
        "Fecha",
        "Hora",
        "Tiempo de Respuesta",
        "Rango",
        "Pronóstico de Deserción",
        "Mensaje Rango",
      ];

      for (int i = 0; i < maxAfinidades; i++) {
        headers.add("Afinidad ${i + 1}");
        headers.add("Puntaje ${i + 1}");
      }

      sheet.appendRow(headers);

      for (var row in rowsData) {
        sheet.appendRow(row);
      }

      final bytes = excel.encode();

      if (Platform.isWindows) {
        final dir = Directory("${Platform.environment['USERPROFILE']}\\Documents\\");
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        
        String baseName = "datos_encuestas";
        String extension = ".xlsx";
        String filePath = p.join(dir.path, "$baseName$extension");
        int counter = 1;

        while (File(filePath).existsSync()) {
          filePath = p.join(dir.path, "$baseName($counter)$extension");
          counter++;
        }

        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivo guardado en: $filePath')),
        );
      } else if (Platform.isAndroid) {
        final tempDir = await getTemporaryDirectory();
        
        String baseName = "datos_encuestas";
        String extension = ".xlsx";
        String filePath = "${tempDir.path}/$baseName$extension";
        int counter = 1;

        while (File(filePath).existsSync()) {
          filePath = "${tempDir.path}/$baseName($counter)$extension";
          counter++;
        }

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
      try {
        await borrarRespuestas();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Todos los registros fueron borrados")),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al borrar los datos: $e")),
        );
      }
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
      try {
        await borrarUsuarios();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Usuarios borrados (excepto admins)")),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al borrar usuarios: $e")),
        );
      }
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
                  _currentPage = 0; // Resetear página al buscar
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
                    
                    // Guardar en caché para la exportación instantánea
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _cachedDatos = datosBase;
                    });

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
                                      onChanged: (v) { if (v != null) setState(() { _filtroGrupo = v; _currentPage = 0; }); },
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
                                      onChanged: (v) { if (v != null) setState(() { _ordenamiento = v; _currentPage = 0; }); },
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
                        else ...[
                          Expanded(
                            child: ListView.builder(
                              itemCount: filtrados.skip(_currentPage * _itemsPerPage).take(_itemsPerPage).length,
                              itemBuilder: (context, index) {
                                final d = filtrados.skip(_currentPage * _itemsPerPage).take(_itemsPerPage).toList()[index];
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
                                        Row(
                                          children: [
                                            Text('${respuestasUsuario.length} respuestas', style: const TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.w600, fontSize: 14)),
                                            const SizedBox(width: 15),
                                            Row(
                                              children: [
                                                const Icon(Icons.timer_outlined, size: 16, color: Colors.black54),
                                                const SizedBox(width: 4),
                                                Text(
                                                  (d['tiempoSegundos'] as int) > 0 
                                                    ? '${((d['tiempoSegundos'] as int) ~/ 60).toString().padLeft(2, '0')}:${((d['tiempoSegundos'] as int) % 60).toString().padLeft(2, '0')} min'
                                                    : 'N/A',
                                                  style: const TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.w500),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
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
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.chevron_left),
                                  onPressed: _currentPage > 0
                                      ? () {
                                          setState(() {
                                            _currentPage--;
                                          });
                                        }
                                      : null,
                                ),
                                Text(
                                  'Página ${_currentPage + 1} de ${(filtrados.length / _itemsPerPage).ceil() == 0 ? 1 : (filtrados.length / _itemsPerPage).ceil()}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.chevron_right),
                                  onPressed: _currentPage < (filtrados.length / _itemsPerPage).ceil() - 1
                                      ? () {
                                          setState(() {
                                            _currentPage++;
                                          });
                                        }
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ]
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

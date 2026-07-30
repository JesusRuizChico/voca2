/// PÁGINA DE RESULTADOS Y DIAGNÓSTICOS (Encuestas Contestadas)
/// ==============================================================
/// Esta página es exclusiva para los administradores. Su objetivo es:
/// 1. Mostrar a todos los estudiantes que han completado su test vocacional.
/// 2. Procesar los resultados matemáticamente (ver DatosProcesador).
/// 3. Conectarse con el servidor Python (FastAPI) para generar el Diagnóstico de Inteligencia Artificial
///    que cruza Random Forest, KNN y K-Means.
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/datos_procesador.dart';
import '../../widgets/floating_chat_button.dart';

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
  
  final Map<String, dynamic> _iaInsights = {};
  final Map<String, bool> _iaLoading = {};
  List<Map<String, dynamic>>? _cachedDatos;

  Future<List<Map<String, dynamic>>>? _currentFuture;
  int _currentDocsLength = -1;

  Future<List<Map<String, dynamic>>> _obtenerDatosMapeados(List<QueryDocumentSnapshot> docs) {
    if (_currentFuture != null && _currentDocsLength == docs.length) {
      return _currentFuture!;
    }
    _currentDocsLength = docs.length;
    _currentFuture = _procesarDatos(docs);
    return _currentFuture!;
  }

  String normalizeCarrera(String c) {
    return DatosProcesador.normalizeCarrera(c);
  }

  String _toTitleCase(String text) {
    return DatosProcesador.toTitleCase(text);
  }

  Future<void> _generarDiagnosticoIA(String uId, Map<String, double> acumulador, List<MapEntry<String, double>> top3, String carreraAspirada) async {
    // Ya no se usa a nivel global para evitar el re-renderizado de 700 elementos.
    // La lógica se movió localmente al botón usando StatefulBuilder.
  }


  Future<List<Map<String, dynamic>>> _procesarDatos(List<QueryDocumentSnapshot> respuestas) async {
    return DatosProcesador.procesarDatosEncuestas(respuestas);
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
                  _currentPage = 0;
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
                  future: _obtenerDatosMapeados(snapshot.data!.docs),
                  builder: (context, asyncSnapshot) {
                    if (!asyncSnapshot.hasData) return const Center(child: CircularProgressIndicator());

                    List<Map<String, dynamic>> datosBase = asyncSnapshot.data!;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (_cachedDatos == null) setState(() => _cachedDatos = datosBase);
                    });

                    Set<String> gruposSet = {'Todos'};
                    for (var d in datosBase) {
                      if ((d['grupo'] as String).isNotEmpty) gruposSet.add(d['grupo'] as String);
                    }
                    List<String> gruposDisponibles = gruposSet.toList()..sort();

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
                                  child: StatefulBuilder(
                                    builder: (context, setLocalState) {
                                      bool isLoading = _iaLoading[d['uId']] ?? false;
                                      dynamic insight = _iaInsights[d['uId']];
                                      
                                      return ExpansionTile(
                                    key: PageStorageKey<String>(d['uId']),
                                    title: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${nombre}', style: const TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 17)),
                                        Row(
                                          children: [
                                            Text('${respuestasUsuario.length} respuestas', style: const TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.w600, fontSize: 14)),
                                            const SizedBox(width: 15),
                                            if (top3.isNotEmpty)
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    margin: const EdgeInsets.only(bottom: 4),
                                                    decoration: BoxDecoration(color: const Color(0xFF4BA0F0).withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
                                                    child: Text(
                                                      'Aspiración: ${d["grupo"]}',
                                                      style: const TextStyle(color: Color(0xFF4BA0F0), fontSize: 13, fontWeight: FontWeight.bold),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(color: const Color(0xFF27096E).withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
                                                    child: Text(
                                                      'Carrera Afín: ${top3.first.key}',
                                                      style: const TextStyle(color: Color(0xFF27096E), fontSize: 13, fontWeight: FontWeight.bold),
                                                    ),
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
                                        child: Column(
                                          children: [
                                            if (insight == null)
                                              SizedBox(
                                                width: double.infinity,
                                                child: ElevatedButton.icon(
                                                  icon: isLoading 
                                                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                                      : const Icon(Icons.auto_awesome, color: Colors.white),
                                                  label: Text(isLoading ? 'Consultando IA...' : 'Generar Diagnóstico IA', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: const Color(0xFF27096E),
                                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                                                  ),
                                                  onPressed: isLoading ? null : () async {
                                                    setLocalState(() => isLoading = true);
                                                    _iaLoading[d['uId']] = true;
                                                    try {
                                                      List<double> puntajes = acumulador.values.toList();
                                                      while(puntajes.length < 10) puntajes.add(0.0);
                                                      if (puntajes.length > 10) puntajes = puntajes.sublist(0, 10);
                                                      
                                                      List<String> carrerasTop = top3.map((e) => e.key).toList();
                                                      final response = await http.post(
                                                        Uri.parse('http://127.0.0.1:8000/predict'),
                                                        headers: {'Content-Type': 'application/json'},
                                                        body: jsonEncode({
                                                          'puntajes': puntajes, 
                                                          'carreras_top': carrerasTop,
                                                          'carrera_aspirada': d['grupo'],
                                                          'riesgo_calculado': rUsuario // PASAMOS EL RIESGO DE FLUTTER PARA 100% ALINEACIÓN
                                                        }),
                                                      );
                                                      
                                                      if (response.statusCode == 200) {
                                                        final resData = jsonDecode(response.body);
                                                        setLocalState(() {
                                                          insight = resData;
                                                          _iaInsights[d['uId']] = resData;
                                                        });
                                                      }
                                                    } catch (e) {
                                                      print('Error en IA: $e');
                                                    } finally {
                                                      setLocalState(() => isLoading = false);
                                                      _iaLoading[d['uId']] = false;
                                                    }
                                                  },
                                                ),
                                              )
                                            else
                                              Container(
                                                padding: const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(15),
                                                  border: Border.all(color: const Color(0xFF27096E).withOpacity(0.3), width: 1.5),
                                                  boxShadow: [BoxShadow(color: const Color(0xFF27096E).withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: const [
                                                        Icon(Icons.auto_awesome, color: Color(0xFF27096E), size: 24),
                                                        SizedBox(width: 8),
                                                        Text('Diagnóstico de Inteligencia Artificial', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.w900, fontSize: 17)),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 16),
                                                    Row(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Icon(Icons.warning_rounded, color: insight['riesgo'] == 2 ? Colors.orange : (insight['riesgo'] == 3 ? Colors.red : Colors.green), size: 20),
                                                        const SizedBox(width: 8),
                                                        Expanded(child: Text('Nivel de Riesgo (Bosque Aleatorio): ${insight['riesgo'] == 3 ? "ALTO" : (insight['riesgo'] == 2 ? "MODERADO" : "BAJO")}.', style: const TextStyle(color: Color(0xFF555555), fontSize: 14))),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 12),
                                                    const Text('Diagnóstico Vocacional Multi-Algoritmo:', style: TextStyle(color: Color(0xFF555555), fontSize: 13)),
                                                    const SizedBox(height: 4),
                                                    Text(insight['diagnostico_gemini'] ?? 'Sin diagnóstico.', style: const TextStyle(color: Color(0xFF333333), fontSize: 15, height: 1.4)),
                                                    const SizedBox(height: 12),
                                                    Row(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        const Icon(Icons.people_alt, color: Color(0xFF4BA0F0), size: 20),
                                                        const SizedBox(width: 8),
                                                        Expanded(child: Text('Similitud KNN: Encontramos a ${insight['vecinos_cercanos_ids'].length} estudiantes históricos con un perfil cognitivo idéntico a este.', style: const TextStyle(color: Color(0xFF555555), fontSize: 13))),
                                                      ]
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 20, color: Colors.transparent),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
                                        final respuestas = (d['respuestasPorCarrera'] as Map<String, dynamic>)[carrera] ?? [];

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
                                  );
                                }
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
                                      ? () { setState(() { _currentPage--; }); }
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
      floatingActionButton: const FloatingChatButton(isAdmin: true),
    );
  }
}

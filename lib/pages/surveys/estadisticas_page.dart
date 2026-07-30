import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:screenshot/screenshot.dart';
class EstadisticasPage extends StatefulWidget {
  const EstadisticasPage({super.key});

  @override
  State<EstadisticasPage> createState() => _EstadisticasPageState();
}

class _EstadisticasPageState extends State<EstadisticasPage> {
  bool isLoading = true;
  final ScrollController _scrollController = ScrollController();
  final ScreenshotController screenshotController = ScreenshotController();

  // Datos para las gráficas
  Map<String, Map<String, int>> respondieronPorCarrera = {}; 
  Map<String, Map<String, dynamic>> vulnerablesPorCarrera = {}; 
  Map<String, Map<String, int>> compatibilidadPorCarrera = {}; 

  List<GlobalKey> chartKeys = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  String normalizeCarrera(String c) {
    return c.toLowerCase().replaceAll(RegExp(r'[^a-z0-9áéíóúüñ]'), '');
  }

  Future<void> _cargarDatos() async {
    try {
      final usuariosSnap = await FirebaseFirestore.instance.collection('usuarios').get();
      final respuestasSnap = await FirebaseFirestore.instance.collection('respuestas').get();
      final carrerasSnap = await FirebaseFirestore.instance.collection('carreras').get();
      
      int totalCarreras = carrerasSnap.docs.isNotEmpty ? carrerasSnap.docs.length : 30;

      // Filtrar usuarios alumnos
      List<QueryDocumentSnapshot> alumnos = usuariosSnap.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return data['tipoUsuario'] != 'admin';
      }).toList();

      Map<String, List<QueryDocumentSnapshot>> respuestasPorUsuario = {};
      for (var doc in respuestasSnap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();
        respuestasPorUsuario.putIfAbsent(usuarioId, () => []).add(doc);
      }

      // Inicializar mapas
      Map<String, int> totalAlumnosPorCarrera = {};
      Map<String, int> respondieronPorCarreraCount = {};
      Map<String, int> vulnerablesCount = {};
      Map<String, Map<String, int>> compatibilidad = {};

      for (var alumnoDoc in alumnos) {
        final data = alumnoDoc.data() as Map<String, dynamic>;
        String grupoUsuario = (data['grupo']?.toString() ?? 'Sin grupo').trim();
        if (grupoUsuario.isEmpty || grupoUsuario.toLowerCase() == 'no especificado') {
          grupoUsuario = 'Institucional';
        }

        totalAlumnosPorCarrera[grupoUsuario] = (totalAlumnosPorCarrera[grupoUsuario] ?? 0) + 1;
        compatibilidad.putIfAbsent(grupoUsuario, () => {'Acorde': 0, 'Compatible': 0, 'No acorde': 0, 'Incompatible': 0});

        final respuestasUsuario = respuestasPorUsuario[alumnoDoc.id] ?? [];

        if (respuestasUsuario.isNotEmpty) {
          respondieronPorCarreraCount[grupoUsuario] = (respondieronPorCarreraCount[grupoUsuario] ?? 0) + 1;

          // Procesar afinidad para encontrar compatibilidad y vulnerabilidad
          // Usar la última respuesta válida
          respuestasUsuario.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;
            final fechaA = dataA['fecha'] as Timestamp?;
            final fechaB = dataB['fecha'] as Timestamp?;
            if (fechaA == null || fechaB == null) return 0;
            return fechaB.compareTo(fechaA);
          });

          final ultimaRespuesta = respuestasUsuario.first.data() as Map<String, dynamic>;
          final puntajesPorCarrera = ultimaRespuesta['puntajesPorCarrera'] as Map<String, dynamic>?;

          Map<String, double> acumulador = {};
          if (puntajesPorCarrera != null) {
            puntajesPorCarrera.forEach((originalCarrera, puntaje) {
              String carrera = originalCarrera.replaceAll('Mecatrónica- Área', 'Mecatrónica, Área');
              final valorDouble = (puntaje is num) ? puntaje.toDouble() : 0.0;
              acumulador[carrera] = (acumulador[carrera] ?? 0.0) + valorDouble;
            });
          }

          final topAfinidades = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
          
          int posicionCarrera = 999;
          String grupoNormalizado = normalizeCarrera(grupoUsuario);
          for (int i = 0; i < topAfinidades.length; i++) {
            if (normalizeCarrera(topAfinidades[i].key) == grupoNormalizado) {
              posicionCarrera = i + 1;
              break;
            }
          }

          if (posicionCarrera == 999) posicionCarrera = totalCarreras;

          // Calcular vulnerabilidad (Alto Riesgo)
          bool esVulnerable = false;
          if (posicionCarrera > 10) {
            esVulnerable = true;
          }

          if (esVulnerable) {
            vulnerablesCount[grupoUsuario] = (vulnerablesCount[grupoUsuario] ?? 0) + 1;
          }

          // Calcular compatibilidad
          if (posicionCarrera == 1) {
            compatibilidad[grupoUsuario]!['Acorde'] = compatibilidad[grupoUsuario]!['Acorde']! + 1;
          } else if (posicionCarrera <= 3) {
            compatibilidad[grupoUsuario]!['Compatible'] = compatibilidad[grupoUsuario]!['Compatible']! + 1;
          } else if (posicionCarrera <= 10) {
            compatibilidad[grupoUsuario]!['No acorde'] = compatibilidad[grupoUsuario]!['No acorde']! + 1;
          } else {
            compatibilidad[grupoUsuario]!['Incompatible'] = compatibilidad[grupoUsuario]!['Incompatible']! + 1;
          }
        }
      }

      // Preparar datos finales
      totalAlumnosPorCarrera.forEach((carrera, total) {
        int respondieron = respondieronPorCarreraCount[carrera] ?? 0;
        int noRespondieron = total - respondieron;
        respondieronPorCarrera[carrera] = {
          'respondieron': respondieron,
          'no_respondieron': noRespondieron,
        };

        int vulnerables = vulnerablesCount[carrera] ?? 0;
        double porcentaje = total > 0 ? (vulnerables / total) * 100 : 0.0;
        vulnerablesPorCarrera[carrera] = {
          'total': total,
          'vulnerables': vulnerables,
          'porcentaje': porcentaje,
        };
      });

      compatibilidadPorCarrera = compatibilidad;

      // Crear keys para capturar las gráficas
      int numCharts = 2 + compatibilidadPorCarrera.length; 
      chartKeys = List.generate(numCharts, (_) => GlobalKey());

      setState(() {
        isLoading = false;
      });

    } catch (e) {
      print("Error cargando datos de estadísticas: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }



  Future<void> _exportarPDF() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generando archivo PDF, por favor espere...')),
      );

      final pdf = pw.Document();
      
      // Portada
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text(
                    'Resultados del cuestionario de',
                    style: pw.TextStyle(fontSize: 36, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#27096E')),
                  ),
                  pw.Text(
                    'Intereses Profesionales',
                    style: pw.TextStyle(fontSize: 36, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#27096E')),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    '${DateTime.now().year}',
                    style: pw.TextStyle(fontSize: 24, color: PdfColor.fromHex('#00B050')),
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Capturar cada gráfica y añadirla como página
      List<String> logs = [];
      bool huboErrores = false;

      // Construir las vistas que queremos capturar en la memoria (no dependen de la UI)
      List<Widget> graficasParaPdf = [];
      if (respondieronPorCarrera.isNotEmpty) {
        graficasParaPdf.add(_buildBarChartRespondieron(GlobalKey()));
      }
      if (vulnerablesPorCarrera.isNotEmpty) {
        graficasParaPdf.add(_buildBarChartVulnerables(GlobalKey()));
      }
      
      List<String> carreras = compatibilidadPorCarrera.keys.toList()..sort();
      for (String c in carreras) {
        graficasParaPdf.add(_buildPieChartFamilia(GlobalKey(), c, compatibilidadPorCarrera[c]!));
      }

      for (int i = 0; i < graficasParaPdf.length; i++) {
        try {
          // Usar screenshot package para renderizar off-screen con todo el contexto
          Uint8List imageBytes = await screenshotController.captureFromWidget(
            MediaQuery(
              data: const MediaQueryData(size: Size(1000, 600)),
              child: Theme(
                data: ThemeData.light(),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Material(
                    color: Colors.white,
                    child: Container(
                      width: 1000,
                      height: 600,
                      color: Colors.white,
                      child: graficasParaPdf[i],
                    ),
                  ),
                ),
              ),
            ),
            delay: const Duration(milliseconds: 100),
          );

          final pdfImage = pw.MemoryImage(imageBytes);
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4.landscape,
              build: (pw.Context context) {
                return pw.Center(
                  child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
                );
              },
            ),
          );
          logs.add("Gráfica \$i: Capturada correctamente.");
        } catch (e) {
          logs.add("Gráfica \$i: Error interno al capturar - \$e");
          huboErrores = true;
        }
      }

      if (huboErrores) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Aviso de Exportación"),
            content: SingleChildScrollView(child: Text(logs.join("\\n"))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))
            ],
          ),
        );
      }

      final bytes = await pdf.save();

      if (Platform.isWindows) {
        final dir = Directory("${Platform.environment['USERPROFILE']}\\Documents\\");
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        
        String baseName = "Reporte_Intereses_Profesionales";
        String extension = ".pdf";
        String filePath = p.join(dir.path, "$baseName$extension");
        int counter = 1;

        while (await File(filePath).exists()) {
          filePath = p.join(dir.path, "$baseName($counter)$extension");
          counter++;
        }

        File file = File(filePath);
        if (!(await file.exists())) {
          await file.create(recursive: true);
        }
        await file.writeAsBytes(bytes);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF guardado en: $filePath')),
        );
      } else if (Platform.isAndroid) {
        final tempDir = await getTemporaryDirectory();
        String baseName = "Reporte_Intereses_Profesionales";
        String extension = ".pdf";
        String filePath = "${tempDir.path}/$baseName$extension";
        int counter = 1;

        while (await File(filePath).exists()) {
          filePath = "${tempDir.path}/$baseName($counter)$extension";
          counter++;
        }

        File file = File(filePath);
        if (!(await file.exists())) {
          await file.create(recursive: true);
        }
        await file.writeAsBytes(bytes);

        await Share.shareXFiles([XFile(filePath)], text: 'Reporte de Intereses Profesionales');
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al exportar PDF: $e')),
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
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Gráficas y Estadísticas',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            onPressed: _exportarPDF,
            tooltip: 'Exportar a PDF',
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartRespondieron(GlobalKey key) {
    List<String> carreras = respondieronPorCarrera.keys.toList()..sort();
    List<BarChartGroupData> barGroups = [];
    double maxY = 0;

    // Calcular el maxY correcto primero
    for (int i = 0; i < carreras.length; i++) {
      String c = carreras[i];
      double resp = (respondieronPorCarrera[c]!['respondieron'] ?? 0).toDouble();
      double noResp = (respondieronPorCarrera[c]!['no_respondieron'] ?? 0).toDouble();
      if (resp + noResp > maxY) maxY = resp + noResp;
    }
    if (maxY == 0) maxY = 1;

    // Crear las barras
    for (int i = 0; i < carreras.length; i++) {
      String c = carreras[i];
      double resp = (respondieronPorCarrera[c]!['respondieron'] ?? 0).toDouble();
      double noResp = (respondieronPorCarrera[c]!['no_respondieron'] ?? 0).toDouble();
      
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: resp + noResp,
              color: const Color(0xFFED7D31), 
              width: 40,
              borderRadius: BorderRadius.zero,
              rodStackItems: [
                BarChartRodStackItem(0, resp, const Color(0xFF4472C4)), 
                BarChartRodStackItem(resp, resp + noResp, const Color(0xFFED7D31)),
              ],
            ),
          ],
          showingTooltipIndicators: [0],
        ),
      );
    }

    return RepaintBoundary(
      key: key,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Cantidad de aspirantes que respondieron al cuestionario',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF27096E)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Expanded(
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY + (maxY * 0.2),
                  barTouchData: BarTouchData(
                    enabled: false,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBgColor: Colors.transparent,
                      tooltipPadding: EdgeInsets.zero,
                      tooltipMargin: 8,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.round()}',
                          const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= carreras.length) return const SizedBox();
                          String title = carreras[value.toInt()];
                          if (title.length > 10) title = title.substring(0, 10);
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(title, style: const TextStyle(fontSize: 10)),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
                swapAnimationDuration: Duration.zero,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 16, height: 16, color: const Color(0xFF4472C4)),
                const SizedBox(width: 8),
                const Text('Respondieron'),
                const SizedBox(width: 24),
                Container(width: 16, height: 16, color: const Color(0xFFED7D31)),
                const SizedBox(width: 8),
                const Text('No respondieron'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartVulnerables(GlobalKey key) {
    List<String> carreras = vulnerablesPorCarrera.keys.toList()..sort();
    List<BarChartGroupData> barGroups = [];
    double maxBarY = 0;

    for (int i = 0; i < carreras.length; i++) {
      String c = carreras[i];
      double vuln = (vulnerablesPorCarrera[c]!['vulnerables'] ?? 0).toDouble();
      if (vuln > maxBarY) maxBarY = vuln;
    }
    if (maxBarY == 0) maxBarY = 1;

    for (int i = 0; i < carreras.length; i++) {
      String c = carreras[i];
      double vuln = (vulnerablesPorCarrera[c]!['vulnerables'] ?? 0).toDouble();
      
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: vuln,
              color: const Color(0xFF273C75),
              width: 30,
              borderRadius: BorderRadius.zero,
            ),
          ],
          showingTooltipIndicators: [0],
        ),
      );
    }

    return RepaintBoundary(
      key: key,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Cantidad de aspirantes vulnerables por PE',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF27096E)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Expanded(
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxBarY + (maxBarY * 0.2),
                  barTouchData: BarTouchData(
                    enabled: false,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBgColor: Colors.transparent,
                      tooltipPadding: EdgeInsets.zero,
                      tooltipMargin: 8,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.round()}',
                          const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= carreras.length) return const SizedBox();
                          String title = carreras[value.toInt()];
                          if (title.length > 10) title = title.substring(0, 10);
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(title, style: const TextStyle(fontSize: 10)),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
                swapAnimationDuration: Duration.zero,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 16, height: 16, color: const Color(0xFF273C75)),
                const SizedBox(width: 8),
                const Text('Total de aspirantes vulnerables'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChartFamilia(GlobalKey key, String carrera, Map<String, int> datos) {
    int total = datos.values.fold(0, (sum, val) => sum + val);
    
    List<PieChartSectionData> sections = [];
    final colors = {
      'Acorde': const Color(0xFF4472C4), // Azul
      'Compatible': const Color(0xFFED7D31), // Naranja
      'No acorde': const Color(0xFFA5A5A5), // Gris
      'Incompatible': const Color(0xFFFFC000), // Amarillo
    };

    datos.forEach((key, value) {
      if (value > 0) {
        sections.add(
          PieChartSectionData(
            color: colors[key]!,
            value: value.toDouble(),
            title: '$value',
            radius: 100,
            titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        );
      }
    });

    return RepaintBoundary(
      key: key,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'Resultados por familia de carrera: $carrera',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF27096E)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(carrera, style: const TextStyle(fontSize: 18, color: Colors.black54)),
            const SizedBox(height: 40),
            Expanded(
              child: sections.isEmpty
                  ? const Center(child: Text('No hay datos suficientes para esta carrera'))
                  : PieChart(
                      PieChartData(
                        sections: sections,
                        centerSpaceRadius: 0,
                        sectionsSpace: 2,
                      ),
                      swapAnimationDuration: Duration.zero,
                    ),
            ),
            const SizedBox(height: 30),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildLegendItem(colors['Acorde']!, 'Acorde'),
                _buildLegendItem(colors['Compatible']!, 'Compatible'),
                _buildLegendItem(colors['No acorde']!, 'No acorde'),
                _buildLegendItem(colors['Incompatible']!, 'Incompatible'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, color: color),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F7FC),
        body: Column(
          children: [
            _buildTopHeader(context),
            const Expanded(child: Center(child: CircularProgressIndicator())),
          ],
        ),
      );
    }

    List<Widget> chartWidgets = [];
    
    // Gráfica 1: Respondieron
    if (chartKeys.isNotEmpty) {
      chartWidgets.add(
        Container(
          height: 500,
          margin: const EdgeInsets.only(bottom: 30),
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))]),
          child: _buildBarChartRespondieron(chartKeys[0]),
        ),
      );
    }

    // Gráfica 2: Vulnerables
    if (chartKeys.length > 1) {
      chartWidgets.add(
        Container(
          height: 500,
          margin: const EdgeInsets.only(bottom: 30),
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))]),
          child: _buildBarChartVulnerables(chartKeys[1]),
        ),
      );
    }

    // Gráficas de Pastel (Compatibilidad)
    List<String> carreras = compatibilidadPorCarrera.keys.toList()..sort();
    for (int i = 0; i < carreras.length; i++) {
      if (i + 2 < chartKeys.length) {
        chartWidgets.add(
          Container(
            height: 500,
            margin: const EdgeInsets.only(bottom: 30),
            decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))]),
            child: _buildPieChartFamilia(chartKeys[i + 2], carreras[i], compatibilidadPorCarrera[carreras[i]]!),
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Column(
        children: [
          _buildTopHeader(context),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: chartWidgets,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

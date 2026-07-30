import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


class ResultadosPage extends StatefulWidget {
  const ResultadosPage({super.key});

  @override
  State<ResultadosPage> createState() => _ResultadosPageState();
}

class _ResultadosPageState extends State<ResultadosPage> {
  final user = FirebaseAuth.instance.currentUser;
  Map<String, double> _puntajesPorCategoria = {};
  String? _mejorCategoria;
  bool _cargando = true;
  Map<String, List<Map<String, dynamic>>> _respuestasPorCategoria = {};
  Map<String, bool> _expandirCategorias = {};
  String _carreraElegida = '';
  int _rango = 3;
  String _mensajeRetroalimentacion = '';

  final List<Color> _coloresEscala = [
    Colors.green,
    Colors.lightGreen,
    Colors.yellow,
    Colors.orangeAccent,
    Colors.orange,
  ];

  @override
  void initState() {
    super.initState();
    _cargarResultados();
  }

  Future<void> _cargarResultados() async {
    if (user == null) return;

    final docUsuario = await FirebaseFirestore.instance.collection('usuarios').doc(user!.uid).get();
    String carreraElegida = '';
    if (docUsuario.exists) {
      carreraElegida = docUsuario.data()?['grupo'] ?? '';
    }

    final respuestasSnap = await FirebaseFirestore.instance
        .collection('respuestas')
        .where('usuarioId', isEqualTo: user!.uid)
        .get();

    if (respuestasSnap.docs.isEmpty) {
      setState(() {
        _carreraElegida = carreraElegida;
        _cargando = false;
      });
      return;
    }

    Map<String, double> acumulador = {};
    Map<String, List<Map<String, dynamic>>> respuestasPorCat = {};

    for (var doc in respuestasSnap.docs) {
      final data = doc.data();
      final rawPuntajes = data['puntajesPorCarrera'];

      if (rawPuntajes != null && rawPuntajes is Map) {
        final puntajes = Map<String, dynamic>.from(rawPuntajes);

        puntajes.forEach((originalCarrera, puntaje) {
          String carrera = originalCarrera.replaceAll('Mecatrónica- Área', 'Mecatrónica, Área');
          final double valor = (puntaje as num?)?.toDouble() ?? 0.0;
          if (valor <= 0) return;
          acumulador[carrera] = (acumulador[carrera] ?? 0) + valor;
        });

        for (String originalCarrera in puntajes.keys) {
          String carrera = originalCarrera.replaceAll('Mecatrónica- Área', 'Mecatrónica, Área');
          final respuestasCrudas = data[originalCarrera];
          if (respuestasCrudas != null && respuestasCrudas is List) {
            final respuestas = List<Map<String, dynamic>>.from(respuestasCrudas);
            respuestasPorCat[carrera] = respuestasPorCat[carrera] ?? [];
            respuestasPorCat[carrera]!.addAll(respuestas);
          }
        }
      }
    }

    if (acumulador.isNotEmpty) {
      final mejor = acumulador.entries.reduce((a, b) => a.value >= b.value ? a : b);
      _mejorCategoria = mejor.key;
    }

    // Calcular Rango
    final listaOrdenada = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    String normalizeCarrera(String c) {
      return c.toLowerCase().replaceAll(RegExp(r'[^a-z0-9áéíóúüñ]'), '');
    }

    int posicionCarrera = 999;
    String carreraElegidaNormalizada = normalizeCarrera(carreraElegida);
    for (int i = 0; i < listaOrdenada.length; i++) {
      if (normalizeCarrera(listaOrdenada[i].key) == carreraElegidaNormalizada) {
        posicionCarrera = i + 1;
        break;
      }
    }

    String mensajeCalc = "Los resultados están siendo procesados por el administrador.\n\nEn breve, recibirás retroalimentación personalizada.";
    
    try {
      final carrerasSnap = await FirebaseFirestore.instance.collection('carreras').get();
      int totalCarreras = carrerasSnap.docs.isNotEmpty ? carrerasSnap.docs.length : listaOrdenada.length;
      if (totalCarreras == 0) totalCarreras = 1;

      final doc = await FirebaseFirestore.instance.collection('configuracion').doc('estratos_config').get();
      if (doc.exists && doc.data() != null && doc.data()!['estratos'] != null) {
        List<dynamic> estratos = doc.data()!['estratos'];
        
        if (posicionCarrera == 999) {
          posicionCarrera = totalCarreras;
        }

        if (estratos.isNotEmpty) {
          estratos.sort((a, b) => (a['limitePorcentaje'] as num).compareTo(b['limitePorcentaje'] as num));
          mensajeCalc = "Tu carrera no figuró entre los primeros resultados. En breve, el asesor se comunicará contigo para brindarte retroalimentación.";
          
          for (var e in estratos) {
            double limite = (e['limitePorcentaje'] as num).toDouble();
            int posMax = ((limite / 100) * totalCarreras).ceil();
            if (posicionCarrera <= posMax) {
              mensajeCalc = e['mensaje'] ?? mensajeCalc;
              break;
            }
          }
        }
      }
    } catch (e) {
      print('Error al cargar estratos (posible PERMISSION_DENIED o falla de conexión): $e');
      // Si falla, se queda el mensajeCalc inicial amigable.
    }

    setState(() {
      _puntajesPorCategoria = acumulador;
      _respuestasPorCategoria = respuestasPorCat;
      _carreraElegida = carreraElegida;
      _mensajeRetroalimentacion = mensajeCalc;
      _cargando = false;
    });
  }



  Widget _buildEncabezadoCurvo() {
    return Builder(
      builder: (context) {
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
                child: Center(
                  child: Text(
                    'Mis Resultados',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Column(
        children: [
          _buildEncabezadoCurvo(),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _puntajesPorCategoria.isEmpty
                    ? const Center(child: Text('Aún no has respondido ninguna encuesta'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_carreraElegida.isNotEmpty) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(25),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 15,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_carreraElegida.isNotEmpty) ...[
                                      Row(
                                        children: [
                                          const Icon(Icons.school, color: Color(0xFF27096E)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Carrera Aspirada: $_carreraElegida',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF27096E),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    const Text(
                                      'Retroalimentación',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF4BA0F0),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _mensajeRetroalimentacion,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        height: 1.5,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 30),
                            ],
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vocacional2/pages/student/resultados_page.dart';

class EncuestaPage extends StatefulWidget {
  final String encuestaId;
  final String uidUsuario;
  final Map<String, dynamic> encuestaData;

  const EncuestaPage({
    super.key,
    required this.encuestaId,
    required this.uidUsuario,
    required this.encuestaData,
  });

  @override
  State<EncuestaPage> createState() => _EncuestaPageState();
}

class _EncuestaPageState extends State<EncuestaPage> {
  static const Color primaryColor = Color.fromARGB(255, 39, 9, 110);

  final Map<int, int> _respuestasSeleccionadas = {};
  final Set<int> _preguntasSinResponder = {};
  final Map<String, List<Map<String, dynamic>>> _respuestasPorCarrera = {};
  final Map<String, double> _puntajesPorCarrera = {};

  late List<Map<String, dynamic>> _preguntas;
  bool encuestaFinalizada = false;
  bool mostrarIntroduccion = true;
  bool _guardando = false;

  int _paginaActual = 0;
  final int _preguntasPorPagina = 5;
  final ScrollController _scrollController = ScrollController();
  
  DateTime? _tiempoInicio;

  @override
  void initState() {
    super.initState();
    _preguntas =
        List<Map<String, dynamic>>.from(widget.encuestaData['preguntas']);
    _preguntas.shuffle();
  }

  void _guardarRespuestas() async {
    if (_guardando) return;
    setState(() {
      _guardando = true;
    });

    _respuestasPorCarrera.clear();
    _puntajesPorCarrera.clear();

    for (var entry in _respuestasSeleccionadas.entries) {
      final pregunta = _preguntas[entry.key];
      final categoria = pregunta['categoria'] ?? 'General';
      final respuestaIndex = entry.value;

      final respuesta = {
        'pregunta': pregunta['pregunta'],
        'respuesta': pregunta['respuestas'][respuestaIndex]['texto'],
        'valor': double.tryParse(
                pregunta['respuestas'][respuestaIndex]['valor'].toString()) ??
            0.0,
      };

      _respuestasPorCarrera.putIfAbsent(categoria, () => []).add(respuesta);

      double peso = double.tryParse(pregunta['valor'].toString()) ?? 1.0;
      double valorRespuesta = respuesta['valor'];
      _puntajesPorCarrera[categoria] =
          (_puntajesPorCarrera[categoria] ?? 0) + (peso * valorRespuesta);
    }

    int tiempoTomado = 0;
    if (_tiempoInicio != null) {
      tiempoTomado = DateTime.now().difference(_tiempoInicio!).inSeconds;
    }

    await FirebaseFirestore.instance.collection('respuestas').add({
      'usuarioId': widget.uidUsuario,
      'encuestaId': widget.encuestaId,
      'fecha': Timestamp.now(),
      'tiempoSegundos': tiempoTomado,
      'puntajesPorCarrera': _puntajesPorCarrera,
      ..._respuestasPorCarrera,
    });

    if (mounted) {
      setState(() {
        encuestaFinalizada = true;
        _guardando = false;
      });
    }
  }

  void _validarBloqueYAvanzar() {
    final inicio = _paginaActual * _preguntasPorPagina;
    final fin =
        ((_paginaActual + 1) * _preguntasPorPagina).clamp(0, _preguntas.length);

    final sinContestar = <int>[];
    for (int i = inicio; i < fin; i++) {
      if (!_respuestasSeleccionadas.containsKey(i)) {
        sinContestar.add(i);
      }
    }

    if (sinContestar.isNotEmpty) {
      setState(() {
        _preguntasSinResponder.clear();
        _preguntasSinResponder.addAll(sinContestar);
      });

      final firstIndex = sinContestar.first - inicio;
      _scrollController.animateTo(
        firstIndex * 160.0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Contesta todas las preguntas antes de avanzar')),
      );

      return;
    }

    if ((_paginaActual + 1) * _preguntasPorPagina >= _preguntas.length) {
      _guardarRespuestas();
    } else {
      setState(() {
        _paginaActual++;
        _preguntasSinResponder.clear();
        _scrollController.jumpTo(0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => mostrarIntroduccion,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FC),
        body: Column(
          children: [
            _buildCustomAppBar(),
            Expanded(
              child: encuestaFinalizada
                  ? _buildGraciasPantalla()
                  : (mostrarIntroduccion ? _buildIntro() : _buildEncuesta()),
            ),
          ],
        ),
        bottomNavigationBar: (!encuestaFinalizada && !mostrarIntroduccion)
            ? Builder(
                builder: (context) {
                  final bottomPad = MediaQuery.of(context).padding.bottom < 20 ? 30.0 : MediaQuery.of(context).padding.bottom + 10;
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
                    child: SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _validarBloqueYAvanzar,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                        child: Text(
                          (_paginaActual + 1) * _preguntasPorPagina >=
                                  _preguntas.length
                              ? 'Enviar Encuesta'
                              : 'Siguiente',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  );
                }
              )
            : null,
      ),
    );
  }

  Widget _buildIntro() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_turned_in, size: 80, color: Color(0xFF27096E)),
              const SizedBox(height: 20),
              const Text(
                'Te invitamos a responder este cuestionario de intereses y aptitudes profesionales, diseñado para ayudarte a identificar las áreas que más se alinean con tus habilidades y aspiraciones.\n\nResponder de manera honesta y reflexiva te permitirá obtener resultados más precisos, brindándote una mejor orientación en tu desarrollo académico y profesional.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.black87, height: 1.5),
              ),
              const SizedBox(height: 40),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4BA0F0).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      mostrarIntroduccion = false;
                      _tiempoInicio = DateTime.now();
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text(
                    'Comenzar',
                    style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGraciasPantalla() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline, color: Color(0xFF4BA0F0), size: 100),
              const SizedBox(height: 20),
              const Text(
                '¡Felicidades!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, color: Color(0xFF27096E), fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Has completado la encuesta exitosamente.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.black87),
              ),
              const SizedBox(height: 40),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4BA0F0).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const ResultadosPage()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text(
                    'Ver Resultados',
                    style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEncuesta() {
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: _buildPreguntasBloque(),
    );
  }

  Widget _buildCustomAppBar() {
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
              colors: [
                Color(0xFF4BA0F0),
                Color(0xFF27096E),
              ],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              mostrarIntroduccion
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    )
                  : const SizedBox(width: 8),
              if (mostrarIntroduccion) const SizedBox(width: 10),
              const Text(
                'Encuesta',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildPreguntasBloque() {
    final inicio = _paginaActual * _preguntasPorPagina;
    final fin = ((_paginaActual + 1) * _preguntasPorPagina).clamp(0, _preguntas.length);

    return List.generate(fin - inicio, (index) {
      final realIndex = inicio + index;
      final pregunta = _preguntas[realIndex];
      final respuestas = List<Map<String, dynamic>>.from(pregunta['respuestas']);
      final estaVacia = _preguntasSinResponder.contains(realIndex);

      return Container(
        margin: const EdgeInsets.only(bottom: 20, left: 4, right: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: estaVacia ? Colors.redAccent.withOpacity(0.6) : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${realIndex + 1}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF27096E), fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      pregunta['pregunta'],
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: estaVacia ? Colors.redAccent : const Color(0xFF27096E),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...respuestas.asMap().entries.map((entry) {
                final i = entry.key;
                final respuesta = entry.value;
                final bool isSelected = _respuestasSeleccionadas[realIndex] == i;
                
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _respuestasSeleccionadas[realIndex] = i;
                      _preguntasSinResponder.remove(realIndex);
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF4BA0F0).withOpacity(0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF4BA0F0) : Colors.grey.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          color: isSelected ? const Color(0xFF4BA0F0) : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            respuesta['texto'],
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? const Color(0xFF27096E) : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    });
  }
}

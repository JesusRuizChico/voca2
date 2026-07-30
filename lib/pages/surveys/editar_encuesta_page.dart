import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditarEncuestaPage extends StatefulWidget {
  final String encuestaId;

  const EditarEncuestaPage({required this.encuestaId, super.key});

  @override
  State<EditarEncuestaPage> createState() => _EditarEncuestaPageState();
}

class _EditarEncuestaPageState extends State<EditarEncuestaPage> {
  final _tituloController = TextEditingController();
  List<Map<String, dynamic>> preguntas = [];


  @override
  void initState() {
    super.initState();
    _cargarEncuesta();
  }

  Future<void> _cargarEncuesta() async {
    final doc = await FirebaseFirestore.instance.collection('encuestas').doc(widget.encuestaId).get();
    if (doc.exists) {
      final data = doc.data()!;
      _tituloController.text = data['titulo'] ?? '';
      preguntas = List<Map<String, dynamic>>.from(data['preguntas'] ?? []);
      setState(() {});
    }
  }

  void _guardarEncuesta() async {
    await FirebaseFirestore.instance.collection('encuestas').doc(widget.encuestaId).update({
      'titulo': _tituloController.text,
      'preguntas': preguntas,
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Encuesta actualizada')),
    );
  }

  void _agregarPregunta() {
    setState(() {
      preguntas.add({
        'pregunta': '',
        'valor': '', 
        'respuestas': [
          {'texto': '', 'valor': ''}, 
        ],
      });
    });
  }

  void _agregarRespuesta(int preguntaIndex) {
    setState(() {
      preguntas[preguntaIndex]['respuestas'].add({
        'texto': '',
        'valor': '', 
      });
    });
  }

  void _borrarPregunta(int preguntaIndex) {
    setState(() {
      preguntas.removeAt(preguntaIndex);
    });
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
              'Editar Encuesta',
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
          Expanded(
            child: preguntas.isEmpty && _tituloController.text.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _tituloController,
                    decoration: InputDecoration(
                      labelText: 'Título de la encuesta',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...preguntas.asMap().entries.map((entry) {
                    int index = entry.key;
                    var pregunta = entry.value;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              initialValue: pregunta['pregunta'],
                              onChanged: (val) => pregunta['pregunta'] = val,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                              decoration: InputDecoration(
                                labelText: 'Pregunta ${index + 1}',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Text('Valor: ', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold)),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 60,
                                  child: TextFormField(
                                    initialValue: pregunta['valor']?.toString() ?? '',
                                    keyboardType: TextInputType.number,
                                    onChanged: (val) {
                                      setState(() {
                                        pregunta['valor'] = val;
                                      });
                                    },
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: pregunta['respuestas'].length,
                              itemBuilder: (context, i) {
                                final respuesta = pregunta['respuestas'][i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          initialValue: respuesta['texto'],
                                          onChanged: (val) => respuesta['texto'] = val,
                                          decoration: InputDecoration(
                                            labelText: 'Respuesta ${i + 1}',
                                            filled: true,
                                            fillColor: Colors.white,
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(30),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        width: 60,
                                        child: TextFormField(
                                          initialValue: respuesta['valor']?.toString() ?? '',
                                          keyboardType: TextInputType.number,
                                          onChanged: (val) {
                                            setState(() {
                                              respuesta['valor'] = val;
                                            });
                                          },
                                          decoration: const InputDecoration(
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () {
                                          setState(() {
                                            pregunta['respuestas'].removeAt(i);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => _agregarRespuesta(index),
                                icon: const Icon(Icons.add, color: Color(0xFF4BA0F0)),
                                label: const Text('Agregar Respuesta', style: TextStyle(color: Color(0xFF4BA0F0))),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _borrarPregunta(index),
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                label: const Text(
                                  'Borrar pregunta',
                                  style: TextStyle(color: Colors.redAccent),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: _agregarPregunta,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar pregunta'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4BA0F0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        elevation: 5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: ElevatedButton(
                      onPressed: _guardarEncuesta,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF27096E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        elevation: 5,
                      ),
                      child: const Text(
                        'Guardar cambios',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

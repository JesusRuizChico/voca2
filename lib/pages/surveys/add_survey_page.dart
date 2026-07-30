import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddSurveyPage extends StatefulWidget {
  const AddSurveyPage({super.key});

  @override
  State<AddSurveyPage> createState() => _AddSurveyPageState();
}

class _AddSurveyPageState extends State<AddSurveyPage> {
  final TextEditingController _tituloController = TextEditingController();
  final List<Map<String, dynamic>> _preguntasInteres = [];
  final List<Map<String, dynamic>> _preguntasAptitud = [];

  void _agregarPregunta(List<Map<String, dynamic>> lista, String seccion) {
    setState(() {
      lista.add({
        'seccion': seccion,
        'pregunta': '',
        'valor': '', 
        'respuestas': <Map<String, dynamic>>[
          {'texto': '', 'valor': ''},
        ],
      });
    });
  }

  void _guardarEncuesta() async {
    final titulo = _tituloController.text.trim();
    if (titulo.isEmpty || (_preguntasInteres.isEmpty && _preguntasAptitud.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa el título y agrega al menos una pregunta')),
      );
      return;
    }

    final todas = [..._preguntasInteres, ..._preguntasAptitud].map((pregunta) {
      return {
        ...pregunta,
        'categoria': titulo,
      };
    }).toList();

    await FirebaseFirestore.instance.collection('encuestas').add({
      'titulo': titulo,
      'preguntas': todas,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Encuesta guardada con éxito')),
    );
    Navigator.pop(context);
  }

  Widget _buildPreguntas(String titulo, List<Map<String, dynamic>> lista) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF27096E)),
        ),
        const SizedBox(height: 10),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lista.length,
          itemBuilder: (context, index) {
            final pregunta = lista[index];
            return Container(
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
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: pregunta['pregunta'],
                      onChanged: (val) => pregunta['pregunta'] = val,
                      decoration: const InputDecoration(labelText: 'Pregunta'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text("Valor: ", style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold)),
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
                        return Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: respuesta['texto'],
                                onChanged: (val) => respuesta['texto'] = val,
                                decoration: const InputDecoration(labelText: 'Respuesta'),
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
                        );
                      },
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() {
                            pregunta['respuestas'].add({'texto': '', 'valor': ''});
                          });
                        },
                        icon: const Icon(Icons.add, color: Color(0xFF4BA0F0)),
                        label: const Text('Agregar Respuesta', style: TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => _agregarPregunta(lista, titulo.contains('Intereses') ? 'Intereses' : 'Aptitudes'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4BA0F0),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Agregar Pregunta'),
        ),
      ],
    );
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
              'Agregar Encuesta',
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
            child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _tituloController,
              decoration: InputDecoration(
                labelText: 'Nombre de la carrera',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildPreguntas('Intereses Profesionales', _preguntasInteres),
            const SizedBox(height: 30),
            _buildPreguntas('Aptitudes Profesionales', _preguntasAptitud),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton(
                onPressed: _guardarEncuesta,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF27096E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text('Guardar Encuesta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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

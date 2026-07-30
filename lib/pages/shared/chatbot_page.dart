/// CHATBOT INTELIGENTE E INTERCEPTOR DE ALUMNOS
/// ==============================================================
/// Este archivo contiene la lógica del Asistente Vocacional.
/// Si un administrador escribe el nombre de un alumno específico, el Chatbot lo intercepta
/// localmente, busca en Firebase sus resultados, y genera un mensaje con preguntas de 
/// entrevista basadas en su nivel de riesgo y la colisión de aptitudes.
/// Para consultas generales, hace peticiones HTTP al servidor FastAPI en Python.
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../../utils/datos_procesador.dart';

class ChatbotPage extends StatefulWidget {
  final bool isAdmin;
  const ChatbotPage({super.key, this.isAdmin = false});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  late List<Map<String, String>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = [
      {
        'emisor': 'bot',
        'texto': widget.isAdmin 
            ? '¡Hola! Soy tu asistente de administración de datos. ¿En qué puedo ayudarte a analizar los resultados de los estudiantes?' 
            : '¡Hola! Soy tu asistente vocacional. ¿Tienes alguna duda sobre las carreras universitarias o el proceso de admisión?'
      }
    ];
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text;
    setState(() {
      _messages.add({'emisor': 'user', 'texto': userMessage});
    });
    _controller.clear();

    if (widget.isAdmin) {
      final msgLower = userMessage.toLowerCase();
      
      setState(() {
        _messages.add({'emisor': 'bot', 'texto': 'Analizando tu base de datos localmente... 🔍'});
      });
        
        try {
          final respuestasSnap = await FirebaseFirestore.instance.collection('respuestas').get();
          final perfiles = await DatosProcesador.procesarDatosEncuestas(respuestasSnap.docs);
          
          // 1. Detección de Riesgo Alto General
          if (msgLower.contains('riesgo alto')) {
            final riesgoAlto = perfiles.where((p) => p['rango'] == 3).toList();
            
            String text = 'He calculado los puntajes y encontré ${riesgoAlto.length} estudiante(s) con **Riesgo Alto**:\n\n';
            for (var i = 0; i < riesgoAlto.length && i < 15; i++) {
               final p = riesgoAlto[i];
               text += '• ${p["nombre"]} (Aspiraba a: ${p["grupo"]})\n';
            }
            if (riesgoAlto.length > 15) {
               text += '\n...y ${riesgoAlto.length - 15} más en el sistema.';
            }
            
            setState(() {
              _messages.removeLast();
              _messages.add({'emisor': 'bot', 'texto': text});
            });
            return;
          }
          
          // 2. Detección de Alumnos Específicos por Nombre
          var matchAlumno = perfiles.where((p) {
            final parts = p['nombre'].toString().toLowerCase().split(' ');
            int matches = 0;
            for (var part in parts) {
               if (part.length > 3 && msgLower.contains(part)) matches++;
            }
            // Si mencionan al menos 2 palabras de su nombre o una muy larga, asumimos que hablan de él.
            return matches >= 1 || msgLower.contains(p['nombre'].toString().toLowerCase());
          }).toList();

          if (matchAlumno.isNotEmpty) {
            final p = matchAlumno.first;
            String text = 'He encontrado a **${p['nombre']}** en la base de datos.\n\n';
            
            bool isAlto = p['rango'] > 2;
            text += isAlto ? '🚨 He detectado que su **Riesgo es ALTO**.' : '✅ Su perfil cognitivo es Estable.';
            
            final top1 = (p['top3'] as List).isNotEmpty ? (p['top3'] as List).first.key : 'Desconocida';
            
            if (isAlto) {
               text += ' Esto se debe a una **fuerte incongruencia**: el alumno aspira a estudiar **${p["grupo"]}**, pero los algoritmos detectan que sus verdaderas fortalezas apuntan casi en su totalidad hacia **$top1**.\n\n';
               text += '💡 **Preguntas sugeridas para la entrevista:**\n';
               text += '1. He notado que te interesa ${p["grupo"]}. ¿Qué fue lo que te motivó a elegirla?\n';
               text += '2. Según tu perfil cognitivo, tienes habilidades muy altas para $top1. ¿Te has imaginado alguna vez trabajando en esa área?\n';
               text += '3. ¿Cómo te sentirías si tuvieras que estudiar las materias de ${p["grupo"]} todos los días?';
            } else {
               text += ' Su aspiración de estudiar **${p["grupo"]}** está perfectamente alineada con sus aptitudes reales matemáticas y verbales.\n\n';
               text += '💡 **Preguntas sugeridas para confirmar su interés:**\n';
               text += '1. ¡Felicidades por tus resultados! Tienes mucha afinidad con ${p["grupo"]}. ¿En qué universidad te gustaría estudiarla?\n';
               text += '2. ¿Cuáles crees que serán los mayores retos que enfrentarás en esa carrera?';
            }
            
            setState(() {
              _messages.removeLast();
              _messages.add({'emisor': 'bot', 'texto': text});
            });
            return;
          }
          
          // Si no cae en los comandos de BD, continua al servidor
          setState(() {
            _messages.removeLast();
          });
          
        } catch (e) {
          setState(() {
            _messages.removeLast();
            _messages.add({'emisor': 'bot', 'texto': 'Hubo un error al leer la base de datos local: $e'});
          });
          return;
        }
    }

    try {
      final endpoint = widget.isAdmin ? '/chat/asesor' : '/chat/alumno';
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'mensaje': userMessage,
          'contexto_alumno': widget.isAdmin ? '' : 'Soy un estudiante explorando mis opciones universitarias.'
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _messages.add({'emisor': 'bot', 'texto': data['respuesta']});
        });
      } else {
        setState(() {
          _messages.add({'emisor': 'bot', 'texto': 'Lo siento, hubo un error conectando con mi cerebro.'});
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({'emisor': 'bot', 'texto': 'El servidor de IA está desconectado en este momento.'});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      appBar: AppBar(
        title: const Text('Asistente Vocacional', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['emisor'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF4BA0F0) : Colors.white,
                      boxShadow: isUser ? [] : [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isUser ? 20 : 0),
                        bottomRight: Radius.circular(isUser ? 0 : 20),
                      ),
                    ),
                    child: Text(
                      message['texto']!,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  spreadRadius: 1,
                  blurRadius: 15,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Escribe tu duda aquí...',
                      hintStyle: const TextStyle(color: Colors.black38),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
                    ),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

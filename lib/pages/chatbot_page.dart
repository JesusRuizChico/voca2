import 'package:flutter/material.dart';

class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'emisor': 'bot',
      'texto':
          '¡Hola! Soy tu asistente vocacional. ¿Tienes alguna duda sobre las carreras universitarias o el proceso de admisión?'
    }
  ];

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text;
    setState(() {
      _messages.add({'emisor': 'user', 'texto': userMessage});
    });
    _controller.clear();

    // Simular tiempo de respuesta
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _messages.add({
          'emisor': 'bot',
          'texto': _generarRespuestaSimulada(userMessage),
        });
      });
    });
  }

  String _generarRespuestaSimulada(String mensaje) {
    mensaje = mensaje.toLowerCase();
    if (mensaje.contains('ingeniería') || mensaje.contains('software')) {
      return 'La carrera de Desarrollo de Software se enfoca en la programación, bases de datos y creación de sistemas tecnológicos. ¡Es una carrera con mucha demanda!';
    } else if (mensaje.contains('medicina') || mensaje.contains('salud')) {
      return 'El área de la salud requiere vocación de servicio, estudio constante y gran atención al detalle.';
    } else if (mensaje.contains('examen') || mensaje.contains('test')) {
      return 'El test vocacional que realizarás toma en cuenta tus intereses y aptitudes en distintas áreas, ayudándote a definir qué carreras son ideales para ti.';
    } else if (mensaje.contains('gracias')) {
      return '¡De nada! Estoy para ayudarte. ¡Mucho éxito en tu test vocacional!';
    } else {
      return 'Entiendo tu duda. Por el momento soy un asistente en entrenamiento, pero pronto tendré más información detallada sobre esta carrera. Te recomiendo iniciar el Test Vocacional para descubrir tus afinidades.';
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

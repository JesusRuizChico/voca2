import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_survey_page.dart';
import 'editar_encuesta_page.dart';
import 'usuarios_page.dart';
import 'encuestas_contestadas_page.dart';
import 'login_page.dart';
import 'carreras_page.dart';
import 'aviso_privacidad_page.dart';
import 'estratos_page.dart';
import 'estadisticas_page.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  static const Color primaryColor = Color.fromARGB(255, 39, 9, 110); 

  
  static const List<Color> cardColors = [
    Color.fromARGB(255, 39, 9, 110),
    Color.fromARGB(255, 75, 160, 240),
    Color.fromARGB(255, 114, 203, 255),
    Color.fromARGB(255, 173, 216, 255),
    Color.fromARGB(255, 200, 232, 255),
  ];

  PopupMenuItem<String> _buildMenuItem(String value, IconData icon, String text) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4BA0F0).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF4BA0F0), size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF27096E),
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top < 24 ? 45.0 : MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 30),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                tooltip: 'Cerrar sesión',
                onPressed: () => _mostrarConfirmacionCerrarSesion(context),
              ),
              const Expanded(
                child: Text(
                  'Panel Admin',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                offset: const Offset(0, 50),
                color: Colors.white,
                elevation: 10,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onSelected: (value) {
                  if (value == 'usuarios') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const UsuariosPage()));
                  } else if (value == 'carreras_disponibles') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CarrerasPage()));
                  } else if (value == 'encuestas_contestadas') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EncuestasContestadasPage()));
                  } else if (value == 'aviso_privacidad') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AvisoPrivacidadPage()));
                  } else if (value == 'estratos') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EstratosPage()));
                  } else if (value == 'estadisticas') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EstadisticasPage()));
                  }
                },
                itemBuilder: (context) => [
                  _buildMenuItem('usuarios', Icons.people_outline, 'Usuarios'),
                  _buildMenuItem('carreras_disponibles', Icons.school_outlined, 'Carreras Disponibles'),
                  _buildMenuItem('encuestas_contestadas', Icons.assignment_outlined, 'Encuestas contestadas'),
                  _buildMenuItem('estratos', Icons.layers_outlined, 'Configurar Estratos'),
                  const PopupMenuDivider(),
                  _buildMenuItem('estadisticas', Icons.bar_chart_rounded, 'Gráficas y Estadísticas'),
                  const PopupMenuDivider(),
                  _buildMenuItem('aviso_privacidad', Icons.privacy_tip_outlined, 'Aviso de Privacidad'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30), side: const BorderSide(color: Colors.white54)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Simulando modelo de IA... ¡Conocimiento actualizado en base al Excel!')),
                  );
                },
                icon: const Icon(Icons.psychology),
                label: const Text('Entrenar IA', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF27096E),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  elevation: 5,
                ),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AddSurveyPage()));
                },
                icon: const Icon(Icons.add),
                label: const Text('Agregar Encuesta', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _mostrarConfirmacionCerrarSesion(context);
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FC),
        body: Column(
          children: [
            _buildTopHeader(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Encuestas existentes',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF27096E),
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('encuestas').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final encuestas = snapshot.data!.docs;

                  if (encuestas.isEmpty) {
                    return const Center(child: Text('No hay encuestas disponibles', style: TextStyle(fontSize: 16, color: Colors.black54)));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: encuestas.length,
                    itemBuilder: (context, index) {
                      final encuesta = encuestas[index];
                      final titulo = encuesta['titulo'];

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
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          title: Text(
                            titulo,
                            style: const TextStyle(
                              color: Color(0xFF27096E),
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4BA0F0).withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.edit, color: Color(0xFF4BA0F0)),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditarEncuestaPage(encuestaId: encuesta.id),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance.collection('encuestas').doc(encuesta.id).delete();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarConfirmacionCerrarSesion(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout, color: Colors.redAccent, size: 48),
              ),
              const SizedBox(height: 20),
              const Text(
                '¿Estás seguro que quieres cerrar sesión?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF27096E)),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF27096E),
                      side: const BorderSide(color: Color(0xFF27096E)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('No', style: TextStyle(fontSize: 16)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await FirebaseAuth.instance.signOut();
                      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF27096E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 5,
                    ),
                    child: const Text('Sí', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
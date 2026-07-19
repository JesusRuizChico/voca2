import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CarrerasPage extends StatefulWidget {
  const CarrerasPage({super.key});

  @override
  State<CarrerasPage> createState() => _CarrerasPageState();
}

class _CarrerasPageState extends State<CarrerasPage> {
  static const Color primaryColor = Color(0xFF6A1B9A);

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
              'Carreras Existentes',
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
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Agregar carrera'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF27096E),
                  elevation: 5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => _mostrarDialogoGuardarCarrera(context),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('carreras')
                  .orderBy('nombre')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final carrerasDocs = snapshot.data!.docs;

                if (carrerasDocs.isEmpty) {
                  return const Center(child: Text('No hay carreras registradas.'));
                }

                // Agrupar por familia
                Map<String, List<QueryDocumentSnapshot>> carrerasPorFamilia = {};
                for (var doc in carrerasDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  String familia = data.containsKey('familia') && data['familia'].toString().trim().isNotEmpty
                      ? data['familia'].toString().trim()
                      : 'Sin Familia Asignada';
                  carrerasPorFamilia.putIfAbsent(familia, () => []).add(doc);
                }

                final familiasOrdenadas = carrerasPorFamilia.keys.toList()..sort((a, b) {
                  if (a == 'Sin Familia Asignada') return 1;
                  if (b == 'Sin Familia Asignada') return -1;
                  return a.compareTo(b);
                });

                return ListView.builder(
                  itemCount: familiasOrdenadas.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemBuilder: (context, index) {
                    String familia = familiasOrdenadas[index];
                    List<QueryDocumentSnapshot> carrerasEnFamilia = carrerasPorFamilia[familia]!;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 4,
                      shadowColor: Colors.black12,
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        initiallyExpanded: true,
                        backgroundColor: Colors.white,
                        collapsedBackgroundColor: Colors.white,
                        title: Row(
                          children: [
                            const Icon(Icons.category, color: Color(0xFF4BA0F0)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                familia,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF27096E)),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4BA0F0).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${carrerasEnFamilia.length}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4BA0F0)),
                              ),
                            ),
                          ],
                        ),
                        children: carrerasEnFamilia.map((carrera) {
                          final data = carrera.data() as Map<String, dynamic>;
                          final nombre = data['nombre'];
                          final fam = data.containsKey('familia') ? data['familia'] : '';

                          return Column(
                            children: [
                              const Divider(height: 1, color: Colors.black12),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                                title: Text(
                                  nombre,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Color(0xFF4BA0F0)),
                                      onPressed: () {
                                        _mostrarDialogoGuardarCarrera(context, idCarrera: carrera.id, nombreActual: nombre, familiaActual: fam);
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                                      onPressed: () {
                                        _mostrarDialogoBorrar(context, carrera.id, nombre);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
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

  void _mostrarDialogoGuardarCarrera(BuildContext context, {String? idCarrera, String? nombreActual, String? familiaActual}) {
    final TextEditingController nombreController = TextEditingController(text: nombreActual);
    final TextEditingController familiaController = TextEditingController(text: familiaActual);
    bool esEdicion = idCarrera != null;

    showDialog(
      context: context,
      builder: (context) {
        bool escribiendoNuevaFamilia = false;
        
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                esEdicion ? 'Editar carrera' : 'Agregar nueva carrera',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF27096E)),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: InputDecoration(
                        labelText: 'Nombre de la carrera',
                        filled: true,
                        fillColor: const Color(0xFFF4F7FC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: familiaController,
                      decoration: InputDecoration(
                        labelText: 'Familia (Ej. Ingeniería, Salud)',
                        hintText: 'Escribe el nombre de la familia',
                        filled: true,
                        fillColor: const Color(0xFFF4F7FC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Puedes agrupar carreras escribiendo exactamente el mismo nombre de Familia en ellas.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4BA0F0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: () async {
                    final nombre = nombreController.text.trim();
                    final familia = familiaController.text.trim();
                    
                    if (nombre.isNotEmpty) {
                      Map<String, dynamic> data = {'nombre': nombre};
                      if (familia.isNotEmpty) {
                        data['familia'] = familia;
                      } else {
                        data['familia'] = FieldValue.delete(); // Eliminar si está vacío
                      }

                      if (esEdicion) {
                        await FirebaseFirestore.instance.collection('carreras').doc(idCarrera).update(data);
                      } else {
                        await FirebaseFirestore.instance.collection('carreras').add(data);
                      }
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('El nombre de la carrera es obligatorio')),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _mostrarDialogoBorrar(BuildContext context, String idCarrera, String nombreCarrera) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirmar borrado', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text('¿Estás seguro que deseas borrar la carrera "$nombreCarrera"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('carreras').doc(idCarrera).delete();
              Navigator.pop(context);
            },
            child: const Text('Sí, borrar'),
          ),
        ],
      ),
    );
  }
}

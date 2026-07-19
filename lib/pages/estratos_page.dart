import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EstratosPage extends StatefulWidget {
  const EstratosPage({super.key});

  @override
  State<EstratosPage> createState() => _EstratosPageState();
}

class _EstratosPageState extends State<EstratosPage> {
  bool _isLoading = true;
  bool _isSaving = false;
  int _totalCarreras = 30; // Valor por defecto si falla la consulta
  List<Map<String, dynamic>> _estratos = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    try {
      // Obtener total de carreras
      final carrerasSnap = await FirebaseFirestore.instance.collection('carreras').get();
      if (carrerasSnap.docs.isNotEmpty) {
        _totalCarreras = carrerasSnap.docs.length;
      }

      // Obtener configuración de estratos
      final doc = await FirebaseFirestore.instance.collection('configuracion').doc('estratos_config').get();
      if (doc.exists && doc.data() != null && doc.data()!['estratos'] != null) {
        List<dynamic> lista = doc.data()!['estratos'];
        _estratos = lista.map((e) => {
          'limitePorcentaje': (e['limitePorcentaje'] as num).toDouble(),
          'mensaje': e['mensaje'].toString(),
        }).toList();
      } else {
        // Si no hay, creamos uno base que llegue al 100%
        _estratos = [
          {'limitePorcentaje': 100.0, 'mensaje': 'Tu carrera no figuró entre los primeros resultados...'}
        ];
      }
    } catch (e) {
      print('Error al cargar datos: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _guardarDatos() async {
    setState(() => _isSaving = true);
    try {
      // Asegurar que el último siempre sea 100%
      if (_estratos.isNotEmpty) {
        _estratos.last['limitePorcentaje'] = 100.0;
      }
      
      await FirebaseFirestore.instance.collection('configuracion').doc('estratos_config').set({
        'estratos': _estratos,
        'fechaActualizacion': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estratos guardados correctamente'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: revisa los permisos ($e)'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _agregarEstrato() {
    setState(() {
      if (_estratos.isEmpty) {
        _estratos.add({'limitePorcentaje': 100.0, 'mensaje': ''});
      } else {
        // Intercalar un nuevo límite a la mitad del rango anterior disponible
        double limiteAnterior = _estratos.length >= 2 ? _estratos[_estratos.length - 2]['limitePorcentaje'] : 0.0;
        double nuevoLimite = limiteAnterior + ((100.0 - limiteAnterior) / 2);
        
        _estratos.insert(_estratos.length - 1, {
          'limitePorcentaje': nuevoLimite,
          'mensaje': '',
        });
      }
    });
  }

  void _eliminarEstrato(int index) {
    if (_estratos.length == 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe existir al menos un estrato (el 100%).')),
      );
      return;
    }
    setState(() {
      _estratos.removeAt(index);
      if (_estratos.isNotEmpty) {
        _estratos.last['limitePorcentaje'] = 100.0;
      }
    });
  }

  String _calcularPosicionesTexto(int index) {
    int posMin;
    if (index == 0) {
      posMin = 1;
    } else {
      double prevMaxPorcentaje = _estratos[index - 1]['limitePorcentaje'];
      int prevPosMax = ((prevMaxPorcentaje / 100) * _totalCarreras).ceil();
      posMin = prevPosMax + 1;
    }

    double maxPorcentaje = _estratos[index]['limitePorcentaje'];
    int posMax = ((maxPorcentaje / 100) * _totalCarreras).ceil();
    if (posMax > _totalCarreras) posMax = _totalCarreras;
    if (posMin > _totalCarreras) posMin = _totalCarreras;
    
    if (posMin > posMax) {
      return "Estrato muy pequeño (sin lugares extra)";
    }
    if (posMin == posMax) {
      return "Equivale a quedar exactamente en la posición $posMin";
    }
    return "Equivale a quedar entre la posición $posMin y la $posMax";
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
              'Configurar Estratos',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48), // Spacer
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
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Color(0xFF4BA0F0), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Total de carreras en el sistema: $_totalCarreras\nMueve las barras para ajustar hasta qué porcentaje abarca cada mensaje.',
                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _estratos.length,
                itemBuilder: (context, index) {
                  final estrato = _estratos[index];
                  final isLast = index == _estratos.length - 1;
                  
                  double minVal = index == 0 ? 1.0 : _estratos[index - 1]['limitePorcentaje'];
                  double maxVal = isLast ? 100.0 : _estratos[index + 1]['limitePorcentaje'];
                  double currentVal = estrato['limitePorcentaje'].clamp(minVal, maxVal);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    elevation: 5,
                    shadowColor: Colors.black.withOpacity(0.1),
                    clipBehavior: Clip.antiAlias,
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        initiallyExpanded: estrato['isExpanded'] ?? (index == 0),
                        onExpansionChanged: (val) {
                          estrato['isExpanded'] = val;
                        },
                        title: Text(
                          'Estrato ${index + 1}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF27096E)),
                        ),
                        subtitle: Text(
                          _calcularPosicionesTexto(index),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4BA0F0)),
                        ),
                        childrenPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
                        children: [
                          if (isLast)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 15),
                              child: Text(
                                'Abarca hasta el 100%',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 16),
                              ),
                            )
                          else
                            Column(
                              children: [
                                Text(
                                  'Abarca hasta el ${currentVal.toInt()}%',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4BA0F0), fontSize: 16),
                                ),
                                Slider(
                                  value: currentVal,
                                  min: minVal,
                                  max: maxVal,
                                  activeColor: const Color(0xFF4BA0F0),
                                  inactiveColor: const Color(0xFF4BA0F0).withOpacity(0.2),
                                  onChanged: (val) {
                                    setState(() {
                                      _estratos[index]['limitePorcentaje'] = val;
                                    });
                                  },
                                ),
                              ],
                            ),
                          TextField(
                            controller: TextEditingController(text: estrato['mensaje'])
                              ..selection = TextSelection.collapsed(offset: estrato['mensaje'].length),
                            onChanged: (val) {
                              estrato['mensaje'] = val;
                            },
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: 'Mensaje para el alumno',
                              filled: true,
                              fillColor: const Color(0xFFF4F7FC),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _eliminarEstrato(index),
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              label: const Text('Eliminar', style: TextStyle(color: Colors.redAccent)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add, color: Color(0xFF27096E)),
                      label: const Text('Agregar Estrato', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF27096E), width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: _agregarEstrato,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: _isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save, color: Colors.white),
                      label: Text(_isSaving ? 'Guardando...' : 'Guardar Todos', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4BA0F0),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 5,
                      ),
                      onPressed: _isSaving ? null : _guardarDatos,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';

class RegisterPage extends StatefulWidget {
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final apellidoPaternoController = TextEditingController();
  final apellidoMaternoController = TextEditingController();
  final nombresController = TextEditingController();
  final emailController = TextEditingController();
  final telefonoController = TextEditingController();
  final passwordController = TextEditingController();
  final folioController = TextEditingController();

  String? carreraSeleccionada;
  List<String> carrerasDisponibles = [];

  bool tieneFolio = false;
  bool aceptaTerminos = false;
  bool emailError = false;
  bool telefonoError = false;
  bool passwordError = false;
  bool carreraError = false;

  bool _obscurePassword = true;
  bool _isLoadingCarreras = true;
  String? _errorCarreras;

  @override
  void initState() {
    super.initState();
    _cargarCarreras();
  }

  Future<void> _cargarCarreras() async {
    if (!mounted) return;
    setState(() {
      _isLoadingCarreras = true;
      _errorCarreras = null;
    });
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('carreras').get();
      final carreras = snapshot.docs
          .map((doc) => doc.data()['nombre'])
          .where((nombre) => nombre != null)
          .cast<String>()
          .toList();

      if (mounted) {
        setState(() {
          carrerasDisponibles = carreras;
          _isLoadingCarreras = false;
        });
      }
    } catch (e) {
      print('Error en Firestore nativo: $e. Intentando con REST API...');
      try {
        final response = await http.get(Uri.parse(
            'https://firestore.googleapis.com/v1/projects/vocacional2-66d2c/databases/(default)/documents/carreras'));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['documents'] != null) {
            final carrerasRest = (data['documents'] as List)
                .map<String>((doc) {
                  final fields = doc['fields'];
                  if (fields != null && fields['nombre'] != null) {
                    return fields['nombre']['stringValue'] ?? '';
                  }
                  return '';
                })
                .where((name) => name.isNotEmpty)
                .toList();

            if (mounted) {
              setState(() {
                carrerasDisponibles = carrerasRest;
                _isLoadingCarreras = false;
                _errorCarreras = null;
              });
            }
            return;
          }
        }
        throw Exception('Status code: ${response.statusCode}');
      } catch (restError) {
        print('Error en REST API: $restError');
        if (mounted) {
          setState(() {
            _errorCarreras = 'Error de conexión. Fallaron Native y REST.';
            _isLoadingCarreras = false;
          });
        }
      }
    }
  }

  Future<String> _fetchAvisoPrivacidad() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('avisos_privacidad')
          .where('activo', isEqualTo: true)
          .limit(1)
          .get(const GetOptions(source: Source.server));
          
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.get('texto') ?? 'Aviso de privacidad no disponible.';
      }
    } catch (e) {
      print('Error en Firestore nativo (aviso_privacidad): $e. Intentando con REST API...');
      try {
        final response = await http.get(Uri.parse(
            'https://firestore.googleapis.com/v1/projects/vocacional2-66d2c/databases/(default)/documents/avisos_privacidad'));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['documents'] != null) {
            for (var doc in data['documents']) {
              final fields = doc['fields'];
              if (fields != null && fields['activo'] != null && fields['activo']['booleanValue'] == true) {
                 return fields['texto']?['stringValue'] ?? 'Aviso de privacidad no disponible.';
              }
            }
          }
        }
      } catch (restError) {
        print('Error en REST API (aviso_privacidad): $restError');
      }
    }
    return 'La Universidad Tecnológica de San Juan del Río, Querétaro con domicilio en Avenida La Palma Número 125...';
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.trim().toLowerCase().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Stack(
        children: [
          Container(
            height: 350,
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
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Registro',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF27096E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Crea tu cuenta para iniciar',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildTextField(
                        apellidoPaternoController,
                        'Apellido paterno',
                        'Ej. García',
                        Icons.person_outline,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]'))
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        apellidoMaternoController,
                        'Apellido materno',
                        'Ej. López',
                        Icons.person_outline,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]'))
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        nombresController,
                        'Nombre(s)',
                        'Ej. Juan Carlos',
                        Icons.person_outline,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]'))
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        emailController,
                        'Correo',
                        'ejemplo@correo.com',
                        Icons.email_outlined,
                        error: emailError,
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        telefonoController,
                        'Teléfono',
                        '10 dígitos',
                        Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        error: telefonoError,
                      ),
                      const SizedBox(height: 20),
                      if (_isLoadingCarreras)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: CircularProgressIndicator(
                              color: Color(0xFF27096E)),
                        )
                      else if (_errorCarreras != null)
                        Column(
                          children: [
                            Text(_errorCarreras!,
                                style:
                                    const TextStyle(color: Colors.redAccent)),
                            TextButton(
                              onPressed: _cargarCarreras,
                              child: const Text('Reintentar cargar carreras',
                                  style: TextStyle(color: Color(0xFF4BA0F0))),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<String>(
                          value: carreraSeleccionada,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Carrera a la que aspiras',
                            filled: true,
                            fillColor: const Color(0xFFF4F7FC),
                            labelStyle: const TextStyle(color: Colors.black45),
                            errorText:
                                carreraError ? 'Selecciona una carrera' : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: carreraError
                                  ? const BorderSide(color: Colors.red)
                                  : BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                vertical: 18, horizontal: 16),
                          ),
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Colors.black87),
                          iconEnabledColor:
                              const Color(0xFF27096E).withOpacity(0.6),
                          items: carrerasDisponibles.map((carrera) {
                            return DropdownMenuItem<String>(
                              value: carrera,
                              child: Text(
                                carrera,
                                style: const TextStyle(color: Colors.black87),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              carreraSeleccionada = value;
                            });
                          },
                        ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        passwordController,
                        'Contraseña',
                        'Mínimo 8 caracteres',
                        Icons.lock_outline,
                        obscureText: _obscurePassword,
                        error: passwordError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: const Color(0xFF27096E).withOpacity(0.6),
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('¿Cuentas con tu folio?',
                              style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold)),
                          Switch(
                            value: tieneFolio,
                            activeColor: Colors.white,
                            activeTrackColor: const Color(0xFF4BA0F0),
                            onChanged: (value) {
                              setState(() {
                                tieneFolio = value;
                              });
                            },
                          ),
                        ],
                      ),
                      if (tieneFolio) ...[
                        const SizedBox(height: 10),
                        _buildTextField(
                            folioController,
                            'Folio',
                            'Ej. 123456789',
                            Icons.confirmation_number_outlined),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Checkbox(
                            value: aceptaTerminos,
                            activeColor: const Color(0xFF27096E),
                            onChanged: (value) {
                              setState(() {
                                aceptaTerminos = value ?? false;
                              });
                            },
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (context) {
                                    return FutureBuilder<String>(
                                      future: _fetchAvisoPrivacidad(),
                                      builder: (context, snapshot) {
                                        String textoPolitica = 'Cargando...';
                                        if (snapshot.connectionState ==
                                            ConnectionState.done) {
                                          if (snapshot.hasError) {
                                            textoPolitica = 'Error al cargar el aviso de privacidad. Por favor revisa tu conexión o intenta más tarde.';
                                          } else if (snapshot.hasData) {
                                            textoPolitica = snapshot.data!;
                                          }
                                        }

                                        return AlertDialog(
                                          backgroundColor: Colors.white,
                                          surfaceTintColor: Colors.white,
                                          title: const Text(
                                            'Aviso de Privacidad',
                                            style: TextStyle(
                                                color: Color(0xFF27096E),
                                                fontWeight: FontWeight.bold),
                                          ),
                                          content: SizedBox(
                                            width: double.maxFinite,
                                            child: SingleChildScrollView(
                                              child: Text(
                                                textoPolitica,
                                                style: const TextStyle(
                                                    fontSize: 15,
                                                    color: Colors.black87),
                                                textAlign: TextAlign.justify,
                                              ),
                                            ),
                                          ),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(30)),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context),
                                              style: TextButton.styleFrom(
                                                backgroundColor: const Color(0xFF27096E),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                              ),
                                              child: const Text(
                                                'Cerrar',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                              child: const Text(
                                'Reconozco haber leído las políticas de privacidad',
                                style: TextStyle(
                                  color: Color(0xFF4BA0F0),
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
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
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: () async {
                            final apellidoPaterno = _toTitleCase(apellidoPaternoController.text);
                            final apellidoMaterno = _toTitleCase(apellidoMaternoController.text);
                            final nombres = _toTitleCase(nombresController.text);
                            final nombreCompleto = "$apellidoPaterno $apellidoMaterno $nombres".trim();
                            
                            final email = emailController.text.trim();
                            final telefono = telefonoController.text.trim();
                            final carrera = carreraSeleccionada ?? '';
                            final password = passwordController.text.trim();
                            final folio =
                                tieneFolio ? folioController.text.trim() : 'NA';

                            final emailFormatoValido =
                                email.contains('@') && email.contains('.');
                            final telefonoValido =
                                RegExp(r'^\d{10}$').hasMatch(telefono);

                            setState(() {
                              emailError = !emailFormatoValido;
                              telefonoError = !telefonoValido;
                              carreraError = carrera.isEmpty;
                              passwordError = password.length < 8;
                            });

                            final camposVacios = apellidoPaterno.isEmpty ||
                                apellidoMaterno.isEmpty ||
                                nombres.isEmpty;

                            if (!aceptaTerminos ||
                                camposVacios ||
                                emailError ||
                                telefonoError ||
                                carreraError ||
                                passwordError) {
                              String mensaje =
                                  'Corrige los campos obligatorios y acepta los términos.';
                              if (emailError)
                                mensaje =
                                    'El correo debe tener un @ y un formato válido.';
                              if (telefonoError)
                                mensaje =
                                    'El teléfono debe contener exactamente 10 números.';
                              if (passwordError)
                                mensaje =
                                    'La contraseña debe ser mayor a 8 caracteres.';
                              if (camposVacios)
                                mensaje = 'Completa tus nombres y apellidos.';

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(mensaje),
                                    backgroundColor: Colors.redAccent),
                              );
                              return;
                            }

                            final success = await authProvider.register(
                              nombreCompleto,
                              email,
                              telefono,
                              carrera,
                              password,
                              folio,
                            );

                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Usuario registrado correctamente'),
                                    backgroundColor: Colors.green),
                              );
                              Navigator.pushReplacementNamed(context, '/login');
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Error en el registro'),
                                    backgroundColor: Colors.redAccent),
                              );
                            }
                          },
                          child: const Text(
                            'Registrar cuenta',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text(
                          '¿Ya tienes cuenta? Inicia sesión',
                          style: TextStyle(
                            color: Color(0xFF27096E),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    bool error = false,
    void Function(String)? onChanged,
    List<TextInputFormatter>? inputFormatters,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      inputFormatters: inputFormatters,
      style: const TextStyle(color: Colors.black87),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.black38),
        labelStyle: const TextStyle(color: Colors.black45),
        filled: true,
        fillColor: const Color(0xFFF4F7FC),
        errorText: error ? 'Campo inválido' : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF4BA0F0), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF27096E).withOpacity(0.6)),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
      ),
    );
  }
}

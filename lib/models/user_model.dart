
class UserModel {
  final String uid;
  final String nombre;
  final String correo;
  final String telefono;
  final String grupo;
  final String tipoUsuario;
  final String folio; 

  UserModel({
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.telefono,
    required this.grupo,
    this.tipoUsuario = 'usuario',
    this.folio = 'NA', 
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'nombre': nombre,
      'correo': correo,
      'telefono': telefono,
      'grupo': grupo,
      'tipoUsuario': tipoUsuario,
      'folio': folio, 
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'],
      nombre: map['nombre'],
      correo: map['correo'],
      telefono: map['telefono'],
      grupo: map['grupo'] ?? '',
      tipoUsuario: map['tipoUsuario'] ?? 'usuario',
      folio: map['folio'] ?? 'NA', 
    );
  }
}

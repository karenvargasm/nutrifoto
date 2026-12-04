/// Perfil del usuario. La IA generativa lo usa para personalizar el consejo.
class Usuario {
  final int? id;
  final String nombre;
  final int edad;
  final String sexo; // 'M' o 'F'
  final double pesoKg;
  final double alturaCm;
  final String condicion; // ninguna | diabetes | hipertension | sobrepeso
  final int metaKcal;

  const Usuario({
    this.id,
    required this.nombre,
    required this.edad,
    required this.sexo,
    required this.pesoKg,
    required this.alturaCm,
    required this.condicion,
    required this.metaKcal,
  });

  Usuario copyWith({int? metaKcal}) => Usuario(
        id: id,
        nombre: nombre,
        edad: edad,
        sexo: sexo,
        pesoKg: pesoKg,
        alturaCm: alturaCm,
        condicion: condicion,
        metaKcal: metaKcal ?? this.metaKcal,
      );

  /// Estimación de referencia (Mifflin-St Jeor x actividad ligera 1.375).
  /// Es solo un valor orientativo; no reemplaza la indicación de un nutricionista.
  static int estimarMetaKcal({
    required String sexo,
    required double pesoKg,
    required double alturaCm,
    required int edad,
  }) {
    final base =
        10 * pesoKg + 6.25 * alturaCm - 5 * edad + (sexo == 'M' ? 5 : -161);
    return (base * 1.375).round();
  }

  factory Usuario.fromMap(Map<String, dynamic> m) => Usuario(
        id: m['id'] as int?,
        nombre: m['nombre'] as String,
        edad: m['edad'] as int,
        sexo: m['sexo'] as String,
        pesoKg: (m['peso_kg'] as num).toDouble(),
        alturaCm: (m['altura_cm'] as num).toDouble(),
        condicion: m['condicion'] as String,
        metaKcal: m['meta_kcal'] as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre,
        'edad': edad,
        'sexo': sexo,
        'peso_kg': pesoKg,
        'altura_cm': alturaCm,
        'condicion': condicion,
        'meta_kcal': metaKcal,
      };
}

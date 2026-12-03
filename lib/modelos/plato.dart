/// Plato que el modelo puede reconocer, con sus valores por porción estándar.
/// Las calorías salen de esta tabla fija, NO las calcula la IA.
class Plato {
  final int? id;
  final String clave; // misma etiqueta que usa el modelo (labels.txt)
  final String nombre;
  final String porcion; // descripción de la porción estándar
  final int kcal;
  final double proteinasG;
  final double carbohidratosG;
  final double grasasG;
  final bool esFrito;
  final bool altoSodio;
  final String categoria; // sopa, plato_fondo, masa, snack, ensalada

  const Plato({
    this.id,
    required this.clave,
    required this.nombre,
    required this.porcion,
    required this.kcal,
    required this.proteinasG,
    required this.carbohidratosG,
    required this.grasasG,
    required this.esFrito,
    required this.altoSodio,
    required this.categoria,
  });

  factory Plato.fromMap(Map<String, dynamic> m) => Plato(
        id: m['id'] as int?,
        clave: m['clave'] as String,
        nombre: m['nombre'] as String,
        porcion: m['porcion'] as String,
        kcal: m['kcal'] as int,
        proteinasG: (m['proteinas_g'] as num).toDouble(),
        carbohidratosG: (m['carbohidratos_g'] as num).toDouble(),
        grasasG: (m['grasas_g'] as num).toDouble(),
        esFrito: (m['es_frito'] as int) == 1,
        altoSodio: (m['alto_sodio'] as int) == 1,
        categoria: m['categoria'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'clave': clave,
        'nombre': nombre,
        'porcion': porcion,
        'kcal': kcal,
        'proteinas_g': proteinasG,
        'carbohidratos_g': carbohidratosG,
        'grasas_g': grasasG,
        'es_frito': esFrito ? 1 : 0,
        'alto_sodio': altoSodio ? 1 : 0,
        'categoria': categoria,
      };
}

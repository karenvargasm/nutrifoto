/// Tipos de comida que el usuario puede elegir.
const tiposComida = ['desayuno', 'almuerzo', 'merienda', 'cena'];

/// Tipo de comida sugerido según la hora del día.
String tipoComidaPorHora(int hora) {
  if (hora < 11) return 'desayuno';
  if (hora < 15) return 'almuerzo';
  if (hora < 18) return 'merienda';
  return 'cena';
}

/// Una comida registrada por el usuario (lo que queda en el historial).
class RegistroComida {
  final int? id;
  final int usuarioId;
  final int platoId;
  final DateTime fechaHora;
  final String tipoComida; // desayuno | almuerzo | cena | merienda
  final String? fotoPath;
  final double confianza; // 0..1, lo que devolvió el clasificador
  final double porciones; // 0.5, 1, 1.5...
  final int kcalTotal;
  final String? consejo; // texto generado por la IA generativa

  // Campos que llegan por JOIN con la tabla plato (solo lectura).
  final String? nombrePlato;
  final bool esFrito;

  const RegistroComida({
    this.id,
    required this.usuarioId,
    required this.platoId,
    required this.fechaHora,
    required this.tipoComida,
    this.fotoPath,
    required this.confianza,
    required this.porciones,
    required this.kcalTotal,
    this.consejo,
    this.nombrePlato,
    this.esFrito = false,
  });

  factory RegistroComida.fromMap(Map<String, dynamic> m) => RegistroComida(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        platoId: m['plato_id'] as int,
        fechaHora: DateTime.parse(m['fecha_hora'] as String),
        tipoComida: m['tipo_comida'] as String,
        fotoPath: m['foto_path'] as String?,
        confianza: (m['confianza'] as num).toDouble(),
        porciones: (m['porciones'] as num).toDouble(),
        kcalTotal: m['kcal_total'] as int,
        consejo: m['consejo'] as String?,
        nombrePlato: m['nombre'] as String?,
        esFrito: (m['es_frito'] as int? ?? 0) == 1,
      );

  /// Copia con cambios (para editar una comida ya guardada).
  RegistroComida copyWith({
    int? platoId,
    String? tipoComida,
    double? confianza,
    double? porciones,
    int? kcalTotal,
    String? consejo,
  }) =>
      RegistroComida(
        id: id,
        usuarioId: usuarioId,
        platoId: platoId ?? this.platoId,
        fechaHora: fechaHora,
        tipoComida: tipoComida ?? this.tipoComida,
        fotoPath: fotoPath,
        confianza: confianza ?? this.confianza,
        porciones: porciones ?? this.porciones,
        kcalTotal: kcalTotal ?? this.kcalTotal,
        consejo: consejo ?? this.consejo,
        nombrePlato: nombrePlato,
        esFrito: esFrito,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'plato_id': platoId,
        'fecha_hora': fechaHora.toIso8601String(),
        'tipo_comida': tipoComida,
        'foto_path': fotoPath,
        'confianza': confianza,
        'porciones': porciones,
        'kcal_total': kcalTotal,
        'consejo': consejo,
      };
}

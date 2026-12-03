/// Información del dataset de imágenes para cada clase (plato).
/// Se muestra en la pantalla "Platos del dataset".
class InfoDataset {
  static const version = 'v0.1';
  static const metaPorClase = 100; // imágenes objetivo por plato
  static const division = '70% entrenamiento · 15% validación · 15% prueba';

  /// Fuentes de imágenes por clase (clave del plato -> fuentes).
  static const fuentes = <String, List<String>>{
    'saltena': ['Fotos propias', 'Web CC'],
    'tucumana': ['Fotos propias', 'Web CC'],
    'silpancho': ['Fotos propias', 'Web CC'],
    'pique_macho': ['Fotos propias', 'Web CC'],
    'sopa_mani': ['Fotos propias', 'Web CC'],
    'chairo': ['Fotos propias', 'Web CC'],
    'fricase': ['Fotos propias', 'Web CC'],
    'majadito': ['Fotos propias', 'Web CC'],
    'sajta': ['Fotos propias', 'Web CC'],
    'anticucho': ['Fotos propias', 'PeruFoodNet', 'Web CC'],
    'charquekan': ['Fotos propias', 'Web CC'],
    'papa_rellena': ['Fotos propias', 'PeruFoodNet', 'Web CC'],
    'api_pastel': ['Fotos propias', 'Web CC'],
    'pollo_broaster': ['Fotos propias', 'Web CC'],
    'ensalada': ['Fotos propias', 'Food-101', 'Web CC'],
  };

  static List<String> fuentesDe(String clave) =>
      fuentes[clave] ?? const ['Fotos propias'];
}

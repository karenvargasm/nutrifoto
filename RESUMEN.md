# NutriFoto – Resumen de lo realizado

**Proyecto:** app móvil que reconoce platos bolivianos a partir de una foto, muestra sus calorías y da un consejo nutricional.

## Dataset
- **15 clases (platos):** salteña, tucumana, silpancho, pique macho, sopa de maní, chairo, fricasé, majadito, sajta, anticucho, charquekan, papa rellena, api con pastel, pollo broaster y ensalada.
- **Fuentes:** fotos propias, Wikimedia Commons (licencias libres) y Bing con filtro Creative Commons. PeruFoodNet (Univ. de Lima, CC BY 4.0) y Food-101 (ETH Zürich) como refuerzo al entrenar.
- **Estructura:** una carpeta por plato (`dataset/<clase>/`); el nombre de la carpeta es la etiqueta. Autor y licencia de cada imagen en `dataset/creditos.csv`.
- **Limpieza automática:** descarta imágenes dañadas, pequeñas y duplicadas, y las reduce a 512 px.
- **Meta:** 100 fotos por plato (mínimo 40). División 70 / 15 / 15 para entrenamiento, validación y prueba.

## Prototipo (Flutter + GetX)
- **Arquitectura GetX:** controladores con variables `.obs`, pantallas con `Obx`, inyección con `Bindings` y `Get.put`, navegación con `Get.toNamed`.
- **Base de datos SQLite, 4 tablas:** usuario, plato, registro_comida y resumen_semanal.
- **Pantallas:** perfil inicial; menú con Inicio (calorías del día), Dataset (los 15 platos con sus fotos) y Semana (gráfico y resumen); Analizar comida (foto → plato → calorías → consejo → guardar).
- **IA:** el reconocimiento todavía es simulado, y con fotos del dataset usa la etiqueta de su carpeta. El consejo se genera con plantillas según el perfil (diabetes, hipertensión, sobrepeso).

## Siguiente paso
Entrenar MobileNetV2 con el dataset (notebook en `ml/`), exportar a TensorFlow Lite e integrarlo en la app.

## Limitaciones
- Las calorías son aproximadas, por porción estándar.
- La app es informativa: no reemplaza a un nutricionista.

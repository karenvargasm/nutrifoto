# NutriFoto

Aplicación Flutter para reconocer platos bolivianos desde una foto y consultar
una estimación nutricional local. Está pensada como herramienta informativa; no
reemplaza la orientación de un profesional de salud.

## Funcionalidades

- Selector de perfiles locales; cada persona mantiene su propia meta e
  historial en el dispositivo (sin contraseña ni sincronización en la nube).
- Meta diaria editable por perfil y modos claro/oscuro con preferencia guardada.
- Clasificación en el dispositivo con MobileNetV2 y TensorFlow Lite. El modelo
  actual reconoce 14 de los 15 platos del catálogo y muestra sus tres opciones
  más probables para que el usuario pueda corregir la selección.
- Calorías y macronutrientes de una tabla fija por porción estándar. La cantidad
  elegida actualiza el total y el consejo nutricional.
- Consejos locales con plantillas según el plato, el consumo diario y la
  condición declarada; no se envían datos a un servicio externo.
- Cámara y galería para analizar fotos, historial por perfil, resumen de los
  últimos siete días. Cada comida guardada se puede abrir para ver sus resultados,
  corregir el plato, las porciones o el tipo de comida, o eliminarla.

## Tecnologías

- Flutter para la interfaz y la navegación; Riverpod para el estado y la inyección de dependencias.
- SQLite para el perfil, el catálogo nutricional y el historial.
- TensorFlow Lite para la clasificación sin conexión.

## Ejecución y desarrollo

Consulta [README.md](README.md) para los requisitos de Flutter, ejecutar la app,
entrenar el modelo y conocer las limitaciones de cada plataforma.

El dataset y los resultados del entrenamiento están en `dataset/` y `ml/`.
Actualmente, el modelo reconoce 14 platos con una precisión de 80,8 % (top-1)
y 92,9 % (top-3), medida con validación cruzada de 5 pliegues sobre 520 fotos;
las cifras pueden cambiar al entrenarlo de nuevo con más fotos.

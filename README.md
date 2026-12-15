# NutriFoto

App móvil (Flutter + Riverpod) que reconoce platos bolivianos a partir de una foto, muestra sus calorías y da un consejo nutricional según el perfil del usuario. Proyecto de Programación Móvil (UCB).

> App informativa: las calorías son aproximadas por porción estándar y no reemplaza a un nutricionista.

## Cómo funciona

1. **Foto** del plato (cámara o galería en Android; archivo o foto de muestra en Windows).
2. **IA predictiva:** un modelo MobileNetV2 dentro del celular, sin internet, devuelve los 3 platos más probables. El usuario puede corregirlo.
3. **Tabla nutricional fija** (SQLite): calorías y macronutrientes por porción estándar. La IA no calcula calorías; al ajustar las porciones, se actualizan los totales.
4. **Consejo:** se genera con plantillas según el perfil (diabetes, hipertensión, sobrepeso), lo consumido en el día y las porciones elegidas.
5. **Meta diaria editable:** cada perfil puede ajustar sus kcal objetivo y ver el progreso del día.
6. **Perfiles locales:** cada persona elige su perfil al abrir la app; el historial y la meta quedan separados. Los datos se guardan en el dispositivo y no se sincronizan en la nube.
7. **Apariencia:** permite cambiar entre modo claro y oscuro; la preferencia queda guardada.
8. **Historial:** se guarda la comida; la pestaña *Semana* muestra el gráfico y un resumen del perfil activo.

## Estado del modelo

Entrenado con [ml/entrenar_modelo.py](ml/entrenar_modelo.py) sobre **520 fotos revisadas a mano**: las del dataset original más 117 fotos con licencia libre obtenidas de [Openverse](https://openverse.org) (Flickr y Wikimedia), con autor y licencia en [dataset/creditos.csv](dataset/creditos.csv). Reconoce **14 de los 15 platos**. Falta la tucumana: solo tiene 2 fotos y no existen más con licencia libre (las búsquedas devuelven el loro *Amazona tucumana* y fotos de Tucumán, Argentina).

**Precisión medida con validación cruzada de 5 pliegues: 80,8 % (top-1) y 92,9 % (top-3)** sobre las 520 fotos. Cada foto se evaluó con un modelo que no la vio al entrenar, y las fotos casi idénticas se mantuvieron juntas para no inflar la cifra.

Cuando el modelo tiene una confianza de 60 % o más, acierta el 97,7 % de las veces; eso ocurre en el 58 % de las fotos. Por debajo de ese umbral, la app pide confirmar el plato.

| Plato | Fotos | Acierto (recall) |
|---|---:|---:|
| Salteña | 87 | 98 % |
| Silpancho | 48 | 92 % |
| Pollo broaster | 21 | 90 % |
| Anticucho | 52 | 85 % |
| Ensalada | 65 | 85 % |
| Majadito | 61 | 84 % |
| Charquekan | 45 | 80 % |
| Api con pastel | 13 | 77 % |
| Pique macho | 37 | 76 % |
| Fricasé | 14 | 64 % |
| Sopa de maní | 16 | 63 % |
| Papa rellena | 28 | 50 % |
| Chairo | 16 | 50 % |
| Sajta | 17 | 41 % |

El detalle y la matriz de confusión están en [ml/resultados/reporte_validacion_cruzada.txt](ml/resultados/reporte_validacion_cruzada.txt) y [ml/resultados/matriz_confusion.png](ml/resultados/matriz_confusion.png).

**Lo que más mejora el modelo son más fotos** de los platos débiles (sajta, chairo, papa rellena, sopa de maní, fricasé) y de la tucumana. Unas 30 fotos propias por plato, desde arriba con distinta luz y fondo, en `fotos_propias/<clase>/`. Después: `python descargar_dataset.py` y `python ml/entrenar_modelo.py`. La tucumana entra sola al modelo cuando tenga 10 fotos o más.

## Requisitos

- Flutter 3.x (probado con 3.47) y Visual Studio con C++ para compilar en Windows.
- Para el dataset y el entrenamiento: Python 3.12.

## Ejecutar la app

```bash
flutter pub get
flutter run -d windows        # o con un celular Android conectado: flutter run
```

La app no funciona en navegador: usa SQLite y TensorFlow Lite nativos.

### Modelo en Android y en Windows

- **Android:** el modelo funciona directamente, porque `tflite_flutter` ya incluye TensorFlow Lite.
- **Windows:** `tflite_flutter` necesita `blobs/libtensorflowlite_c-win.dll`, que no viene con el paquete. El proyecto ya la incluye, y `windows/CMakeLists.txt` la copia junto al `.exe` al compilar. Si falta, la app no inventa resultados: la pantalla *Analizar comida* muestra el error.

<details>
<summary>Cómo se compiló la DLL (por si hay que rehacerla)</summary>

Se compiló desde el código oficial de TensorFlow v2.22.0 con CMake + Ninja de Visual Studio 2026:

```bat
git clone --depth 1 --branch v2.22.0 https://github.com/tensorflow/tensorflow.git tensorflow_src
call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
mkdir out && cd out
cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ^
  -DTFLITE_ENABLE_GPU=OFF -DTFLITE_ENABLE_XNNPACK=OFF ^
  -DTENSORFLOW_SOURCE_DIR=<ruta>/tensorflow_src ..\tensorflow_src\tensorflow\lite\c
ninja tensorflowlite_c
copy tensorflowlite_c.dll <proyecto>\blobs\libtensorflowlite_c-win.dll
```

Hay que tener en cuenta tres cosas:
- `TENSORFLOW_SOURCE_DIR` es obligatorio; si no se pasa, CMake descarga otra versión de TensorFlow y la compilación falla.
- XNNPACK se desactiva porque en esta versión no compila en Windows. Es una optimización de velocidad y no cambia los resultados.
- En `tensorflow/lite/CMakeLists.txt` se cambió la condición `if (NOT BUILD_SHARED_LIBS)` por `if (NOT BUILD_SHARED_LIBS AND NOT TFLITE_C_BUILD_SHARED_LIBS)`. Sin ese cambio, la DLL se genera sin exportar sus funciones y la app no puede usarla.
</details>

## Dataset

Una carpeta por plato en `dataset/<clase>/`; el nombre de la carpeta es la etiqueta. Autor y licencia de cada foto en [dataset/creditos.csv](dataset/creditos.csv).

## Perfiles y preferencias

Al iniciar la app se elige uno de los perfiles locales o se crea otro. No hay
contraseña, cuenta en línea ni sincronización: esta selección separa los datos
de quienes comparten un dispositivo, pero no protege el acceso frente a otras
personas que puedan usarlo. La meta diaria se puede cambiar desde Inicio; las
calorías de cada plato siguen siendo estimaciones de la tabla nutricional y se
ajustan por porción. El selector de apariencia permite alternar modo claro y
oscuro.

```bash
pip install requests pillow icrawler
python descargar_dataset.py                              # todos los platos
python descargar_dataset.py --clases tucumana fricase    # solo algunos
python descargar_dataset.py --solo-contar                # solo cuenta las fotos por plato
```

- **Fuentes:** fotos propias (`fotos_propias/<clase>/`), Wikimedia Commons y Bing con filtro Creative Commons.
- **Filtros:** en Commons solo se aceptan fotos cuyo título menciona el plato. Se descartan imágenes dañadas, pequeñas o duplicadas, y se reducen a 512 px.
- **Revisión a mano:** las fotos que no son el plato se mueven a `dataset_descartadas/<clase>/` (con sus créditos en `creditos_descartadas.csv`). Las que están ahí no se vuelven a descargar.
- **Fotos propias:** son lo que más mejora el modelo. Pon unas 30 por plato en `fotos_propias/<clase>/`, desde arriba, con distinta luz y fondo, y vuelve a correr el script.

## Entrenar el modelo

Conviene instalar TensorFlow en un entorno aparte, fuera de OneDrive:

```bash
python -m venv C:\Users\<usuario>\.venvs\nutrifoto-ml
C:\Users\<usuario>\.venvs\nutrifoto-ml\Scripts\python -m pip install tensorflow
C:\Users\<usuario>\.venvs\nutrifoto-ml\Scripts\python ml/entrenar_modelo.py
```

- **Clases:** entran los platos con al menos 10 fotos (`--minimo`); los demás se informan. La app lee `labels.txt`, así que funciona con cualquier subconjunto.
- **Modelo:** MobileNetV2 (ImageNet) congelada como extractor de características y una capa final entrenada con 15 versiones aumentadas de cada foto (recortes, giros, espejo, luz y color), normalización L2, suavizado de etiquetas y pesos por clase. Con tan pocas fotos, ajustar toda la red sobreajustaba.
- **Evaluación:** validación cruzada de 5 pliegues. Las fotos casi idénticas se agrupan (similitud ≥ 0,80) y nunca quedan repartidas entre entrenamiento y prueba. El script compara 3 configuraciones y exporta la mejor.
- **Pesos de ImageNet:** se descargan de Keras; si no hay internet, se reutiliza la MobileNetV2 guardada en `ml/resultados/nutrifoto_mobilenet.keras`.
- **Salida en `assets/model/`:** `nutrifoto_mobilenet.tflite` (2,6 MB, cuantización dinámica), `labels.txt` (clases en el orden de salida) y `modelo_info.json`.
- **Salida en `ml/resultados/`:** reporte de validación cruzada, matriz de confusión (PNG), grupos de fotos casi idénticas y el modelo Keras.
- **Entrada del modelo:** float32 `[1, 224, 224, 3]` con píxeles RGB 0-255; el modelo normaliza por dentro.
- **Notebook para Colab con GPU:** [ml/NutriFoto_dataset_y_entrenamiento.ipynb](ml/NutriFoto_dataset_y_entrenamiento.ipynb).

## Estado y navegación (Riverpod)

- `ProviderScope` en `main.dart` inyecta el modelo TFLite y el tema guardado.
- `sesionProvider` (perfil activo), `temaProvider`, `pestanaProvider` (Inicio · Semana).
- `comidasHoyProvider` y `semanaProvider` se recargan solos cuando se guarda, edita o borra una comida (`versionRegistrosProvider`).
- `escaneoProvider`: foto → clasificación → calorías → consejo → guardar.
- `detalleComidaProvider(id)` + `registrosControllerProvider`: ver, editar (plato, porciones, tipo de comida; recalcula kcal y consejo) y eliminar una comida.
- La navegación usa el `Navigator` de Flutter (rutas en `utilidades/rutas.dart` y `paginas.dart`).

Después de guardar una foto se abre la pantalla de resultados de esa comida; desde ahí se puede editar. Tocar una comida en Inicio o en Semana abre la misma pantalla.

## Estructura

```
lib/
  main.dart                 arranque: SQLite, carga del modelo, ruta inicial
  controladores/            Riverpod: providers y notifiers (sesión, tema, comidas, análisis, semana)
  screens/                  pantallas: perfiles, onboarding, inicio, semana, analizar, detalle/edición
  modelos/                  Usuario, Plato, RegistroComida
  helpers_db/               SQLite (5 tablas) y repositorios; seed_platos.dart = tabla nutricional
  utilidades/
    clasificador_service.dart          modelo TFLite (MobileNetV2) y preprocesado de la foto
    asistente_nutricional_service.dart consejos y resumen semanal
assets/model/               modelo .tflite y etiquetas
dataset/                    dataset de entrenamiento (no va dentro de la app ni se muestra al usuario)
ml/                         entrenamiento y resultados
esquema.sql                 esquema de la base de datos
```

## Limitaciones

- El modelo reconoce 14 de los 15 platos; la tucumana necesita fotos propias. Sajta, chairo y papa rellena todavía se confunden seguido por tener pocas fotos.
- Las calorías de [seed_platos.dart](lib/helpers_db/seed_platos.dart) son referenciales: hay que validarlas con la Tabla Boliviana de Composición de Alimentos o con un nutricionista.
- Varias fotos de *salteña* son empanadas argentinas parecidas; con fotos propias el modelo será más fiel a los platos bolivianos.

## Créditos

- Fotos: autores y licencias en [dataset/creditos.csv](dataset/creditos.csv) (Wikimedia Commons y web con filtro Creative Commons).
- Sandler, M. et al. (2018). *MobileNetV2: Inverted Residuals and Linear Bottlenecks.* CVPR.

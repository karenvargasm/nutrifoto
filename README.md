# NutriFoto

App móvil (Flutter + GetX) que reconoce platos bolivianos a partir de una foto, muestra sus calorías y da un consejo nutricional según el perfil del usuario. Proyecto de Programación Móvil (UCB).

> App informativa: las calorías son aproximadas por porción estándar y no reemplaza a un nutricionista.

## Cómo funciona

1. **Foto** del plato (cámara en Android; archivo o foto de muestra del dataset en Windows).
2. **IA predictiva:** un modelo MobileNetV2 dentro del celular, sin internet, devuelve los 3 platos más probables. El usuario puede corregirlo.
3. **Tabla fija** (SQLite): calorías y macronutrientes de la porción estándar del plato. La IA no calcula calorías.
4. **Consejo:** se genera con plantillas según el perfil (diabetes, hipertensión, sobrepeso) y lo consumido en el día.
5. **Historial:** se guarda la comida; la pestaña *Semana* muestra el gráfico y un resumen.

## Estado del modelo

Entrenado con [ml/entrenar_modelo.py](ml/entrenar_modelo.py) sobre 315 fotos revisadas a mano (división 70/15/15). Reconoce **7 de los 15 platos**: los que tienen al menos 25 fotos.

| Plato | Fotos | Aciertos en prueba |
|---|---|---|
| Salteña | 85 | 13 / 13 |
| Majadito | 58 | 7 / 9 |
| Silpancho | 45 | 7 / 7 |
| Charquekan | 42 | 3 / 6 |
| Pique macho | 33 | 3 / 5 |
| Anticucho | 27 | 3 / 4 |
| Ensalada | 25 | 2 / 4 |

**Precisión con fotos que el modelo no vio al entrenar: 79,2 % (top-1) y 89,6 % (top-3)**, sobre 48 fotos de prueba. Con tan pocas fotos, la cifra por plato es solo orientativa. El detalle está en [ml/resultados/reporte_test.txt](ml/resultados/reporte_test.txt).

**Faltan fotos** para tucumana (3), papa rellena (8), pollo broaster (8), api con pastel (9), chairo (11), sajta (13), sopa de maní (14) y fricasé (14). En internet no hay más con licencia libre: hacen falta fotos propias (ver abajo).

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

```bash
pip install requests pillow icrawler
python descargar_dataset.py                              # todos los platos
python descargar_dataset.py --clases tucumana fricase    # solo algunos
python descargar_dataset.py --solo-muestras              # solo actualiza las fotos de muestra de la app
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
C:\Users\<usuario>\.venvs\nutrifoto-ml\Scripts\python ml/entrenar_modelo.py --minimo 25
```

- **Modelo:** transfer learning con MobileNetV2 (ImageNet). Primero se entrena solo la capa final y después se ajustan las últimas capas. Se usan pesos por clase y aumento de datos.
- **Salida en `assets/model/`:** `nutrifoto_mobilenet.tflite` (2,6 MB, cuantización dinámica), `labels.txt` (clases en el orden de salida) y `modelo_info.json`.
- **Salida en `ml/resultados/`:** reporte de prueba, matriz de confusión, historial y la división de fotos usada.
- **Entrada del modelo:** float32 `[1, 224, 224, 3]` con píxeles RGB 0-255; el modelo normaliza por dentro.
- **Notebook para Colab con GPU:** [ml/NutriFoto_dataset_y_entrenamiento.ipynb](ml/NutriFoto_dataset_y_entrenamiento.ipynb).

## Estructura

```
lib/
  main.dart                 arranque: SQLite, carga del modelo, ruta inicial
  controladores/            GetX: controladores y bindings
  screens/                  pantallas: onboarding, inicio, dataset, semana, analizar
  modelos/                  Usuario, Plato, RegistroComida
  helpers_db/               SQLite (4 tablas) y repositorios; seed_platos.dart = tabla nutricional
  utilidades/
    clasificador_service.dart          modelo TFLite (MobileNetV2) y preprocesado de la foto
    asistente_nutricional_service.dart consejos y resumen semanal
assets/model/               modelo .tflite y etiquetas
assets/dataset/             fotos de muestra que se ven en la app
dataset/                    dataset completo (no va dentro de la app)
ml/                         entrenamiento y resultados
esquema.sql                 esquema de la base de datos
```

## Limitaciones

- Reconoce 7 platos; con una foto de otro plato elige el más parecido de esos 7.
- Las calorías de [seed_platos.dart](lib/helpers_db/seed_platos.dart) son referenciales: hay que validarlas con la Tabla Boliviana de Composición de Alimentos o con un nutricionista.
- Varias fotos de *salteña* son empanadas argentinas parecidas; con fotos propias el modelo será más fiel a los platos bolivianos.

## Créditos

- Fotos: autores y licencias en [dataset/creditos.csv](dataset/creditos.csv) (Wikimedia Commons y web con filtro Creative Commons).
- Sandler, M. et al. (2018). *MobileNetV2: Inverted Residuals and Linear Bottlenecks.* CVPR.

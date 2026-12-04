# NutriFoto

App móvil (Flutter + GetX) que reconoce platos bolivianos a partir de una foto, muestra sus calorías y da un consejo nutricional según el perfil del usuario. Proyecto de Programación Móvil (UCB).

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

**El modelo todavía no reconoce las 15 clases.** El conjunto actual tiene pocas fotos para ocho platos; para preparar un primer entrenamiento de 15 clases hacen falta, como mínimo, 25 fotos distintas por plato:

| Plato | Fotos actuales | Faltan para llegar a 25 |
|---|---:|---:|
| Tucumana | 2 | 23 |
| Sopa de maní | 14 | 11 |
| Chairo | 12 | 13 |
| Fricasé | 14 | 11 |
| Sajta | 13 | 12 |
| Papa rellena | 12 | 13 |
| Api con pastel | 2 | 23 |
| Pollo broaster | 9 | 16 |

El entrenamiento se detiene si falta una clase en vez de exportar silenciosamente un modelo parcial. Ve añadiendo fotos revisadas en `fotos_propias/<clase>/` o usa fuentes con licencia verificable. Veinticinco es un mínimo para empezar, no una garantía de buena precisión; más fotos variadas y un conjunto de prueba independiente mejoran la evaluación.

Con los conteos actuales hacen falta **122 fotos adicionales** para llegar a ese mínimo. La [libreta para Colab](ml/NutriFoto_dataset_y_entrenamiento.ipynb) también está configurada para entrenar solo las 15 clases bolivianas y detenerse si falta alguna.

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
C:\Users\<usuario>\.venvs\nutrifoto-ml\Scripts\python ml/entrenar_modelo.py
```

- **Requisito de datos:** por defecto exige al menos 25 fotos por cada una de las 15 clases y no exporta modelos parciales.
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
  helpers_db/               SQLite (5 tablas) y repositorios; seed_platos.dart = tabla nutricional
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

- El modelo actual reconoce 7 de los 15 platos; el nuevo entrenamiento requiere completar las fotos indicadas arriba.
- Las calorías de [seed_platos.dart](lib/helpers_db/seed_platos.dart) son referenciales: hay que validarlas con la Tabla Boliviana de Composición de Alimentos o con un nutricionista.
- Varias fotos de *salteña* son empanadas argentinas parecidas; con fotos propias el modelo será más fiel a los platos bolivianos.

## Créditos

- Fotos: autores y licencias en [dataset/creditos.csv](dataset/creditos.csv) (Wikimedia Commons y web con filtro Creative Commons).
- Sandler, M. et al. (2018). *MobileNetV2: Inverted Residuals and Linear Bottlenecks.* CVPR.

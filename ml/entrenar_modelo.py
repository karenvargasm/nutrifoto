"""
NutriFoto - Entrenamiento del clasificador de platos.

Transfer learning con MobileNetV2 (preentrenada en ImageNet) y exportación a
TensorFlow Lite para usarla en el celular sin internet.

Qué hace:
  1. Lee dataset/<clase>/*.jpg (una carpeta por plato, ver descargar_dataset.py).
  2. Divide cada clase en 70% entrenamiento / 15% validación / 15% prueba (semilla fija).
  3. Fase 1: entrena solo la capa final.  Fase 2: ajuste fino de las últimas capas.
  4. Mide la precisión real con el conjunto de PRUEBA (no se usa para entrenar).
  5. Exporta a assets/model/:
       nutrifoto_mobilenet.tflite  - el modelo para la app
       labels.txt                  - las clases en el orden de salida del modelo
       modelo_info.json            - entrada, salida, normalización y precisión
     y a ml/resultados/ el reporte de prueba, la matriz de confusión y la división usada.

Entrada del .tflite: float32 [1, 224, 224, 3] con píxeles RGB 0-255.
La normalización a [-1, 1] va DENTRO del modelo: la app no debe normalizar.

Uso (desde la carpeta del proyecto o desde ml/, con TensorFlow 2.x instalado):
    python ml/entrenar_modelo.py
    python ml/entrenar_modelo.py --epocas 15 --epocas-ajuste 10 --minimo 40
"""
import argparse
import json
import random
from datetime import datetime
from pathlib import Path

import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers

BASE = Path(__file__).resolve().parent.parent  # carpeta del proyecto
TAM = 224
LOTE = 32
SEMILLA = 42
EXT = {'.jpg', '.jpeg', '.png', '.bmp'}

# Mismo orden que etiquetasModelo en lib/utilidades/clasificador_service.dart.
# El modelo usa este orden (sin las clases que no tengan fotos suficientes).
CLASES = [
    'saltena', 'tucumana', 'silpancho', 'pique_macho', 'sopa_mani',
    'chairo', 'fricase', 'majadito', 'sajta', 'anticucho',
    'charquekan', 'papa_rellena', 'api_pastel', 'pollo_broaster', 'ensalada',
]


def dividir(dataset: Path, minimo: int):
    """Divide cada clase en train/val/test 70/15/15. Devuelve (clases, partes)."""
    clases, excluidas, conteos = [], {}, {}
    partes = {'train': [], 'val': [], 'test': []}
    for clase in CLASES:
        carpeta = dataset / clase
        fotos = sorted(p for p in carpeta.glob('*') if p.suffix.lower() in EXT) if carpeta.exists() else []
        conteos[clase] = len(fotos)
        if len(fotos) < minimo:
            excluidas[clase] = len(fotos)
            continue
        indice = len(clases)
        clases.append(clase)
        random.Random(SEMILLA).shuffle(fotos)
        n_test = n_val = max(1, round(len(fotos) * 0.15))
        grupos = {'test': fotos[:n_test], 'val': fotos[n_test:n_test + n_val], 'train': fotos[n_test + n_val:]}
        for parte, lista in grupos.items():
            partes[parte] += [(str(p), indice) for p in lista]
    if excluidas:
        faltantes = ', '.join(
            f'{clase} ({cantidad}/{minimo})'
            for clase, cantidad in excluidas.items()
        )
        raise SystemExit(
            f'No se generará un modelo parcial: todas las clases deben tener '
            f'al menos {minimo} fotos. Faltan: {faltantes}.'
        )
    print('Fotos por clase:', {c: conteos[c] for c in clases})
    return clases, partes


def leer(ruta, etiqueta):
    img = tf.io.decode_image(tf.io.read_file(ruta), channels=3, expand_animations=False)
    img = tf.image.resize(img, (TAM, TAM))
    return img, etiqueta  # píxeles 0..255 (float32)


def a_tf(muestras, mezclar):
    rutas = [r for r, _ in muestras]
    etiquetas = [e for _, e in muestras]
    ds = tf.data.Dataset.from_tensor_slices((rutas, etiquetas))
    if mezclar:
        ds = ds.shuffle(len(muestras), seed=SEMILLA, reshuffle_each_iteration=True)
    return ds.map(leer, num_parallel_calls=tf.data.AUTOTUNE).batch(LOTE).prefetch(tf.data.AUTOTUNE)


def construir(n_clases):
    aumento = keras.Sequential([
        layers.RandomFlip('horizontal'),
        layers.RandomRotation(0.1),
        layers.RandomZoom(0.2),
        layers.RandomTranslation(0.1, 0.1),
        layers.RandomContrast(0.2),
        layers.RandomBrightness(0.2),
    ], name='aumento')
    base = keras.applications.MobileNetV2(input_shape=(TAM, TAM, 3), include_top=False, weights='imagenet')
    base.trainable = False

    entrada = keras.Input(shape=(TAM, TAM, 3), name='imagen')  # píxeles 0..255
    x = aumento(entrada)
    x = layers.Rescaling(1 / 127.5, offset=-1, name='normalizar')(x)  # = preprocess_input de MobileNetV2
    x = base(x, training=False)
    x = layers.GlobalAveragePooling2D(name='gap')(x)
    x = layers.Dropout(0.3, name='dropout')(x)
    salida = layers.Dense(n_clases, activation='softmax', name='clases')(x)
    return keras.Model(entrada, salida), base


def compilar(modelo, tasa):
    modelo.compile(optimizer=keras.optimizers.Adam(tasa), loss='sparse_categorical_crossentropy',
                   metrics=['accuracy', keras.metrics.SparseTopKCategoricalAccuracy(k=3, name='top3')])


def reporte(clases, y_true, y_pred):
    """Precisión / recall por clase y matriz de confusión, en texto (sin sklearn)."""
    n = len(clases)
    m = np.zeros((n, n), dtype=int)
    for t, p in zip(y_true, y_pred):
        m[t, p] += 1
    lineas = [f'{"clase":16s} {"precision":>9s} {"recall":>7s} {"fotos":>6s}']
    for i, c in enumerate(clases):
        prec = m[i, i] / m[:, i].sum() if m[:, i].sum() else 0.0
        rec = m[i, i] / m[i, :].sum() if m[i, :].sum() else 0.0
        lineas.append(f'{c:16s} {prec:9.1%} {rec:7.1%} {m[i, :].sum():6d}')
    lineas += ['', 'Matriz de confusión (fila = real, columna = predicha):',
               ' ' * 16 + ''.join(f'{i:>4d}' for i in range(n))]
    for i, c in enumerate(clases):
        lineas.append(f'{i:2d} {c:13s}' + ''.join(f'{v:4d}' for v in m[i]))
    return '\n'.join(lineas)


def exportar_tflite(modelo_inf, tmp: Path):
    try:
        conv = tf.lite.TFLiteConverter.from_keras_model(modelo_inf)
        conv.optimizations = [tf.lite.Optimize.DEFAULT]  # cuantización dinámica: ~4x más liviano
        return conv.convert()
    except Exception as e:
        print('from_keras_model falló, uso SavedModel:', e)
        modelo_inf.export(str(tmp))
        conv = tf.lite.TFLiteConverter.from_saved_model(str(tmp))
        conv.optimizations = [tf.lite.Optimize.DEFAULT]
        return conv.convert()


def main(a):
    if a.minimo < 3:
        raise SystemExit('--minimo debe ser al menos 3 para separar train/val/test.')

    tf.keras.utils.set_random_seed(SEMILLA)
    dataset, salida, resultados = Path(a.dataset), Path(a.salida), Path(a.resultados)
    salida.mkdir(parents=True, exist_ok=True)
    resultados.mkdir(parents=True, exist_ok=True)

    clases, partes = dividir(dataset, a.minimo)
    if len(clases) < 2:
        raise SystemExit('Se necesitan al menos 2 clases con fotos suficientes.')
    print(f'{len(clases)} clases: {clases}')
    print({p: len(v) for p, v in partes.items()}, '(entrenamiento / validación / prueba)')
    (resultados / 'division.json').write_text(json.dumps(
        {p: [(Path(r).relative_to(BASE).as_posix(), clases[e]) for r, e in v] for p, v in partes.items()},
        ensure_ascii=False, indent=1), encoding='utf-8')

    train, val, test = a_tf(partes['train'], True), a_tf(partes['val'], False), a_tf(partes['test'], False)

    # Pesos por clase: las clases con menos fotos pesan más
    conteo = np.bincount([e for _, e in partes['train']], minlength=len(clases))
    pesos = {i: len(partes['train']) / (len(clases) * c) for i, c in enumerate(conteo)}

    modelo, base = construir(len(clases))
    parar = keras.callbacks.EarlyStopping(monitor='val_accuracy', patience=4, restore_best_weights=True)

    print('\n== Fase 1: solo la capa final ==')
    compilar(modelo, 1e-3)
    h1 = modelo.fit(train, validation_data=val, epochs=a.epocas, class_weight=pesos, callbacks=[parar], verbose=2)

    print('\n== Fase 2: ajuste fino de las últimas capas de MobileNetV2 ==')
    base.trainable = True
    for capa in base.layers[:-a.capas_ajuste]:
        capa.trainable = False
    compilar(modelo, 1e-5)
    h2 = modelo.fit(train, validation_data=val, epochs=a.epocas_ajuste, class_weight=pesos,
                    callbacks=[parar], verbose=2)

    print('\n== Evaluación con el conjunto de PRUEBA ==')
    res = modelo.evaluate(test, return_dict=True, verbose=0)
    y_true = np.array([e for _, e in partes['test']])
    y_pred = modelo.predict(test, verbose=0).argmax(1)
    texto = (f'NutriFoto - prueba ({datetime.now():%Y-%m-%d %H:%M})\n'
             f'Precisión top-1: {res["accuracy"]:.1%} | top-3: {res["top3"]:.1%} | '
             f'{len(y_true)} fotos de prueba, {len(clases)} clases\n\n' + reporte(clases, y_true, y_pred))
    print(texto)
    (resultados / 'reporte_test.txt').write_text(texto + '\n', encoding='utf-8')
    hist = {k: h1.history.get(k, []) + h2.history.get(k, []) for k in ('accuracy', 'val_accuracy', 'loss', 'val_loss')}
    hist['inicio_ajuste_fino'] = len(h1.history['loss'])
    (resultados / 'historial.json').write_text(json.dumps(hist, indent=1), encoding='utf-8')

    # Modelo de inferencia: sin aumento de datos ni dropout
    entrada = keras.Input(shape=(TAM, TAM, 3), name='imagen')
    y = modelo.get_layer('normalizar')(entrada)
    y = base(y, training=False)
    y = modelo.get_layer('gap')(y)
    y = modelo.get_layer('clases')(y)
    modelo_inf = keras.Model(entrada, y, name='nutrifoto')
    modelo_inf.save(resultados / 'nutrifoto_mobilenet.keras')

    tflite = exportar_tflite(modelo_inf, resultados / '_savedmodel')
    (salida / 'nutrifoto_mobilenet.tflite').write_bytes(tflite)
    (salida / 'labels.txt').write_text('\n'.join(clases) + '\n', encoding='utf-8')
    (salida / 'modelo_info.json').write_text(json.dumps({
        'generado': datetime.now().isoformat(timespec='seconds'),
        'entrada': [1, TAM, TAM, 3], 'tipo_entrada': 'float32',
        'normalizacion': 'ninguna: enviar píxeles RGB 0-255 (el modelo normaliza adentro)',
        'salida': f'softmax de {len(clases)} clases, en el orden de labels.txt',
        'precision_test_top1': round(float(res['accuracy']), 4),
        'precision_test_top3': round(float(res['top3']), 4),
        'fotos': {p: len(v) for p, v in partes.items()},
        'clases': clases,
    }, ensure_ascii=False, indent=2), encoding='utf-8')

    # Verificación: el .tflite debe predecir lo mismo que Keras
    interp = tf.lite.Interpreter(model_content=tflite)
    interp.allocate_tensors()
    ent, sal = interp.get_input_details()[0], interp.get_output_details()[0]
    iguales = vistas = 0
    for imgs, _ in test.take(2):
        pk = modelo_inf.predict(imgs, verbose=0).argmax(1)
        for i in range(len(imgs)):
            interp.set_tensor(ent['index'], imgs[i:i + 1].numpy().astype(np.float32))
            interp.invoke()
            iguales += int(interp.get_tensor(sal['index']).argmax() == pk[i])
            vistas += 1
    print(f'\nTFLite coincide con Keras en {iguales}/{vistas} imágenes de prueba')
    print(f'Modelo TFLite ({len(tflite) / 1e6:.1f} MB) exportado en {salida}')
    print(f'Reporte y matriz de confusión en {resultados}')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description='Entrena el clasificador de NutriFoto')
    p.add_argument('--dataset', default=str(BASE / 'dataset'))
    p.add_argument('--salida', default=str(BASE / 'assets' / 'model'))
    p.add_argument('--resultados', default=str(BASE / 'ml' / 'resultados'))
    p.add_argument('--epocas', type=int, default=15, help='épocas de la fase 1')
    p.add_argument('--epocas-ajuste', type=int, default=10, help='épocas del ajuste fino (0 = sin ajuste)')
    p.add_argument('--capas-ajuste', type=int, default=30, help='capas finales de MobileNetV2 que se ajustan')
    p.add_argument('--minimo', type=int, default=25, help='fotos mínimas por cada una de las 15 clases')
    main(p.parse_args())

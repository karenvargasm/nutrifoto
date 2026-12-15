"""
NutriFoto - Entrenamiento del clasificador de platos (v2).

Qué cambió respecto a la v1 y por qué:
  * Fotos casi idénticas (el mismo plato fotografiado varias veces) se agrupan y
    nunca quedan repartidas entre entrenamiento y prueba. Antes inflaban la precisión.
  * Con pocas fotos, ajustar MobileNetV2 completo sobreajusta. Ahora la red queda
    congelada y se entrena la capa final con MUCHAS versiones aumentadas de cada foto
    (recortes, giros, espejo, luz, color) y suavizado de etiquetas.
  * La precisión se mide con validación cruzada de 5 pliegues: cada foto se evalúa una
    vez sin haberla visto al entrenar, así el reporte usa TODAS las fotos y no solo 48.
  * Se comparan varias configuraciones y se exporta la mejor.
  * Entran todas las clases con al menos --minimo fotos (por defecto 10). Las demás se
    informan; la app ya lee labels.txt, así que funciona con cualquier subconjunto.

Salida:
  assets/model/nutrifoto_mobilenet.tflite, labels.txt, modelo_info.json
  ml/resultados/reporte_validacion_cruzada.txt, matriz_confusion.png, grupos_duplicados.json,
  nutrifoto_mobilenet.keras

Entrada del .tflite: float32 [1, 224, 224, 3], píxeles RGB 0-255 (igual que antes:
la app NO cambia). La normalización va dentro del modelo.

Uso:
    python ml/entrenar_modelo.py
    python ml/entrenar_modelo.py --minimo 25 --vistas 12
"""
import argparse
import json
import math
import random
from datetime import datetime
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers

BASE = Path(__file__).resolve().parent.parent
TAM = 224
SEMILLA = 42
EXT = {'.jpg', '.jpeg', '.png', '.bmp', '.webp'}

# Mismo orden que etiquetasModelo en lib/utilidades/clasificador_service.dart.
CLASES = [
    'saltena', 'tucumana', 'silpancho', 'pique_macho', 'sopa_mani',
    'chairo', 'fricase', 'majadito', 'sajta', 'anticucho',
    'charquekan', 'papa_rellena', 'api_pastel', 'pollo_broaster', 'ensalada',
]


# ---------------------------------------------------------------- red base
def cargar_base(respaldo: Path):
    """MobileNetV2 de ImageNet. Si no hay internet, la toma del modelo ya guardado."""
    try:
        base = keras.applications.MobileNetV2(input_shape=(TAM, TAM, 3), include_top=False, weights='imagenet')
        origen = 'ImageNet (descarga oficial de Keras)'
    except Exception as e:
        if not respaldo.exists():
            raise SystemExit(f'No se pudieron descargar los pesos de ImageNet ({e}) y no existe {respaldo}.')
        guardado = keras.models.load_model(respaldo, compile=False)
        base = next(c for c in guardado.layers if isinstance(c, keras.Model) and 'mobilenetv2' in c.name)
        origen = f'MobileNetV2 tomada del modelo guardado {respaldo.name} (sin internet)'
    base.trainable = False
    return base, origen


def extractor(base):
    entrada = keras.Input(shape=(TAM, TAM, 3))
    x = layers.Rescaling(1 / 127.5, offset=-1)(entrada)  # = preprocess_input de MobileNetV2
    x = base(x, training=False)
    return keras.Model(entrada, layers.GlobalAveragePooling2D()(x))


# ---------------------------------------------------------------- imágenes
def abrir(ruta):
    return ImageOps.exif_transpose(Image.open(ruta)).convert('RGB')


def vista_app(im):
    """Igual que la app: la foto completa redimensionada (sin recortar) a 224x224, 0-255."""
    return tf.image.resize(np.asarray(im, dtype=np.float32), (TAM, TAM)).numpy()


def aumentar(im, rnd):
    w, h = im.size
    escala, prop = rnd.uniform(0.5, 1.0), math.exp(rnd.uniform(math.log(0.75), math.log(1.33)))
    cw, ch = min(w, int(w * math.sqrt(escala * prop))), min(h, int(h * math.sqrt(escala / prop)))
    x, y = rnd.randint(0, w - cw), rnd.randint(0, h - ch)
    im = im.crop((x, y, x + cw, y + ch))
    if rnd.random() < 0.5:
        im = ImageOps.mirror(im)
    if rnd.random() < 0.3:  # fotos tomadas desde arriba: cualquier orientación es válida
        im = im.rotate(rnd.choice([90, 180, 270]), expand=True)
    elif rnd.random() < 0.3:
        im = im.rotate(rnd.uniform(-15, 15), resample=Image.BILINEAR)
    im = ImageEnhance.Brightness(im).enhance(rnd.uniform(0.7, 1.3))
    im = ImageEnhance.Contrast(im).enhance(rnd.uniform(0.75, 1.25))
    im = ImageEnhance.Color(im).enhance(rnd.uniform(0.7, 1.3))
    return vista_app(im)


def leer_dataset(carpeta: Path, minimo: int):
    clases, rutas, etiquetas, excluidas, conteo = [], [], [], {}, {}
    for clase in CLASES:
        d = carpeta / clase
        fotos = sorted(p for p in d.glob('*') if p.suffix.lower() in EXT) if d.exists() else []
        conteo[clase] = len(fotos)
        if len(fotos) < minimo:
            excluidas[clase] = len(fotos)
            continue
        idx = len(clases)
        clases.append(clase)
        rutas += fotos
        etiquetas += [idx] * len(fotos)
    return clases, rutas, np.array(etiquetas), excluidas, conteo


def embeddings(ext, imagenes, lote=32):
    salida = []
    for i in range(0, len(imagenes), lote):
        salida.append(ext.predict(np.stack(imagenes[i:i + lote]), verbose=0))
    return np.concatenate(salida)


# ---------------------------------------------------------------- duplicados
def agrupar_duplicados(emb, umbral):
    """Une fotos casi idénticas (similitud coseno >= umbral) en un mismo grupo."""
    n = emb / np.linalg.norm(emb, axis=1, keepdims=True)
    sim = n @ n.T
    padre = list(range(len(emb)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    for i, j in zip(*np.where(np.triu(sim, 1) >= umbral)):
        padre[raiz(i)] = raiz(j)
    raices = [raiz(i) for i in range(len(emb))]
    ids = {r: k for k, r in enumerate(dict.fromkeys(raices))}
    return np.array([ids[r] for r in raices])


# ---------------------------------------------------------------- clasificador
def normalizar(x):
    return x / np.linalg.norm(x, axis=1, keepdims=True)


def entrenar_cabeza(x, y, n_clases, cfg, semilla=SEMILLA):
    """Capa final (softmax) sobre los embeddings. Devuelve (W, b)."""
    tf.keras.utils.set_random_seed(semilla)
    if cfg['l2norm']:
        x = normalizar(x) * cfg['escala']
    conteo = np.bincount(y, minlength=n_clases)
    pesos = (len(y) / (n_clases * np.maximum(conteo, 1)))[y]
    modelo = keras.Sequential([
        keras.Input(shape=(x.shape[1],)),
        layers.Dropout(cfg['dropout']),
        layers.Dense(n_clases, kernel_regularizer=keras.regularizers.l2(cfg['l2'])),
    ])
    modelo.compile(optimizer=keras.optimizers.Adam(cfg['tasa']),
                   loss=keras.losses.CategoricalCrossentropy(from_logits=True, label_smoothing=cfg['suavizado']))
    modelo.fit(x, keras.utils.to_categorical(y, n_clases), sample_weight=pesos,
               epochs=cfg['epocas'], batch_size=64, shuffle=True, verbose=0)
    w, b = modelo.layers[-1].get_weights()
    return w, b


def predecir(x, w, b, cfg):
    if cfg['l2norm']:
        x = normalizar(x) * cfg['escala']
    z = x @ w + b
    z = np.exp(z - z.max(1, keepdims=True))
    return z / z.sum(1, keepdims=True)


CONFIGS = {
    'A_sin_aumento': dict(aumento=False, l2norm=False, escala=1, dropout=0.3, l2=1e-4, suavizado=0.0, tasa=1e-3, epocas=60),
    'B_aumento': dict(aumento=True, l2norm=False, escala=1, dropout=0.3, l2=1e-4, suavizado=0.1, tasa=1e-3, epocas=40),
    'C_aumento_norm': dict(aumento=True, l2norm=True, escala=16, dropout=0.2, l2=1e-4, suavizado=0.1, tasa=1e-3, epocas=40),
}


def validacion_cruzada(e_plano, e_aum, y, grupos, n_clases, cfg, pliegues):
    from sklearn.model_selection import StratifiedGroupKFold
    prob = np.zeros((len(y), n_clases))
    skf = StratifiedGroupKFold(n_splits=pliegues, shuffle=True, random_state=SEMILLA)
    for k, (tr, te) in enumerate(skf.split(e_plano, y, grupos)):
        if cfg['aumento']:
            x = np.concatenate([e_plano[tr]] + [v[tr] for v in e_aum])
            yy = np.concatenate([y[tr]] * (1 + len(e_aum)))
        else:
            x, yy = e_plano[tr], y[tr]
        w, b = entrenar_cabeza(x, yy, n_clases, cfg)
        prob[te] = predecir(e_plano[te], w, b, cfg)
    return prob


# ---------------------------------------------------------------- reporte
def reporte(clases, y, prob, titulo):
    pred = prob.argmax(1)
    top3 = np.mean([y[i] in np.argsort(-prob[i])[:3] for i in range(len(y))])
    n = len(clases)
    m = np.zeros((n, n), dtype=int)
    for t, p in zip(y, pred):
        m[t, p] += 1
    conf = prob.max(1)
    lineas = [titulo,
              f'Precisión top-1: {np.mean(pred == y):.1%} | top-3: {top3:.1%} | {len(y)} fotos, {n} clases', '',
              'Con umbral de confianza (la app pide confirmar por debajo):']
    for u in (0.4, 0.6, 0.8):
        sel = conf >= u
        if sel.any():
            lineas.append(f'  confianza >= {u:.0%}: acierta {np.mean(pred[sel] == y[sel]):.1%} '
                          f'en el {sel.mean():.0%} de las fotos')
    lineas += ['', f'{"clase":16s} {"precision":>9s} {"recall":>7s} {"fotos":>6s}']
    for i, c in enumerate(clases):
        prec = m[i, i] / m[:, i].sum() if m[:, i].sum() else 0.0
        rec = m[i, i] / m[i, :].sum() if m[i, :].sum() else 0.0
        lineas.append(f'{c:16s} {prec:9.1%} {rec:7.1%} {m[i, :].sum():6d}')
    lineas += ['', 'Matriz de confusión (fila = real, columna = predicha):',
               ' ' * 16 + ''.join(f'{i:>4d}' for i in range(n))]
    for i, c in enumerate(clases):
        lineas.append(f'{i:2d} {c:13s}' + ''.join(f'{v:4d}' for v in m[i]))
    return '\n'.join(lineas), m, float(np.mean(pred == y)), float(top3)


def dibujar_matriz(m, clases, ruta, titulo):
    try:
        import matplotlib
        matplotlib.use('Agg')
        import matplotlib.pyplot as plt
    except ImportError:
        return
    filas = m / np.maximum(m.sum(1, keepdims=True), 1)
    fig, ax = plt.subplots(figsize=(9, 8))
    ax.imshow(filas, cmap='Greens', vmin=0, vmax=1)
    ax.set_xticks(range(len(clases)), clases, rotation=60, ha='right')
    ax.set_yticks(range(len(clases)), clases)
    for i in range(len(clases)):
        for j in range(len(clases)):
            if m[i, j]:
                ax.text(j, i, m[i, j], ha='center', va='center', fontsize=8,
                        color='white' if filas[i, j] > 0.6 else 'black')
    ax.set_xlabel('Predicho')
    ax.set_ylabel('Real')
    ax.set_title(titulo)
    fig.tight_layout()
    fig.savefig(ruta, dpi=130)
    plt.close(fig)


# ---------------------------------------------------------------- main
def main(a):
    tf.keras.utils.set_random_seed(SEMILLA)
    rnd = random.Random(SEMILLA)
    salida, resultados = Path(a.salida), Path(a.resultados)
    salida.mkdir(parents=True, exist_ok=True)
    resultados.mkdir(parents=True, exist_ok=True)
    respaldo = resultados / 'nutrifoto_mobilenet.keras'

    clases, rutas, y, excluidas, conteo = leer_dataset(Path(a.dataset), a.minimo)
    if len(clases) < 2:
        raise SystemExit('Se necesitan al menos 2 clases con fotos suficientes.')
    print(f'{len(clases)} clases, {len(rutas)} fotos:', {c: conteo[c] for c in clases})
    if excluidas:
        print(f'Excluidas (menos de {a.minimo} fotos):', excluidas)

    base, origen_base = cargar_base(respaldo)
    print('Red base:', origen_base)
    ext = extractor(base)

    print(f'Calculando embeddings: 1 vista de app + {a.vistas} vistas aumentadas por foto...')
    imagenes = [abrir(r) for r in rutas]
    e_plano = embeddings(ext, [vista_app(im) for im in imagenes])
    e_aum = [embeddings(ext, [aumentar(im, rnd) for im in imagenes]) for _ in range(a.vistas)]

    grupos = agrupar_duplicados(e_plano, a.umbral_duplicado)
    repetidos = {}
    for g in np.unique(grupos):
        miembros = np.where(grupos == g)[0]
        if len(miembros) > 1:
            repetidos[f'grupo_{len(repetidos) + 1}'] = [Path(rutas[i]).relative_to(BASE).as_posix() for i in miembros]
    print(f'Fotos casi idénticas agrupadas: {sum(len(v) for v in repetidos.values())} fotos en {len(repetidos)} grupos')
    (resultados / 'grupos_duplicados.json').write_text(json.dumps(repetidos, ensure_ascii=False, indent=1),
                                                       encoding='utf-8')

    print(f'\nValidación cruzada ({a.pliegues} pliegues, agrupando duplicados):')
    resultados_cfg = {}
    for nombre, cfg in CONFIGS.items():
        prob = validacion_cruzada(e_plano, e_aum, y, grupos, len(clases), cfg, a.pliegues)
        acc = float(np.mean(prob.argmax(1) == y))
        f1 = []
        for i in range(len(clases)):
            tp = np.sum((prob.argmax(1) == i) & (y == i))
            p_, r_ = tp / max(np.sum(prob.argmax(1) == i), 1), tp / max(np.sum(y == i), 1)
            f1.append(0 if tp == 0 else 2 * p_ * r_ / (p_ + r_))
        resultados_cfg[nombre] = (float(np.mean(f1)), acc, prob)
        print(f'  {nombre:16s} top-1 {acc:.1%}   F1 promedio por clase {np.mean(f1):.3f}')
    mejor = max(resultados_cfg, key=lambda k: resultados_cfg[k][0])
    cfg = CONFIGS[mejor]
    print('Mejor configuración:', mejor)

    titulo = (f'NutriFoto - validación cruzada {a.pliegues} pliegues ({datetime.now():%Y-%m-%d %H:%M})\n'
              f'Configuración elegida: {mejor}. Cada foto se evaluó sin haberla visto al entrenar;\n'
              f'las fotos casi idénticas se mantuvieron siempre en el mismo pliegue.')
    texto, m, top1, top3 = reporte(clases, y, resultados_cfg[mejor][2], titulo)
    texto += '\n\nComparación de configuraciones (top-1 / F1 promedio por clase):\n' + '\n'.join(
        f'  {k:16s} {v[1]:.1%} / {v[0]:.3f}' for k, v in resultados_cfg.items())
    if excluidas:
        texto += '\n\nClases que el modelo todavía NO reconoce (menos de %d fotos): %s' % (
            a.minimo, ', '.join(f'{c} ({n})' for c, n in excluidas.items()))
    print('\n' + texto)
    (resultados / 'reporte_validacion_cruzada.txt').write_text(texto + '\n', encoding='utf-8')
    dibujar_matriz(m, clases, resultados / 'matriz_confusion.png',
                   f'Validación cruzada: top-1 {top1:.1%}, {len(y)} fotos')

    # ---- modelo final: todas las fotos
    if cfg['aumento']:
        x = np.concatenate([e_plano] + e_aum)
        yy = np.concatenate([y] * (1 + len(e_aum)))
    else:
        x, yy = e_plano, y
    w, b = entrenar_cabeza(x, yy, len(clases), cfg)

    entrada = keras.Input(shape=(TAM, TAM, 3), name='imagen')
    z = layers.Rescaling(1 / 127.5, offset=-1, name='normalizar')(entrada)
    z = base(z, training=False)
    z = layers.GlobalAveragePooling2D(name='gap')(z)
    if cfg['l2norm']:
        z = layers.UnitNormalization(name='norma_l2')(z)
        z = layers.Rescaling(cfg['escala'], name='escala')(z)
    densa = layers.Dense(len(clases), activation='softmax', name='clases')
    z = densa(z)
    modelo = keras.Model(entrada, z, name='nutrifoto')
    densa.set_weights([w, b])
    modelo.save(respaldo)

    conv = tf.lite.TFLiteConverter.from_keras_model(modelo)
    conv.optimizations = [tf.lite.Optimize.DEFAULT]  # cuantización dinámica
    tflite = conv.convert()
    (salida / 'nutrifoto_mobilenet.tflite').write_bytes(tflite)
    (salida / 'labels.txt').write_text('\n'.join(clases) + '\n', encoding='utf-8')

    # Verificación: el .tflite debe coincidir con el modelo en Python
    interp = tf.lite.Interpreter(model_content=tflite)
    interp.allocate_tensors()
    ent, sal = interp.get_input_details()[0], interp.get_output_details()[0]
    esperado = predecir(e_plano, w, b, cfg).argmax(1)
    iguales = 0
    muestra = list(range(0, len(imagenes), max(1, len(imagenes) // 60)))
    for i in muestra:
        interp.set_tensor(ent['index'], vista_app(imagenes[i])[None].astype(np.float32))
        interp.invoke()
        iguales += int(interp.get_tensor(sal['index']).argmax() == esperado[i])
    print(f'\nTFLite coincide con el modelo en {iguales}/{len(muestra)} fotos')

    (salida / 'modelo_info.json').write_text(json.dumps({
        'generado': datetime.now().isoformat(timespec='seconds'),
        'entrada': [1, TAM, TAM, 3], 'tipo_entrada': 'float32',
        'normalizacion': 'ninguna: enviar píxeles RGB 0-255 (el modelo normaliza adentro)',
        'salida': f'softmax de {len(clases)} clases, en el orden de labels.txt',
        'metodo': f'MobileNetV2 congelada + capa final entrenada con {a.vistas} vistas aumentadas por foto ({mejor})',
        'red_base': origen_base,
        'evaluacion': f'validación cruzada de {a.pliegues} pliegues agrupando fotos casi idénticas',
        'precision_cv_top1': round(top1, 4),
        'precision_cv_top3': round(top3, 4),
        'fotos': int(len(y)),
        'fotos_por_clase': {c: conteo[c] for c in clases},
        'clases': clases,
        'clases_excluidas': excluidas,
    }, ensure_ascii=False, indent=2), encoding='utf-8')
    print(f'Modelo TFLite ({len(tflite) / 1e6:.1f} MB) exportado en {salida}')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description='Entrena el clasificador de NutriFoto')
    p.add_argument('--dataset', default=str(BASE / 'dataset'))
    p.add_argument('--salida', default=str(BASE / 'assets' / 'model'))
    p.add_argument('--resultados', default=str(BASE / 'ml' / 'resultados'))
    p.add_argument('--minimo', type=int, default=10, help='fotos mínimas para incluir una clase')
    p.add_argument('--vistas', type=int, default=15, help='vistas aumentadas por foto')
    p.add_argument('--pliegues', type=int, default=5, help='pliegues de la validación cruzada')
    p.add_argument('--umbral-duplicado', type=float, default=0.80, help='similitud para considerar dos fotos casi iguales')
    main(p.parse_args())

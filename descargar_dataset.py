"""
NutriFoto - Descarga y arma el dataset de platos bolivianos en tu computadora.

Qué hace:
  1. Copia tus fotos propias de  fotos_propias/<clase>/  (si existen).
  2. Descarga fotos con licencia libre de Wikimedia Commons.
  3. Descarga fotos de Bing filtradas por licencia Creative Commons (opcional).
  4. Limpia: descarta dañadas, muy pequeñas y duplicadas; reduce a 512 px.
  5. Guarda todo en  dataset/<clase>/  y un registro de autores y licencias en dataset/creditos.csv
  6. Copia unas fotos de muestra por clase a  assets/dataset/<clase>/  para que la app las muestre,
     y escribe assets/dataset/resumen.json con la cantidad de fotos por clase.

Uso (desde la carpeta del proyecto, en la terminal de VS Code):
    pip install requests pillow icrawler
    python descargar_dataset.py                 # 60 fotos web por plato, 8 muestras en la app
    python descargar_dataset.py --por-clase 100 --muestras 12
    python descargar_dataset.py --sin-bing      # solo Wikimedia Commons + fotos propias
    python descargar_dataset.py --clases tucumana fricase   # solo algunos platos

Después: revisa las carpetas de dataset/ y mueve las fotos que no sean el plato a
dataset_descartadas/<clase>/ (así no se vuelven a descargar);
vuelve a correr con  --solo-muestras  para actualizar la app sin descargar de nuevo.
"""
import argparse
import csv
import hashlib
import io
import json
import logging
import re
import shutil
import time
import unicodedata
from datetime import datetime
from pathlib import Path

import requests
from PIL import Image, ImageOps

BASE = Path(__file__).resolve().parent
DATASET = BASE / 'dataset'
PROPIAS = BASE / 'fotos_propias'
DESCARTADAS = BASE / 'dataset_descartadas'  # fotos revisadas a mano que NO son el plato
ASSETS = BASE / 'assets' / 'dataset'
EXT = {'.jpg', '.jpeg', '.png', '.webp', '.bmp'}
UA = {'User-Agent': 'NutriFoto-dataset/0.3 (proyecto universitario UCB; uso academico)'}

# clase -> (búsquedas en Wikimedia Commons, búsquedas en Bing)
# En Bing se agrega "comida"/"plato" para no traer personas (p. ej. el futbolista Piqué).
CLASES = {
    'saltena': (['salteña', 'salteña boliviana', 'saltenas Bolivia'], ['salteña boliviana comida', 'salteñas de pollo plato']),
    'tucumana': (['tucumanas', 'tucumanas Bolivia'], ['tucumanas bolivianas comida', 'tucumana frita rellena']),
    'silpancho': (['silpancho'], ['silpancho cochabambino plato', 'silpancho boliviano comida']),
    'pique_macho': (['pique macho', 'pique a lo macho'], ['pique macho comida boliviana', 'plato pique a lo macho cochabamba']),
    'sopa_mani': (['sopa de maní', 'peanut soup Bolivia'], ['sopa de maní boliviana plato', 'sopa de mani con papas fritas']),
    'chairo': (['chairo soup', 'chairo paceño'], ['sopa chairo paceño', 'chairo sopa boliviana plato']),
    'fricase': (['fricasé', 'fricasé Bolivia', 'fricase paceño'], ['fricasé paceño plato', 'fricase de cerdo boliviano']),
    'majadito': (['majadito'], ['majadito de charque plato', 'majadito boliviano comida']),
    'sajta': (['sajta de pollo', 'sajta'], ['sajta de pollo plato', 'sajta de pollo boliviana comida']),
    'anticucho': (['anticucho', 'anticuchos'], ['anticuchos bolivianos comida', 'anticucho con papa y maní']),
    'charquekan': (['charquekan', 'charque Bolivia plato'], ['charquekan orureño plato', 'charquekan comida boliviana']),
    'papa_rellena': (['papa rellena', 'papas rellenas'], ['papa rellena boliviana comida', 'papas rellenas fritas plato']),
    'api_pastel': (['api morado', 'api con pastel'], ['api con pastel desayuno boliviano', 'api morado con pastel comida']),
    'pollo_broaster': (['pollo frito con papas', 'fried chicken french fries'], ['pollo broaster con papas plato', 'pollo frito broaster comida']),
    'ensalada': (['ensalada mixta', 'mixed salad plate'], ['ensalada mixta plato', 'ensalada de lechuga y tomate plato']),
}

# En Commons solo se acepta una foto si su TÍTULO (sin tildes, en minúsculas) cumple esto.
# Evita lo que pasaba antes: loros "Amazona tucumana", glaciares de Argentina, bodas...
TITULO = {
    'saltena': r'saltena',
    'tucumana': r'tucumanas|tucumana.*boliv',
    'silpancho': r'sill?pancho',
    'pique_macho': r'pique',
    'sopa_mani': r'(sopa|soup|cazuela).*(mani|peanut)|(mani|peanut).*(sopa|soup)|sopademani',
    'chairo': r'chairo',
    'fricase': r'fricas',
    'majadito': r'majadito',
    'sajta': r'sajta',
    'anticucho': r'anticucho',
    'charquekan': r'charque|charqui',
    'papa_rellena': r'papas? rellenas?',
    'api_pastel': r'\bapi\b',
    'pollo_broaster': r'broaster|(pollo|chicken).*(frit|fried)|(frit|fried).*(pollo|chicken)',
    'ensalada': r'ensalada|salad',
}


def sin_tildes(texto):
    return unicodedata.normalize('NFKD', texto).encode('ascii', 'ignore').decode().lower().replace('_', ' ')


def limpiar_html(texto):
    return re.sub(r'<[^>]+>', '', texto or '').strip()


def huella(im):
    """Hash promedio 8x8: detecta la misma foto aunque cambie de tamaño."""
    g = im.convert('L').resize((8, 8))
    px = list(g.getdata())
    prom = sum(px) / 64
    return sum(1 << i for i, p in enumerate(px) if p > prom)


def distancia(a, b):
    return bin(a ^ b).count('1')


class Clase:
    def __init__(self, nombre):
        self.nombre = nombre
        self.carpeta = DATASET / nombre
        self.carpeta.mkdir(parents=True, exist_ok=True)
        self.huellas = self._huellas_de(self.carpeta)
        # Las fotos ya descartadas a mano no se vuelven a descargar.
        self.vetadas = self._huellas_de(DESCARTADAS / nombre)

    @staticmethod
    def _huellas_de(carpeta):
        huellas = []
        if carpeta.exists():
            for p in carpeta.iterdir():
                if p.suffix.lower() in EXT:
                    try:
                        huellas.append(huella(Image.open(p)))
                    except Exception:
                        pass
        return huellas

    def guardar(self, datos, fuente, url='', licencia='', autor=''):
        """Valida, limpia y guarda una imagen. Devuelve True si se agregó."""
        try:
            im = ImageOps.exif_transpose(Image.open(io.BytesIO(datos))).convert('RGB')
        except Exception:
            return False
        if min(im.size) < 150:
            return False
        h = huella(im)
        if any(distancia(h, o) <= 5 for o in self.huellas + self.vetadas):
            return False
        self.huellas.append(h)
        im.thumbnail((512, 512))
        n = len([p for p in self.carpeta.iterdir() if p.suffix.lower() in EXT])
        archivo = self.carpeta / f'{fuente}_{n:04d}_{hashlib.md5(datos).hexdigest()[:6]}.jpg'
        im.save(archivo, quality=90)
        CREDITOS.append([str(archivo.relative_to(BASE)).replace('\\', '/'), self.nombre, fuente, url, licencia, autor])
        return True


CREDITOS = []


def fotos_propias(c):
    origen = PROPIAS / c.nombre
    if not origen.exists():
        return 0
    n = 0
    for p in sorted(origen.iterdir()):
        if p.suffix.lower() in EXT and c.guardar(p.read_bytes(), 'propias', licencia='propia'):
            n += 1
    return n


def wikimedia(c, busquedas, limite):
    n = 0
    for q in busquedas:
        if n >= limite:
            break
        try:
            r = requests.get('https://commons.wikimedia.org/w/api.php', headers=UA, timeout=30, params={
                'action': 'query', 'format': 'json', 'generator': 'search', 'gsrnamespace': 6,
                'gsrsearch': f'{q} filetype:bitmap', 'gsrlimit': 40,
                'prop': 'imageinfo', 'iiprop': 'url|extmetadata', 'iiurlwidth': 800,
            })
            paginas = r.json().get('query', {}).get('pages', {}).values()
        except Exception as e:
            print(f'    Commons sin respuesta para "{q}": {e}')
            continue
        for pag in paginas:
            if n >= limite:
                break
            filtro = TITULO.get(c.nombre)
            if filtro and not re.search(filtro, sin_tildes(pag.get('title', ''))):
                continue  # el título no habla del plato: probablemente es otra cosa
            info = (pag.get('imageinfo') or [{}])[0]
            url = info.get('thumburl') or info.get('url')
            if not url:
                continue
            meta = info.get('extmetadata', {})
            licencia = limpiar_html(meta.get('LicenseShortName', {}).get('value'))
            autor = limpiar_html(meta.get('Artist', {}).get('value'))[:120]
            try:
                datos = requests.get(url, headers=UA, timeout=30).content
            except Exception:
                continue
            if c.guardar(datos, 'commons', info.get('descriptionurl', url), licencia, autor):
                n += 1
            time.sleep(0.2)
    return n


def bing(c, busquedas, limite, licencia):
    try:
        from icrawler.builtin import BingImageCrawler
    except ImportError:
        print('    (icrawler no está instalado: pip install icrawler)')
        return 0
    temporal = BASE / '_descarga_tmp' / c.nombre
    shutil.rmtree(temporal, ignore_errors=True)
    temporal.mkdir(parents=True, exist_ok=True)
    por_busqueda = max(10, limite // len(busquedas) + 10)
    for q in busquedas:
        try:
            crawler = BingImageCrawler(storage={'root_dir': str(temporal)}, log_level=logging.CRITICAL,
                                       downloader_threads=4)
            filtros = {'license': licencia} if licencia else None
            crawler.crawl(keyword=q, max_num=por_busqueda, filters=filtros, file_idx_offset='auto')
        except Exception as e:
            print(f'    Bing falló con "{q}": {e}')
    n = 0
    for p in sorted(temporal.iterdir()):
        if n >= limite:
            break
        if c.guardar(p.read_bytes(), 'web', licencia=licencia or 'sin filtro (uso académico)'):
            n += 1
    shutil.rmtree(BASE / '_descarga_tmp', ignore_errors=True)
    return n


def copiar_muestras(muestras):
    """Copia fotos de muestra a assets/dataset/<clase>/ y escribe resumen.json."""
    totales = {}
    for nombre in CLASES:
        origen = DATASET / nombre
        destino = ASSETS / nombre
        destino.mkdir(parents=True, exist_ok=True)
        for viejo in destino.iterdir():
            if viejo.suffix.lower() in EXT:
                viejo.unlink()
        fotos = sorted(p for p in origen.glob('*') if p.suffix.lower() in EXT) if origen.exists() else []
        fotos.sort(key=lambda p: (not p.name.startswith('propias'), p.name))  # primero las propias
        totales[nombre] = len(fotos)
        for i, p in enumerate(fotos[:muestras]):
            im = Image.open(p).convert('RGB')
            im.thumbnail((320, 320))
            im.save(destino / f'{nombre}_{i:02d}.jpg', quality=85)
    resumen = {'generado': datetime.now().isoformat(timespec='seconds'), 'clases': totales}
    (ASSETS / 'resumen.json').write_text(json.dumps(resumen, ensure_ascii=False, indent=2), encoding='utf-8')
    return totales


def guardar_creditos():
    if not CREDITOS:
        return
    ruta = DATASET / 'creditos.csv'
    nuevo = not ruta.exists()
    with open(ruta, 'a', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        if nuevo:
            w.writerow(['archivo', 'clase', 'fuente', 'url', 'licencia', 'autor'])
        w.writerows(CREDITOS)


def main():
    ap = argparse.ArgumentParser(description='Arma el dataset de NutriFoto')
    ap.add_argument('--por-clase', type=int, default=60, help='fotos web nuevas por plato (Commons + Bing)')
    ap.add_argument('--muestras', type=int, default=8, help='fotos por plato que se copian a la app')
    ap.add_argument('--sin-bing', action='store_true', help='no usar Bing, solo Wikimedia Commons')
    ap.add_argument('--sin-filtro-licencia', action='store_true',
                    help='Bing sin filtro Creative Commons (solo para uso académico)')
    ap.add_argument('--solo-muestras', action='store_true', help='no descargar; solo actualizar la app')
    ap.add_argument('--clases', nargs='+', choices=list(CLASES), metavar='CLASE',
                    help='descargar solo estos platos (por defecto, todos)')
    args = ap.parse_args()

    if not args.solo_muestras:
        print(f'Dataset en: {DATASET}\n')
        for nombre, (q_commons, q_bing) in CLASES.items():
            if args.clases and nombre not in args.clases:
                continue
            c = Clase(nombre)
            antes = len(c.huellas)
            propias = fotos_propias(c)
            commons = wikimedia(c, q_commons, args.por_clase)
            web = 0
            if not args.sin_bing and commons < args.por_clase:
                licencia = None if args.sin_filtro_licencia else 'creativecommons'
                web = bing(c, q_bing, args.por_clase - commons, licencia)
            total = len(c.huellas)
            print(f'{nombre:15s} +{propias:3d} propias  +{commons:3d} Commons  +{web:3d} web   = {total:4d} (antes {antes})')
            guardar_creditos()
            CREDITOS.clear()

    totales = copiar_muestras(args.muestras)
    print('\nFotos por plato en dataset/:')
    for nombre, n in totales.items():
        aviso = '  <- pocas: agrega fotos propias' if n < 40 else ''
        print(f'  {nombre:15s} {n:4d}{aviso}')
    print(f'\nTotal: {sum(totales.values())} imágenes. Muestras copiadas a {ASSETS}')
    print('Revisa dataset/ y mueve lo que no sea el plato a dataset_descartadas/<clase>/; luego:'
          '  python descargar_dataset.py --solo-muestras')


if __name__ == '__main__':
    main()

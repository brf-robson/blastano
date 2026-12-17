#!/usr/bin/env python3
"""Gera os pacotes de tradução da Bíblia usados pelo app (Etapa 1.3).

Baixa as fontes em commits fixos e grava um arquivo por tradução em
``app/assets/bible/<id>.tsv.gz``. Cada linha do TSV é::

    livro<TAB>capítulo<TAB>versículo<TAB>texto

* ``livro`` vai de 1 (Gênesis) a 66 (Apocalipse), na ordem protestante.
* ``versículo`` 0 é o título do capítulo (os títulos dos Salmos), quando há.
* A versificação é a usual das Bíblias em português (31.102 versículos).

Só entram traduções que podem ser redistribuídas legalmente. Veja
``app/assets/bible/LICENSES.md`` e ``docs/biblia.md``.

Uso (na raiz do repositório)::

    python3 tools/bible/build_bible_assets.py

Para usar cópias locais das fontes, passe ``--blivre <pasta textos/f4/tr>``
e/ou ``--jfaal <arquivo .json>``.
"""

import argparse
import gzip
import hashlib
import io
import json
import re
import sys
import unicodedata
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'app' / 'assets' / 'bible'

# Bíblia Livre (BLIVRE), tag 2018.2.0, Novo Testamento do Textus Receptus.
BLIVRE_COMMIT = 'a386942daee9984c654ebc8cea95ec9d3661b183'
BLIVRE_URL = ('https://raw.githubusercontent.com/blivre/BibliaLivre/'
              f'{BLIVRE_COMMIT}/textos/f4/tr/{{name}}.txt')
BLIVRE_FILES = (
    'gen exod lev num deut jos juiz rute 1sa 2sa 1rs 2rs 1crn 2crn esd nee '
    'est jo sal prov ecl cant isa jer lam eze dan ose joel amos oba jon miq '
    'naum hab sof ageu zac mal mat mar luc joao atos rom 1cor 2cor gal efes '
    'fil col 1tes 2tes 1tim 2tim tito flm heb tiag 1ped 2ped 1joao 2joao '
    '3joao jud apo'
).split()

# JFAAL (João Ferreira de Almeida Atualizada Livre), setembro de 2024.
JFAAL_COMMIT = '5d41ae97bbe1fee9c48d8a3a36404addbb149621'
JFAAL_URL = ('https://raw.githubusercontent.com/BibliaJFAAL/JFAAL/'
             f'{JFAAL_COMMIT}/atualizada/1911-JFAAtualizadaLivre.json')

EXPECTED_VERSES = 31102


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(url, timeout=60) as response:
        return response.read()


def clean(text: str) -> str:
    """Junta linhas, tira espaços sobrando e normaliza para NFC."""
    text = unicodedata.normalize('NFC', text)
    text = re.sub(r'\s+', ' ', text).strip()
    text = re.sub(r' +([,.;:!?)\]”’])', r'\1', text)
    text = re.sub(r'([(\[“‘]) +', r'\1', text)
    return text


def parse_blivre(raw: str, name: str) -> dict:
    """Lê um livro no formato F4 da Bíblia Livre."""
    raw = raw.lstrip('\ufeff')
    # Notas de rodapé e referências cruzadas ficam de fora do texto.
    raw = re.sub(r'\\(fn|ref)[ \t]*\n.*?\\\*\1[ \t]*$', ' ', raw,
                 flags=re.S | re.M)
    # Palavras acrescentadas pelos tradutores (itálico nas Bíblias
    # impressas): mantidas no texto, sem marcação.
    raw = re.sub(r'\\added\s*\n(.*?)\n\\\*added', r' \1 ', raw, flags=re.S)
    if name == 'zac':
        raw = raw.replace('tamb~em', 'também')  # erro de digitação da fonte

    verses = {}
    pending_title = None
    current = None
    tokens = re.split(r'^(\\\*?[a-z-]+)(?:[ \t]+(\S+))?[ \t]*$', raw, flags=re.M)
    # tokens: [texto, marcador, argumento, texto, marcador, argumento, ...]
    for i in range(1, len(tokens), 3):
        marker, arg, body = tokens[i], tokens[i + 1], tokens[i + 2]
        if marker == '\\v':
            _, chapter, verse = arg.split('.')
            current = (int(chapter), int(verse))
            if pending_title is not None:
                verses[(current[0], 0)] = clean(pending_title)
                pending_title = None
            verses[current] = clean(body)
        elif marker == '\\psalm-title':
            pending_title = body
        elif marker.startswith('\\*'):
            # Fim de bloco: o que vier depois continua o versículo atual.
            if current is not None and body.strip():
                verses[current] = clean(verses[current] + ' ' + body)
        # Outros marcadores abrem o cabeçalho do livro (nome, abreviação):
        # o conteúdo deles não entra no texto.
    return verses


def build_blivre(local: Path | None) -> list:
    rows = []
    for number, name in enumerate(BLIVRE_FILES, 1):
        if local:
            raw = (local / f'{name}.txt').read_text(encoding='utf-8-sig')
        else:
            raw = fetch(BLIVRE_URL.format(name=name)).decode('utf-8-sig')
        for (chapter, verse), text in sorted(parse_blivre(raw, name).items()):
            rows.append((number, chapter, verse, text))
    return rows


def build_jfaal(local: Path | None) -> list:
    data = local.read_bytes() if local else fetch(JFAAL_URL)
    books = json.loads(data)['books']
    rows = []
    for number, book in enumerate(books, 1):
        assert book['nr'] == number, book['name']
        for chapter in book['chapters']:
            for verse in chapter['verses']:
                rows.append((number, verse['chapter'], verse['verse'],
                             clean(verse['text'])))
    return rows


def write(translation_id: str, rows: list) -> None:
    verses = [r for r in rows if r[2] > 0]
    if len(verses) != EXPECTED_VERSES:
        sys.exit(f'{translation_id}: {len(verses)} versículos, '
                 f'esperado {EXPECTED_VERSES}')
    empty = [r[:3] for r in rows if not r[3]]
    if empty:
        sys.exit(f'{translation_id}: versículos vazios {empty[:5]}')
    if any('\t' in r[3] or '\n' in r[3] or '\\' in r[3] for r in rows):
        sys.exit(f'{translation_id}: sobrou marcação no texto')

    body = ''.join(f'{b}\t{c}\t{v}\t{t}\n' for b, c, v, t in rows)
    buffer = io.BytesIO()
    # mtime=0 deixa o arquivo idêntico a cada execução.
    with gzip.GzipFile(fileobj=buffer, mode='wb', mtime=0, compresslevel=9,
                       filename='') as gz:
        gz.write(body.encode('utf-8'))
    path = OUT / f'{translation_id}.tsv.gz'
    path.write_bytes(buffer.getvalue())
    digest = hashlib.sha256(body.encode('utf-8')).hexdigest()
    titles = len(rows) - len(verses)
    print(f'{path.relative_to(ROOT)}: {len(verses)} versículos, '
          f'{titles} títulos, sha256 do TSV {digest}')


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--blivre', type=Path,
                        help='pasta local com textos/f4/tr da Bíblia Livre')
    parser.add_argument('--jfaal', type=Path,
                        help='arquivo local 1911-JFAAtualizadaLivre.json')
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    write('blivre', build_blivre(args.blivre))
    write('jfaal', build_jfaal(args.jfaal))


if __name__ == '__main__':
    main()

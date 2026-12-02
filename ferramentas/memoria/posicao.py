"""Lado do PC da posição (fragmento, palavra): lê um EPUB e dá o texto de cada fragmento.

A contagem tem de ser igual à de fuxico/posicao.lua.

  python3 -I ferramentas/memoria/posicao.py livro.epub
"""
import html.parser
import posixpath
import re
import sys
import urllib.parse
import xml.etree.ElementTree as ET
import zipfile

# Os mesmos separadores de fuxico/posicao.lua.
SEPARADOR = re.compile("[ \t\n\r\v\f  -     　]+")

# Estas etiquetas não separam palavras: <i>Cap</i>itu é uma palavra só.
EM_LINHA = {
    "a", "abbr", "acronym", "b", "bdi", "bdo", "big", "cite", "code", "data", "del", "dfn", "em",
    "font", "i", "ins", "kbd", "mark", "q", "s", "samp", "small", "span", "strike", "strong",
    "sub", "sup", "time", "tt", "u", "var", "wbr", "img",
}
IGNORADAS = {"head", "script", "style"}


def contar_palavras(texto):
    return sum(1 for p in SEPARADOR.split(texto) if p)


class _Texto(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.partes = []
        self.ignorando = 0

    def handle_starttag(self, tag, attrs):
        if tag in IGNORADAS:
            self.ignorando += 1
        if tag not in EM_LINHA:
            self.partes.append("\n")

    def handle_startendtag(self, tag, attrs):
        # XHTML: <a/> e <br/> abrem e fecham.
        if tag not in EM_LINHA:
            self.partes.append("\n")

    def handle_endtag(self, tag):
        if tag in IGNORADAS and self.ignorando:
            self.ignorando -= 1
        if tag not in EM_LINHA:
            self.partes.append("\n")

    def handle_data(self, data):
        if not self.ignorando:
            self.partes.append(data)


def texto_do_html(codigo):
    # <title/> e <script/> são válidos em XHTML, mas o leitor de HTML esperaria o fechamento.
    codigo = re.sub(r"<(title|script|style)\b([^>]*)/>", r"<\1\2></\1>", codigo)
    leitor = _Texto()
    leitor.feed(codigo)
    leitor.close()
    return "".join(leitor.partes)


def fragmentos(caminho):
    """Textos dos fragmentos, na ordem do spine. O primeiro é o fragmento 1."""
    with zipfile.ZipFile(caminho) as z:
        nomes = set(z.namelist())
        raiz = ET.fromstring(z.read("META-INF/container.xml"))
        opf = next(e for e in raiz.iter() if e.tag.endswith("}rootfile")).get("full-path")
        pasta = posixpath.dirname(opf)
        pacote = ET.fromstring(z.read(opf))
        itens = {e.get("id"): e for e in pacote.iter() if e.tag.endswith("}item")}
        textos = []
        for ref in (e for e in pacote.iter() if e.tag.endswith("}itemref")):
            item = itens.get(ref.get("idref"))
            if item is None or item.get("media-type") != "application/xhtml+xml":
                continue
            nome = posixpath.normpath(posixpath.join(pasta, urllib.parse.unquote(item.get("href"))))
            if nome in nomes:
                textos.append(texto_do_html(z.read(nome).decode("utf-8-sig", errors="replace")))
        return textos


if __name__ == "__main__":
    for n, texto in enumerate(fragmentos(sys.argv[1]), 1):
        print(n, contar_palavras(texto))

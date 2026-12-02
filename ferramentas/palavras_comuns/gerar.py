"""
Gera fuxico/palavras_comuns.lua: palavras que, em português, quase nunca são nome próprio.

Uso: python -I ferramentas/palavras_comuns/gerar.py <pasta com EPUBs> [mais pastas...]

A regra é a mesma do "parece nome" do Fuxico, só que aplicada a muitos livros de uma vez.
Para cada palavra, conta quantas vezes ela aparece no meio de uma frase:
- em minúscula ("eu lhe agradeço a visita");
- com maiúscula ("falou com Rosa").
Entra na lista a palavra que aparece bastante em minúscula e quase nunca com maiúscula no
meio da frase. Assim "Rosa" fica de fora se algum livro tiver uma personagem Rosa, e a
lista de EXCECOES abaixo cobre nomes que são palavras comuns e podem não ter aparecido.

Só as palavras vão para o arquivo gerado, sem contagem nem trecho de livro.
"""

import html.parser
import re
import sys
import zipfile
from collections import Counter
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "fuxico" / "palavras_comuns.lua"

# Quantas vezes, no mínimo, a palavra tem de aparecer em minúscula no meio da frase.
MINIMO_MINUSCULA = 3
# Em quantos livros diferentes, no mínimo (evita palavras de um livro só).
MINIMO_LIVROS = 2
# Fração máxima de vezes com maiúscula no meio da frase.
MAXIMO_MAIUSCULA = 0.05
# Tamanho máximo da lista, das mais frequentes para as menos.
MAXIMO_PALAVRAS = 12000

# Palavras comuns que também são nomes de gente ou de lugar. Nunca entram na lista.
EXCECOES = set("""
    rosa clara luz vitória graça graças paz branca neves aurora celeste dores glória conceição
    pérola flor mar rei rainha jardim campos pereira oliveira silva santos souza sousa costa
    machado ferreira carvalho ribeiro rocha lima leite barbosa pinto moura cruz ramos fonseca
    bento cândido amado esperança fé caridade luzia pastor marinho lobo leão coelho raposa
    pombo pássaro morais prado vale monte serra rios fontes franco severo justo inocêncio
    natal páscoa estrela sol lua dia noite verão inverno primavera outono céu terra brasil
    norte sul leste oeste santa santo são dom dona senhor senhora doutor doutora capitão padre
    irmão irmã madre frei tio tia vovó vovô mamãe papai mãe pai
    general coronel major tenente sargento presidente professor professora mestre
""".split())

PALAVRA = re.compile(r"[^\W\d_]+(?:[-'’][^\W\d_]+)*")
INICIO = set(".!?…:;—–“«\"(") | {"‘"}
BLOCOS = {"p", "div", "h1", "h2", "h3", "h4", "h5", "h6", "li", "br", "blockquote", "td", "tr", "title", "section"}


class Paragrafos(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.paragrafos = []
        self.atual = []
        self.ignorar = 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "head"):
            self.ignorar += 1
        elif tag in BLOCOS:
            self.fechar()

    def handle_endtag(self, tag):
        if tag in ("script", "style", "head"):
            self.ignorar = max(0, self.ignorar - 1)
        elif tag in BLOCOS:
            self.fechar()

    def handle_data(self, dados):
        if not self.ignorar:
            self.atual.append(dados)

    def fechar(self):
        texto = re.sub(r"\s+", " ", "".join(self.atual)).strip()
        if texto:
            self.paragrafos.append(texto)
        self.atual = []


def paragrafos_do_epub(caminho):
    with zipfile.ZipFile(caminho) as z:
        for nome in z.namelist():
            if nome.lower().endswith((".xhtml", ".html", ".htm")):
                leitor = Paragrafos()
                leitor.feed(z.read(nome).decode("utf-8", errors="replace"))
                leitor.fechar()
                yield from leitor.paragrafos


def inicio_de_frase(antes):
    antes = antes.rstrip()
    return antes == "" or antes[-1] in INICIO


def contar(livros):
    minuscula, maiuscula, em_livros = Counter(), Counter(), Counter()
    for livro in livros:
        vistas = set()
        for paragrafo in paragrafos_do_epub(livro):
            for m in PALAVRA.finditer(paragrafo):
                palavra = m.group()
                if inicio_de_frase(paragrafo[: m.start()]) or palavra.isupper():
                    continue
                chave = palavra.lower()
                if palavra[0].islower():
                    minuscula[chave] += 1
                    vistas.add(chave)
                else:
                    maiuscula[chave] += 1
        em_livros.update(vistas)
    return minuscula, maiuscula, em_livros


def escolher(minuscula, maiuscula, em_livros):
    escolhidas = []
    for palavra, n in minuscula.most_common():
        if n < MINIMO_MINUSCULA:
            break
        if len(palavra) < 2 or palavra in EXCECOES or em_livros[palavra] < MINIMO_LIVROS:
            continue
        if maiuscula[palavra] / (n + maiuscula[palavra]) > MAXIMO_MAIUSCULA:
            continue
        escolhidas.append(palavra)
        if len(escolhidas) >= MAXIMO_PALAVRAS:
            break
    return sorted(escolhidas)


def gravar(palavras, n_livros):
    linhas, linha = [], ""
    for p in palavras:
        if len(linha) + len(p) + 1 > 100:
            linhas.append(linha)
            linha = ""
        linha = (linha + " " + p).strip()
    linhas.append(linha)
    corpo = "\n".join(linhas)
    assert "]]" not in corpo
    SAIDA.write_text(
        "-- Gerado por ferramentas/palavras_comuns/gerar.py. Não editar à mão.\n"
        f"-- {len(palavras)} palavras que quase nunca são nome próprio, tiradas de {n_livros} livros.\n"
        f"return [[\n{corpo}\n]]\n",
        encoding="utf-8",
        newline="\n",
    )


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    livros = [p for pasta in sys.argv[1:] for p in Path(pasta).iterdir() if p.suffix.lower() == ".epub"]
    minuscula, maiuscula, em_livros = contar(livros)
    palavras = escolher(minuscula, maiuscula, em_livros)
    gravar(palavras, len(livros))
    print(f"{len(livros)} livros, {len(palavras)} palavras -> {SAIDA.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()

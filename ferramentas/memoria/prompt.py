"""Gera fuxico/prompt.lua a partir de prompts/memoria-aos-poucos.md.

  python3 -I ferramentas/memoria/prompt.py            grava o arquivo
  python3 -I ferramentas/memoria/prompt.py --conferir  só confere se está em dia
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
ORIGEM = RAIZ / "prompts" / "memoria-aos-poucos.md"
DESTINO = RAIZ / "fuxico" / "prompt.lua"


def gerar():
    md = ORIGEM.read_text(encoding="utf-8").replace("\r\n", "\n")
    versao = re.search(r"^# Prompt (v[\d.]+)", md, re.M).group(1)
    blocos = re.findall(r"```\n(.*?)```", md, re.S)

    def achar(comeco):
        return next(b for b in blocos if b.startswith(comeco)).strip()

    partes = {
        "instrucoes": achar("Você escreve"),
        "pedido": achar("BLOCO {{n}}"),
        "correcao": achar("A resposta precisa"),
    }
    linhas = ["-- Gerado por ferramentas/memoria/prompt.py a partir de prompts/memoria-aos-poucos.md.",
              "-- Não editar aqui.", "return {", f'    versao = "{versao}",']
    for nome, texto in partes.items():
        assert "]==]" not in texto
        linhas.append(f"    {nome} = [==[\n{texto}]==],")
    return "\n".join(linhas + ["}", ""])


if __name__ == "__main__":
    if "--conferir" in sys.argv:
        em_dia = DESTINO.exists() and DESTINO.read_text(encoding="utf-8").replace("\r\n", "\n") == gerar()
        sys.exit(0 if em_dia else "fuxico/prompt.lua não está em dia: rode ferramentas/memoria/prompt.py")
    DESTINO.write_text(gerar(), encoding="utf-8", newline="\n")
    print("ok")

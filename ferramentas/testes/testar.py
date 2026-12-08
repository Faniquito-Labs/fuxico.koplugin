"""Confere a sintaxe de todos os .lua e roda os testes da lógica sem IA (fuxico/semia.lua),
do catálogo de tradução próprio (fuxico/traducao.lua) da posição (fuxico/posicao.lua),
da divisão em blocos (fuxico/blocos.lua), da memória (fuxico/memoria.lua) e da conversa com a IA (fuxico/gerador.lua),
esta com respostas simuladas e sem rede.

Precisa do pacote lupa (Lua dentro do Python):
  python3 -m venv .venv && .venv/bin/pip install lupa
  .venv/bin/python -I ferramentas/testes/testar.py

Usa Lua 5.1, a versão de linguagem do LuaJIT que o KOReader usa. As telas dependem
do KOReader e não rodam aqui: só a sintaxe delas é conferida.
"""
import hashlib
import json
import os
import pathlib
import subprocess
import sys
import tempfile

from lupa import lua51

RAIZ = pathlib.Path(__file__).resolve().parents[2]
TESTES = pathlib.Path(__file__).with_name("semia_spec.lua")
TESTES_TRADUCAO = pathlib.Path(__file__).with_name("traducao_spec.lua")
TESTES_ZEN = pathlib.Path(__file__).with_name("integracao_zen_spec.lua")
TESTES_POSICAO = pathlib.Path(__file__).with_name("posicao_spec.lua")
TESTES_BLOCOS = pathlib.Path(__file__).with_name("blocos_spec.lua")
TESTES_MEMORIA = pathlib.Path(__file__).with_name("memoria_spec.lua")
TESTES_IA = pathlib.Path(__file__).with_name("ia_spec.lua")
TESTES_LIDAS = pathlib.Path(__file__).with_name("lidas_spec.lua")
GERAR_PROMPT = RAIZ / "ferramentas" / "memoria" / "prompt.py"


def para_python(valor):
    """Tabela do Lua para Python, para imitar o json do KOReader."""
    if not hasattr(valor, "keys"):
        return valor
    chaves = list(valor.keys())
    if all(isinstance(c, int) for c in chaves):
        return [para_python(valor[c]) for c in sorted(chaves)]
    return {c: para_python(valor[c]) for c in chaves}


def testar_memoria(lua):
    lua.globals().py_encode = lambda v: json.dumps(para_python(v), ensure_ascii=False)
    lua.globals().py_decode = lambda s: lua.table_from(json.loads(s), recursive=True)
    # No Windows, o os.rename não troca um arquivo que já existe; no Kindle, troca.
    lua.globals().py_rename = lambda a, b: os.replace(a, b) or True
    lua.execute("""
        os.rename = py_rename
        package.preload["json"] = function() return { encode = py_encode, decode = py_decode } end
        package.preload["util"] = function() return { makePath = function() return true end } end
        package.preload["ffi/util"] = function() return { fsyncOpenedFile = function() end } end
    """)
    with tempfile.TemporaryDirectory() as pasta:
        arquivo = pathlib.Path(pasta, "memoria.json").as_posix()
        return lua.execute(TESTES_MEMORIA.read_text(encoding="utf-8"), arquivo)


def conferir_sintaxe(lua):
    carregar = lua.eval("function(codigo, nome) local f, erro = loadstring(codigo, nome); return erro end")
    erros = []
    arquivos = [p for p in sorted(RAIZ.rglob("*.lua")) if ".venv" not in p.parts]
    for arquivo in arquivos:
        erro = carregar(arquivo.read_text(encoding="utf-8"), "@" + arquivo.relative_to(RAIZ).as_posix())
        if erro:
            erros.append(erro)
    return len(arquivos), erros


def main():
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    total, erros = conferir_sintaxe(lua)
    print(f"sintaxe: {total} arquivos, {len(erros)} com erro")
    for e in erros:
        print("  " + e)

    lua.execute(f"package.path = {str(RAIZ) + '/?.lua'!r} .. ';' .. package.path")
    lua.globals().py_minusculo = lambda s: s.lower()
    lua.execute('package.preload["ffi/utf8proc"] = function() return { lowercase = py_minusculo } end')
    falhas = lua.execute(TESTES.read_text(encoding="utf-8"))
    falhas = list(falhas.values()) if falhas else []
    print(f"semia: {len(falhas)} falha(s)")
    for f in falhas:
        print("  " + f)

    lua.execute("""
        package.preload["logger"] = function() return { info = function() end, warn = function() end } end
        package.preload["gettext"] = function()
            return setmetatable({
                current_lang = "C",
                ngettext = function(s, p, n) if n == 1 then return s end return p end,
            }, { __call = function(_, s) return s end })
        end
    """)
    falhas_traducao = lua.execute(TESTES_TRADUCAO.read_text(encoding="utf-8"), str(RAIZ))
    falhas_traducao = list(falhas_traducao.values()) if falhas_traducao else []
    print(f"tradução: {len(falhas_traducao)} falha(s)")
    for f in falhas_traducao:
        print("  " + f)
    falhas_zen = lua.execute(TESTES_ZEN.read_text(encoding="utf-8"))
    falhas_zen = list(falhas_zen.values()) if falhas_zen else []
    print(f"integração com o Zen OS: {len(falhas_zen)} falha(s)")
    for f in falhas_zen:
        print("  " + f)
    falhas_posicao = lua.execute(TESTES_POSICAO.read_text(encoding="utf-8"))
    falhas_posicao = list(falhas_posicao.values()) if falhas_posicao else []
    print(f"posição: {len(falhas_posicao)} falha(s)")
    for f in falhas_posicao:
        print("  " + f)
    lua.globals().py_sha1 = lambda s: hashlib.sha1(s.encode("utf-8")).hexdigest()
    lua.execute('package.preload["ffi/sha2"] = function() return { sha1 = py_sha1 } end')
    falhas_blocos = lua.execute(TESTES_BLOCOS.read_text(encoding="utf-8"))
    falhas_blocos = list(falhas_blocos.values()) if falhas_blocos else []
    print(f"blocos: {len(falhas_blocos)} falha(s)")
    for f in falhas_blocos:
        print("  " + f)
    falhas_memoria = testar_memoria(lua)
    falhas_memoria = list(falhas_memoria.values()) if falhas_memoria else []
    print(f"memória: {len(falhas_memoria)} falha(s)")
    for f in falhas_memoria:
        print("  " + f)
    falhas_ia = lua.execute(TESTES_IA.read_text(encoding="utf-8"))
    falhas_ia = list(falhas_ia.values()) if falhas_ia else []
    if subprocess.run([sys.executable, "-I", str(GERAR_PROMPT), "--conferir"], capture_output=True).returncode:
        falhas_ia.append("fuxico/prompt.lua não está em dia: rode ferramentas/memoria/prompt.py")
    print(f"IA: {len(falhas_ia)} falha(s)")
    for f in falhas_ia:
        print("  " + f)
    falhas_lidas = lua.execute(TESTES_LIDAS.read_text(encoding="utf-8"))
    falhas_lidas = list(falhas_lidas.values()) if falhas_lidas else []
    print(f"parei aqui e página mais lida: {len(falhas_lidas)} falha(s)")
    for f in falhas_lidas:
        print("  " + f)
    return 1 if (erros or falhas or falhas_traducao or falhas_zen or falhas_posicao or falhas_blocos
                 or falhas_memoria or falhas_ia or falhas_lidas) else 0


if __name__ == "__main__":
    sys.exit(main())

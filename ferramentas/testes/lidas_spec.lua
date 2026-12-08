local falhas = {}

local function igual(nome, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %q, veio %q", nome, tostring(esperado), tostring(obtido)))
    end
end

local MaisLida = require("fuxico/mais_lida")
local PareiAqui = require("fuxico/parei_aqui")

local ref, acao = MaisLida.avaliar(nil, 5, 6)
igual("primeira vez guarda a atual", ref, 6)
igual("primeira vez sem botão", acao, nil)

ref, acao = MaisLida.avaliar(10, 10, 11)
igual("virar para frente avança a referência", ref, 11)
igual("virar para frente sem botão", acao, nil)

ref, acao = MaisLida.avaliar(10, 10, 12)
igual("duas páginas ainda é leitura", ref, 12)
igual("duas páginas sem botão", acao, nil)

ref, acao = MaisLida.avaliar(10, 10, 9)
igual("reler a página anterior não mexe", ref, 10)
igual("reler a página anterior sem botão", acao, nil)

ref, acao = MaisLida.avaliar(10, 5, 6)
igual("lendo atrás da referência, ela fica", ref, 10)
igual("lendo atrás da referência, sem botão", acao, nil)

ref, acao = MaisLida.avaliar(10, 10, 4)
igual("pular para trás guarda a referência", ref, 10)
igual("pular para trás oferece a volta", acao, "voltar")

ref, acao = MaisLida.avaliar(10, 10, 40)
igual("pular para frente não conta como lido", ref, 10)
igual("pular para frente oferece a volta", acao, "voltar")

ref, acao = MaisLida.avaliar(10, 3, 10)
igual("pular até a referência não oferece nada", acao, nil)

igual("chegou na referência", MaisLida.chegou(10, 10), true)
igual("passou da referência", MaisLida.chegou(10, 11), true)
igual("ainda antes da referência", MaisLida.chegou(10, 9), false)
igual("sem referência", MaisLida.chegou(nil, 9), false)

igual("avançar depois da palavra limpa", PareiAqui.deveLimpar(50, 51), true)
igual("na página da palavra fica", PareiAqui.deveLimpar(50, 50), false)
igual("voltar não limpa", PareiAqui.deveLimpar(50, 49), false)
igual("sem marca nada a limpar", PareiAqui.deveLimpar(nil, 49), false)
igual("palavra na tela", PareiAqui.situacao(50, 50), "na_tela")
igual("palavra em outra página", PareiAqui.situacao(50, 30), "fora")
igual("sem marca", PareiAqui.situacao(nil, 30), nil)

return falhas

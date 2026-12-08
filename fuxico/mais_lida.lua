-- A página mais avançada que a pessoa realmente leu, e quando oferecer a volta a ela.
-- Só lógica: quem sabe de página e de tela é o main.lua.
local MaisLida = {
    PULO_ADIANTE = 2, -- de uma página para outra, até aqui é leitura; mais que isso é pulo
    PULO_ATRAS = 1, -- voltar uma página ainda é leitura (reler o fim da anterior)
}

-- `referencia`: a página mais lida até agora (nil se ainda não há). `anterior` e `atual`: a página
-- que estava e a que ficou. Devolve a nova referência e "voltar" quando vale oferecer o botão.
function MaisLida.avaliar(referencia, anterior, atual)
    if not referencia then
        return atual, nil
    end
    local passo = atual - anterior
    if passo >= -MaisLida.PULO_ATRAS and passo <= MaisLida.PULO_ADIANTE then
        return math.max(referencia, atual), nil
    end
    if atual == referencia then
        return referencia, nil
    end
    return referencia, "voltar"
end

-- Chegou na página de referência (ou passou dela lendo): o botão não serve mais.
function MaisLida.chegou(referencia, atual)
    return referencia ~= nil and atual >= referencia
end

return MaisLida

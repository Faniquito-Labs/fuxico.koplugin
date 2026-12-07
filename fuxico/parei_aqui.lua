-- A palavra onde a pessoa disse "parei de ler aqui", e quando ela some.
-- Só lógica: o main.lua descobre as páginas e o Marcador desenha.
local PareiAqui = {}

-- Avançar para uma tela depois da palavra apaga a marca; voltar não.
function PareiAqui.deveLimpar(pagina_da_marca, pagina_atual)
    return pagina_da_marca ~= nil and pagina_atual > pagina_da_marca
end

-- "na_tela" quando a palavra está na página aberta; "fora" quando é preciso ir até ela.
function PareiAqui.situacao(pagina_da_marca, pagina_atual)
    if pagina_da_marca == nil then
        return nil
    end
    return pagina_da_marca == pagina_atual and "na_tela" or "fora"
end

return PareiAqui

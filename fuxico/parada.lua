-- Há quanto tempo o livro está parado, e o que fazer ao voltar a ele.
local Parada = {
    LONGA = 20, -- a partir de tantos dias, o "O que rolou?" abre direto
}

local DIA = 24 * 60 * 60

-- Dias inteiros desde a última leitura, ou 0 se não dá para saber. O relógio do Kindle pode estar
-- errado: uma data no futuro conta como agora.
function Parada.dias(ultima, agora)
    if type(ultima) ~= "number" or type(agora) ~= "number" or agora <= ultima then
        return 0
    end
    return math.floor((agora - ultima) / DIA)
end

-- "abrir" (direto), "avisar" ou nil. `limite` é o mínimo de dias para avisar; 0 desliga tudo.
function Parada.oQueFazer(dias, limite)
    if limite <= 0 or dias < limite then
        return nil
    end
    return dias >= math.max(Parada.LONGA, limite) and "abrir" or "avisar"
end

return Parada

using JuMP
using Gurobi

# Estrutura de dados para armazenar o grafo
mutable struct ColoracaoData
    n::Int                   # número de vértices
    adj::Vector{Vector{Int}} # lista de adjacências
end

"Leitura de arquivo no formato esperado"
function carregar_dados(file)
    n = 0
    adj = Vector{Vector{Int}}()

    for linha in eachline(file)
        linha = strip(linha)
        if isempty(linha) || startswith(linha, "#")
            continue
        end
        partes = split(linha)
        if partes[1] == "n"
            n = parse(Int, partes[2])
            adj = [Int[] for _ in 1:n]
        elseif partes[1] == "e"
            v = parse(Int, partes[2])
            u = parse(Int, partes[3])
            push!(adj[v], u)
            push!(adj[u], v)
        end
    end

    return ColoracaoData(n, adj)
end

# =======================
# Modelo
# =======================

model = Model(Gurobi.Optimizer)
set_optimizer_attribute(model, "OutputFlag", 0)

file = open(ARGS[1], "r")
dados = carregar_dados(file)

n = dados.n
K = n  # limite superior de cores

# Variáveis
@variable(model, x[1:n, 1:K], Bin)   # x[v,c] = 1 se vértice v recebe cor c
@variable(model, y[1:K], Bin)        # y[c] = 1 se cor c é usada
@variable(model, z[1:n, 1:n, 1:n, 1:n], Bin)  # variável auxiliare pra A-coloração


@constraint(model, [v=1:n], sum(x[v, c] for c in 1:K) == 1)


@constraint(model, [v=1:n, u in dados.adj[v], c=1:K], x[v,c] + x[u,c] <= 1)


@constraint(model, [c=1:K, v=1:n], x[v,c] <= y[c])

# Condição pro A-coloração
for c in 1:n, d in 1:n
    if c != d
        for v in 1:n, u in dados.adj[v]
            @constraint(model, z[c,d,v,u] <= x[v,c])
            @constraint(model, z[c,d,v,u] <= x[u,d])
            @constraint(model, z[c,d,v,u] >= x[v,c] + x[u,d] - 1)
        end
    end
end

for c in 1:n, d in 1:n
    if c != d
        @constraint(model, y[c] + y[d] - 1 <= sum(z[c,d,v,u] for v in 1:n, u in dados.adj[v]))
    end
end

@objective(model, Max, sum(y))

optimize!(model)

println("TP1 2023028307 = ", objective_value(model))

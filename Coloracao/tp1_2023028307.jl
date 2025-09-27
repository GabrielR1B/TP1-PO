using JuMP
using Gurobi

mutable struct ColoracaoData
    n::Int               # número de vértices
    ng::Vector{Vector{Int}}  # vizinhanças
end

function readData(file)
    n = 0
    ng = Vector{Vector{Int}}()
    
    for l in eachline(file)
        l = strip(l)
        if isempty(l) || startswith(l, "#")
            continue
        end
        q = split(l)  
        if q[1] == "n"
            n = parse(Int, q[2])
            ng = [Int[] for i in 1:n] 
        elseif q[1] == "e"
            v = parse(Int, q[2])
            u = parse(Int, q[3])
            push!(ng[v], u)
            push!(ng[u], v)
        end
    end
    
    return ColoracaoData(n, ng)
end


model = Model(Gurobi.Optimizer)
set_optimizer_attribute(model, "OutputFlag", 0)

file = open(ARGS[1], "r")
data = readData(file)

K = data.n  # limite superior de cores


@variable(model, x[1:data.n, 1:K], Bin)  # checando se o vertice v usar a cor k
@variable(model, y[1:K], Bin)            # checando se a cor k é usada

for v in 1:data.n
    @constraint(model, sum(x[v, c] for c in 1:K) == 1)
end


for v in 1:data.n
    for u in data.ng[v]
            for c in 1:K
                @constraint(model, x[v, c] + x[u, c] <= 1)
            end
    end
end


for c in 1:K
    for v in 1:data.n
        @constraint(model, x[v, c] <= y[c])
    end
end


@objective(model, Min, sum(y[c] for c in 1:K))


optimize!(model)

sol = objective_value(model)
println("TP1 2023028307 = ", objective_value(model))


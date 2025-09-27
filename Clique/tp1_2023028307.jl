using JuMP
using Gurobi

mutable struct cliqueData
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
    
    return cliqueData(n, ng)
end


model = Model(Gurobi.Optimizer)
set_optimizer_attribute(model, "OutputFlag", 0)

file = open(ARGS[1], "r")
data = readData(file)


@variable(model, x[1:data.n], Bin)  # checa se o vertice x faz parte da clique

for v in 1:data.n
    for u in 1:v-1
        if !(u in data.ng[v])   # pegando os vértices que não são adjacentes
            @constraint(model, x[v] + x[u] <= 1)
        end
    end
end

@objective(model, Max, sum(x[i] for i in 1:K))


optimize!(model)

sol = objective_value(model)
println("TP1 2023028307 = ", objective_value(model))

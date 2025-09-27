using JuMP, Gurobi

# --- leitura do grafo ---
mutable struct ColoracaoData
    n::Int
    ng::Vector{Vector{Int}}
end

function readData(file)
    n = 0
    ng = Vector{Vector{Int}}()
    for l in eachline(file)
        l = strip(l)
        isempty(l) && continue
        startswith(l,"#") && continue
        q = split(l)
        if q[1] == "n"
            n = parse(Int,q[2])
            ng = [Int[] for _ in 1:n]
        elseif q[1] == "e"
            v = parse(Int,q[2])
            u = parse(Int,q[3])
            push!(ng[v], u)
            push!(ng[u], v)
        end
    end
    return ColoracaoData(n, ng)
end

# --- modelo ---
model = Model(Gurobi.Optimizer)
set_optimizer_attribute(model, "OutputFlag", 1)

file = open(ARGS[1],"r")
data = readData(file)
n = data.n
K = n  # limite superior de cores

# variáveis
@variable(model, x[1:n,1:K], Bin)
@variable(model, y[1:K], Bin)

# cada vértice recebe exatamente uma cor
for v in 1:n
    @constraint(model, sum(x[v,c] for c in 1:K) == 1)
end

# adjacência: não pode ter a mesma cor
for v in 1:n
    for u in data.ng[v]
        if u > v
            for c in 1:K
                @constraint(model, x[v,c] + x[u,c] <= 1)
            end
        end
    end
end

# x vinculado a y
for c in 1:K
    for v in 1:n
        @constraint(model, x[v,c] <= y[c])
    end
end

# --- linearização w[v,u,i,j] ---
edges = [(v,u) for v in 1:n for u in data.ng[v] if v<u]  # cada aresta uma vez
@variable(model, w[1:length(edges), 1:K, 1:K], Bin)

for (idx,(v,u)) in enumerate(edges)
    for i in 1:K
        for j in 1:K
            if i != j
                @constraint(model, w[idx,i,j] <= x[v,i])
                @constraint(model, w[idx,i,j] <= x[u,j])
                @constraint(model, w[idx,i,j] >= x[v,i] + x[u,j] - 1)
            else
                @constraint(model, w[idx,i,i] == 0)  # opcional
            end
        end
    end
end

# --- A-coloração: existe pelo menos uma ligação para cada par de cores
for i in 1:K
    for j in 1:K
        if i != j
            @constraint(model, sum(w[idx,i,j] for idx in 1:length(edges)) >= y[i] + y[j] - 1)
        end
    end
end

# objetivo: maximizar cores usadas
@objective(model, Max, sum(y[c] for c in 1:K))

# otimizar
optimize!(model)

println("Número máximo de cores = ", objective_value(model))


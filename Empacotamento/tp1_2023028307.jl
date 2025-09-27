using JuMP
using Gurobi




mutable struct MochilaData
    n::Int            # número de objetos
    w::Vector{Int}    # ids
    p::Vector{Float64}    # pesos
    B::Float64          # capacidade da mochila
end

function readData(file)
    n = 0
    w = []
    p = []
    B = 20.0 

    for l in eachline(file)
        q = split(l, '\t')

        if q[1] == "n"
            n = parse(Int, q[2])
            w = zeros(Int, n)
            p = zeros(Float64, n)

        elseif q[1] == "o"
            id = parse(Int, q[2])
            peso = parse(Float64, q[3])
            w[id+1] = id   
            p[id+1] = peso
        end
    end

    return MochilaData(n, w, p, B)
end


#=function printObjetos(data::MochilaData)
    println("Número de objetos: ", data.n)
    println("Capacidade da mochila: ", data.B)
    println("Objetos (id -> peso):")
    for i in 1:data.n
        println("  ", data.w[i], " -> ", data.p[i])
    end
end
=#

model = Model(Gurobi.Optimizer)
#Desligando os logs do gurobi
set_optimizer_attribute(model, "OutputFlag", 0)

file = open(ARGS[1], "r")

data = readData(file)

@variable(model, x[1:data.n, 1:data.n], Bin) 
@variable(model, y[1:data.n], Bin) 

@constraint(model, [i in 1:data.n], sum(x[i,j] for j=1:data.n) == 1)
@constraint(model, [j in 1:data.n], sum(data.p[i]*x[i,j] for i=1:data.n) <= data.B)
@constraint(model, [j in 1:data.n,i in 1:data.n], x[i,j]<= y[j])

@objective(model, Min, sum(y[j] for j=1:data.n))

optimize!(model)

println("TP1 2023028307 = ", objective_value(model))
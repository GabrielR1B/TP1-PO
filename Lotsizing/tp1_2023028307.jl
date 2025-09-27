using JuMP
using Gurobi

mutable struct LotsizingData
    n::Int                  # número de períodos
    c::Vector{Float64}      # custo de produção
    d::Vector{Float64}      # demanda
    h::Vector{Float64}      # custo de estocagem
    p::Vector{Float64}      # penalidade por atraso
end

function readData(file)
    n = 0
    c = []
    d = []
    h = []
    p = []

    for (i, l) in enumerate(eachline(file))
        q = split(l, '\t')
        if i == 1
            n = parse(Int, q[2])
            c = zeros(Float64, n)
            d = zeros(Float64, n)
            h = zeros(Float64, n)
            p = zeros(Float64, n)
        else
            id = q[1]
            period = parse(Int, q[2])
            value = parse(Float64, q[3])

            if id == "c"
                c[period] = value
            elseif id == "d"
                d[period] = value
            elseif id == "s"
                h[period] = value
            elseif id == "p"
                p[period] = value
            end
        end
    end

    return LotsizingData(n, c, d, h, p)
end

file = open(ARGS[1], "r")
data = readData(file)

#=println("Produção por período: ", data.c)
println("Demandas: ", data.d)
println("Custo de estocagem: ", data.h)
println("Penalidades: ", data.p)
=#


model = Model(Gurobi.Optimizer)
#Desligando os logs do gurobi
set_optimizer_attribute(model, "OutputFlag", 0)

@variable(model, x[i=1:data.n] >= 0) #Qtd produzida no periodo i
@variable(model, s[i=1:data.n] >= 0) #Qtd em estoque
@variable(model, y[i=1:data.n] >= 0) #QTd em atraso

@constraint(model, s[1] == 0)
@constraint(model, y[1] == 0)
@constraint(model, s[data.n] == 0)
@constraint(model, y[data.n] == 0)


@constraint(model, s[1] - y[1] == x[1] - data.d[1])
for i in 2:data.n
    @constraint(model, s[i] - y[i] == s[i-1] - y[i-1] + x[i] - data.d[i])
end


@objective(model, Min,sum(x[i]*data.c[i]+s[i]*data.h[i]+data.p[i]*y[i] for i=1:data.n))

optimize!(model)

println("TP1 2023028307 = ", objective_value(model))

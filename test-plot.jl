using GeoFacetMakie
using DataFrames
using Random

# Choose your preferred Makie backend:
using CairoMakie  # For static plots
CairoMakie.activate!()

# Set random seed for reproducible results
Random.seed!(42)

# Sample population data for US states
sample_data = DataFrame(
    state = [
        "CA", "TX", "NY", "FL", "WA", "PA", "IL", "OH", "GA", "NC",
        "MI", "NJ", "VA", "TN", "AZ", "MA", "IN", "MO", "MD", "WI",
    ],
    population = [
        39.5, 29.1, 19.8, 21.5, 7.6, 13.0, 12.7, 11.8, 10.7, 10.4,
        10.0, 9.3, 8.6, 6.9, 7.3, 7.0, 6.8, 6.2, 6.2, 5.9,
    ],
    gdp_per_capita = [
        75_277, 63_617, 75_131, 47_684, 71_362, 59_195, 65_886,
        54_021, 51_244, 54_578, 48_273, 70_034, 64_607, 52_375,
        45_675, 81_123, 54_181, 53_578, 65_641, 54_610,
    ],
    unemployment_rate = [
        4.2, 3.6, 4.3, 3.2, 4.6, 4.9, 4.2, 4.0, 3.1, 3.9,
        4.3, 4.1, 2.9, 3.3, 3.5, 2.9, 3.2, 2.8, 4.4, 3.2,
    ]
)

function barplot_fn!(
        gl,
        data;
        missing_regions, # It's important to have this kwarg
        color = :steelblue,
        axis_kwargs...
    )
    ax = Axis(
        gl[1, 1];
        title = data.state[1],
        axis_kwargs...
    )
    barplot!(ax, [1], data.population, color = color)
    return nothing
end

function barplot_fn(
        data;
        missing_regions = :skip,
        color = :steelblue,
        axis_kwargs...
    )
    fig = Figure()
    gl = fig[1, 1] = GridLayout()
    barplot_fn!(
        gl,
        data;
        color = color,
        missing_regions = missing_regions,
        axis_kwargs...
    )
    return fig
end

#%%
geofacet(
    sample_data,
    :state,
    barplot_fn!;
    missing_regions = :empty,           # How to handle missing regions
    link_axes = :both,                 # Link both x and y axes
    figure_kwargs = (size = (1200, 800),),
    common_axis_kwargs = (
        titlesize = 14,
        ylabel = "Population (M)",
        xlabelvisible = false,
        xticksvisible = false,
        xticklabelsvisible = false,
        limits = (nothing, (0, 60)),
    ),
    func_kwargs = (                    # Arguments passed to your plot function
        color = :coral,
    )
)

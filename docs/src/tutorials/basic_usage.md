# Basic Usage

```@meta
ShareDefaultModule = true
```

As seen in the [Quickstart](../quickstart.md) guide, you can get going pretty quickly with an understanding of [DataFrames.jl](https://dataframes.juliadata.org/stable/) and [Makie.jl](https://docs.makie.org/stable/).

This tutorial demonstrates the core patterns for creating geofaceted visualizations, from simple bar charts to complex time series plots. Each example builds on the previous one, showing different configuration options and best practices.

## Example 1 - setting up a basic plot

!!! info
    Population bar chart

```@example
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
```

When creating the plotting function, you need to create a mutating version that accepts a `GridLayout` as its first argument.
The function should also accept a `missing_regions` keyword argument to handle cases where data might be missing for certain regions.

!!! tip "Testing Your Plot Function"
    Create a non-mutating wrapper function to test your plotting logic with a subset of data before using it in `geofacet()`.

```@example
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
```

Let's show how we can pass some of the axis kwargs through to the `Axis` method call.
If you would like any specific kwargs to be handled within the plotting function body, make sure to explicitly list them in the function signature, for example, `color = :steelblue`.
This is because all other kwargs passed to the user function should be splat within the axis constructor.

```@example
fig_barplot = barplot_fn(
    subset(sample_data, :state => s -> s .== "CA");
    color = :red,
    xlabelvisible = false,
    xticksvisible = false,
    xticklabelsvisible = false,
    ylabel = "Population (M)",
    limits = (nothing, (0, 60))
)
fig_barplot
```

```@example
# Create the geofaceted plot
fig_barplot_geofacet = geofacet(
    sample_data,
    :state,
    barplot_fn!;
    missing_regions = :skip,           # How to handle missing regions
    link_axes = :both,                 # Link both x and y axes
    figure_kwargs = (size = (1200, 800),),
    common_axis_kwargs = (
        titlesize = 14,
        ylabel = "Population (M)",
        xlabelvisible = false,
        xticksvisible = false,
        xticklabelsvisible = false,
        limits = (nothing, (0, 60))
    ),
    func_kwargs = (                    # Arguments passed to your plot function
        color = :coral,
    )
)
fig_barplot_geofacet
```

## Example 2 - Linking Axes with Anonymous Functions

!!! info
    GDP vs Unemployment scatter plot with linked axes

This example demonstrates:
- Using anonymous functions for simple plotting logic
- Linking axes across facets for easy comparison
- Customizing axis decorations and labels
- Rotating tick labels for better readability

```@example
fig_linked_axes_geofacet = geofacet(
    sample_data, :state,
    (gl, data; missing_regions, axis_kwargs...) -> begin
        ax = Axis(gl[1, 1]; axis_kwargs...)
        scatter!(
            ax, data.gdp_per_capita, data.unemployment_rate,
            color = :coral, markersize = 12
        )
        ax.title = data.state[1]
    end;
    missing_regions = :skip,
    link_axes = :both,                    # Link both x and y axes for comparison
    hide_inner_decorations = false,       # Show all axis decorations
    figure_kwargs = (size = (1800, 1200),),
    common_axis_kwargs = (
        xlabel = "GDP per capita (\$)",
        ylabel = "Unemployment (%)",
        xticklabelrotation = pi / 4,      # Rotate labels for readability
    )
)
fig_linked_axes_geofacet
```

## Example 3 - Time Series with Missing Data Handling

!!! info
    Population growth time series demonstrating missing region handling

This example shows:
- Creating time series data for a subset of states
- Using `missing_regions = :empty` to show empty plots for states without data
- Linking axes to compare trends across states

```@example
# Create time series data
years = 2010:2023
all_state_data = DataFrame[]

for state in sample_data.state[1:10]  # Use first 10 states for cleaner demo
    base_pop = sample_data[sample_data.state .== state, :population][1]
    growth_rate = 0.005 + 0.01 * rand()  # Random growth rate between 0.5% and 1.5%

    state_data = DataFrame(
        state = fill(state, length(years)),
        year = collect(years),
        population = [base_pop * (1 + growth_rate)^(y - 2023) for y in years]
    )

    # Add this state's data to our collection
    push!(all_state_data, state_data)
end

time_series_data = vcat(all_state_data...)
first(time_series_data, 10)
```

```@example
fig_time_series_geofacet = geofacet(
    time_series_data, :state,
    (gl, data; missing_regions, axis_kwargs...) -> begin
        ax = Axis(gl[1, 1]; axis_kwargs...)
        lines!(
            ax, data.year, data.population,
            color = :darkgreen, linewidth = 2
        )
        ax.title = data.state[1]
    end;
    missing_regions = :empty,             # Show empty plots for missing states
    link_axes = :both,                    # Link axes for trend comparison
    figure_kwargs = (size = (1200, 800),),
    common_axis_kwargs = (
        titlesize = 14,
        xlabel = "Year",
        ylabel = "Population (M)",
        xlabelsize = 12,
        ylabelsize = 12,
        xticklabelsize = 10,
        yticklabelsize = 10,
    )
)
fig_time_series_geofacet
```

## Example 4 - Handling Invalid Region Codes

When your data contains region codes that don't exist in the grid, GeoFacetMakie provides clear error handling options:

- `additional_regions = :error` (default): Throws an error with helpful message
- `additional_regions = :warn`: Issues a warning and continues with valid regions only

```@example
# Create data with some invalid region codes
error_data = DataFrame(
    state = ["CA", "TX", "INVALID", "FAKE_STATE", "NY"],
    value = [1, 2, 3, 4, 5]
)

# This will error with a helpful message about invalid regions
try
    geofacet(
        error_data, :state,
        (gl, data; missing_regions, axis_kwargs...) -> begin
            ax = Axis(gl[1, 1]; axis_kwargs...)
            barplot!(ax, [1], data.value, color = :orange)
            ax.title = data.state[1]
        end;
        additional_regions = :error  # Default behavior
    )
catch e
    println("Error caught: ", e.msg)
end

# This will warn and continue with valid regions only
fig_additional_regions_geofacet = geofacet(
    error_data, :state,
    (gl, data; missing_regions, axis_kwargs...) -> begin
        ax = Axis(gl[1, 1]; axis_kwargs...)
        barplot!(ax, [1], data.value, color = :orange)
        ax.title = data.state[1]
    end;
    additional_regions = :warn      # Warn and continue
)
```

```@example
fig_additional_regions_geofacet
```

## Example 5 - Function Signature Requirements

!!! warning "Required Function Signature"
    Your plotting function **must** accept a `missing_regions` keyword argument, even if you don't use it. This ensures proper error handling when regions are missing from your data.

The improved error handling will catch this common mistake and provide a clear error message:

```@example
# This function is missing the required `missing_regions` parameter
function bad_plot_function!(gl, data; axis_kwargs...)
    ax = Axis(gl[1, 1]; axis_kwargs...)
    lines!(ax, data.year, data.population, color = :darkgreen, linewidth = 2)
    ax.title = data.state[1]
end

# This will produce a clear error message
try
    geofacet(
        time_series_data, :state,
        bad_plot_function!;
        missing_regions = :empty
    )
catch e
    println("Error: ", e.msg)
end

# Correct function signature includes missing_regions
function good_plot_function!(gl, data; missing_regions, axis_kwargs...)
    ax = Axis(gl[1, 1]; axis_kwargs...)
    lines!(ax, data.year, data.population, color = :darkgreen, linewidth = 2)
    ax.title = data.state[1]
end

# This works correctly
fig_correct = geofacet(
    time_series_data, :state,
    good_plot_function!;
    missing_regions = :empty,
    link_axes = :y,
    figure_kwargs = (size = (800, 600),),
    common_axis_kwargs = (xlabel = "Year", ylabel = "Population (M)")
)
```

## Best Practices Summary

!!! tip "Key Takeaways"
    1. **Function Signature**: Always include `missing_regions` in your plotting function signature
    2. **Error Handling**: Use `additional_regions = :warn` for exploratory analysis, `:error` for production
    3. **Missing Data**: Choose appropriate `missing_regions` behavior (`:skip`, `:empty`, or `:error`)
    4. **Axis Linking**: Use `link_axes` to enable easy comparison across facets
    5. **Testing**: Create non-mutating wrapper functions to test your plotting logic first

The improved validation and error handling in GeoFacetMakie helps catch common mistakes early and provides clear, actionable error messages to guide you toward the correct usage patterns.
```

"""
Refactored main orchestrator function for geofacet plotting
"""

using DataFrames
using Makie
using Try

# The modules are already included in the main module file

export geofacet

"""
    geofacet(data, region_col, plot_func; kwargs...) -> Figure

Create a geofacet plot with the specified data, region column, and plotting function.
This is the main entry point for geofacet plotting functionality.

# Arguments
- `data::AbstractDataFrame`: Input data for plotting
- `region_col::Union{String, Symbol}`: Column name containing region identifiers
- `plot_func::Function`: User-provided plotting function with signature `(gl::GridLayout, data::AbstractDataFrame; kwargs...)`

# Keyword Arguments
- `missing_regions::Symbol = :skip`: How to handle missing regions (:skip, :empty, :error)
- `grid::GeoGrid = us_state_grid1`: Grid layout specification
- `link_axes::Symbol = :none`: Axis linking mode (:none, :x, :y, :both)
- `hide_inner_decorations::Bool = true`: Whether to hide inner axis decorations
- `title::String = ""`: Main plot title
- `titlekwargs::NamedTuple = NamedTuple()`: Title styling options
- `figure_kwargs::NamedTuple = NamedTuple()`: Figure creation options
- `common_axis_kwargs::NamedTuple = NamedTuple()`: Common axis styling options
- `axis_kwargs_list::Vector{NamedTuple} = NamedTuple[]`: Per-axis styling options
- `legend_kwargs::NamedTuple = NamedTuple()`: Legend configuration options
- `func_kwargs::NamedTuple = NamedTuple()`: Additional arguments passed to plot function
- `additional_regions::Symbol = :error`: How to handle extra regions in data (:warn, :error)

# Returns
- `Figure`: Makie Figure containing the geofacet plot

# Throws
- `ArgumentError`: If validation fails and error handling is set to :error
- `GeofacetError`: If plotting fails and cannot be handled

# Examples
```julia
# Basic usage
fig = geofacet(data, :state, my_plot_function)

# With customization
fig = geofacet(data, :region, my_plot_function;
    missing_regions = :empty,
    link_axes = :both,
    title = "My Geofacet Plot",
    legend_kwargs = (title = "Legend",)
)
```
"""
function geofacet(
    data::D,
    region_col::R,
    plot_func::Function;
    missing_regions::Symbol = :skip,
    grid::GeoGrid = us_state_grid1,
    link_axes::Symbol = :none,
    hide_inner_decorations::Bool = true,
    title::String = "",
    titlekwargs::NamedTuple = NamedTuple(),
    figure_kwargs::NamedTuple = NamedTuple(),
    common_axis_kwargs::NamedTuple = NamedTuple(),
    axis_kwargs_list::Vector{NamedTuple} = NamedTuple[],
    legend_kwargs::NamedTuple = NamedTuple(),
    func_kwargs::NamedTuple = NamedTuple(),
    additional_regions::Symbol = :error
) where {D <: AbstractDataFrame, R <: Union{<:AbstractString, <:Symbol}}

    # Phase 1: Configuration and Validation
    config_result = _create_and_validate_config(
        data, region_col, plot_func, missing_regions, grid, link_axes,
        hide_inner_decorations, title, titlekwargs, figure_kwargs,
        common_axis_kwargs, axis_kwargs_list, legend_kwargs, func_kwargs, additional_regions
    )
    
    if Try.iserr(config_result)
        throw(ArgumentError(Try.unwrap_err(config_result)))
    end
    
    config = Try.unwrap(config_result)
    
    # Phase 2: Data Processing and Specification Creation
    spec_result = _create_specification(config)
    if Try.iserr(spec_result)
        throw(ArgumentError(Try.unwrap_err(spec_result)))
    end
    
    spec = Try.unwrap(spec_result)
    
    # Phase 3: Region Processing and Validation
    region_processing_result = process_regions(spec)
    if Try.iserr(region_processing_result)
        throw(ArgumentError(Try.unwrap_err(region_processing_result)))
    end
    
    # Phase 4: Figure and Layout Creation
    figure_result = create_figure_and_layout(spec)
    if Try.iserr(figure_result)
        throw(GeofacetError(Try.unwrap_err(figure_result), nothing, :configuration))
    end
    
    fig, grid_layout = Try.unwrap(figure_result)
    
    # Phase 5: Plot Generation
    plotting_result = _generate_plots(spec, grid_layout)
    if Try.iserr(plotting_result)
        error_info = Try.unwrap_err(plotting_result)
        throw(GeofacetError(error_info.message, error_info.region, :plotting, error_info.original_error))
    end
    
    created_layouts = Try.unwrap(plotting_result)
    
    # Phase 6: Axis Linking
    linking_result = manage_axis_linking(spec, created_layouts)
    if Try.iserr(linking_result)
        @warn "Axis linking failed: $(Try.unwrap_err(linking_result))"
    end
    
    # Phase 7: Title Addition
    title_result = add_title_to_layout(grid_layout, spec.config.title, spec.config.titlekwargs)
    if Try.iserr(title_result)
        @warn "Title addition failed: $(Try.unwrap_err(title_result))"
    end
    
    # Phase 8: Legend Creation
    legend_result = create_legend(fig, spec, grid_layout)
    if Try.iserr(legend_result)
        @warn "Legend creation failed: $(Try.unwrap_err(legend_result))"
    end
    
    return fig
end

"""
    _create_and_validate_config(args...)

Create and validate a GeoFacetConfig from the provided arguments.
"""
function _create_and_validate_config(
    data, region_col, plot_func, missing_regions, grid, link_axes,
    hide_inner_decorations, title, titlekwargs, figure_kwargs,
    common_axis_kwargs, axis_kwargs_list, legend_kwargs, func_kwargs, additional_regions
)
    try
        config = GeoFacetConfig(
            data, region_col, plot_func;
            missing_regions = missing_regions,
            grid = grid,
            link_axes = link_axes,
            hide_inner_decorations = hide_inner_decorations,
            title = title,
            titlekwargs = titlekwargs,
            figure_kwargs = figure_kwargs,
            common_axis_kwargs = common_axis_kwargs,
            axis_kwargs_list = axis_kwargs_list,
            legend_kwargs = legend_kwargs,
            func_kwargs = func_kwargs,
            additional_regions = additional_regions
        )
        
        return validate_geofacet_config(config)
    catch e
        return Try.Err("Configuration creation failed: $(string(e))")
    end
end

"""
    _create_specification(config::GeoFacetConfig)

Create a GeoFacetSpec from a validated configuration.
"""
function _create_specification(config::GeoFacetConfig)
    try
        spec = GeoFacetSpec(config)
        return Try.Ok(spec)
    catch e
        return Try.Err("Specification creation failed: $(string(e))")
    end
end

"""
    _generate_plots(spec::GeoFacetSpec, grid_layout::GridLayout)

Generate all plots for the geofacet based on the specification.
"""
function _generate_plots(spec::GeoFacetSpec, grid_layout::GridLayout)
    created_layouts = Dict{String, GridLayout}()
    failed_regions = GeofacetError[]
    
    # Process each grid position
    for entry in spec.config.grid
        region_code, row, col = entry.region, entry.row, entry.col
        
        # Create region layout
        layout_result = create_region_layout(grid_layout, row, col)
        if Try.iserr(layout_result)
            error = handle_region_error(region_code, Exception(Try.unwrap_err(layout_result)), :plotting)
            push!(failed_regions, error)
            continue
        end
        
        region_layout = Try.unwrap(layout_result)
        created_layouts[region_code] = region_layout
        
        # Calculate axis decorations
        decoration_kwargs_list = calculate_axis_decorations(spec, region_code)
        
        # Merge all axis kwargs
        processed_axis_kwargs_list = _merge_all_axis_kwargs(spec, decoration_kwargs_list)
        
        # Generate plot for this region
        plot_result = _generate_region_plot(spec, region_layout, region_code, processed_axis_kwargs_list)
        if Try.iserr(plot_result)
            push!(failed_regions, Try.unwrap_err(plot_result))
        end
    end
    
    # Handle failed regions based on configuration
    if !isempty(failed_regions)
        error_message = format_error_message(failed_regions, spec.config.missing_regions)
        
        if spec.config.missing_regions == :error
            return Try.Err(failed_regions[1])  # Return first error for immediate failure
        else
            @warn error_message
        end
    end
    
    return Try.Ok(created_layouts)
end

"""
    _generate_region_plot(spec::GeoFacetSpec, layout::GridLayout, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple})

Generate a plot for a specific region.
"""
function _generate_region_plot(spec::GeoFacetSpec, layout::GridLayout, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple})
    config = spec.config
    
    # Check if region has data
    if region_code in spec.available_regions
        # Get region data
        region_data_result = get_region_data_safe(spec, region_code)
        if Try.iserr(region_data_result)
            return Try.Err(handle_region_error(region_code, Exception(Try.unwrap_err(region_data_result)), :data))
        end
        
        region_data = Try.unwrap(region_data_result)
        
        # Execute plot function
        plot_result = _execute_plot_function(config.plot_func, layout, region_data, region_code, processed_axis_kwargs_list, config.func_kwargs)
        if Try.iserr(plot_result)
            return Try.Err(Try.unwrap_err(plot_result))
        end
    else
        # Handle missing region
        missing_result = handle_missing_region(region_code, layout, config.missing_regions, processed_axis_kwargs_list)
        if Try.iserr(missing_result)
            return Try.Err(Try.unwrap_err(missing_result))
        end
    end
    
    return Try.Ok(nothing)
end

"""
    _execute_plot_function(plot_func::Function, layout::GridLayout, region_data::AbstractDataFrame, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple}, func_kwargs::NamedTuple)

Execute the user's plot function with appropriate error handling and argument passing.
"""
function _execute_plot_function(plot_func::Function, layout::GridLayout, region_data::AbstractDataFrame, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple}, func_kwargs::NamedTuple)
    try
        # Use the existing _tryplot function for backward compatibility
        plot_result = _tryplot(
            plot_func,
            layout,
            region_data,
            region_code;
            missing_regions = :skip,  # This is handled at a higher level now
            func_kwargs = func_kwargs,
            processed_axis_kwargs_list = processed_axis_kwargs_list
        )
        
        if Try.iserr(plot_result)
            error_msg = Try.unwrap_err(plot_result)
            return Try.Err(GeofacetError("Plot function failed for region '$region_code': $error_msg", region_code, :plotting))
        end
        
        return Try.Ok(Try.unwrap(plot_result))
    catch e
        return Try.Err(wrap_user_function_error("plot_func", e, region_code))
    end
end

"""
    _merge_all_axis_kwargs(spec::GeoFacetSpec, decoration_kwargs_list::Vector{NamedTuple}) -> Vector{NamedTuple}

Merge common axis kwargs, per-axis kwargs, and decoration kwargs in priority order.
"""
function _merge_all_axis_kwargs(spec::GeoFacetSpec, decoration_kwargs_list::Vector{NamedTuple})
    config = spec.config
    
    return _merge_axis_kwargs(
        config.common_axis_kwargs,
        config.axis_kwargs_list,
        decoration_kwargs_list,
        spec.num_axes
    )
end

"""
Legend creation and positioning logic for geofacet plotting
"""

using Makie
using Try

export create_legend, position_legend, detect_labeled_plots, calculate_legend_position

"""
    create_legend(fig::Figure, spec::GeoFacetSpec, grid_layout::GridLayout)

Create and position a legend for the figure if requested and labeled plots exist.

# Arguments
- `fig::Figure`: Main figure
- `spec::GeoFacetSpec`: Processed specification containing legend configuration
- `grid_layout::GridLayout`: Main grid layout for positioning

# Returns
- `Try.Ok{Nothing}`: Legend created successfully or not needed
- `Try.Err{String}`: Error message if legend creation fails
"""
function create_legend(fig::Figure, spec::GeoFacetSpec, grid_layout::GridLayout)
    config = spec.config
    
    # Return early if no legend requested
    if isempty(config.legend_kwargs)
        return Try.Ok(nothing)
    end
    
    # Check if any plots have labels
    has_labeled_plots_result = detect_labeled_plots(fig)
    Try.iserr(has_labeled_plots_result) && return has_labeled_plots_result
    
    has_labels = Try.unwrap(has_labeled_plots_result)
    if !has_labels
        @warn "Legend requested but no plots with labels found. Add labels to your plots using `label=\"My Label\"` parameter in plotting functions."
        return Try.Ok(nothing)
    end
    
    # Extract legend configuration
    legend_config_result = _extract_legend_config(config.legend_kwargs)
    Try.iserr(legend_config_result) && return legend_config_result
    
    legend_title, legend_kwargs_dict = Try.unwrap(legend_config_result)
    
    # Calculate legend position
    position_result = calculate_legend_position(spec, legend_kwargs_dict)
    Try.iserr(position_result) && return position_result
    
    legend_row, legend_col = Try.unwrap(position_result)
    
    try
        # Create the legend
        Legend(grid_layout[legend_row, legend_col], fig.content[1], legend_title; legend_kwargs_dict...)
        
        # Adjust grid layout sizing if needed
        _adjust_grid_sizing(grid_layout, spec, legend_row, legend_col)
        
        return Try.Ok(nothing)
    catch e
        return Try.Err("Failed to create legend: $(string(e))")
    end
end

"""
    detect_labeled_plots(fig::Figure)

Detect if any plots in the figure have labels for legend creation.

# Arguments
- `fig::Figure`: Figure to search for labeled plots

# Returns
- `Try.Ok{Bool}`: `true` if labeled plots found, `false` otherwise
- `Try.Err{String}`: Error message if detection fails
"""
function detect_labeled_plots(fig::Figure)
    try
        return Try.Ok(_has_labeled_plots(fig))
    catch e
        return Try.Err("Failed to detect labeled plots: $(string(e))")
    end
end

"""
    calculate_legend_position(spec::GeoFacetSpec, legend_kwargs::Dict)

Calculate the position for the legend based on configuration and grid dimensions.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `legend_kwargs::Dict`: Legend keyword arguments (may contain :legend_position)

# Returns
- `Try.Ok{Tuple{Any, Any}}`: (legend_row, legend_col) for positioning
- `Try.Err{String}`: Error message if position calculation fails
"""
function calculate_legend_position(spec::GeoFacetSpec, legend_kwargs::Dict)
    try
        # Default position: right side of the grid
        nrows = spec.max_row
        ncols = spec.max_col
        legend_col = ncols + 1
        legend_row = 1:nrows
        
        # Check for custom position
        if haskey(legend_kwargs, :legend_position)
            legend_position_nt = legend_kwargs[:legend_position]
            
            if !isa(legend_position_nt, Tuple)
                return Try.Err("legend_position must be a Tuple")
            end
            
            if !isnothing(legend_position_nt[1])
                legend_row = legend_position_nt[1]
            end
            if !isnothing(legend_position_nt[2])
                legend_col = legend_position_nt[2]
            end
            
            # Remove legend_position from kwargs as it's not a Makie legend parameter
            delete!(legend_kwargs, :legend_position)
        end
        
        return Try.Ok((legend_row, legend_col))
    catch e
        return Try.Err("Failed to calculate legend position: $(string(e))")
    end
end

"""
    position_legend(grid_layout::GridLayout, legend_row, legend_col, fig::Figure, legend_title::String, legend_kwargs::Dict)

Position the legend in the grid layout at the specified location.

# Arguments
- `grid_layout::GridLayout`: Main grid layout
- `legend_row`: Row position for legend
- `legend_col`: Column position for legend
- `fig::Figure`: Figure containing the plots
- `legend_title::String`: Title for the legend
- `legend_kwargs::Dict`: Legend styling options

# Returns
- `Try.Ok{Nothing}`: Legend positioned successfully
- `Try.Err{String}`: Error message if positioning fails
"""
function position_legend(grid_layout::GridLayout, legend_row, legend_col, fig::Figure, legend_title::String, legend_kwargs::Dict)
    try
        Legend(grid_layout[legend_row, legend_col], fig.content[1], legend_title; legend_kwargs...)
        return Try.Ok(nothing)
    catch e
        return Try.Err("Failed to position legend: $(string(e))")
    end
end

"""
    _extract_legend_config(legend_kwargs::NamedTuple)

Extract legend title and configuration from legend kwargs.

# Arguments
- `legend_kwargs::NamedTuple`: Raw legend configuration

# Returns
- `Try.Ok{Tuple{String, Dict}}`: (legend_title, processed_kwargs_dict)
- `Try.Err{String}`: Error message if extraction fails
"""
function _extract_legend_config(legend_kwargs::NamedTuple)
    try
        legend_title = ""
        legend_kwargs_dict = Dict(pairs(legend_kwargs))
        
        if haskey(legend_kwargs, :title)
            legend_title = string(legend_kwargs[:title])
            delete!(legend_kwargs_dict, :title)
        end
        
        return Try.Ok((legend_title, legend_kwargs_dict))
    catch e
        return Try.Err("Failed to extract legend configuration: $(string(e))")
    end
end

"""
    _adjust_grid_sizing(grid_layout::GridLayout, spec::GeoFacetSpec, legend_row, legend_col) -> Nothing

Adjust grid layout sizing to accommodate the legend without clipping.

# Arguments
- `grid_layout::GridLayout`: Main grid layout
- `spec::GeoFacetSpec`: Processed specification
- `legend_row`: Legend row position
- `legend_col`: Legend column position
"""
function _adjust_grid_sizing(grid_layout::GridLayout, spec::GeoFacetSpec, legend_row, legend_col)
    nrows = spec.max_row
    ncols = spec.max_col
    
    # Adjust row sizing if legend is within grid rows
    if isa(legend_row, AbstractRange) && maximum(legend_row) <= nrows
        # Don't set to 100% otherwise axis labels can be clipped by bounding box
        map(lr -> rowsize!(grid_layout, lr, Relative(0.98 / nrows)), 1:nrows)
    elseif isa(legend_row, Int) && legend_row <= nrows
        rowsize!(grid_layout, legend_row, Relative(0.98 / nrows))
    end
    
    # Adjust column sizing if legend is within grid columns
    if isa(legend_col, AbstractRange) && maximum(legend_col) <= ncols
        # Don't set to 100% otherwise axis labels can be clipped by bounding box
        map(lc -> colsize!(grid_layout, lc, Relative(0.98 / ncols)), 1:ncols)
    elseif isa(legend_col, Int) && legend_col <= ncols
        colsize!(grid_layout, legend_col, Relative(0.98 / ncols))
    end
    
    return nothing
end

"""
    validate_legend_configuration(legend_kwargs::NamedTuple)

Validate legend configuration parameters.

# Arguments
- `legend_kwargs::NamedTuple`: Legend configuration to validate

# Returns
- `Try.Ok{Nothing}`: Configuration is valid
- `Try.Err{String}`: Error message describing validation issue
"""
function validate_legend_configuration(legend_kwargs::NamedTuple)
    # Check for invalid legend position format
    if haskey(legend_kwargs, :legend_position)
        legend_position = legend_kwargs[:legend_position]
        if !isa(legend_position, Tuple)
            return Try.Err("legend_position must be a Tuple of (row, col)")
        end
        
        if length(legend_position) != 2
            return Try.Err("legend_position must be a Tuple of exactly 2 elements: (row, col)")
        end
    end
    
    return Try.Ok(nothing)
end
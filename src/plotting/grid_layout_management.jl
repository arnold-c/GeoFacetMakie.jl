"""
Grid layout creation and axis management for geofacet plotting
"""

using Makie
using Try

export create_figure_and_layout, create_region_layout, manage_axis_linking, collect_axes_for_linking

"""
    create_figure_and_layout(spec::GeoFacetSpec)

Create the main figure and grid layout based on the specification.

# Arguments
- `spec::GeoFacetSpec`: Processed specification containing configuration

# Returns
- `Try.Ok{Tuple{Figure, GridLayout}}`: Created figure and main grid layout
- `Try.Err{String}`: Error message if creation fails
"""
function create_figure_and_layout(spec::GeoFacetSpec)
    config = spec.config
    
    try
        # Create figure with appropriate size
        default_figure_kwargs = (size = (spec.max_col * 200, spec.max_row * 150),)
        merged_figure_kwargs = merge_kwargs_with_defaults(config.figure_kwargs, default_figure_kwargs)
        fig = Figure(; merged_figure_kwargs...)
        
        # Create main grid layout
        grid_layout = fig[1, 1] = GridLayout()
        
        return Try.Ok((fig, grid_layout))
    catch e
        return Try.Err("Failed to create figure and layout: $(string(e))")
    end
end

"""
    create_region_layout(grid_layout::GridLayout, row::Int, col::Int)

Create a GridLayout for a specific region at the given grid position.

# Arguments
- `grid_layout::GridLayout`: Main grid layout
- `row::Int`: Grid row position
- `col::Int`: Grid column position

# Returns
- `Try.Ok{GridLayout}`: Created region layout
- `Try.Err{String}`: Error message if creation fails
"""
function create_region_layout(grid_layout::GridLayout, row::Int, col::Int)
    try
        region_layout = GridLayout(grid_layout[row, col])
        return Try.Ok(region_layout)
    catch e
        return Try.Err("Failed to create region layout at position ($row, $col): $(string(e))")
    end
end

"""
    manage_axis_linking(spec::GeoFacetSpec, created_layouts::Dict{String, GridLayout})

Apply axis linking across all created layouts based on configuration.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `created_layouts::Dict{String, GridLayout}`: Dictionary of region code to GridLayout

# Returns
- `Try.Ok{Nothing}`: Axis linking applied successfully
- `Try.Err{String}`: Error message if linking fails
"""
function manage_axis_linking(spec::GeoFacetSpec, created_layouts::Dict{String, GridLayout})
    config = spec.config
    
    if config.link_axes == :none || isempty(created_layouts)
        return Try.Ok(nothing)
    end
    
    try
        gl_list = collect(values(created_layouts))
        axes_by_position = collect_axes_for_linking(gl_list)
        
        # Link each position's axes separately
        for position_axes in axes_by_position
            if !isempty(position_axes)
                _apply_axis_linking(config.link_axes, position_axes)
            end
        end
        
        return Try.Ok(nothing)
    catch e
        return Try.Err("Failed to apply axis linking: $(string(e))")
    end
end

"""
    collect_axes_for_linking(layouts::Vector{GridLayout}) -> Vector{Vector{Axis}}

Collect axes from multiple GridLayouts, grouped by their position within each layout.

# Arguments
- `layouts::Vector{GridLayout}`: List of GridLayouts to collect axes from

# Returns
- `Vector{Vector{Axis}}`: Axes grouped by position across layouts
"""
function collect_axes_for_linking(layouts::Vector{GridLayout})
    return collect_gl_axes_by_position(layouts)
end

"""
    create_empty_axis(layout::GridLayout, region_code::String, axis_kwargs::NamedTuple)

Create an empty axis for regions without data (when missing_regions = :empty).

# Arguments
- `layout::GridLayout`: GridLayout to place the axis in
- `region_code::String`: Region code for the axis title
- `axis_kwargs::NamedTuple`: Axis styling options

# Returns
- `Try.Ok{Axis}`: Created empty axis
- `Try.Err{String}`: Error message if creation fails
"""
function create_empty_axis(layout::GridLayout, region_code::String, axis_kwargs::NamedTuple)
    try
        ax = Axis(layout[1, 1]; title = region_code, axis_kwargs...)
        return Try.Ok(ax)
    catch e
        return Try.Err("Failed to create empty axis for region '$region_code': $(string(e))")
    end
end

"""
    setup_region_axes(spec::GeoFacetSpec, layout::GridLayout, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple})

Set up all axes for a specific region with the given kwargs.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `layout::GridLayout`: GridLayout for this region
- `region_code::String`: Region identifier
- `processed_axis_kwargs_list::Vector{NamedTuple}`: Processed kwargs for each axis

# Returns
- `Try.Ok{Vector{Axis}}`: Created axes
- `Try.Err{String}`: Error message if setup fails
"""
function setup_region_axes(spec::GeoFacetSpec, layout::GridLayout, region_code::String, processed_axis_kwargs_list::Vector{NamedTuple})
    axes = Axis[]
    
    try
        for (i, axis_kwargs) in enumerate(processed_axis_kwargs_list)
            # Create axis at appropriate position in the region layout
            ax = Axis(layout[1, i]; axis_kwargs...)
            push!(axes, ax)
        end
        
        return Try.Ok(axes)
    catch e
        return Try.Err("Failed to setup axes for region '$region_code': $(string(e))")
    end
end

"""
    _apply_axis_linking(link_mode::Symbol, axes::Vector{Axis}) -> Nothing

Apply the specified axis linking mode to a group of axes.

# Arguments
- `link_mode::Symbol`: Linking mode (:x, :y, or :both)
- `axes::Vector{Axis}`: Axes to link together
"""
function _apply_axis_linking(link_mode::Symbol, axes::Vector{Axis})
    if link_mode == :x
        linkxaxes!(axes...)
    elseif link_mode == :y
        linkyaxes!(axes...)
    elseif link_mode == :both
        linkxaxes!(axes...)
        linkyaxes!(axes...)
    end
    return nothing
end

"""
    calculate_grid_layout_size(spec::GeoFacetSpec) -> Tuple{Int, Int}

Calculate the optimal size for the grid layout based on the grid dimensions.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `Tuple{Int, Int}`: (width, height) in pixels for the figure
"""
function calculate_grid_layout_size(spec::GeoFacetSpec)
    base_width = 200
    base_height = 150
    
    width = spec.max_col * base_width
    height = spec.max_row * base_height
    
    return (width, height)
end

"""
    add_title_to_layout(grid_layout::GridLayout, title::String, title_kwargs::NamedTuple)

Add a title to the grid layout if specified.

# Arguments
- `grid_layout::GridLayout`: Main grid layout
- `title::String`: Title text
- `title_kwargs::NamedTuple`: Title styling options

# Returns
- `Try.Ok{Nothing}`: Title added successfully
- `Try.Err{String}`: Error message if title addition fails
"""
function add_title_to_layout(grid_layout::GridLayout, title::String, title_kwargs::NamedTuple)
    if isempty(title)
        return Try.Ok(nothing)
    end
    
    try
        Label(grid_layout[0, :], title; title_kwargs...)
        return Try.Ok(nothing)
    catch e
        return Try.Err("Failed to add title: $(string(e))")
    end
end

"""
    organize_grid_positions(spec::GeoFacetSpec) -> Vector{Tuple{String, Int, Int}}

Create an organized list of (region, row, col) tuples for processing.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `Vector{Tuple{String, Int, Int}}`: List of (region_code, row, col) for each grid position
"""
function organize_grid_positions(spec::GeoFacetSpec)
    positions = Tuple{String, Int, Int}[]
    
    for entry in spec.config.grid
        push!(positions, (entry.region, entry.row, entry.col))
    end
    
    return positions
end
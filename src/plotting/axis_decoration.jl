"""
Axis decoration calculation with neighbor detection for geofacet plotting
"""

using Try

export calculate_axis_decorations, get_decoration_kwargs, determine_neighbor_visibility

"""
    calculate_axis_decorations(spec::GeoFacetSpec, region_code::String) -> Vector{NamedTuple}

Calculate axis decoration hiding kwargs for a specific region based on neighbor detection and axis linking.

# Arguments
- `spec::GeoFacetSpec`: Processed specification containing configuration and neighbor detection grid
- `region_code::String`: Region code to calculate decorations for

# Returns
- `Vector{NamedTuple}`: Per-axis decoration kwargs, one for each axis in the facet
"""
function calculate_axis_decorations(spec::GeoFacetSpec, region_code::String)
    config = spec.config
    per_axis_decoration_kwargs = NamedTuple[]
    
    for i in 1:spec.num_axes
        axis_decoration_kwargs = NamedTuple()
        
        if config.hide_inner_decorations
            # Calculate x-axis decoration hiding
            x_decoration_kwargs = _calculate_x_decoration_kwargs(spec, region_code)
            axis_decoration_kwargs = merge(axis_decoration_kwargs, x_decoration_kwargs)
            
            # Calculate y-axis decoration hiding (depends on specific axis configuration)
            y_decoration_kwargs = _calculate_y_decoration_kwargs(spec, region_code, i)
            axis_decoration_kwargs = merge(axis_decoration_kwargs, y_decoration_kwargs)
        end
        
        push!(per_axis_decoration_kwargs, axis_decoration_kwargs)
    end
    
    return per_axis_decoration_kwargs
end

"""
    get_decoration_kwargs(spec::GeoFacetSpec, region_code::String, axis_index::Int) -> NamedTuple

Get decoration kwargs for a specific axis of a specific region.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region code
- `axis_index::Int`: Index of the axis (1-based)

# Returns
- `NamedTuple`: Decoration kwargs for the specified axis
"""
function get_decoration_kwargs(spec::GeoFacetSpec, region_code::String, axis_index::Int)
    if axis_index > spec.num_axes
        return NamedTuple()
    end
    
    decoration_kwargs_list = calculate_axis_decorations(spec, region_code)
    return decoration_kwargs_list[axis_index]
end

"""
    determine_neighbor_visibility(spec::GeoFacetSpec, region_code::String) -> NamedTuple

Determine which axis decorations should be visible based on neighbor presence.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region code to analyze

# Returns
- `NamedTuple`: Visibility flags with fields:
  - `show_x_decorations::Bool`: Whether to show x-axis decorations
  - `show_y_decorations::Bool`: Whether to show y-axis decorations
  - `has_neighbor_below::Bool`: Whether region has neighbor below
  - `has_neighbor_left::Bool`: Whether region has neighbor to the left
  - `has_neighbor_right::Bool`: Whether region has neighbor to the right
"""
function determine_neighbor_visibility(spec::GeoFacetSpec, region_code::String)
    config = spec.config
    neighbor_grid = spec.neighbor_detection_grid
    
    # Check for neighbors in all directions
    has_below = has_neighbor_below(neighbor_grid, region_code)
    has_left = has_neighbor_left(neighbor_grid, region_code)
    has_right = has_neighbor_right(neighbor_grid, region_code)
    
    # Determine visibility based on linking and neighbors
    show_x_decorations = !((config.link_axes == :x || config.link_axes == :both) && has_below)
    show_y_decorations = !((config.link_axes == :y || config.link_axes == :both) && has_left)
    
    return (
        show_x_decorations = show_x_decorations,
        show_y_decorations = show_y_decorations,
        has_neighbor_below = has_below,
        has_neighbor_left = has_left,
        has_neighbor_right = has_right
    )
end

"""
    _calculate_x_decoration_kwargs(spec::GeoFacetSpec, region_code::String) -> NamedTuple

Calculate x-axis decoration hiding kwargs based on neighbor detection and axis linking.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region code

# Returns
- `NamedTuple`: X-axis decoration kwargs
"""
function _calculate_x_decoration_kwargs(spec::GeoFacetSpec, region_code::String)
    config = spec.config
    neighbor_grid = spec.neighbor_detection_grid
    
    # Only hide x-axis decorations if x-axes are linked AND there's a neighbor below
    if (config.link_axes == :x || config.link_axes == :both) && has_neighbor_below(neighbor_grid, region_code)
        return (
            xticksvisible = false,
            xticklabelsvisible = false,
            xlabelvisible = false,
        )
    end
    
    return NamedTuple()
end

"""
    _calculate_y_decoration_kwargs(spec::GeoFacetSpec, region_code::String, axis_index::Int) -> NamedTuple

Calculate y-axis decoration hiding kwargs based on neighbor detection, axis linking, and ylabel position.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region code
- `axis_index::Int`: Index of the axis to calculate decorations for

# Returns
- `NamedTuple`: Y-axis decoration kwargs
"""
function _calculate_y_decoration_kwargs(spec::GeoFacetSpec, region_code::String, axis_index::Int)
    config = spec.config
    neighbor_grid = spec.neighbor_detection_grid
    
    if !(config.link_axes == :y || config.link_axes == :both)
        return NamedTuple()
    end
    
    # Determine ylabel position for this specific axis
    yaxis_position = _get_yaxis_position_for_axis(config, axis_index)
    
    # Check appropriate neighbor based on ylabel position
    should_hide_y = if yaxis_position == :right
        has_neighbor_right(neighbor_grid, region_code)
    else  # :left (default)
        has_neighbor_left(neighbor_grid, region_code)
    end
    
    if should_hide_y
        return (
            yticksvisible = false,
            yticklabelsvisible = false,
            ylabelvisible = false,
        )
    end
    
    return NamedTuple()
end

"""
    _get_yaxis_position_for_axis(config::GeoFacetConfig, axis_index::Int) -> Symbol

Get the y-axis position for a specific axis index.

# Arguments
- `config::GeoFacetConfig`: Configuration containing axis kwargs
- `axis_index::Int`: Index of the axis (1-based)

# Returns
- `Symbol`: Y-axis position (`:left` or `:right`)
"""
function _get_yaxis_position_for_axis(config::GeoFacetConfig, axis_index::Int)
    # First merge common and per-axis kwargs to determine ylabel position
    temp_kwargs = config.common_axis_kwargs
    if axis_index <= length(config.axis_kwargs_list)
        temp_kwargs = merge(temp_kwargs, config.axis_kwargs_list[axis_index])
    end
    
    return get(temp_kwargs, :yaxisposition, :left)
end

"""
    merge_decoration_kwargs(base_kwargs::NamedTuple, decoration_kwargs::NamedTuple) -> NamedTuple

Merge base axis kwargs with decoration hiding kwargs, giving precedence to decoration settings.

# Arguments
- `base_kwargs::NamedTuple`: Base axis configuration
- `decoration_kwargs::NamedTuple`: Decoration hiding overrides

# Returns
- `NamedTuple`: Merged kwargs with decoration settings taking precedence
"""
function merge_decoration_kwargs(base_kwargs::NamedTuple, decoration_kwargs::NamedTuple)
    return merge(base_kwargs, decoration_kwargs)
end

"""
    apply_decoration_overrides(axis_kwargs_list::Vector{NamedTuple}, decoration_kwargs_list::Vector{NamedTuple}) -> Vector{NamedTuple}

Apply decoration overrides to a list of axis kwargs.

# Arguments
- `axis_kwargs_list::Vector{NamedTuple}`: Base axis kwargs for each axis
- `decoration_kwargs_list::Vector{NamedTuple}`: Decoration overrides for each axis

# Returns
- `Vector{NamedTuple}`: Merged kwargs with decoration overrides applied
"""
function apply_decoration_overrides(axis_kwargs_list::Vector{NamedTuple}, decoration_kwargs_list::Vector{NamedTuple})
    max_length = max(length(axis_kwargs_list), length(decoration_kwargs_list))
    result = NamedTuple[]
    
    for i in 1:max_length
        base_kwargs = i <= length(axis_kwargs_list) ? axis_kwargs_list[i] : NamedTuple()
        decoration_kwargs = i <= length(decoration_kwargs_list) ? decoration_kwargs_list[i] : NamedTuple()
        
        merged_kwargs = merge_decoration_kwargs(base_kwargs, decoration_kwargs)
        push!(result, merged_kwargs)
    end
    
    return result
end
"""
Shared kwargs merging utilities for GeoFacetMakie.jl

This module provides common kwargs merging functions to eliminate code duplication
across axis management, decoration, and other kwargs handling contexts.
"""

export merge_kwargs_lists, merge_layered_kwargs, merge_kwargs_with_defaults

"""
    merge_kwargs_lists(base_list::Vector{NamedTuple}, override_list::Vector{NamedTuple}) -> Vector{NamedTuple}

Merges two lists of NamedTuples element-wise, with override_list taking precedence.
The result length matches the maximum of the two input lengths.

# Arguments
- `base_list`: Base kwargs list (lower priority)
- `override_list`: Override kwargs list (higher priority)

# Returns
- `Vector{NamedTuple}`: Merged kwargs list

# Examples
```julia
base = [NamedTuple(), (color = :red,)]
override = [(title = "A",), NamedTuple()]
result = merge_kwargs_lists(base, override)
# result = [(title = "A",), (color = :red,)]
```
"""
function merge_kwargs_lists(base_list::Vector{NamedTuple}, override_list::Vector{NamedTuple})
    max_length = max(length(base_list), length(override_list))
    result = NamedTuple[]

    for i in 1:max_length
        base_kwargs = i <= length(base_list) ? base_list[i] : NamedTuple()
        override_kwargs = i <= length(override_list) ? override_list[i] : NamedTuple()

        merged_kwargs = merge(base_kwargs, override_kwargs)
        push!(result, merged_kwargs)
    end

    return result
end

"""
    merge_layered_kwargs(common_kwargs::NamedTuple, per_item_kwargs_list::Vector{NamedTuple}, decoration_kwargs_list::Vector{NamedTuple}, num_items::Int) -> Vector{NamedTuple}

Merges kwargs in layers: common → per-item → decoration, with later layers taking precedence.
Handles cases where lists have different lengths and num_items may be different from list lengths.

# Arguments
- `common_kwargs`: Base kwargs applied to all items
- `per_item_kwargs_list`: Per-item specific kwargs (middle priority)
- `decoration_kwargs_list`: Decoration kwargs (highest priority)
- `num_items`: Target number of items in result

# Returns
- `Vector{NamedTuple}`: Merged kwargs list with length `num_items`

# Examples
```julia
common = (color = :blue,)
per_item = [(title = "A",), (title = "B",)]
decoration = [(xlabel = "X",)]
result = merge_layered_kwargs(common, per_item, decoration, 3)
# result = [(color = :blue, title = "A", xlabel = "X"), 
#           (color = :blue, title = "B"), 
#           (color = :blue,)]
```
"""
function merge_layered_kwargs(
        common_kwargs::NamedTuple,
        per_item_kwargs_list::Vector{NamedTuple},
        decoration_kwargs_list::Vector{NamedTuple},
        num_items::Int
    )
    # Handle default case
    if num_items == 0 && isempty(per_item_kwargs_list)
        num_items = 1
    elseif num_items == 0
        num_items = length(per_item_kwargs_list)
    end

    processed_kwargs = NamedTuple[]

    for i in 1:num_items
        # Start with common kwargs (lowest priority)
        merged = common_kwargs

        # Add per-item kwargs if available (middle priority)
        if i <= length(per_item_kwargs_list)
            merged = merge(merged, per_item_kwargs_list[i])
        end

        # Add decoration kwargs if available (highest priority)
        if i <= length(decoration_kwargs_list)
            merged = merge(merged, decoration_kwargs_list[i])
        end

        push!(processed_kwargs, merged)
    end

    return processed_kwargs
end

"""
    merge_kwargs_with_defaults(user_kwargs::NamedTuple, defaults::NamedTuple) -> NamedTuple

Merges user-provided kwargs with defaults, with user kwargs taking precedence.
This is a simple wrapper around `merge` for consistency and clarity.

# Arguments
- `user_kwargs`: User-provided kwargs (higher priority)
- `defaults`: Default kwargs (lower priority)

# Returns
- `NamedTuple`: Merged kwargs

# Examples
```julia
defaults = (color = :blue, size = 10)
user = (color = :red,)
result = merge_kwargs_with_defaults(user, defaults)
# result = (color = :red, size = 10)
```
"""
function merge_kwargs_with_defaults(user_kwargs::NamedTuple, defaults::NamedTuple)
    return merge(defaults, user_kwargs)
end

"""
    merge_figure_kwargs(user_kwargs::NamedTuple) -> NamedTuple

Merges user figure kwargs with sensible defaults for geofacet plots.

# Arguments
- `user_kwargs`: User-provided figure kwargs

# Returns
- `NamedTuple`: Merged figure kwargs with defaults

# Examples
```julia
user = (title = "My Plot",)
result = merge_figure_kwargs(user)
# result includes default resolution, padding, etc. plus user title
```
"""
function merge_figure_kwargs(user_kwargs::NamedTuple)
    defaults = (
        size = (800, 600),
        backgroundcolor = :white,
    )
    return merge_kwargs_with_defaults(user_kwargs, defaults)
end

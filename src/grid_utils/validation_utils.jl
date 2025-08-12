"""
Shared validation utilities for GeoFacetMakie.jl

This module provides common validation functions to eliminate code duplication
across grid constructors and other validation contexts.
"""

"""
    validate_region_names(regions::Vector{String})

Validates that all region names are non-empty after stripping whitespace.

# Arguments
- `regions`: Vector of region name strings to validate

# Throws
- `ArgumentError`: If any region name is empty or whitespace-only
"""
function validate_region_names(regions::Vector{String})
    for region_name in regions
        if isempty(strip(region_name))
            throw(ArgumentError("Region names cannot be empty or whitespace-only"))
        end
    end
    return
end

"""
    validate_grid_positions(regions::Vector{String}, rows::Vector{Int}, cols::Vector{Int})

Validates that all grid positions are positive integers (≥ 1).

# Arguments
- `regions`: Vector of region names (for error messages)
- `rows`: Vector of row positions
- `cols`: Vector of column positions

# Throws
- `ArgumentError`: If any position is ≤ 0
"""
function validate_grid_positions(regions::Vector{String}, rows::Vector{Int}, cols::Vector{Int})
    for (region, row, col) in zip(regions, rows, cols)
        if row <= 0 || col <= 0
            throw(ArgumentError("Grid positions must be positive integers (≥ 1), got ($row, $col) for region '$region'"))
        end
    end
    return
end

"""
    validate_grid_positions(positions::Dict{String, Tuple{Int, Int}})

Validates that all grid positions in a dictionary are positive integers (≥ 1).

# Arguments
- `positions`: Dictionary mapping region names to (row, col) tuples

# Throws
- `ArgumentError`: If any position is ≤ 0
"""
function validate_grid_positions(positions::Dict{String, Tuple{Int, Int}})
    for (region, (row, col)) in positions
        if row <= 0 || col <= 0
            throw(ArgumentError("Grid positions must be positive integers (≥ 1), got ($row, $col) for region '$region'"))
        end
    end
    return
end

"""
    validate_no_duplicate_positions(positions::Dict{String, Tuple{Int, Int}})

Validates that no two regions occupy the same grid position.

# Arguments
- `positions`: Dictionary mapping region names to (row, col) tuples

# Throws
- `ArgumentError`: If any position is occupied by multiple regions
"""
function validate_no_duplicate_positions(positions::Dict{String, Tuple{Int, Int}})
    position_to_region = Dict{Tuple{Int, Int}, String}()
    for (region, position) in positions
        if haskey(position_to_region, position)
            existing_region = position_to_region[position]
            throw(ArgumentError("Position conflict: regions '$existing_region' and '$region' both at position $position"))
        end
        position_to_region[position] = region
    end
    return
end

"""
    validate_vector_lengths_equal(vectors::Vector{<:AbstractVector}; names::Vector{String} = String[])

Validates that all provided vectors have the same length.

# Arguments
- `vectors`: Vector of vectors to check for equal length
- `names`: Optional names for the vectors (for error messages)

# Throws
- `ArgumentError`: If vectors have different lengths
"""
function validate_vector_lengths_equal(vectors::Vector{<:AbstractVector}; names::Vector{String} = String[])
    if isempty(vectors)
        return
    end

    expected_length = length(vectors[1])
    for (i, vec) in enumerate(vectors)
        if length(vec) != expected_length
            vector_name = i <= length(names) ? names[i] : "vector $i"
            throw(ArgumentError("All input vectors must have the same length. Expected $expected_length, got $(length(vec)) for $vector_name"))
        end
    end
    return
end

"""
    validate_vector_lengths_equal(vectors...; names::Vector{String} = String[])

Convenience method for validating equal lengths of multiple vectors passed as arguments.
"""
function validate_vector_lengths_equal(vectors...; names::Vector{String} = String[])
    return validate_vector_lengths_equal(collect(vectors); names = names)
end

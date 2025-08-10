"""
GeoGrid type definition and constructors for GeoFacetMakie.jl
"""

using StructArrays

export GeoGrid

const GeoGrid = StructArray{GridEntry}
function GeoGrid(name::String, positions::Dict{String, Tuple{Int, Int}})
    # Use shared validation utilities
    validate_region_names(collect(keys(positions)))
    validate_grid_positions(positions)
    validate_no_duplicate_positions(positions)

    # Create StructArray from dictionary
    entries = [GridEntry(region, row, col) for (region, (row, col)) in positions]
    return StructArray(entries)
end


function GeoGrid(regions::Vector{String}, rows::Vector{Int}, cols::Vector{Int})
    # Use shared validation utilities
    validate_vector_lengths_equal(regions, rows, cols; names = ["regions", "rows", "cols"])
    validate_region_names(regions)
    validate_grid_positions(regions, rows, cols)

    # Create with names defaulting to regions and empty metadata
    names = copy(regions)
    metadata = [Dict{String, Any}() for _ in regions]

    return StructArray{GridEntry}(
        (
            region = regions,
            row = rows,
            col = cols,
            name = names,
            metadata = metadata,
        )
    )
end


function GeoGrid(regions::Vector{String}, rows::Vector{Int}, cols::Vector{Int}, names::Vector{String})
    # Use shared validation utilities
    validate_vector_lengths_equal(regions, rows, cols, names; names = ["regions", "rows", "cols", "names"])
    validate_region_names(regions)
    validate_grid_positions(regions, rows, cols)

    # Default empty names to regions
    display_names = [isempty(strip(name)) ? region : name for (region, name) in zip(regions, names)]
    metadata = [Dict{String, Any}() for _ in regions]

    return StructArray{GridEntry}(
        (
            region = regions,
            row = rows,
            col = cols,
            name = display_names,
            metadata = metadata,
        )
    )
end


function GeoGrid(regions::Vector{String}, rows::Vector{Int}, cols::Vector{Int}, names::Vector{String}, metadata::Vector{Dict{String, Any}})
    # Use shared validation utilities
    validate_vector_lengths_equal(regions, rows, cols, names, metadata; names = ["regions", "rows", "cols", "names", "metadata"])
    validate_region_names(regions)
    validate_grid_positions(regions, rows, cols)

    # Default empty names to regions
    display_names = [isempty(strip(name)) ? region : name for (region, name) in zip(regions, names)]

    return StructArray{GridEntry}(
        (
            region = regions,
            row = rows,
            col = cols,
            name = display_names,
            metadata = metadata,
        )
    )
end


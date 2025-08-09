"""
Region analysis and processing logic for geofacet plotting
"""

using DataFrames
using Try

export process_regions, analyze_region_coverage, get_region_data_safe, prepare_region_mapping

"""
    process_regions(spec::GeoFacetSpec)

Process and validate region coverage, issuing appropriate warnings or errors.

# Arguments
- `spec::GeoFacetSpec`: Processed specification containing region information

# Returns
- `Try.Ok{Nothing}`: Region processing completed successfully
- `Try.Err{String}`: Error message if processing fails due to configuration
"""
function process_regions(spec::GeoFacetSpec)
    config = spec.config
    
    # Handle missing regions
    if !isempty(spec.missing_from_data)
        missing_list = join(spec.missing_from_data, ", ")
        message = "Missing regions in data: $missing_list"
        
        if config.missing_regions == :error
            return Try.Err(message)
        else
            @info message
        end
    end
    
    # Handle additional regions
    if !isempty(spec.extra_from_data)
        extra_list = join(spec.extra_from_data, ", ")
        message = "Additional regions in data not present in grid: $extra_list"
        
        if config.additional_regions == :error
            return Try.Err(message)
        else
            @warn message
        end
    end
    
    return Try.Ok(nothing)
end

"""
    analyze_region_coverage(spec::GeoFacetSpec) -> NamedTuple

Analyze the coverage of regions between data and grid.
Provides detailed statistics about region matching.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `NamedTuple`: Coverage analysis with fields:
  - `total_grid_regions::Int`: Total regions in grid
  - `total_data_regions::Int`: Total regions in data
  - `matched_regions::Int`: Regions present in both grid and data
  - `missing_from_data::Int`: Regions in grid but not in data
  - `extra_in_data::Int`: Regions in data but not in grid
  - `coverage_percentage::Float64`: Percentage of grid regions covered by data
"""
function analyze_region_coverage(spec::GeoFacetSpec)
    total_grid_regions = length(spec.grid_regions)
    total_data_regions = length(spec.available_regions)
    matched_regions = length(intersect(spec.grid_regions, spec.available_regions))
    missing_from_data = length(spec.missing_from_data)
    extra_in_data = length(spec.extra_from_data)
    
    coverage_percentage = total_grid_regions > 0 ? (matched_regions / total_grid_regions) * 100.0 : 0.0
    
    return (
        total_grid_regions = total_grid_regions,
        total_data_regions = total_data_regions,
        matched_regions = matched_regions,
        missing_from_data = missing_from_data,
        extra_in_data = extra_in_data,
        coverage_percentage = coverage_percentage
    )
end

"""
    get_region_data_safe(spec::GeoFacetSpec, region_code::String)

Safely retrieve data for a specific region with error handling.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region identifier to retrieve data for

# Returns
- `Try.Ok{AbstractDataFrame}`: Data subset for the region
- `Try.Err{String}`: Error message if region data cannot be retrieved
"""
function get_region_data_safe(spec::GeoFacetSpec, region_code::String)
    if !(region_code in spec.available_regions)
        return Try.Err("Region '$region_code' not found in data")
    end
    
    try
        # Case-insensitive lookup
        for (key, group) in pairs(spec.grouped_data)
            if uppercase(string(key[spec.config.region_col])) == uppercase(region_code)
                return Try.Ok(group)
            end
        end
        
        return Try.Err("Region '$region_code' data could not be retrieved")
    catch e
        return Try.Err("Error retrieving data for region '$region_code': $(string(e))")
    end
end

"""
    prepare_region_mapping(spec::GeoFacetSpec) -> Dict{String, Tuple{Int, Int}}

Create a mapping from region codes to grid positions for efficient lookup.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `Dict{String, Tuple{Int, Int}}`: Mapping from region code to (row, col) position
"""
function prepare_region_mapping(spec::GeoFacetSpec)
    mapping = Dict{String, Tuple{Int, Int}}()
    
    for entry in spec.config.grid
        mapping[entry.region] = (entry.row, entry.col)
    end
    
    return mapping
end

"""
    filter_regions_with_data(spec::GeoFacetSpec) -> Vector{String}

Get list of regions that have both grid positions and data available.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `Vector{String}`: List of region codes that have both grid positions and data
"""
function filter_regions_with_data(spec::GeoFacetSpec)
    return collect(intersect(spec.grid_regions, spec.available_regions))
end

"""
    get_missing_regions_list(spec::GeoFacetSpec) -> Vector{String}

Get list of regions that are in the grid but missing from data.

# Arguments
- `spec::GeoFacetSpec`: Processed specification

# Returns
- `Vector{String}`: List of region codes missing from data
"""
function get_missing_regions_list(spec::GeoFacetSpec)
    return collect(spec.missing_from_data)
end

"""
    validate_region_data_completeness(spec::GeoFacetSpec, region_code::String)

Validate that a region has complete data required for plotting.

# Arguments
- `spec::GeoFacetSpec`: Processed specification
- `region_code::String`: Region to validate

# Returns
- `Try.Ok{Bool}`: `true` if region data is complete
- `Try.Err{String}`: Error message describing data issues
"""
function validate_region_data_completeness(spec::GeoFacetSpec, region_code::String)
    region_data_result = get_region_data_safe(spec, region_code)
    Try.iserr(region_data_result) && return region_data_result
    
    region_data = Try.unwrap(region_data_result)
    
    if nrow(region_data) == 0
        return Try.Err("Region '$region_code' has no data rows")
    end
    
    # Check for all missing values in critical columns (if any specific validation needed)
    # This can be extended based on specific requirements
    
    return Try.Ok(true)
end
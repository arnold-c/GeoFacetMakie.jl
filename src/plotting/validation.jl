"""
Validation functions for geofacet plotting with Try.jl patterns
"""

using Try
using DataFrames

export validate_geofacet_config, validate_data, validate_region_column, validate_parameters

"""
    validate_geofacet_config(config::GeoFacetConfig)

Comprehensive validation of a GeoFacetConfig object.
Validates all configuration parameters and data consistency.

# Arguments
- `config::GeoFacetConfig`: Configuration to validate

# Returns
- `Try.Ok{GeoFacetConfig}`: Valid configuration
- `Try.Err{String}`: Error message describing validation failure
"""
function validate_geofacet_config(config::GeoFacetConfig)
    # Validate data
    data_result = validate_data(config.data)
    Try.iserr(data_result) && return data_result
    
    # Validate region column
    region_result = validate_region_column(config.data, config.region_col)
    Try.iserr(region_result) && return region_result
    
    # Validate parameters
    params_result = validate_parameters(config)
    Try.iserr(params_result) && return params_result
    
    return Try.Ok(config)
end

"""
    validate_data(data::AbstractDataFrame)

Validate that the input data is suitable for geofacet plotting.

# Arguments
- `data::AbstractDataFrame`: Input data to validate

# Returns
- `Try.Ok{AbstractDataFrame}`: Valid data
- `Try.Err{String}`: Error message if data is invalid
"""
function validate_data(data::AbstractDataFrame)
    if isempty(data)
        return Try.Err("Data cannot be empty")
    end
    
    if nrow(data) == 0
        return Try.Err("Data must contain at least one row")
    end
    
    return Try.Ok(data)
end

"""
    validate_region_column(data::AbstractDataFrame, region_col::Symbol)

Validate that the region column exists and contains valid data.

# Arguments
- `data::AbstractDataFrame`: Input data
- `region_col::Symbol`: Region column name to validate

# Returns
- `Try.Ok{Symbol}`: Valid region column
- `Try.Err{String}`: Error message if column is invalid
"""
function validate_region_column(data::AbstractDataFrame, region_col::Symbol)
    if !hasproperty(data, region_col)
        return Try.Err("Column $region_col not found in data")
    end
    
    region_values = data[!, region_col]
    
    # Check for all missing values
    if all(ismissing, region_values)
        return Try.Err("Region column $region_col contains only missing values")
    end
    
    # Check for empty strings after converting to string
    string_values = string.(skipmissing(region_values))
    if any(isempty∘strip, string_values)
        return Try.Err("Region column $region_col contains empty or whitespace-only values")
    end
    
    # Check for duplicate regions
    unique_regions = unique(string_values)
    if length(unique_regions) != length(string_values)
        return Try.Err("Region column $region_col contains duplicate values")
    end
    
    return Try.Ok(region_col)
end

"""
    validate_parameters(config::GeoFacetConfig)

Validate all configuration parameters for consistency and valid values.

# Arguments
- `config::GeoFacetConfig`: Configuration to validate

# Returns
- `Try.Ok{Nothing}`: All parameters are valid
- `Try.Err{String}`: Error message describing invalid parameter
"""
function validate_parameters(config::GeoFacetConfig)
    # Validate missing_regions parameter
    if !(config.missing_regions in [:skip, :empty, :error])
        return Try.Err("missing_regions must be one of :skip, :empty, :error")
    end
    
    # Validate link_axes parameter
    if !(config.link_axes in [:none, :x, :y, :both])
        return Try.Err("link_axes must be one of :none, :x, :y, :both")
    end
    
    # Validate additional_regions parameter
    if !(config.additional_regions in [:warn, :error])
        return Try.Err("additional_regions must be one of :warn, :error")
    end
    
    # Validate axis_kwargs_list parameter
    if !isa(config.axis_kwargs_list, Vector{<:NamedTuple})
        return Try.Err("axis_kwargs_list must be a Vector of NamedTuples")
    end
    
    # Validate plot function is callable
    if !isa(config.plot_func, Function)
        return Try.Err("plot_func must be a callable function")
    end
    
    # Validate grid is not empty
    if isempty(config.grid)
        return Try.Err("Grid cannot be empty")
    end
    
    return Try.Ok(nothing)
end

"""
    validate_region_consistency(spec::GeoFacetSpec)

Validate consistency between data regions and grid regions based on configuration.

# Arguments
- `spec::GeoFacetSpec`: Processed specification to validate

# Returns
- `Try.Ok{Nothing}`: Region consistency is valid
- `Try.Err{String}`: Error message describing consistency issue
"""
function validate_region_consistency(spec::GeoFacetSpec)
    config = spec.config
    
    # Handle missing regions validation
    if !isempty(spec.missing_from_data) && config.missing_regions == :error
        missing_list = join(spec.missing_from_data, ", ")
        return Try.Err("Missing regions in data: $missing_list")
    end
    
    # Handle additional regions validation
    if !isempty(spec.extra_from_data) && config.additional_regions == :error
        extra_list = join(spec.extra_from_data, ", ")
        return Try.Err("Additional regions in data not present in grid: $extra_list")
    end
    
    return Try.Ok(nothing)
end
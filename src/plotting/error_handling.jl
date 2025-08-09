"""
Error handling consolidation for geofacet plotting
"""

using Try

export GeofacetError, handle_plot_error, handle_region_error, collect_region_errors, format_error_message

"""
    GeofacetError

Custom error type for geofacet-specific errors.

# Fields
- `message::String`: Error message
- `region::Union{String, Nothing}`: Region code where error occurred (if applicable)
- `error_type::Symbol`: Type of error (:validation, :plotting, :data, :configuration)
- `original_error::Union{Exception, Nothing}`: Original exception that caused this error
"""
struct GeofacetError <: Exception
    message::String
    region::Union{String, Nothing}
    error_type::Symbol
    original_error::Union{Exception, Nothing}
    
    function GeofacetError(message::String, region::Union{String, Nothing} = nothing, error_type::Symbol = :general, original_error::Union{Exception, Nothing} = nothing)
        new(message, region, error_type, original_error)
    end
end

"""
    handle_plot_error(plot_func::Function, gl::GridLayout, region_data::AbstractDataFrame, region_code::String; kwargs...)

Execute a plot function with comprehensive error handling.

# Arguments
- `plot_func::Function`: User-provided plotting function
- `gl::GridLayout`: GridLayout for the plot
- `region_data::AbstractDataFrame`: Data for the specific region
- `region_code::String`: Region identifier for error reporting
- `kwargs...`: Additional arguments passed to the plot function

# Returns
- `Try.Ok{Any}`: Result of successful plot function execution
- `Try.Err{GeofacetError}`: Wrapped error with context information
"""
function handle_plot_error(plot_func::Function, gl::GridLayout, region_data::AbstractDataFrame, region_code::String; kwargs...)
    try
        result = plot_func(gl, region_data; kwargs...)
        return Try.Ok(result)
    catch e
        error_msg = "Failed to plot region '$region_code': $(string(e))"
        geofacet_error = GeofacetError(error_msg, region_code, :plotting, e)
        return Try.Err(geofacet_error)
    end
end

"""
    handle_region_error(region_code::String, error::Exception, error_type::Symbol = :general) -> GeofacetError

Create a GeofacetError for a region-specific error.

# Arguments
- `region_code::String`: Region where the error occurred
- `error::Exception`: Original error
- `error_type::Symbol`: Type of error for categorization

# Returns
- `GeofacetError`: Wrapped error with region context
"""
function handle_region_error(region_code::String, error::Exception, error_type::Symbol = :general)
    error_msg = "Error in region '$region_code': $(string(error))"
    return GeofacetError(error_msg, region_code, error_type, error)
end

"""
    collect_region_errors(region_results::Vector) -> Tuple{Vector{String}, Vector{GeofacetError}}

Collect and separate successful regions from failed regions.

# Arguments
- `region_results::Vector`: Results from processing multiple regions

# Returns
- `Tuple{Vector{String}, Vector{GeofacetError}}`: (successful_regions, failed_errors)
"""
function collect_region_errors(region_results::Vector)
    successful_regions = String[]
    failed_errors = GeofacetError[]
    
    for result in region_results
        if Try.isok(result)
            # Assuming the successful result contains region code
            push!(successful_regions, Try.unwrap(result))
        else
            push!(failed_errors, Try.unwrap_err(result))
        end
    end
    
    return (successful_regions, failed_errors)
end

"""
    format_error_message(errors::Vector{GeofacetError}, missing_regions::Symbol) -> String

Format a comprehensive error message from multiple GeofacetErrors.

# Arguments
- `errors::Vector{GeofacetError}`: List of errors to format
- `missing_regions::Symbol`: How missing regions should be handled (:skip, :empty, :error)

# Returns
- `String`: Formatted error message
"""
function format_error_message(errors::Vector{GeofacetError}, missing_regions::Symbol)
    if isempty(errors)
        return ""
    end
    
    # Group errors by type
    plotting_errors = filter(e -> e.error_type == :plotting, errors)
    validation_errors = filter(e -> e.error_type == :validation, errors)
    data_errors = filter(e -> e.error_type == :data, errors)
    config_errors = filter(e -> e.error_type == :configuration, errors)
    other_errors = filter(e -> !(e.error_type in [:plotting, :validation, :data, :configuration]), errors)
    
    message_parts = String[]
    
    if !isempty(plotting_errors)
        regions = [e.region for e in plotting_errors if !isnothing(e.region)]
        push!(message_parts, "Plotting failed for regions: $(join(regions, ", "))")
    end
    
    if !isempty(validation_errors)
        push!(message_parts, "Validation errors: $(length(validation_errors)) issues found")
    end
    
    if !isempty(data_errors)
        regions = [e.region for e in data_errors if !isnothing(e.region)]
        push!(message_parts, "Data errors in regions: $(join(regions, ", "))")
    end
    
    if !isempty(config_errors)
        push!(message_parts, "Configuration errors: $(length(config_errors)) issues found")
    end
    
    if !isempty(other_errors)
        push!(message_parts, "Other errors: $(length(other_errors)) issues found")
    end
    
    base_message = join(message_parts, "; ")
    
    # Add handling instruction based on missing_regions setting
    handling_message = if missing_regions == :error
        "Set missing_regions=:skip to ignore failed regions, or missing_regions=:empty to create empty plots."
    else
        "Failed regions were $(missing_regions == :skip ? "skipped" : "replaced with empty plots")."
    end
    
    return "$base_message. $handling_message"
end

"""
    handle_missing_region(region_code::String, gl::GridLayout, missing_regions::Symbol, processed_axis_kwargs_list::Vector{NamedTuple})

Handle a region that is missing from the data based on the missing_regions setting.

# Arguments
- `region_code::String`: Region that is missing
- `gl::GridLayout`: GridLayout for the region
- `missing_regions::Symbol`: How to handle missing regions
- `processed_axis_kwargs_list::Vector{NamedTuple}`: Axis configuration for empty plots

# Returns
- `Try.Ok{Nothing}`: Missing region handled successfully
- `Try.Err{GeofacetError}`: Error handling the missing region
"""
function handle_missing_region(region_code::String, gl::GridLayout, missing_regions::Symbol, processed_axis_kwargs_list::Vector{NamedTuple})
    if missing_regions == :skip
        return Try.Ok(nothing)
    elseif missing_regions == :empty
        try
            # Create empty axis for the region
            for processed_axis_kwargs in processed_axis_kwargs_list
                Axis(gl[1, 1]; title = region_code, processed_axis_kwargs...)
            end
            return Try.Ok(nothing)
        catch e
            error_msg = "Failed to create empty axis for missing region '$region_code'"
            return Try.Err(GeofacetError(error_msg, region_code, :plotting, e))
        end
    else  # missing_regions == :error
        error_msg = "Region '$region_code' is missing from data"
        return Try.Err(GeofacetError(error_msg, region_code, :data))
    end
end

"""
    validate_error_handling_config(missing_regions::Symbol, additional_regions::Symbol)

Validate error handling configuration parameters.

# Arguments
- `missing_regions::Symbol`: Missing regions handling mode
- `additional_regions::Symbol`: Additional regions handling mode

# Returns
- `Try.Ok{Nothing}`: Configuration is valid
- `Try.Err{GeofacetError}`: Configuration error
"""
function validate_error_handling_config(missing_regions::Symbol, additional_regions::Symbol)
    if !(missing_regions in [:skip, :empty, :error])
        error_msg = "missing_regions must be one of :skip, :empty, :error"
        return Try.Err(GeofacetError(error_msg, nothing, :configuration))
    end
    
    if !(additional_regions in [:warn, :error])
        error_msg = "additional_regions must be one of :warn, :error"
        return Try.Err(GeofacetError(error_msg, nothing, :configuration))
    end
    
    return Try.Ok(nothing)
end

"""
    wrap_user_function_error(func_name::String, error::Exception, region::Union{String, Nothing} = nothing) -> GeofacetError

Wrap errors from user-provided functions with helpful context.

# Arguments
- `func_name::String`: Name of the function that failed
- `error::Exception`: Original error
- `region::Union{String, Nothing}`: Region context if applicable

# Returns
- `GeofacetError`: Wrapped error with user-friendly message
"""
function wrap_user_function_error(func_name::String, error::Exception, region::Union{String, Nothing} = nothing)
    region_context = isnothing(region) ? "" : " for region '$region'"
    error_msg = "User function '$func_name' failed$region_context: $(string(error))"
    return GeofacetError(error_msg, region, :plotting, error)
end

"""
    create_error_summary(successful_regions::Vector{String}, failed_errors::Vector{GeofacetError}) -> NamedTuple

Create a summary of processing results including successes and failures.

# Arguments
- `successful_regions::Vector{String}`: List of successfully processed regions
- `failed_errors::Vector{GeofacetError}`: List of errors that occurred

# Returns
- `NamedTuple`: Summary with fields:
  - `total_regions::Int`: Total number of regions processed
  - `successful_count::Int`: Number of successful regions
  - `failed_count::Int`: Number of failed regions
  - `success_rate::Float64`: Percentage of successful regions
  - `error_types::Dict{Symbol, Int}`: Count of errors by type
"""
function create_error_summary(successful_regions::Vector{String}, failed_errors::Vector{GeofacetError})
    total_regions = length(successful_regions) + length(failed_errors)
    successful_count = length(successful_regions)
    failed_count = length(failed_errors)
    success_rate = total_regions > 0 ? (successful_count / total_regions) * 100.0 : 0.0
    
    # Count errors by type
    error_types = Dict{Symbol, Int}()
    for error in failed_errors
        error_types[error.error_type] = get(error_types, error.error_type, 0) + 1
    end
    
    return (
        total_regions = total_regions,
        successful_count = successful_count,
        failed_count = failed_count,
        success_rate = success_rate,
        error_types = error_types
    )
end
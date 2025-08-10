"""
Standardized error handling utilities for GeoFacetMakie.jl

This module provides consistent error handling patterns to eliminate duplication
and ensure uniform error handling across the codebase.
"""

using Try

"""
    @unwrap_or_return(result)

Macro for early return pattern in internal functions.
If `result` is an error, returns it immediately. Otherwise, unwraps the value.

# Usage
```julia
function internal_function()
    result = some_operation()
    value = @unwrap_or_return result
    # Continue with value...
end
```
"""
macro unwrap_or_return(result)
    quote
        local res = $(esc(result))
        Try.iserr(res) && return res
        Try.unwrap(res)
    end
end

"""
    @unwrap_or_throw(result, exception_type=ArgumentError)

Macro for converting Try results to exceptions in public API functions.
If `result` is an error, throws the specified exception type. Otherwise, unwraps the value.

# Usage
```julia
function public_function()
    result = some_operation()
    value = @unwrap_or_throw result ArgumentError
    # Continue with value...
end
```
"""
macro unwrap_or_throw(result, exception_type=ArgumentError)
    quote
        local res = $(esc(result))
        if Try.iserr(res)
            throw($(esc(exception_type))(Try.unwrap_err(res)))
        end
        Try.unwrap(res)
    end
end

"""
    @unwrap_or_warn(result, message_prefix="Operation failed")

Macro for non-critical operations that should warn on failure but not stop execution.
If `result` is an error, logs a warning and returns `nothing`. Otherwise, unwraps the value.

# Usage
```julia
function optional_operation()
    result = some_operation()
    value = @unwrap_or_warn result "Legend creation failed"
    # Continue regardless...
end
```
"""
macro unwrap_or_warn(result, message_prefix="Operation failed")
    quote
        local res = $(esc(result))
        if Try.iserr(res)
            @warn "$($(esc(message_prefix))): $(Try.unwrap_err(res))"
            nothing
        else
            Try.unwrap(res)
        end
    end
end

"""
    try_operation(f::Function, error_message::String="Operation failed")

Wraps a function call in Try.jl error handling.
Returns `Try.Ok(result)` on success or `Try.Err(error_message)` on failure.

# Arguments
- `f`: Function to execute
- `error_message`: Base error message (exception details will be appended)

# Usage
```julia
result = try_operation(() -> risky_function(args), "Failed to process data")
```
"""
function try_operation(f::Function, error_message::String="Operation failed")
    try
        return Try.Ok(f())
    catch e
        return Try.Err("$error_message: $(string(e))")
    end
end

"""
    try_operation_with_context(f::Function, context::String, error_type::Symbol=:general)

Wraps a function call with contextual error information for GeofacetError.
Returns `Try.Ok(result)` on success or `Try.Err(GeofacetError)` on failure.

# Arguments
- `f`: Function to execute
- `context`: Context description for error (e.g., region code)
- `error_type`: Type of error (:data, :plotting, :configuration, :general)

# Usage
```julia
result = try_operation_with_context(() -> plot_region(data), "CA", :plotting)
```
"""
function try_operation_with_context(f::Function, context::String, error_type::Symbol=:general)
    try
        return Try.Ok(f())
    catch e
        error_msg = "Operation failed in context '$context': $(string(e))"
        geofacet_error = GeofacetError(error_msg, context, error_type, e)
        return Try.Err(geofacet_error)
    end
end

"""
    collect_results(results::Vector)

Collects successful and failed results from a vector of Try results.
Returns a tuple of (successful_values, failed_errors).

# Usage
```julia
results = [Try.Ok(1), Try.Err("error"), Try.Ok(3)]
successes, failures = collect_results(results)
# successes = [1, 3], failures = ["error"]
```
"""
function collect_results(results::Vector)
    successful_values = []
    failed_errors = []
    
    for result in results
        if Try.iserr(result)
            push!(failed_errors, Try.unwrap_err(result))
        else
            push!(successful_values, Try.unwrap(result))
        end
    end
    
    return successful_values, failed_errors
end

"""
    handle_batch_results(results::Vector, operation_name::String="batch operation")

Handles a batch of Try results with appropriate logging and error aggregation.
Returns `Try.Ok(successful_values)` if any succeeded, or `Try.Err(error_summary)` if all failed.

# Usage
```julia
results = [Try.Ok(1), Try.Err("error1"), Try.Ok(3)]
final_result = handle_batch_results(results, "region processing")
```
"""
function handle_batch_results(results::Vector, operation_name::String="batch operation")
    successful_values, failed_errors = collect_results(results)
    
    if !isempty(failed_errors)
        error_count = length(failed_errors)
        success_count = length(successful_values)
        
        if success_count > 0
            @warn "$operation_name: $error_count operations failed, $success_count succeeded"
            # Log first few errors for debugging
            for (i, error) in enumerate(failed_errors[1:min(3, length(failed_errors))])
                @warn "  Error $i: $error"
            end
            if length(failed_errors) > 3
                @warn "  ... and $(length(failed_errors) - 3) more errors"
            end
        else
            # All failed
            error_summary = "All $error_count $operation_name operations failed"
            if !isempty(failed_errors)
                error_summary *= ": $(failed_errors[1])"
            end
            return Try.Err(error_summary)
        end
    end
    
    return Try.Ok(successful_values)
end
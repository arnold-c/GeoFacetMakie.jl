"""
Configuration types and constructors for GeoFacetMakie.jl
"""

using Try
using DataFrames

export GeoFacetConfig, GeoFacetSpec

"""
    GeoFacetConfig

Complete configuration struct containing all parameters for geofacet plotting.
This centralizes all configuration options and provides validation.

# Fields
- `data::AbstractDataFrame`: Input data for plotting
- `region_col::Symbol`: Column name containing region identifiers
- `plot_func::Function`: User-provided plotting function
- `missing_regions::Symbol`: How to handle missing regions (:skip, :empty, :error)
- `grid::GeoGrid`: Grid layout specification
- `link_axes::Symbol`: Axis linking mode (:none, :x, :y, :both)
- `hide_inner_decorations::Bool`: Whether to hide inner axis decorations
- `title::String`: Main plot title
- `titlekwargs::NamedTuple`: Title styling options
- `figure_kwargs::NamedTuple`: Figure creation options
- `common_axis_kwargs::NamedTuple`: Common axis styling options
- `axis_kwargs_list::Vector{NamedTuple}`: Per-axis styling options
- `legend_kwargs::NamedTuple`: Legend configuration options
- `func_kwargs::NamedTuple`: Additional arguments passed to plot function
- `additional_regions::Symbol`: How to handle extra regions in data (:warn, :error)
"""
struct GeoFacetConfig{D <: AbstractDataFrame}
    data::D
    region_col::Symbol
    plot_func::Function
    missing_regions::Symbol
    grid::GeoGrid
    link_axes::Symbol
    hide_inner_decorations::Bool
    title::String
    titlekwargs::NamedTuple
    figure_kwargs::NamedTuple
    common_axis_kwargs::NamedTuple
    axis_kwargs_list::Vector{NamedTuple}
    legend_kwargs::NamedTuple
    func_kwargs::NamedTuple
    additional_regions::Symbol
    failed_regions::Symbol

    """
    	GeoFacetConfig(data, region_col, plot_func; kwargs...)

    Create a validated GeoFacetConfig with all plotting parameters.

    # Arguments
    - `data::AbstractDataFrame`: Input data for plotting
    - `region_col::Union{String,Symbol}`: Column name containing region identifiers
    - `plot_func::Function`: User-provided plotting function

    # Keyword Arguments
    - `missing_regions::Symbol = :skip`: How to handle missing regions (:skip, :empty, :error)
    - `grid::GeoGrid = us_state_grid1`: Grid layout specification
    - `link_axes::Symbol = :none`: Axis linking mode (:none, :x, :y, :both)
    - `hide_inner_decorations::Bool = true`: Whether to hide inner axis decorations
    - `title::String = ""`: Main plot title
    - `titlekwargs::NamedTuple = NamedTuple()`: Title styling options
    - `figure_kwargs::NamedTuple = NamedTuple()`: Figure creation options
    - `common_axis_kwargs::NamedTuple = NamedTuple()`: Common axis styling options
    - `axis_kwargs_list::Vector{NamedTuple} = NamedTuple[]`: Per-axis styling options
    - `legend_kwargs::NamedTuple = NamedTuple()`: Legend configuration options
    - `func_kwargs::NamedTuple = NamedTuple()`: Additional arguments passed to plot function
    - `additional_regions::Symbol = :error`: How to handle extra regions in data (:warn, :error)
    - `failed_regions::Symbol = :error`: How to handle any region plots that fail (:warn, :error)

    # Returns
    - `Try.Ok{GeoFacetConfig}`: Valid configuration
    - `Try.Err{String}`: Error message if validation fails
    """
    function GeoFacetConfig(
            data::D,
            region_col::Union{String, Symbol},
            plot_func::Function;
            missing_regions::Symbol = :skip,
            grid::GeoGrid,
            link_axes::Symbol = :none,
            hide_inner_decorations::Bool = true,
            title::String = "",
            titlekwargs::NamedTuple = NamedTuple(),
            figure_kwargs::NamedTuple = NamedTuple(),
            common_axis_kwargs::NamedTuple = NamedTuple(),
            axis_kwargs_list::Vector{NamedTuple} = NamedTuple[],
            legend_kwargs::NamedTuple = NamedTuple(),
            func_kwargs::NamedTuple = NamedTuple(),
            additional_regions::Symbol = :error,
            failed_regions::Symbol = :error
        ) where {D <: AbstractDataFrame}

        # Convert region_col to Symbol
        region_col_sym = region_col isa String ? Symbol(region_col) : region_col

        return new{D}(
            data,
            region_col_sym,
            plot_func,
            missing_regions,
            grid,
            link_axes,
            hide_inner_decorations,
            title,
            titlekwargs,
            figure_kwargs,
            common_axis_kwargs,
            axis_kwargs_list,
            legend_kwargs,
            func_kwargs,
            additional_regions,
            failed_regions
        )
    end
end

"""
    GeoFacetSpec

Processed specification containing validated configuration and derived data structures.
This represents the validated and processed configuration ready for plotting.

# Fields
- `config::GeoFacetConfig`: Original configuration
- `grouped_data::GroupedDataFrame`: Data grouped by region
- `available_regions::Set{String}`: Set of regions available in data
- `grid_regions::Set{String}`: Set of regions in the grid
- `missing_from_data::Set{String}`: Regions in grid but not in data
- `extra_from_data::Set{String}`: Regions in data but not in grid
- `neighbor_detection_grid::GeoGrid`: Grid used for neighbor detection
- `max_row::Int`: Maximum row in grid
- `max_col::Int`: Maximum column in grid
- `num_axes::Int`: Number of axes per facet
"""
struct GeoFacetSpec{D <: AbstractDataFrame}
    config::GeoFacetConfig{D}
    grouped_data::GroupedDataFrame
    available_regions::Set{String}
    grid_regions::Set{String}
    missing_from_data::Set{String}
    extra_from_data::Set{String}
    neighbor_detection_grid::GeoGrid
    max_row::Int
    max_col::Int
    num_axes::Int

    """
        GeoFacetSpec(config::GeoFacetConfig)

    Create a processed specification from a validated configuration.
    This performs all data processing and validation steps.

    # Arguments
    - `config::GeoFacetConfig`: Validated configuration

    # Returns
    - `GeoFacetSpec`: Processed specification ready for plotting
    """
    function GeoFacetSpec(config::GeoFacetConfig{D}) where {D <: AbstractDataFrame}
        # Process data
        grouped_data = _prepare_grouped_data(config.data, config.region_col)
        available_regions = _get_available_regions(grouped_data, config.region_col)
        grid_regions = Set(config.grid.region)

        # Calculate region differences
        missing_from_data = setdiff(grid_regions, available_regions)
        extra_from_data = setdiff(available_regions, grid_regions)

        # Determine neighbor detection grid
        neighbor_detection_grid = if config.missing_regions == :empty
            config.grid  # Use full grid since empty axes will be created
        else
            # Create filtered grid containing only positions with data
            data_entries = GridEntry[]
            for entry in config.grid
                if entry.region in available_regions
                    push!(data_entries, entry)
                end
            end
            StructArray(data_entries)
        end

        # Get grid dimensions
        max_row, max_col = grid_dimensions(config.grid)

        # Determine number of axes
        num_axes = isempty(config.axis_kwargs_list) ? 1 : length(config.axis_kwargs_list)

        return new{D}(
            config,
            grouped_data,
            available_regions,
            grid_regions,
            missing_from_data,
            extra_from_data,
            neighbor_detection_grid,
            max_row,
            max_col,
            num_axes
        )
    end
end

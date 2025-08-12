# Architecture and Logic Flow

This document details the internal architecture and logic flow of the GeoFacetMakie.jl plotting system.

## Core Plotting Logic Flow

The following diagram illustrates the complete execution flow of the `geofacet` function, showing how data flows through the various processing phases:

```mermaid
flowchart TD
    Start([User calls geofacet]) --> Phase1[Phase 1: Configuration & Validation]

    Phase1 --> CreateConfig[_create_and_validate_config]
    CreateConfig --> ValidateConfig[validate_geofacet_config]
    ValidateConfig --> ValidateData[validate_data]
    ValidateConfig --> ValidateRegion[validate_region_column]
    ValidateConfig --> ValidateParams[validate_parameters]

    ValidateData --> Phase2[Phase 2: Specification Creation]
    ValidateRegion --> Phase2
    ValidateParams --> Phase2
    Phase2 --> CreateSpec[_create_specification]
    CreateSpec --> PrepareData[_prepare_grouped_data]
    PrepareData --> GetRegions[_get_available_regions]
    GetRegions --> AnalyzeCoverage[analyze_region_coverage]

    AnalyzeCoverage --> Phase3[Phase 3: Region Processing]
    Phase3 --> ProcessRegions[process_regions]
    ProcessRegions --> CheckMissing{Missing regions?}
    CheckMissing -->|Error mode| ErrorMissing[Throw Error]
    CheckMissing -->|Skip/Warn| CheckExtra{Extra regions?}
    CheckExtra -->|Error mode| ErrorExtra[Throw Error]
    CheckExtra -->|Warn| Phase4

    Phase4[Phase 4: Figure & Layout Creation]
    Phase4 --> CreateFigure[create_figure_and_layout]
    CreateFigure --> MakeFigure[Create Makie Figure]
    MakeFigure --> MakeGrid[Create GridLayout]

    MakeGrid --> Phase5[Phase 5: Plot Generation]
    Phase5 --> GeneratePlots[_generate_plots]

    GeneratePlots --> ForEachRegion{For each grid entry}
    ForEachRegion --> CreateRegionLayout[create_region_layout]
    CreateRegionLayout --> CalcDecorations[calculate_axis_decorations]
    CalcDecorations --> MergeKwargs[_merge_all_axis_kwargs]
    MergeKwargs --> GenRegionPlot[_generate_region_plot]

    GenRegionPlot --> HasData{Region has data?}
    HasData -->|Yes| GetData[get_region_data_safe]
    GetData --> ExecutePlot[_execute_plot_function]
    HasData -->|No| HandleMissing[handle_missing_region]

    ExecutePlot --> UserFunc[User's plot_func]
    HandleMissing --> EmptyAxis[Create empty axis]

    UserFunc --> NextRegion{More regions?}
    EmptyAxis --> NextRegion
    NextRegion -->|Yes| ForEachRegion
    NextRegion -->|No| Phase6

    Phase6[Phase 6: Axis Linking]
    Phase6 --> ManageLinks[manage_axis_linking]
    ManageLinks --> CollectAxes[collect_axes_for_linking]
    CollectAxes --> LinkAxes[link_axes!]

    LinkAxes --> Phase7[Phase 7: Title Addition]
    Phase7 --> AddTitle[add_title_to_layout]

    AddTitle --> Phase8[Phase 8: Legend Creation]
    Phase8 --> CreateLegend[create_legend]
    CreateLegend --> DetectLabels[detect_labeled_plots]
    DetectLabels --> HasLabels{Has labeled plots?}
    HasLabels -->|Yes| PositionLegend[position_legend]
    HasLabels -->|No| SkipLegend[Skip legend]

    PositionLegend --> ReturnFig[Return Figure]
    SkipLegend --> ReturnFig

    ReturnFig --> End([Complete])

    ErrorMissing --> End
    ErrorExtra --> End

    style Phase1 fill:#e1f5fe,color:#2D2D2D
    style Phase2 fill:#f3e5f5,color:#2D2D2D
    style Phase3 fill:#fff3e0,color:#2D2D2D
    style Phase4 fill:#e8f5e9,color:#2D2D2D
    style Phase5 fill:#fce4ec,color:#2D2D2D
    style Phase6 fill:#f1f8e9,color:#2D2D2D
    style Phase7 fill:#ede7f6,color:#2D2D2D
    style Phase8 fill:#e0f2f1,color:#2D2D2D
    style UserFunc fill:#ffeb3b,stroke:#f57c00,stroke-width:3px,color:#2D2D2D
```

## Error Handling Flow

```mermaid
flowchart LR
    subgraph Error Types
        ValidationErr[Validation Error]
        DataErr[Data Error]
        PlotErr[Plotting Error]
        ConfigErr[Configuration Error]
    end

    subgraph Error Modes
        ErrorMode[":error mode"]
        WarnMode[":warn mode"]
        SkipMode[":skip mode"]
    end

    subgraph Handling
        ThrowError[Throw GeofacetError]
        LogWarning[Log Warning]
        Continue[Continue Processing]
    end

    ValidationErr --> ErrorMode --> ThrowError
    DataErr --> ErrorMode --> ThrowError
    PlotErr --> WarnMode --> LogWarning
    ConfigErr --> SkipMode --> Continue
```

## Data Flow Through Components

```mermaid
graph LR
    subgraph Input
        Data[DataFrame]
        RegionCol[Region Column]
        PlotFunc[Plot Function]
        Grid[GeoGrid]
    end

    subgraph Processing
        Config[GeoFacetConfig]
        Spec[GeoFacetSpec]
        GroupedData[GroupedDataFrame]
        RegionMap[Region Mapping]
    end

    subgraph Output
        Figure[Makie Figure]
        GridLayout[GridLayout]
        Axes[Region Axes]
        Legend[Legend]
    end

    Data --> Config
    RegionCol --> Config
    PlotFunc --> Config
    Grid --> Config

    Config --> Spec
    Config --> GroupedData
    GroupedData --> RegionMap

    Spec --> Figure
    Spec --> GridLayout
    GridLayout --> Axes
    Axes --> Legend
    Legend --> Figure
```

## Function Reference

### Core Orchestration Functions

#### Main Entry Point
- `geofacet(data, region_col, plot_func; kwargs...)` - Main entry point for creating geofacet plots

#### Phase Functions
- `_create_and_validate_config(...)` - Create and validate configuration (Phase 1)
- `_create_specification(config)` - Create specification from config (Phase 2)
- `process_regions(spec)` - Process and validate regions (Phase 3)
- `create_figure_and_layout(spec)` - Create figure and main grid (Phase 4)
- `_generate_plots(spec, grid_layout)` - Generate all region plots (Phase 5)
- `manage_axis_linking(spec, layouts)` - Link axes as configured (Phase 6)
- `add_title_to_layout(grid_layout, title, kwargs)` - Add title to plot (Phase 7)
- `create_legend(fig, spec, grid_layout)` - Create and position legend (Phase 8)

### Validation Functions (`validation.jl`)
- `validate_geofacet_config(config)` - Comprehensive config validation
- `validate_data(data)` - Validate input DataFrame
- `validate_region_column(data, region_col)` - Validate region column exists
- `validate_parameters(config)` - Validate configuration parameters
- `validate_plot_function(plot_func)` - Validate user's plot function
- `validate_grid(grid)` - Validate grid structure

### Data Processing Functions (`data_processing.jl`)
- `_prepare_grouped_data(data, region_col)` - Group data by region
- `_get_available_regions(grouped_data, region_col)` - Extract available regions
- `_has_region_data(available_regions, region_code)` - Check if region has data
- `_get_region_data(grouped_data, region_code, region_col)` - Get data for specific region

### Region Processing Functions (`region_processing.jl`)
- `process_regions(spec)` - Main region processing and validation
- `analyze_region_coverage(grid, available_regions)` - Analyze data/grid coverage
- `get_region_data_safe(spec, region_code)` - Safely get region data with error handling
- `prepare_region_mapping(grid)` - Create region to grid position mapping
- `handle_missing_region(region_code, layout, mode, kwargs)` - Handle missing regions
- `handle_region_error(region_code, error, phase)` - Create region-specific errors

### Grid Layout Management Functions (`grid_layout_management.jl`)
- `create_figure_and_layout(spec)` - Create main figure and grid
- `create_region_layout(grid_layout, row, col)` - Create layout for specific region
- `manage_axis_linking(spec, created_layouts)` - Manage axis linking
- `collect_axes_for_linking(created_layouts, link_mode)` - Collect axes for linking
- `link_axes!(axes, link_mode)` - Perform actual axis linking
- `add_title_to_layout(grid_layout, title, kwargs)` - Add title to layout

### Axis Management Functions (`axis_management.jl`)
- `_get_yaxis_position(axis_kwargs)` - Get y-axis position from kwargs
- `_merge_axis_kwargs(common, per_axis, decorations, num_axes)` - Merge axis kwargs
- `hide_all_decorations!(layout)` - Hide all axis decorations
- `collect_gl_axes(layouts)` - Collect all axes from layouts
- `collect_gl_axes_by_position(layouts)` - Collect axes grouped by position
- `_collect_axes_recursive!(axes, layout)` - Recursively collect axes

### Axis Decoration Functions (`axis_decoration.jl`)
- `calculate_axis_decorations(spec, region_code)` - Calculate decoration hiding
- `_should_hide_x_decorations(spec, region_code)` - Check if x decorations should be hidden
- `_should_hide_y_decorations(spec, region_code)` - Check if y decorations should be hidden
- `_is_inner_region(spec, region_code)` - Check if region is interior
- `_has_neighbor_below(spec, region_code)` - Check for neighbor below
- `_has_neighbor_right(spec, region_code)` - Check for neighbor to right

### Legend Management Functions (`legend_management.jl`)
- `create_legend(fig, spec, grid_layout)` - Create and position legend
- `position_legend(fig, grid_layout, position, kwargs)` - Position legend in layout
- `detect_labeled_plots(fig)` - Detect if any plots have labels
- `calculate_legend_position(spec, kwargs)` - Calculate optimal legend position
- `_extract_legend_config(legend_kwargs)` - Extract legend configuration
- `_find_labeled_plots_recursive(layout)` - Recursively find labeled plots

### Error Handling Functions (`error_handling.jl`)
- `handle_region_error(region_code, error, phase)` - Create region-specific errors
- `wrap_user_function_error(func_name, error, region_code)` - Wrap user function errors
- `format_error_message(errors, mode)` - Format error messages
- `@unwrap_or_throw` - Macro for Try.jl error handling
- `@unwrap_or_warn` - Macro for warning on errors
- `@unwrap_or_return` - Macro for early return on errors

### Utility Functions (`kwargs_utils.jl`)
- `merge_kwargs_with_defaults(user_kwargs, defaults)` - Merge kwargs with defaults
- `merge_layered_kwargs(common, per_item, overrides, num_items)` - Layer multiple kwargs
- `extract_kwargs(kwargs, keys)` - Extract specific keys from kwargs
- `filter_kwargs(kwargs, keys)` - Filter out specific keys from kwargs

### Plot Execution Functions
- `_generate_region_plot(spec, layout, region_code, kwargs)` - Generate single region plot
- `_execute_plot_function(plot_func, layout, data, region_code, kwargs, func_kwargs)` - Execute user's plot function
- `_merge_all_axis_kwargs(spec, decoration_kwargs)` - Merge all axis kwargs sources

## Key Design Patterns

### 1. Try.jl Error Handling
All functions use Try.jl for consistent error handling:
- Functions return `Try.Ok(value)` on success
- Functions return `Try.Err(message)` on failure
- Errors are propagated using `@unwrap_or_*` macros

### 2. Phased Processing
The main function is organized into 8 distinct phases:
- Each phase has clear responsibilities
- Phases can fail independently
- Critical phases (1-5) stop execution on failure
- Non-critical phases (6-8) log warnings but continue

### 3. Configuration-Driven Behavior
All behavior is controlled through the `GeoFacetConfig`:
- Missing region handling (`:skip`, `:empty`, `:error`)
- Additional region handling (`:warn`, `:error`)
- Axis linking mode (`:none`, `:x`, `:y`, `:both`)
- Decoration hiding preferences

### 4. Layered Kwargs Merging
Keyword arguments are merged in priority order:
1. Decoration kwargs (highest priority)
2. Per-axis kwargs
3. Common kwargs (lowest priority)

### 5. Recursive Layout Processing
GridLayouts are processed recursively to:
- Find all axes for linking
- Detect labeled plots for legends
- Apply decorations uniformly

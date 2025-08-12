# Architecture and Logic Flow

This document details the internal architecture and logic flow of the GeoFacetMakie.jl plotting system.

## Core Plotting Logic Flow

The following diagram illustrates the complete execution flow of the `geofacet` function, showing how data flows through the various processing phases:

```mermaid
flowchart TD
    Start([User calls geofacet]) --> Phase1[Phase 1: Configuration & Validation]

    Phase1 --> CreateConfig[_create_and_validate_config]
    CreateConfig --> GeoFacetConfig[GeoFacetConfig constructor]
    GeoFacetConfig --> ValidateConfig[validate_geofacet_config]
    ValidateConfig --> ValidateData[validate_data]
    ValidateConfig --> ValidateRegion[validate_region_column]
    ValidateConfig --> ValidateParams[validate_parameters]

    ValidateData --> Phase2[Phase 2: Specification Creation]
    ValidateRegion --> Phase2
    ValidateParams --> Phase2
    Phase2 --> CreateSpec[_create_and_validate_specification]
    CreateSpec --> GeoFacetSpec[GeoFacetSpec constructor]
    GeoFacetSpec --> PrepareData[_prepare_grouped_data]
    PrepareData --> GetRegions[_get_available_regions]
    GetRegions --> ValidateRegions[validate_region_consistency]

    ValidateRegions --> Phase3[Phase 3: Region Processing]
    Phase3 --> ProcessRegions[process_regions]
    ProcessRegions --> AnalyzeCoverage[analyze_region_coverage]
    AnalyzeCoverage --> CheckMissing{Missing regions?}
    CheckMissing -->|Error mode| ErrorMissing[Throw Error]
    CheckMissing -->|Skip/Warn| CheckExtra{Extra regions?}
    CheckExtra -->|Error mode| ErrorExtra[Throw Error]
    CheckExtra -->|Warn| Phase4

    Phase4[Phase 4: Figure & Layout Creation]
    Phase4 --> CreateFigure[create_figure_and_layout]
    CreateFigure --> MergeFigureKwargs[merge_kwargs_with_defaults]
    MergeFigureKwargs --> MakeFigure[Create Makie Figure]
    MakeFigure --> MakeGrid[Create GridLayout]

    MakeGrid --> Phase5[Phase 5: Plot Generation]
    Phase5 --> GeneratePlots[_generate_plots]
    GeneratePlots --> InitCollections[Initialize created_layouts<br/>and failed_regions]

    InitCollections --> ForEachRegion{For each grid entry}
    ForEachRegion --> CreateRegionLayout[create_region_layout]
    CreateRegionLayout --> CalcDecorations[calculate_axis_decorations]
    CalcDecorations --> MergeKwargs[_merge_all_axis_kwargs]
    MergeKwargs --> GenRegionPlot[_generate_region_plot]

    GenRegionPlot --> HasData{Region has data?}
    HasData -->|Yes| GetData[get_region_data_safe]
    GetData --> ExecutePlot[_execute_plot_function]
    HasData -->|No| HandleMissing[handle_missing_region]

    ExecutePlot --> UserFunc[User's plot_func]
    HandleMissing --> CheckMissingMode{missing_regions mode?}
    CheckMissingMode -->|:empty| CreateEmpty[Create empty axis]
    CheckMissingMode -->|:skip| SkipRegion[Skip region]
    CheckMissingMode -->|:error| ErrorRegion[Add to failed_regions]

    UserFunc --> CheckSuccess{Plot successful?}
    CheckSuccess -->|Yes| NextRegion{More regions?}
    CheckSuccess -->|No| ErrorRegion
    CreateEmpty --> NextRegion
    SkipRegion --> NextRegion
    ErrorRegion --> NextRegion
    
    NextRegion -->|Yes| ForEachRegion
    NextRegion -->|No| CheckErrors{Any failed regions?}
    
    CheckErrors -->|Yes| CreateSummary[create_error_summary]
    CreateSummary --> FormatSummary[format_error_summary_message]
    FormatSummary --> HandleErrors{failed_regions mode?}
    HandleErrors -->|:error| ThrowEnhanced[Throw enhanced error]
    HandleErrors -->|:warn| WarnEnhanced[Warn with enhanced message]
    CheckErrors -->|No| Phase6
    WarnEnhanced --> Phase6

    Phase6[Phase 6: Axis Linking]
    Phase6 --> CheckLinkMode{link_axes != :none?}
    CheckLinkMode -->|Yes| ManageLinks[manage_axis_linking]
    CheckLinkMode -->|No| Phase7
    ManageLinks --> CollectAxes[collect_axes_for_linking]
    CollectAxes --> ApplyLinking[_apply_axis_linking]
    ApplyLinking --> Phase7

    Phase7[Phase 7: Title Addition]
    Phase7 --> CheckTitle{title not empty?}
    CheckTitle -->|Yes| AddTitle[add_title_to_layout]
    CheckTitle -->|No| Phase8
    AddTitle --> Phase8

    Phase8[Phase 8: Legend Creation]
    Phase8 --> CheckLegendKwargs{legend_kwargs not empty?}
    CheckLegendKwargs -->|Yes| CreateLegend[create_legend]
    CheckLegendKwargs -->|No| ReturnFig
    CreateLegend --> DetectLabels[detect_labeled_plots]
    DetectLabels --> HasLabels{Has labeled plots?}
    HasLabels -->|Yes| CalcLegendPos[calculate_legend_position]
    CalcLegendPos --> PositionLegend[Create Legend in GridLayout]
    HasLabels -->|No| WarnNoLabels[Warn: no labeled plots]
    WarnNoLabels --> ReturnFig

    PositionLegend --> ReturnFig[Return Figure]

    ReturnFig --> End([Complete])

    ErrorMissing --> End
    ErrorExtra --> End
    ThrowEnhanced --> End

    style Phase1 fill:#e1f5fe,color:#2D2D2D
    style Phase2 fill:#f3e5f5,color:#2D2D2D
    style Phase3 fill:#fff3e0,color:#2D2D2D
    style Phase4 fill:#e8f5e9,color:#2D2D2D
    style Phase5 fill:#fce4ec,color:#2D2D2D
    style Phase6 fill:#f1f8e9,color:#2D2D2D
    style Phase7 fill:#ede7f6,color:#2D2D2D
    style Phase8 fill:#e0f2f1,color:#2D2D2D
    style UserFunc fill:#ffeb3b,stroke:#f57c00,stroke-width:3px,color:#2D2D2D
    style GeoFacetConfig fill:#b3e5fc,stroke:#0277bd,stroke-width:2px,color:#2D2D2D
    style GeoFacetSpec fill:#c8e6c9,stroke:#388e3c,stroke-width:2px,color:#2D2D2D
```

## Error Handling Flow

```mermaid
flowchart TD
    subgraph Error Types
        ValidationErr[🔍 Validation Error]
        DataErr[📊 Data Error]
        PlotErr[🎨 Plotting Error]
        ConfigErr[⚙️ Configuration Error]
    end

    subgraph Error Processing
        CollectErrors[Collect Failed Regions]
        CreateSummary[create_error_summary]
        FormatMessage[format_error_summary_message]
        AddEmojis[get_error_emoji]
    end

    subgraph Error Modes
        ErrorMode[":error mode"]
        WarnMode[":warn mode"]
        SkipMode[":skip mode"]
    end

    subgraph Enhanced Output
        DetailedError[📊 Enhanced Error with:<br/>• Success Rate<br/>• Region Lists<br/>• Error Breakdown<br/>• Actionable Guidance]
        DetailedWarning[⚠️ Enhanced Warning with:<br/>• Coverage Analysis<br/>• Specific Failed Regions<br/>• Error Type Categorization]
        Continue[Continue Processing]
    end

    ValidationErr --> CollectErrors
    DataErr --> CollectErrors
    PlotErr --> CollectErrors
    ConfigErr --> CollectErrors
    
    CollectErrors --> CreateSummary
    CreateSummary --> FormatMessage
    FormatMessage --> AddEmojis
    
    AddEmojis --> ErrorMode --> DetailedError
    AddEmojis --> WarnMode --> DetailedWarning
    AddEmojis --> SkipMode --> Continue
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
- `_create_and_validate_specification(config)` - Create specification from config (Phase 2)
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
- `process_regions(spec)` - Main region processing with enhanced coverage analysis
- `analyze_region_coverage(spec)` - Analyze data/grid coverage with detailed statistics
- `get_region_data_safe(spec, region_code)` - Safely get region data with error handling
- `prepare_region_mapping(spec)` - Create region to grid position mapping
- `filter_regions_with_data(spec)` - Get regions that have both grid positions and data
- `get_missing_regions_list(spec)` - Get list of regions missing from data
- `validate_region_data_completeness(spec, region_code)` - Validate region data completeness

### Grid Layout Management Functions (`grid_layout_management.jl`)
- `create_figure_and_layout(spec)` - Create main figure and grid
- `create_region_layout(grid_layout, row, col)` - Create layout for specific region
- `manage_axis_linking(spec, created_layouts)` - Manage axis linking
- `collect_axes_for_linking(layouts)` - Collect axes for linking
- `_apply_axis_linking(link_mode, axes)` - Perform actual axis linking
- `create_empty_axis(layout, region_code, axis_kwargs)` - Create empty axis for missing regions
- `setup_region_axes(spec, layout, region_code, kwargs_list)` - Set up all axes for a region
- `calculate_grid_layout_size(spec)` - Calculate optimal grid layout size
- `add_title_to_layout(grid_layout, title, kwargs)` - Add title to layout
- `organize_grid_positions(spec)` - Create organized list of grid positions

### Axis Management Functions (`axis_management.jl`)
- `_get_yaxis_position(axis_kwargs)` - Get y-axis position from kwargs
- `_merge_axis_kwargs(common, per_axis, decorations, num_axes)` - Merge axis kwargs
- `hide_all_decorations!(layout)` - Hide all axis decorations
- `collect_gl_axes(layouts)` - Collect all axes from layouts
- `collect_gl_axes_by_position(layouts)` - Collect axes grouped by position
- `_collect_axes_recursive!(axes, layout)` - Recursively collect axes

### Axis Decoration Functions (`axis_decoration.jl`)
- `calculate_axis_decorations(spec, region_code)` - Calculate decoration hiding for all axes
- `get_decoration_kwargs(spec, region_code, axis_index)` - Get decoration kwargs for specific axis
- `determine_neighbor_visibility(spec, region_code)` - Determine which decorations should be visible
- `_calculate_x_decoration_kwargs(spec, region_code)` - Calculate x-axis decoration hiding
- `_calculate_y_decoration_kwargs(spec, region_code, axis_index)` - Calculate y-axis decoration hiding
- `_get_yaxis_position_for_axis(config, axis_index)` - Get y-axis position for specific axis
- `merge_decoration_kwargs(base_kwargs, decoration_kwargs)` - Merge decoration overrides
- `apply_decoration_overrides(axis_kwargs_list, decoration_kwargs_list)` - Apply decoration overrides

### Legend Management Functions (`legend_management.jl`)
- `create_legend(fig, spec, grid_layout)` - Create and position legend
- `detect_labeled_plots(fig)` - Detect if any plots have labels
- `calculate_legend_position(spec, legend_kwargs)` - Calculate optimal legend position
- `position_legend(grid_layout, legend_row, legend_col, fig, title, kwargs)` - Position legend
- `_extract_legend_config(legend_kwargs)` - Extract legend configuration
- `_adjust_grid_sizing(grid_layout, spec, legend_row, legend_col)` - Adjust grid for legend
- `validate_legend_configuration(legend_kwargs)` - Validate legend configuration

### Error Handling Functions (`error_handling.jl`)
- `GeofacetError` - Custom error type with region context and error categorization
- `handle_plot_error(plot_func, gl, region_data, region_code; kwargs...)` - Execute plot with error handling
- `handle_region_error(region_code, error, error_type)` - Create region-specific errors
- `collect_region_errors(region_results)` - Collect and separate successful/failed regions
- `format_error_message(errors, failed_regions)` - Format basic error messages
- `create_error_summary(successful_regions, failed_errors)` - Create detailed error statistics
- `format_error_summary_message(summary, failed_errors)` - Format enhanced error messages with region lists
- `get_error_emoji(error_type)` - Get appropriate emoji for error types
- `handle_missing_region(region_code, gl, missing_regions, kwargs_list)` - Handle missing regions
- `validate_error_handling_config(missing_regions, additional_regions, failed_regions)` - Validate error config
- `wrap_user_function_error(func_name, error, region)` - Wrap user function errors

### Utility Functions (`kwargs_utils.jl`)
- `merge_kwargs_lists(base_list, override_list)` - Merge two lists of kwargs element-wise
- `merge_layered_kwargs(common, per_item, decorations, num_items)` - Layer multiple kwargs with priorities
- `merge_kwargs_with_defaults(user_kwargs, defaults)` - Merge kwargs with defaults
- `merge_figure_kwargs(user_kwargs)` - Merge figure kwargs with sensible defaults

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

## Enhanced Features

### 1. Coverage Analysis and User Feedback
The system now provides intelligent feedback about data coverage:
- **Low coverage (<50%)**: ⚠️ Warning with detailed statistics
- **Moderate coverage (50-80%)**: ℹ️ Informational message with coverage percentage
- **Good coverage (>80%)**: ✓ Positive feedback with exact numbers
- **Perfect coverage**: Silent operation (no unnecessary messages)

Example output:
```
┌ Info: Missing regions in data: CA, TX, NY
└ ⚠️  Low coverage: Only 45.0% of grid regions have data (23/51 regions)
```

### 2. Enhanced Error Reporting
Failed plotting operations now generate comprehensive error summaries:
- **Success rate percentage** with exact counts
- **Error breakdown by type** with specific region lists
- **Visual indicators** using emojis for quick scanning
- **Smart truncation** for long region lists (shows first 6 + count)
- **Actionable guidance** based on error severity

Example output:
```
📊 PLOTTING SUMMARY:
   Success Rate: 72.0% (36/50 regions)
   Failed Regions: 14
   Error Breakdown:
     🎨 plotting (8): CA, TX, NY, FL, IL, PA, OH, WA
     📊 data (4): GA, NC, MI, OR
     ⚙️ configuration (2): AK, HI
   ✅ Most regions plotted successfully. Minor issues detected.
```

### 3. Improved Code Organization
Recent refactoring has improved maintainability:
- **Data processing functions** extracted from inline code for reusability
- **Error handling functions** centralized in dedicated module
- **Consistent function naming** and documentation patterns
- **Better separation of concerns** between modules

### 4. Robust Error Handling
The system uses a multi-layered error handling approach:
- **Try.jl integration** for consistent error propagation
- **Custom GeofacetError type** with region context and error categorization
- **Graceful degradation** - non-critical phases continue on errors
- **User-friendly error messages** with actionable guidance

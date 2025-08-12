# Used Plotting Functions in GeoFacetMakie.jl

This document lists all plotting functions that are actively used in the codebase, traced from the main `geofacet()` function.

## Main Entry Point
- `geofacet()` - Main plotting function in `src/plotting/geofacet_core.jl:59`

## Direct Function Calls from `geofacet()`

### Phase 1: Configuration and Validation
- `_create_and_validate_config()` - `src/plotting/geofacet_core.jl:126`
  - `GeoFacetConfig()` - Constructor from types module
  - `validate_geofacet_config()` - `src/plotting/validation.jl:23`
    - `validate_data()` - `src/plotting/validation.jl:51`
    - `validate_region_column()` - `src/plotting/validation.jl:76`
    - `validate_parameters()` - `src/plotting/validation.jl:109`

### Phase 2: Data Processing and Specification Creation
- `_create_and_validate_specification()` - `src/plotting/geofacet_core.jl:160`
  - `GeoFacetSpec()` - Constructor from types module
  - `validate_region_consistency()` - `src/plotting/validation.jl:150`

### Phase 3: Region Processing and Validation
- `process_regions()` - `src/plotting/region_processing.jl:22`
  - `analyze_region_coverage()` - `src/plotting/region_processing.jl:91`

### Phase 4: Figure and Layout Creation
- `create_figure_and_layout()` - `src/plotting/grid_layout_management.jl:22`
  - `merge_kwargs_with_defaults()` - `src/plotting/kwargs_utils.jl:128`

### Phase 5: Plot Generation
- `_generate_plots()` - `src/plotting/geofacet_core.jl:175`
  - `create_region_layout()` - `src/plotting/grid_layout_management.jl:54`
  - `calculate_axis_decorations()` - `src/plotting/axis_decoration.jl:21`
    - `_calculate_x_decoration_kwargs()` - `src/plotting/axis_decoration.jl:117`
      - `has_neighbor_below()` - `src/grid_utils/grid_operations.jl:68`
    - `_calculate_y_decoration_kwargs()` - `src/plotting/axis_decoration.jl:146`
      - `_get_yaxis_position_for_axis()` - `src/plotting/axis_decoration.jl:187`
      - `has_neighbor_right()` - `src/grid_utils/grid_operations.jl:88`
      - `has_neighbor_left()` - `src/grid_utils/grid_operations.jl:78`
  - `_merge_all_axis_kwargs()` - `src/plotting/geofacet_core.jl:290`
    - `_merge_axis_kwargs()` - `src/plotting/axis_management.jl:42`
      - `merge_layered_kwargs()` - `src/plotting/kwargs_utils.jl:72`
  - `_generate_region_plot()` - `src/plotting/geofacet_core.jl:235`
    - `get_region_data_safe()` - `src/plotting/region_processing.jl:123`
    - `_execute_plot_function()` - `src/plotting/geofacet_core.jl:269`
      - `wrap_user_function_error()` - `src/plotting/error_handling.jl:250`
    - `handle_missing_region()` - `src/plotting/error_handling.jl:179`
  - `handle_region_error()` - `src/plotting/error_handling.jl:72`
  - `create_error_summary()` - `src/plotting/error_handling.jl:273`
  - `format_error_message()` - `src/plotting/error_handling.jl:116`
  - `format_error_summary_message()` - `src/plotting/error_handling.jl:299`
    - `get_error_emoji()` - `src/plotting/error_handling.jl:365`

### Phase 6: Axis Linking (non-critical)
- `manage_axis_linking()` - `src/plotting/grid_layout_management.jl:76`
  - `collect_axes_for_linking()` - `src/plotting/grid_layout_management.jl:111`
    - `collect_gl_axes_by_position()` - `src/plotting/axis_management.jl:109`
      - `_collect_axes_ordered()` - `src/plotting/axis_management.jl:143`
        - `_collect_axes_recursive_ordered!()` - `src/plotting/axis_management.jl:185`
  - `_apply_axis_linking()` - `src/plotting/grid_layout_management.jl:178`

### Phase 7: Title Addition (non-critical)
- `add_title_to_layout()` - `src/plotting/grid_layout_management.jl:225`

### Phase 8: Legend Creation (non-critical)
- `create_legend()` - `src/plotting/legend_management.jl:24`
  - `detect_labeled_plots()` - `src/plotting/legend_management.jl:79`
    - `_has_labeled_plots()` - `src/plotting/data_processing.jl:94`
  - `_extract_legend_config()` - `src/plotting/legend_management.jl:171`
  - `calculate_legend_position()` - `src/plotting/legend_management.jl:100`
  - `_adjust_grid_sizing()` - `src/plotting/legend_management.jl:198`

## Supporting Functions Used by Above

### Data Processing Functions (used by GeoFacetConfig/GeoFacetSpec constructors)
- `_prepare_grouped_data()` - `src/plotting/data_processing.jl:21`
- `_get_available_regions()` - `src/plotting/data_processing.jl:38`

### Grid Utility Functions (used by axis decoration)
- `has_neighbor_below()` - `src/grid_utils/grid_operations.jl:68`
- `has_neighbor_left()` - `src/grid_utils/grid_operations.jl:78`
- `has_neighbor_right()` - `src/grid_utils/grid_operations.jl:88`

## Total Used Functions: 42 plotting functions + 4 grid utility functions = 46 functions

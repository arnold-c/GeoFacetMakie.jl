# Unused Plotting Functions in GeoFacetMakie.jl

This document lists all plotting functions that are defined but not currently used in the main plotting pipeline.

## Unused Functions by File

### `src/plotting/axis_decoration.jl`
- `get_decoration_kwargs()` - Line 57
  - **Purpose**: Get decoration kwargs for a specific axis of a specific region
  - **Status**: Utility function that could be useful for debugging or advanced customization
  - **Recommendation**: Keep - provides useful API for external access to decoration logic

- `determine_neighbor_visibility()` - Line 83
  - **Purpose**: Determine which axis decorations should be visible based on neighbor presence
  - **Status**: Comprehensive neighbor analysis function
  - **Recommendation**: Keep - useful for debugging and could be used by advanced users

- `merge_decoration_kwargs()` - Line 209
  - **Purpose**: Merge base axis kwargs with decoration hiding kwargs
  - **Status**: Simple wrapper around merge()
  - **Recommendation**: Consider removing - functionality covered by built-in merge()

- `apply_decoration_overrides()` - Line 225
  - **Purpose**: Apply decoration overrides to a list of axis kwargs
  - **Status**: Uses shared kwargs utility for element-wise merging
  - **Recommendation**: Keep - could be useful for batch operations

### `src/plotting/axis_management.jl`
- `_get_yaxis_position()` - Line 18
  - **Purpose**: Extract y-axis position from axis kwargs, defaulting to :left
  - **Status**: Simple utility function
  - **Recommendation**: Keep - useful utility that might be needed for future features

- `hide_all_decorations!()` - Line 59
  - **Purpose**: Hide all decorations and spines for all Axis objects within a GridLayout
  - **Status**: Utility for completely cleaning up axis appearance
  - **Recommendation**: Keep - useful for special cases or debugging

- `collect_gl_axes()` - Line 82
  - **Purpose**: Collect all Axis objects from a vector of GridLayouts
  - **Status**: Simpler version of collect_gl_axes_by_position
  - **Recommendation**: Keep - simpler API for cases where position grouping isn't needed

- `_collect_axes_recursive!()` - Line 159
  - **Purpose**: Recursively collect axes without ordering
  - **Status**: Used by collect_gl_axes()
  - **Recommendation**: Keep - supporting function for collect_gl_axes()

### `src/plotting/data_processing.jl`
- `_has_region_data()` - Line 55
  - **Purpose**: Check if a region code exists in available regions set
  - **Status**: Simple utility for case-insensitive region checking
  - **Recommendation**: Keep - useful utility function

- `_get_region_data()` - Line 72
  - **Purpose**: Retrieve data subset for a specific region using case-insensitive matching
  - **Status**: Alternative to get_region_data_safe() without Try.jl wrapping
  - **Recommendation**: Consider removing - functionality covered by get_region_data_safe()

### `src/plotting/error_handling.jl`
- `handle_plot_error()` - Line 48
  - **Purpose**: Execute a plot function with comprehensive error handling
  - **Status**: Alternative approach to plot execution with error handling
  - **Recommendation**: Consider removing - functionality covered by _execute_plot_function()

- `collect_region_errors()` - Line 88
  - **Purpose**: Collect and separate successful regions from failed regions
  - **Status**: Utility for processing region results
  - **Recommendation**: Keep - useful for batch processing scenarios

- `validate_error_handling_config()` - Line 218
  - **Purpose**: Validate error handling configuration parameters
  - **Status**: Validation utility
  - **Recommendation**: Keep - good for configuration validation

### `src/plotting/grid_layout_management.jl`
- `create_empty_axis()` - Line 129
  - **Purpose**: Create an empty axis for regions without data
  - **Status**: Specialized function for missing_regions = :empty
  - **Recommendation**: Keep - specific functionality that might be needed

- `setup_region_axes()` - Line 153
  - **Purpose**: Set up all axes for a specific region with given kwargs
  - **Status**: Utility for multi-axis setup
  - **Recommendation**: Keep - useful for complex multi-axis scenarios

- `calculate_grid_layout_size()` - Line 201
  - **Purpose**: Calculate optimal size for grid layout based on dimensions
  - **Status**: Size calculation utility
  - **Recommendation**: Keep - useful for dynamic sizing

- `organize_grid_positions()` - Line 249
  - **Purpose**: Create organized list of (region, row, col) tuples for processing
  - **Status**: Data organization utility
  - **Recommendation**: Keep - useful for iteration patterns

### `src/plotting/kwargs_utils.jl`
- `merge_kwargs_lists()` - Line 31
  - **Purpose**: Merges two lists of NamedTuples element-wise
  - **Status**: Used by apply_decoration_overrides()
  - **Recommendation**: Keep - supporting function with clear use case

- `merge_figure_kwargs()` - Line 150
  - **Purpose**: Merges user figure kwargs with sensible defaults
  - **Status**: Specialized figure kwargs merging
  - **Recommendation**: Keep - useful for figure customization

### `src/plotting/legend_management.jl`
- `position_legend()` - Line 150
  - **Purpose**: Position the legend in the grid layout at specified location
  - **Status**: Alternative legend positioning approach
  - **Recommendation**: Consider removing - functionality covered by create_legend()

- `validate_legend_configuration()` - Line 233
  - **Purpose**: Validate legend configuration parameters
  - **Status**: Validation utility
  - **Recommendation**: Keep - good for configuration validation

### `src/plotting/region_processing.jl`
- **Commented out functions** (Lines 142-221):
  - `prepare_region_mapping()` - Create mapping from region codes to grid positions
  - `filter_regions_with_data()` - Get list of regions with both grid positions and data
  - `get_missing_regions_list()` - Get list of regions missing from data
  - `validate_region_data_completeness()` - Validate region data completeness
  - **Recommendation**: Remove commented code or implement if needed

### `src/plotting/tryplot.jl`
- **All functions commented out** (Lines 6-46)
  - `execute_plot_with_error_handling()`
  - `handle_missing_region_data()`
  - **Recommendation**: Remove file - appears to be old implementation

## Summary

### Functions to Keep (25 functions)
Utility functions that provide useful APIs or support future functionality:
- `get_decoration_kwargs()`, `determine_neighbor_visibility()`, `apply_decoration_overrides()`
- `_get_yaxis_position()`, `hide_all_decorations!()`, `collect_gl_axes()`
- `_has_region_data()`, `collect_region_errors()`, `validate_error_handling_config()`
- `create_empty_axis()`, `setup_region_axes()`, `calculate_grid_layout_size()`, `organize_grid_positions()`
- `merge_kwargs_lists()`, `merge_figure_kwargs()`
- `validate_legend_configuration()`
- `_collect_axes_recursive!()`

### Functions to Consider Removing (6 functions)
Functions with redundant functionality or simple wrappers:
- `merge_decoration_kwargs()` - Simple wrapper around merge()
- `_get_region_data()` - Covered by get_region_data_safe()
- `handle_plot_error()` - Covered by _execute_plot_function()
- `position_legend()` - Covered by create_legend()

### Files to Clean Up (1 file)
- `src/plotting/tryplot.jl` - Contains only commented out code

### Commented Code to Address
- `src/plotting/region_processing.jl` - Lines 142-221 contain commented utility functions

## Total: 31 unused functions (25 to keep, 6 to consider removing)

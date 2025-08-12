using Try
using Makie

# export execute_plot_with_error_handling, handle_missing_region_data

# function execute_plot_with_error_handling(
#         plot_func,
#         gl,
#         region_data,
#         region_code;
#         missing_regions,
#         func_kwargs,
#         processed_axis_kwargs_list
#     )
#     plot_result = nothing
#     try
#         plot_result = if length(processed_axis_kwargs_list) == 1
#             plot_func(gl, region_data; func_kwargs..., processed_axis_kwargs_list[1]...)
#         else
#             plot_func(gl, region_data; func_kwargs..., processed_axis_kwargs_list = processed_axis_kwargs_list)
#         end
#
#     catch e
#         if !(e isa MissingException && contains(e.msg, "Missing region data"))
#             rethrow(e)
#         end
#         handle_missing_region_data(
#             gl,
#             region_code;
#             missing_regions = missing_regions,
#             processed_axis_kwargs_list = processed_axis_kwargs_list
#         )
#         return Try.Err(region_code)
#     end
#     return Try.Ok(plot_result)
# end
#
# function handle_missing_region_data(gl, region_code; missing_regions, processed_axis_kwargs_list)
#     if missing_regions == :empty
#         # Region doesn't exist in data at all, create empty axis
#         for processed_axis_kwargs in processed_axis_kwargs_list
#             ax = Axis(gl[1, 1]; title = region_code, processed_axis_kwargs...)
#         end
#     end
#     return nothing
# end

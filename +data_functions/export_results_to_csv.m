function export_results_to_csv(results, output_name, time_series)
% EXPORT_RESULTS_TO_CSV - Export UTC model results to CSV files
%
% This function exports the main result categories from the UTC model to
% separate CSV files for easier analysis and visualization.
%
% Inputs:
%   results - Structure containing all model results (from main computation)
%   output_name - Base name for output files
%   time_series - Time series data (optional, for timestamps)
%
% Outputs:
%   Multiple CSV files saved in the current directory

% Create output directory if it doesn't exist
output_dir = fullfile(pwd, 'csv_results');
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% Generate timestamp for filenames
timestamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');

% Export temperature fields
if isfield(results, 'TempVec')
    export_temperature_csv(results.TempVec, output_name, timestamp, output_dir, time_series);
end

% Export radiation components
if isfield(results, 'SWRabs')
    export_radiation_csv(results, output_name, timestamp, output_dir, time_series);
end

% Export energy fluxes
if isfield(results, 'Hflux')
    export_energy_fluxes_csv(results, output_name, timestamp, output_dir, time_series);
end

% Export water balance components
if isfield(results, 'Eflux')
    export_water_balance_csv(results, output_name, timestamp, output_dir, time_series);
end

% Export 2m level results
if isfield(results, 'Results2m')
    export_2m_results_csv(results.Results2m, output_name, timestamp, output_dir, time_series);
end

% Export solver performance
if isfield(results, 'Solver')
    export_solver_csv(results.Solver, output_name, timestamp, output_dir, time_series);
end

fprintf('CSV export completed. Files saved in: %s\n', output_dir);

end

function export_temperature_csv(TempVec, output_name, timestamp, output_dir, time_series)
% Export temperature fields to CSV

% Get field names
fields = fieldnames(TempVec);

% Create data table
data_table = table();

% Add time column if available
if nargin >= 5 && ~isempty(time_series)
    data_table.Time = time_series;
end

% Add temperature data
for i = 1:length(fields)
    field_name = fields{i};
    temp_data = TempVec.(field_name);

    % Handle different data dimensions
    if size(temp_data, 2) == 1 && size(temp_data, 3) == 1
        % 1D time series
        data_table.(field_name) = temp_data;
    elseif size(temp_data, 2) > 1
        % Multi-dimensional data - create separate columns
        for j = 1:size(temp_data, 2)
            col_name = sprintf('%s_%d', field_name, j);
            data_table.(col_name) = squeeze(temp_data(:, j, :));
        end
    end
end

% Write to CSV
filename = fullfile(output_dir, sprintf('%s_temperatures_%s.csv', output_name, timestamp));
writetable(data_table, filename);
fprintf('Temperature data exported to: %s\n', filename);

end

function export_radiation_csv(results, output_name, timestamp, output_dir, time_series)
% Export radiation components to CSV

% Shortwave radiation
if isfield(results, 'SWRabs')
    export_radiation_type_csv(results.SWRabs, 'SWRabs', output_name, timestamp, output_dir, time_series);
end
if isfield(results, 'SWRin')
    export_radiation_type_csv(results.SWRin, 'SWRin', output_name, timestamp, output_dir, time_series);
end
if isfield(results, 'SWRout')
    export_radiation_type_csv(results.SWRout, 'SWRout', output_name, timestamp, output_dir, time_series);
end

% Longwave radiation
if isfield(results, 'LWRabs')
    export_radiation_type_csv(results.LWRabs, 'LWRabs', output_name, timestamp, output_dir, time_series);
end
if isfield(results, 'LWRin')
    export_radiation_type_csv(results.LWRin, 'LWRin', output_name, timestamp, output_dir, time_series);
end
if isfield(results, 'LWRout')
    export_radiation_type_csv(results.LWRout, 'LWRout', output_name, timestamp, output_dir, time_series);
end

end

function export_radiation_type_csv(rad_data, rad_type, output_name, timestamp, output_dir, time_series)
% Export specific radiation type to CSV

fields = fieldnames(rad_data);
data_table = table();

% Add time column if available
if nargin >= 6 && ~isempty(time_series)
    data_table.Time = time_series;
end

% Add radiation data
for i = 1:length(fields)
    field_name = fields{i};
    rad_values = rad_data.(field_name);

    % Handle different data dimensions
    if size(rad_values, 2) == 1 && size(rad_values, 3) == 1
        data_table.(field_name) = rad_values;
    end
end

% Write to CSV
filename = fullfile(output_dir, sprintf('%s_%s_%s.csv', output_name, rad_type, timestamp));
writetable(data_table, filename);
fprintf('%s data exported to: %s\n', rad_type, filename);

end

function export_energy_fluxes_csv(results, output_name, timestamp, output_dir, time_series)
% Export energy fluxes to CSV

% Sensible heat flux
if isfield(results, 'Hflux')
    export_flux_type_csv(results.Hflux, 'Hflux', output_name, timestamp, output_dir, time_series);
end

% Latent heat flux
if isfield(results, 'LEflux')
    export_flux_type_csv(results.LEflux, 'LEflux', output_name, timestamp, output_dir, time_series);
end

% Ground heat flux
if isfield(results, 'Gflux')
    export_flux_type_csv(results.Gflux, 'Gflux', output_name, timestamp, output_dir, time_series);
end

end

function export_flux_type_csv(flux_data, flux_type, output_name, timestamp, output_dir, time_series)
% Export specific flux type to CSV

fields = fieldnames(flux_data);
data_table = table();

% Add time column if available
if nargin >= 6 && ~isempty(time_series)
    data_table.Time = time_series;
end

% Add flux data
for i = 1:length(fields)
    field_name = fields{i};
    flux_values = flux_data.(field_name);

    % Handle different data dimensions
    if size(flux_values, 2) == 1 && size(flux_values, 3) == 1
        data_table.(field_name) = flux_values;
    end
end

% Write to CSV
filename = fullfile(output_dir, sprintf('%s_%s_%s.csv', output_name, flux_type, timestamp));
writetable(data_table, filename);
fprintf('%s data exported to: %s\n', flux_type, filename);

end

function export_water_balance_csv(results, output_name, timestamp, output_dir, time_series)
% Export water balance components to CSV

% Evapotranspiration fluxes
if isfield(results, 'Eflux')
    export_flux_type_csv(results.Eflux, 'Eflux', output_name, timestamp, output_dir, time_series);
end

% Runoff/Runon
if isfield(results, 'Runoff')
    export_flux_type_csv(results.Runoff, 'Runoff', output_name, timestamp, output_dir, time_series);
end
if isfield(results, 'Runon')
    export_flux_type_csv(results.Runon, 'Runon', output_name, timestamp, output_dir, time_series);
end

% Soil moisture
if isfield(results, 'Owater')
    export_soil_moisture_csv(results.Owater, output_name, timestamp, output_dir, time_series);
end

end

function export_soil_moisture_csv(Owater, output_name, timestamp, output_dir, time_series)
% Export soil moisture data to CSV

fields = fieldnames(Owater);

for i = 1:length(fields)
    field_name = fields{i};
    soil_data = Owater.(field_name);

    data_table = table();

    % Add time column if available
    if nargin >= 5 && ~isempty(time_series)
        data_table.Time = time_series;
    end

    % Add soil moisture data for each layer
    for layer = 1:size(soil_data, 2)
        col_name = sprintf('%s_Layer_%d', field_name, layer);
        data_table.(col_name) = soil_data(:, layer);
    end

    % Write to CSV
    filename = fullfile(output_dir, sprintf('%s_%s_%s.csv', output_name, field_name, timestamp));
    writetable(data_table, filename);
    fprintf('Soil moisture data exported to: %s\n', filename);
end

end

function export_2m_results_csv(Results2m, output_name, timestamp, output_dir, time_series)
% Export 2m level results to CSV

fields = fieldnames(Results2m);
data_table = table();

% Add time column if available
if nargin >= 5 && ~isempty(time_series)
    data_table.Time = time_series;
end

% Add 2m results data
for i = 1:length(fields)
    field_name = fields{i};
    result_values = Results2m.(field_name);

    % Handle different data dimensions
    if size(result_values, 2) == 1 && size(result_values, 3) == 1
        data_table.(field_name) = result_values;
    end
end

% Write to CSV
filename = fullfile(output_dir, sprintf('%s_2m_results_%s.csv', output_name, timestamp));
writetable(data_table, filename);
fprintf('2m level results exported to: %s\n', filename);

end

function export_solver_csv(Solver, output_name, timestamp, output_dir, time_series)
% Export solver performance data to CSV

fields = fieldnames(Solver);
data_table = table();

% Add time column if available
if nargin >= 5 && ~isempty(time_series)
    data_table.Time = time_series;
end

% Add solver data
for i = 1:length(fields)
    field_name = fields{i};
    solver_data = Solver.(field_name);

    % Handle different data dimensions
    if size(solver_data, 2) == 1 && size(solver_data, 3) == 1
        % 1D data
        data_table.(field_name) = solver_data;
    elseif size(solver_data, 2) > 1
        % Multi-dimensional data
        for j = 1:size(solver_data, 2)
            col_name = sprintf('%s_%d', field_name, j);
            data_table.(col_name) = squeeze(solver_data(:, j, :));
        end
    end
end

% Write to CSV
filename = fullfile(output_dir, sprintf('%s_solver_performance_%s.csv', output_name, timestamp));
writetable(data_table, filename);
fprintf('Solver performance data exported to: %s\n', filename);

end
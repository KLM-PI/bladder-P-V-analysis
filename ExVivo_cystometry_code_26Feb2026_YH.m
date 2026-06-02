% Purpose: This code automates data analysis for ex vivo mouse bladder pressure-volume assay.
% Written by: Yasmeen M.F. Hamed (Graduate Student, Baylor College of Medicine)
% Last updated: 24 Feb 2026

%% ========== Initialization steps ==========
    set(groot,'defaultFigureColor','w') % Set default figure background color to white 'w'
    set(groot,'defaultAxesColor','w') % Set default axes background color to white 'w'
    set(groot,'defaultAxesXColor','k') % Set default X axis color to black 'k'
    set(groot,'defaultAxesYColor','k') % Set default Y axis color to black 'k'
    set(groot,'defaultAxesZColor','k') % Set default Z axis color to black 'k'    
    clear; % Clears all the text from the Workspace Window.
    clc; % Clears all the text from the Command Window.
    close all; % closes all open Matlab figues.
        
    Path = 'insert-your-folder-path/'; % Set path for 'Current Folder' with data to be analyzed.
    
    cutoff_pressure = 15; % Cut-off pressure point set to 15 mmHg; change as needed.

%% ========== Set 'destdirectory' for saving all generated files ==========

    % Prompt user to choose destination folder
    disp('Select folder to save output files'); % Displays prompt in command window.
    destdirectory = uigetdir(pwd, 'Select folder to save output files');

    % If user cancels, stop execution safely
    if destdirectory == 0
        error('No folder selected. Script terminated by user.');
    end
    
    % Confirm folder exists (uigetdir returns existing folders,
    % but this keeps it robust if modified later)
    if ~exist(destdirectory, 'dir')
        mkdir(destdirectory);
    end
    
    currentFolder = pwd;  % Keep track of original working directory

    % Prompt the user to define the sample name
        prompt = {'Enter NUMERICAL sample ID:'}; % IMPORTANT: Must enter numerical sample ID only. Letters/symbols will result in error.
        dlgtitle = 'Sample ID';
        dims = [1 35];
        definput = {'1'};
        answer = inputdlg(prompt, dlgtitle, dims, definput); % IMPORTANT: if stitching more than 1 recording file, you must select them in order to ensure correct stitching.
        Sample_ID = answer{1};  % Store the sample name as a string

%% ========== Load and visualize raw data ==========
    % Load trace file data
        [files, PathName] = uigetfile(fullfile(Path, '*.mat'), 'Select trace files', 'MultiSelect', 'on'); % Allow multiple file selection
        if ischar(files)
            files = {files}; % Convert single file to cell array
        end
    
    % Initialize an empty array to concatenate data
        allData = [];
    
    % Loop through each selected file and concatenate data
        for i = 1:length(files)
            filePath = fullfile(PathName, files{i});
            TraceName = load(filePath); % Load each trace file
            if isfield(TraceName, 'data') % Check if 'data' field exists
                allData = [allData; TraceName.data]; % Concatenate data vertically
            else
                error('File %s does not contain a "data" field.', files{i});
            end
        end

    % Assume 'data' has at least one column; use the first column for RawPressureData
        Pressure_data_Raw = allData(:, 1); % Concatenate data from all files

    % ---- Plot & Save Raw Trace (Pressure/Time) figure ----
        SampleRate_Raw = 10000; % Define the sample rate as 10,000 Hz (10,000 samples per second).

    % Calculate the time (in seconds) for each row, assuming the first row corresponds to time = 0.
        Time_data_Raw = (0:size(Pressure_data_Raw, 1)-1)'; % Vector from 0 to (number of rows - 1)
        Time_data_Raw = Time_data_Raw / SampleRate_Raw; % Create a time vector based on the sample rate (each step is 1/SampleRate seconds). Converts indices to time in seconds. At 10,000 Hz, each index point (sample) = 1/10,000 sec i.e., 0.0001 sec.)
    
    % Plot RawTrace with time in 1/10,000 seconds
        figure; % Ensure a new figure window is created
        plot(Time_data_Raw, Pressure_data_Raw); % Plot using the time vector
        ylabel('Pressure (mmHg)'); % Set desired y-axis label
        xlabel('Time (s)'); % Set x-axis label to reflect time in 1/10,000 seconds
        title('Raw Pressure-Time Curve'); % Set the plot title
        xlim([0 6000]); % Set x-axis scale to '0'-'3,600'; covers all data points recorded in 100 min., now at 1 Hz frequency (i.e., 1 sample/sec -> 20 min. * 100 = 1,200 sec * 5 -> 6,000 samples in 100 min.).
        ylim([0 30]); % Set y-axis limits
        grid on; % Add grid for better visualization
        set(gca, 'FontSize', 22); % Set font size for the plot
        Raw_Trace_filename = fullfile(destdirectory, [Sample_ID, '_plot_Raw_P-T_Curve.png']); % Define the filename for saving the plot
        saveas(gcf, Raw_Trace_filename); % Save the plot

%% ========== Conver Pressure-Time data to Pressure-Volume data ==========
    
    % Given a constant infusion rate of 15 µL/min. 
    
    % Convert infusion rate from µL/min. to µL/sec.
        Infusion_Rate_min = 15; % Infusion rate in µL/min.
        Infusion_Rate_sec = Infusion_Rate_min / 60; % Infusion rate in µL/sec.
    
    % Create a table with computed infusion volume equivalent to each time point
        Infused_Volume_Raw = Time_data_Raw * Infusion_Rate_sec; % Infused Volume = Time * infusion_rate_sec (which should be 15 µL * 1 sec. /60 sec. = 0.25 µL).
    
    % Plot and save P-V curve
        figure;
        plot(Infused_Volume_Raw, Pressure_data_Raw); % Plot Volume (x-axis) vs Pressure (y-axis)
        xlim([0 1500]); % Set x-axis scale to '0'-'1500'; adjust as needed; covers all data points recorded in 100 min. at 15 µL/min. (i.e., 100 min. * 15 = 1500 µL max infused volume in 100 min.)
        xticks(0:250:1500);   % Label x-axis every 250 µL
        ylim([0 30]); % Set x-axis scale to '0'-'30'; covers all data points recorded until a little over the predertermined cutoff_pressure.
        xlabel('Infused Volume (µL)');
        ylabel('Pressure (mmHg)');
        title('Raw Pressure-Volume Curve');
        grid on;
        set(gca, 'FontSize', 22); % Set font size for the plot
        Raw_Press_Vol_Trace_filename = fullfile(destdirectory, [Sample_ID, '_plot_Raw_P-V_Curve.png']);
        saveas(gcf, Raw_Press_Vol_Trace_filename); % Save plot with desired name and format in previously defined destination folder 'destdirectory'.

%% ========== Filter and smooth P-V data ==========
   
    % Remove the 60 Hz hum from signal (alternating current in the United States and several other countries oscillates at a frequency of 60 Hz. Those oscillations often corrupt measurements and have to be subtracted.)
    
    % STEP 1: Create a filter to eliminate the 60 Hz noise using a Butterworth notch filter. Use designfilt to design the filter. The width of the notch is defined by the 59 to 61 Hz frequency interval. The filter removes at least half the power of the frequency components lying in that range.
        Hz60Filter = designfilt('bandstopiir','FilterOrder',2, ...
                   'HalfPowerFrequency1',59,'HalfPowerFrequency2',61, ...
                   'DesignMethod','butter','SampleRate',SampleRate_Raw);
    
    % STEP 2: (optional) Plot the frequency response of the filter.
        % freqz(Hz60Filter,[],SampleRate); % Sometimes problematic.. skip if already tested OR restart Matlab and it works (don't ask)
    
    % STEP 3: Filter the signal then plot the before and after curves overlayed
    
        Pressure_data_Notch_filt = filtfilt(Hz60Filter, Pressure_data_Raw); % 'fltflt' performs zero-phase digital filtering by applying a 60 Hz notch filter to remove U.S.A. power line noise, processing input data in both the forward and reverse directions while preserving the temporal characteristics of the signal.
       
        % Optional: plot and save filtered/unfiltered P-V traces overlayed (remove '%' form the following code lines to turn function ON.
            figure;    
            plot(Infused_Volume_Raw,Pressure_data_Raw,Infused_Volume_Raw,Pressure_data_Notch_filt); % Plot trace before and after filtering
            ylabel('Pressure (mmHg)');
            xlabel('Infused Volume (µL)');
            title('P-V Before & After 60 Hz Notch Filter');
            legend('Unfiltered','Filtered', ...
                'Location','southeast');
            grid;
            xlim([0 1500]); % Set x-axis scale to '0'-'1,500'; covers all data points recorded in 100 min. maximum, at infusion rate 15 µL/min * 100 min. = 1,500 µL max infused volume.
            xticks(0:250:1500);   % Label x-axis every 250 µL
            ylim([0 30]);
            set(gca,'FontSize',22);
            Filt_unfilt_filename = fullfile(destdirectory, [Sample_ID, '_plot_filt_unfilt_P-V_Curve.png']);
            saveas(gcf, Filt_unfilt_filename); 

        % STEP 4: Downsample raw data to facilitate analysis
        % Create a time vector for the downsampled and smoothed data
        Pressure_data_Downsampled=downsample(Pressure_data_Notch_filt,10000); % Donwsample from 10,000 Hz (10,000 samples/sec or 1 sample every 0.0001 sec) to 1 sample/sec (1 Hz).
        Time_data_Downsampled = (0:(length(Pressure_data_Downsampled)-1))'; % Time in seconds (column vector)
        Infused_Volume_Downsampled = Time_data_Downsampled * Infusion_Rate_sec; % Volume = Fill Rate * Time
        figure;
        plot(Infused_Volume_Downsampled, Pressure_data_Downsampled, 'LineWidth', 1);
        ylabel('Pressure (mmHg)');
        xlabel('Infused Volume (µL)');
        title('Downsampled P-V Curve');
        grid;
        xlim([0 1500]); % Set x-axis scale to '0'-'1500'; covers all data points recorded in 100 min. at 15 µL/min fill rate (i.e., 100 min. * 15 = max 1500 µL in 100 min.).
        xticks(0:250:1500);   % Label x-axis every 250 µL
        ylim([0 30]);
        set(gca,'FontSize',22);
        Donwsampled_Trace_filename = fullfile(destdirectory, [Sample_ID, '_plot_Downsampled_P-V_Curve.png']);
        saveas(gcf, Donwsampled_Trace_filename); % Save plot with desired name and format in previously defined destination folder 'destdirectory'.
    
    % STEP 5: Smooth raw data to facilitate analysis
        Pressure_data_Gaussian = smoothdata(Pressure_data_Downsampled, 'gaussian', 100); % Smooth downsampled pressure data using a Gaussian filter (100-point sliding window).
        figure;
        plot(Infused_Volume_Downsampled, Pressure_data_Gaussian, 'LineWidth', 2);
        ylabel('Pressure (mmHg)');
        xlabel('Infused Volume (µL)');
        grid;
        xlim([0 1500]); % Set x-axis scale to '0'-'1500'; covers all data points recorded in 100 min. at 15 µL/min fill rate (i.e., 20 min. * 15 = 300 sec * 5 -> max 1500 µL in 100 min.).
        xticks(0:250:1500);   % Label x-axis every 250 µL
        ylim([0 30]); % Set x-axis scale to '0'-'30'.
        set(gca,'FontSize',22);
        grid off;
       
% ---- Plot raw data, downsampled data, and smooth data overlayed ---- 
    % Plot RawPressureData, DownSampledPressureData, and SmoothPressureData
        figure; % Create a new figure
    
    % Plot RawPressureData
        plot(Infused_Volume_Raw, Pressure_data_Raw, 'color', '#0000FF', 'DisplayName', 'Raw','LineWidth', 1); 
        grid on;
        hold on; % Keep the current plot
    
    % Plot DownSampled Pressure Data
        plot(Infused_Volume_Downsampled, Pressure_data_Downsampled, 'color', '#FF00FF', 'DisplayName', 'Downsampled','LineWidth', 1);
    
    % Plot Gaussian Pressure Data
        plot(Infused_Volume_Downsampled, Pressure_data_Gaussian, 'g', 'DisplayName', 'Filtered', 'LineWidth', 2);
    
    % Add labels and title
        ylabel('Pressure (mmHg)');
        xlabel('Infused Volume (µL)');
        title('Overlayed Curves');
        legend('Location','southeast'); % Display legend to differentiate between datasets
        set(gca,'FontSize',22);
    
    % Set axis limits and formatting
        xlim([0 1500]); % Set x-axis scale to '0'-'1500'; Adjust as needed for each data set.
        xticks(0:250:1500);   % Label x-axis every 250 µL
        ylim([0 30]); % Set y-axis scale to '0'-'30' mmHg
    
    % Save the overlay plot
        Overlay_Trace_filename = fullfile(destdirectory, [Sample_ID, '_plot_Overlayed_Curves.png']);
        saveas(gcf, Overlay_Trace_filename); % Save the figure as a PNG file
        close all; % closes all open Matlab figues.

%% ================= NORMALIZE PRESSURE DATA TO BASELINE (OPTIONAL) =================
    
    applyBaselineZeroing = true; % If set to 'true' baseline zeriong is ON. To turn OFF, change to 'false'.   
    baselineDuration_sec = 10;   % Number of pressure samples to average to compute 'baseline value' for normalization.   
    
    if applyBaselineZeroing
        
        baseline_samples = baselineDuration_sec;  % 1 sample/sec
        
        if baseline_samples > length(Pressure_data_Gaussian)
            baseline_samples = length(Pressure_data_Gaussian);
        end
        
        Pressure_Baseline = mean(Pressure_data_Gaussian(1:baseline_samples));
        
        % ZERO THE SIGNAL YOU ACTUALLY USE
        Pressure_data_Normalized = Pressure_data_Gaussian - Pressure_Baseline;
        
        fprintf('Baseline zeroing APPLIED.\n');
        fprintf('Subtracted baseline value: %.2f mmHg\n\n', Pressure_Baseline);
        
    else
   
        Pressure_data_Normalized = Pressure_data_Gaussian;
        Pressure_Baseline = 0;
        fprintf('Baseline zeroing NOT applied.\n\n');
    
    end

   %% ========== CAP P-V CURVE TO CUT-OFF PRESSURE ========== 
%  Find first index where pressure reaches or exceeds cutoff_pressure
    idx_capped_pressure = find(Pressure_data_Normalized >= cutoff_pressure, 1, 'first');
    
    % If pressure never reaches cutoff_pressure, use full length
    if isempty(idx_capped_pressure)
        idx_capped_pressure = length(Pressure_data_Normalized);
    end
    
     % Cap P-V data to cut-off pressure point
    Capped_Pressure_Data = Pressure_data_Normalized(1:idx_capped_pressure);
    Capped_Volume_Data = Infused_Volume_Downsampled(1:idx_capped_pressure);

    % Plot & save Gaussian P-V data after baseline subtraction and capping
    figure;
    plot(Capped_Volume_Data, Capped_Pressure_Data, 'Color', [0 0.4470 0.7410], 'LineWidth', 2); hold on;
    xlabel('Infused Volume (µL)');
    ylabel('Pressure (mmHg)');
    grid off;
    xlim([0 1500]); % Set x-axis scale to '0'-'1500'; Adjust as needed for each data set.
    xticks(0:250:1500);   % Label x-axis every 250 µL
    ylim([0 20]); % Set y-axis scale to '0'-'20' mmHg
    set(gca,'FontSize',22);

    Gaussian_Trace_filename = fullfile(destdirectory, [Sample_ID, '_plot_Gaussian_P-V_Curve.png']);
    saveas(gcf, Gaussian_Trace_filename); % Save P-V curve (after downsampling, smoothing, and baseline zeriong) with desired name and format in previously defined destination folder 'destdirectory'.

%% ========== CALCULATE INFUSION VOLUME (µL) TO REACH CUT-OFF PRESSURE ==========

  Infused_Volume_at_15mmHg = Capped_Volume_Data(end); % Retrieves actual infusion volume (µL) corresponding to P-V curve capped end point.

%% ========== Define 3 graph regions then analyze them separately ==========

    % Calculate the derivative of the capped data (slope)
        dy = gradient(Capped_Pressure_Data, Capped_Volume_Data);  % Using the gradient function to approximate the derivative
    
        confirmed = false;  % Flag to track if user confirms the region selection
        
        while ~confirmed  % Loop until user confirms the regions
    
% ---- Prompt user to define filling phase I region ----

    % **** USER-DEFINED END OF PHASE I ****
    % Automatically define the start of the filling phase I
        % Find the index where FilteredTimeToVolumeConvert is exactly 0 (start of x-axis)
            % idx_phase_I_start_X = find(FilteredTimeToVolumeConvert == 0, 1); % Should be '1' 
        % Find the index where FilteredPressureData is = to or higher than 0 (start of y-axis)
            % idx_phase_I_start_Y = find(FilteredPressureData >= 0, 1); % Should be '1'
       
        idx_phase_I_start_X = 1;  % Always first index
        idx_phase_I_start_Y = 1;  % Always first index


    % Use the found index to get the corresponding x and y values

        phase_I_X(1) = Capped_Volume_Data(idx_phase_I_start_X);    % Time at start of phase I region; should be 0
        phase_I_Y(1) = Capped_Pressure_Data(idx_phase_I_start_Y);  % Pressure value at the start of phase I region; Sshould be 0 (or baseline-corrected)


    % User input to define the end of filling phase I
        
        disp('Click ONE point to define the END of Filling Phase I'); % Displays prompt in command window.
        title('Click to define the END of Phase I'); % Displays prompt in figure window.
        [phase_I_X_click, phase_I_Y_click] = ginput(1);  % Get 1 point from the user (x and y coordinates)
    

    % Find the closest x and y values from the data table based on user click

        [~, idx_phase_I_end_X] = min(abs(Capped_Volume_Data - phase_I_X_click));  % Find the closest x-axis index based on the user's click
        idx_phase_I_end_Y = idx_phase_I_end_X;  % Find the closest y-axis index based on the user's click
       

    % Assign the closest values from the data table to the x_phase_II and y_phase_II arrays

        phase_I_X(2) = Capped_Volume_Data(idx_phase_I_end_X);  % Set x_phase_II end based on the closest x value
        phase_I_Y(2) = Capped_Pressure_Data(idx_phase_I_end_Y);  % Set y_phase_II end based on the closest y value

    % Highlight the filling phase I region by changing the color of that section
        plot(Capped_Volume_Data(idx_phase_I_start_X:idx_phase_I_end_X), Capped_Pressure_Data(idx_phase_I_start_X:idx_phase_I_end_X), 'r', 'LineWidth', 2);  % Color filling phase I in red
     
        
% ***** AUTOMATICALLY DEFINE END OF PHASE II *****
     % Start of the filling phase II is the end of filling phase I
        idx_phase_II_start_X = find(Capped_Volume_Data >= phase_I_X(2), 1);  % Start of phase II region = End of filling phase I region (x-axis)
        idx_phase_II_start_Y = idx_phase_II_start_X;  % Start of phase II region = End of filling phase I region (y-axis)
        phase_II_X(1) = Capped_Volume_Data(idx_phase_II_start_X);  % Set x_phase_II start based on the closest x value
        phase_II_Y(1) = Capped_Pressure_Data(idx_phase_II_start_Y);  % Set y_phase_II start based on the closest y value

peak_pressure_phase_I = phase_I_Y(2);
search_start = idx_phase_II_start_Y + 1;

auto_success = true;   % flag

% Move forward until pressure drops BELOW peak
while search_start <= length(Capped_Pressure_Data) && ...
      Capped_Pressure_Data(search_start) >= peak_pressure_phase_I
    search_start = search_start + 1;
end

% If never drops → auto detection failed
if search_start > length(Capped_Pressure_Data)
    auto_success = false;
else
    % Find first return to peak
    idx_temp = find(Capped_Pressure_Data(search_start:end) >= peak_pressure_phase_I, 1, 'first');

    if isempty(idx_temp)
        auto_success = false;
    else
        idx_phase_II_end_Y_auto = idx_temp + search_start - 1;
        idx_phase_II_end_X_auto = idx_phase_II_end_Y_auto;
    end
end

   

if auto_success

    % Assign automatic result for preview
    idx_phase_II_end_X = idx_phase_II_end_X_auto;
    idx_phase_II_end_Y = idx_phase_II_end_Y_auto;

    % Ask user
    phaseIIchoice = questdlg( ...
        'Automatic Phase II detection succeeded. Use it?', ...
        'Phase II End Selection', ...
        'Use Automatic', 'Click Manually', 'Use Automatic');

    if strcmp(phaseIIchoice,'Click Manually')

        disp('Click ONE point to define the END of Filling Phase II');
        title('Click to define the END of Phase II');

        [phase_II_X_click, ~] = ginput(1);
        [~, idx_phase_II_end_X] = min(abs(Capped_Volume_Data - phase_II_X_click));
        idx_phase_II_end_Y = idx_phase_II_end_X;

    end

else

    % AUTO FAILED → FORCE MANUAL
    uiwait(warndlg('Automatic Phase II detection failed. Please click to define manually.', ...
               'Phase II Auto Detection Failed', ...
               'modal'));
    disp('Click ONE point to define the END of Filling Phase II');
    title('Click to define the END of Phase II');

    [phase_II_X_click, ~] = ginput(1);
    [~, idx_phase_II_end_X] = min(abs(Capped_Volume_Data - phase_II_X_click));
    idx_phase_II_end_Y = idx_phase_II_end_X;

end

% Now assign final Phase II coordinates
    phase_II_X(2) = Capped_Volume_Data(idx_phase_II_end_X);
    phase_II_Y(2) = Capped_Pressure_Data(idx_phase_II_end_Y);

% Highlight the filling phase II by changing the color of that section
    plot(Capped_Volume_Data(idx_phase_II_start_X:idx_phase_II_end_X), Capped_Pressure_Data(idx_phase_II_start_X:idx_phase_II_end_X), 'b', 'LineWidth', 2);  % Color filling phase II in blue
    
% Real-time marking for filling phase III
        idx_phase_III_start_X = find(Capped_Volume_Data >= phase_II_X(2), 1); % Make x-axis coordinate of phase III region START same as filling phase II region's END.
        idx_phase_III_start_Y = idx_phase_III_start_X; % Define START of phase III region's x-axis index to be same as corresponding index of y-axis.
        idx_phase_III_end_Y = find(Capped_Pressure_Data >= cutoff_pressure, 1); % Find the index of 1st pressure data point =/> 15 mmHg (cutoff_pressure)
        idx_phase_III_end_X = idx_phase_III_end_Y; % Define END of phase III region's x-axis index to be same as corresponding index of y-axis.
        phase_III_X(1) = Capped_Volume_Data(idx_phase_III_start_X);
        phase_III_Y(1) = Capped_Pressure_Data(idx_phase_III_start_Y);
        phase_III_X(2) = Capped_Volume_Data(idx_phase_III_end_X);
        phase_III_Y(2) = Capped_Pressure_Data(idx_phase_III_end_Y);
    
    % Highlight filling phase III region by changing the color of that section
        plot(Capped_Volume_Data(idx_phase_III_start_X:idx_phase_III_end_X), Capped_Pressure_Data(idx_phase_III_start_X:idx_phase_III_end_X), 'g', 'LineWidth', 2);  % Color filling phase III in green

    % ---- Display the preview plot with marked regions ----
        % title('Defined Filling Phases'); % (optional) display figure title
        set(gca,'FontSize',22);
        grid off;
        xlim([0 1500]); % Set x-axis scale to '0'-'1500'
        xticks(0:250:1500);   % Label x-axis every 250 µL
        ylim([0 20]); % Set y-axis scale to '0-20' mmHg

    % ---- Prompt user to confirm or retry ----
        choice = questdlg('Do you accept the selected regions?', ...
            'Confirm Regions', ...
            'Accept', 'Retry', 'Accept');
    
        % Handle response
            switch choice
                case 'Accept'
                    confirmed = true;  % User accepts, exit the loop
                case 'Retry'
                    confirmed = false;  % User wants to retry, loop again
            end
        end  % End of the while loop for region confirmation
    
    % Save plot with regions highlighted
        title('');   % Removes interactive prompt title before saving
        Regions_plot_filename = fullfile(destdirectory, [Sample_ID, '_plot_P-V_Regions.png']);
        saveas(gcf, Regions_plot_filename);
    
    % Display the results
        fprintf('Selected points for %s: \n', Sample_ID);
        fprintf('Phase-I_start_point: (x = %.2f, y = %.2f)\n', phase_I_X(1), phase_I_Y(1));
        fprintf('Phase-I_end_point: (x = %.2f, y = %.2f)\n', phase_I_X(2), phase_I_Y(2));
        fprintf('Phase-II_start_point: (x = %.2f, y = %.2f)\n', phase_II_X(1), phase_II_Y(1));
        fprintf('Phase-II_end_point: (x = %.2f, y = %.2f)\n', phase_II_X(2), phase_II_Y(2));
        fprintf('Phase-III_start_point: (x = %.2f, y = %.2f)\n', phase_III_X(1), phase_III_Y(1));
        fprintf('Phase-III_end_point: (x = %.2f, y = %.2f)\n', phase_III_X(2), phase_III_Y(2));    
  

% ---- After confirmation, plot each part separately, calculate compliance, and duration ----

    % Filling phase I plot (passive phase)
        figure;
        plot(Capped_Volume_Data(idx_phase_I_start_X:idx_phase_I_end_X), Capped_Pressure_Data(idx_phase_I_start_X:idx_phase_I_end_X), 'r', 'LineWidth', 2);
        xlabel('Infused Volume (µL)');
        ylabel('Pressure (mmHg)');
        title('Filling Phase I');
        set(gca,'FontSize',22);
        grid on;
    
    % Save phase I filling region plot
        phase_I_plot_filename = fullfile(destdirectory, [Sample_ID, '_plot_phase-I.png']);
        saveas(gcf, phase_I_plot_filename);
    
    % Filling phase II plot (active accommodation phase)
        figure;
        plot(Capped_Volume_Data(idx_phase_II_start_X:idx_phase_II_end_X), Capped_Pressure_Data(idx_phase_II_start_X:idx_phase_II_end_X), 'b', 'LineWidth', 2);
        xlabel('Infused Volume (µL)');
        ylabel('Pressure (mmHg)');
        title('Filling Phase II');
        set(gca,'FontSize',22);
        grid on;
    
    % Save phase II filling region plot
        phase_II_plot_filename = fullfile(destdirectory, [Sample_ID, '_plot_phase-II.png']);
        saveas(gcf, phase_II_plot_filename);
    
    
    % Filling phase III plot (post-accommodation phase)
        figure;
        plot(Capped_Volume_Data(idx_phase_III_start_X:idx_phase_III_end_X), Capped_Pressure_Data(idx_phase_III_start_X:idx_phase_III_end_X), 'g', 'LineWidth', 2);
        xlabel('Infused Volume (µL)');
        ylabel('Pressure (mmHg)');
        title('Filling Phase III');
        set(gca,'FontSize',22);
        grid on;
    
    % Save phase III region plot
        phase_III_plot_filename = fullfile(destdirectory, [Sample_ID, '_plot_phase-III.png']);
        saveas(gcf, phase_III_plot_filename);
        
        close all; % closes all open Matlab figues.
          

%% Calculate COMPLIANCE overall/for each phase (µL/mmHg)
     
    % Phase I
        avg_slope_phase_I = mean(dy(idx_phase_I_start_X:idx_phase_I_end_X));  % Average ΔP/ΔV.
        if avg_slope_phase_I ~= 0
            avg_compliance_phase_I = 1 / avg_slope_phase_I;  % Compliance here is defined as ΔV/ΔP (inverse slope).
        else
            avg_compliance_phase_I = inf;  % Infinite compliance for flat region
        end
   
    % Phase II
        avg_slope_phase_II = mean(dy(idx_phase_II_start_X:idx_phase_II_end_X));  % Average slope in the phase II filling region
        if avg_slope_phase_II ~= 0
            avg_compliance_phase_II = 1 / avg_slope_phase_II;  % Compliance here is defined as the inverse of the slope.
        else
            avg_compliance_phase_II = inf;  % Infinite compliance for flat region
        end
    
   
    % Phase III
        avg_slope_phase_III = mean(dy(idx_phase_III_start_X:idx_phase_III_end_X));  % Average slope in filling phase III region
        if avg_slope_phase_III ~= 0
            avg_compliance_phase_III = 1 / avg_slope_phase_III;  % Compliance here is defined as the inverse of the slope.
        else
            avg_compliance_phase_III = inf;  % Infinite compliance for flat region
        end

    % Overall Compliance
        avg_slope_overall = mean(dy(idx_phase_I_start_X:idx_phase_III_end_X));  % Average slope in overall P-V curve.
        if avg_slope_overall ~= 0
            avg_compliance_overall = 1 / avg_slope_overall;  % Compliance here is defined as the inverse of the slope.
        else
            avg_compliance_overall = inf;  % Infinite compliance for flat region
        end


     % Alternatively, use linear regression
        p_phase_I = polyfit( ...
        Capped_Volume_Data(idx_phase_I_start_X:idx_phase_I_end_X), ...
        Capped_Pressure_Data(idx_phase_I_start_X:idx_phase_I_end_X), 1);
        slope_phase_I = p_phase_I(1);
        compliance_phase_I = 1/slope_phase_I;

        p_phase_II = polyfit( ...
        Capped_Volume_Data(idx_phase_II_start_X:idx_phase_II_end_X), ...
        Capped_Pressure_Data(idx_phase_II_start_X:idx_phase_II_end_X), 1);
        slope_phase_II = p_phase_II(1);
        compliance_phase_II = 1/slope_phase_II;
        
        p_phase_III = polyfit( ...
        Capped_Volume_Data(idx_phase_III_start_X:idx_phase_III_end_X), ...
        Capped_Pressure_Data(idx_phase_III_start_X:idx_phase_III_end_X), 1);
        slope_phase_III = p_phase_III(1);
        compliance_phase_III = 1/slope_phase_III;

        p_overall = polyfit( ...
        Capped_Volume_Data(idx_phase_I_start_X:idx_phase_III_end_X), ...
        Capped_Pressure_Data(idx_phase_I_start_X:idx_phase_III_end_X), 1);
        slope_overall = p_overall(1);
        compliance_overall = 1/slope_overall;

%% Calculate DURATION of each filling phase (seconds)
    % Computes phase durations based on the difference between phase start/end X-axis (downsampled time)
        Duration_Phase_I = Time_data_Downsampled(idx_phase_I_end_X) - Time_data_Downsampled(idx_phase_I_start_X);
        Duration_Phase_II = Time_data_Downsampled(idx_phase_II_end_X) - Time_data_Downsampled(idx_phase_II_start_X);
        Duration_Phase_III = Time_data_Downsampled(idx_phase_III_end_X) - Time_data_Downsampled(idx_phase_III_start_X);

%% ---- Calculate % drop in pressure upon activation of filling phase II ----


    % Initialize matrices to hold the data for each region
        Phase_I_data = [];
        Phase_II_data = [];
        Phase_III_data = [];
    
    % Extract data points for filling phases I-III
    
        Phase_I_idx   = idx_phase_I_start_X : idx_phase_I_end_X;
        Phase_I_data  = [Capped_Volume_Data(Phase_I_idx), Capped_Pressure_Data(Phase_I_idx)];
        
        Phase_II_idx  = idx_phase_II_start_X : idx_phase_II_end_X;
        Phase_II_data = [Capped_Volume_Data(Phase_II_idx), Capped_Pressure_Data(Phase_II_idx)];
        
        Phase_III_idx  = idx_phase_III_start_X : idx_phase_III_end_X;
        Phase_III_data = [Capped_Volume_Data(Phase_III_idx), Capped_Pressure_Data(Phase_III_idx)];


    % Create a separate MATLAB table for P-V data from filling phases I-III (not yet saved as Excel files)
        T_Phase_I = array2table(Phase_I_data, 'VariableNames', {'Infused Volume (µL)', 'Pressure (mmHg)'});
        T_Phase_II = array2table(Phase_II_data, 'VariableNames', {'Infused Volume (µL)', 'Pressure (mmHg)'});
        T_Phase_III = array2table(Phase_III_data, 'VariableNames', {'Infused Volume (µL)', 'Pressure (mmHg)'});

    % Create ONE Excel file for P-V data from all three filling phases ----
        Regions_filename = fullfile(destdirectory, [Sample_ID, '_data_P-V_fill-phases.xlsx']);

    % Write P-V data from each phase to a separate sheet in ONE Excel file ----
        writetable(round(T_Phase_I, 2), Regions_filename, 'Sheet', 'Phase I');
        writetable(round(T_Phase_II, 2), Regions_filename, 'Sheet', 'Phase II');
        writetable(round(T_Phase_III, 2), Regions_filename, 'Sheet', 'Phase III');

        disp(['All phase data saved to: ', Regions_filename]);
    
    % Calculate the highest and lowest pressures for each phase
        pressure_Phase_I_highest = max(T_Phase_I{:, 2});      % Max in the second column
        pressure_Phase_I_lowest = min(T_Phase_I{:, 2});       % Min in the second column
        
        pressure_Phase_II_highest = max(T_Phase_II{:, 2});    % Max in the second column
        pressure_Phase_II_lowest = min(T_Phase_II{:, 2});     % Min in the second column
        
        pressure_Phase_III_highest = max(T_Phase_III{:, 2});  % Max in the second column
        pressure_Phase_III_lowest = min(T_Phase_III{:, 2});   % Min in the second column

    % Display the results
        fprintf('Phase I Region: Highest Pressure (mmHg) = %.2f, Lowest Pressure (mmHG) = %.2f\n', pressure_Phase_I_highest, pressure_Phase_I_lowest);
        fprintf('Phase II Region: Highest Pressure (mmHG) = %.2f, Lowest Pressure (mmHG) = %.2f\n', pressure_Phase_II_highest, pressure_Phase_II_lowest);
        fprintf('Phase III Region: Highest Pressure (mmHG) = %.2f, Lowest Pressure (mmHG) = %.2f\n', pressure_Phase_III_highest, pressure_Phase_III_lowest);

    % Calculate % pressure drop from peak of filling phase I point to trough of filling phase II point
        PressureDrop = (pressure_Phase_I_highest - pressure_Phase_II_lowest);
        PercentPressureDrop = (PressureDrop * 100)/pressure_Phase_I_highest;
        fprintf('Pressure Drop (mmHg) = %.2f\n, Percent Pressure Drop = %.2f\n', PressureDrop, PercentPressureDrop);

%% ========== Save all calculated variables to one Excel sheet ==========

    % Define the file name
        VariablesFilename = fullfile(destdirectory, 'Calculated_Variables.xlsx');  % Full path for the Excel file
    
    % Prepare variable names and data for table creation (rows will be switched with columns)
        varLabels = {'Sample ID', 'Baseline Pressure (mmHG)', 'Infused Volume to 15 mmHg (µL)', 'Avg Compliance_Overall (µL/mmHg)', 'Avg Compliance_Phase-I (µL/mmHg)', 'Avg Compliance_Phase-II (µL/mmHg)', 'Avg Compliance_Phase-III (µL/mmHg)', 'Lin Reg Compliance_Overall (µL/mmHg)', 'Lin Reg Compliance_Phase-I (µL/mmHg)', 'Lin Reg Compliance_Phase-II (µL/mmHg)', 'Lin Reg Compliance_Phase-III (µL/mmHg)', 'Duration_Phase-I (s)', 'Duration_Phase-II (s)', 'Duration_Phase-III (s)', 'Phase I MAX Pressure (mmHG)', 'Phase I MIN Pressure (mmHG)', 'Phase II MAX Pressure (mmHG)', 'Phase II MIN Pressure (mmHG)', 'Phase III MAX Pressure (mmHG)', 'Phase III MIN Pressure (mmHG)', 'Accommodation Pressure drop (%)', 'Phase I_start_X', 'Phase I_start_Y', 'Phase I_end_X', 'Phase I_end_Y', 'Phase II_start_X', 'Phase II_start_Y', 'Phase II_end_X', 'Phase II_end_Y', 'Phase III_start_X', 'Phase III_start_Y', 'Phase III_end_X', 'Phase III_end_Y'};
        varData = {Sample_ID, Pressure_Baseline, Infused_Volume_at_15mmHg, avg_compliance_overall, avg_compliance_phase_I, avg_compliance_phase_II, avg_compliance_phase_III, compliance_overall, compliance_phase_I, compliance_phase_II, compliance_phase_III, Duration_Phase_I, Duration_Phase_II, Duration_Phase_III, pressure_Phase_I_highest, pressure_Phase_I_lowest, pressure_Phase_II_highest, pressure_Phase_II_lowest, pressure_Phase_III_highest, pressure_Phase_III_lowest, PercentPressureDrop, phase_I_X(1), phase_I_Y(1),phase_I_X(2), phase_I_Y(2), phase_II_X(1), phase_II_Y(1), phase_II_X(2), phase_II_Y(2), phase_III_X(1), phase_III_Y(1), phase_III_X(2), phase_III_Y(2)};
    
    % Create a table where variables data are a row, and variables headers are columns
        VariablesTable = array2table(varData, 'VariableNames', varLabels, 'RowNames', {Sample_ID});
    
    % Check if the file already exists
        if isfile(VariablesFilename)
            % Read the existing data to find how many rows are filled
            existing_data = readmatrix(VariablesFilename);
            
            % Determine the next available row (to append new data)
            next_row = size(existing_data, 1) + 1;  % Append data after the last existing row
        else
            % If the file does not exist, start at the first row
            next_row = 1;
        end
    
    % Write the sample name and labels into the Excel sheet (add headers)
        writecell(varLabels, VariablesFilename, 'Sheet', 1, 'Range', ['A' num2str(1)]);  % Write headers
    
    % Write the data with sample name and variables horizontally into the Excel sheet
        writecell(varData, VariablesFilename, 'Sheet', 1, 'Range', ['A' num2str(next_row + 1)]);  % Write data below the headers
        
        disp(['Results saved to: ', VariablesFilename]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% THE END %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
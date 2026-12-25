% 1. Base Case
out_1 = sim('dist_network_simulink');
case1_a = plot_scope_2x2(out_1.voltage_scope_a, 0, 'Feeder A: Base Case');
case1_b = plot_scope_2x2(out_1.voltage_scope_b, 1, 'Feeder B: Base Case');
case1_power = plot_scope_2x2(out_1.power_scope, 2, 'Power Analysis: Base Case');

% Add the additional load at Bus B3
P_B3 = P_B3 + additional_load;

% 2. +1.5 MW at Bus_B3
out_2 = sim('dist_network_simulink');
case2_a = plot_scope_2x2(out_2.voltage_scope_a, 0, 'Feeder A: +1.5 MW at Bus B3');
case2_b = plot_scope_2x2(out_2.voltage_scope_b, 1, 'Feeder B: +1.5 MW at Bus B3');
case2_power = plot_scope_2x2(out_2.power_scope, 2, 'Power Analysis: +1.5 MW at Bus B3');

% Add the small capacitor bank at Bus B2
Q_B2 = Q_B2 - small_cap;

% 3. +1.5 MW at Bus_B3 + 600 kvar Cap
out_3 = sim('dist_network_simulink');
case3_a = plot_scope_2x2(out_3.voltage_scope_a, 0, 'Feeder A: +1.5 MW at Bus B3 + 600 kvar Cap');
case3_b = plot_scope_2x2(out_3.voltage_scope_b, 1, 'Feeder B: +1.5 MW at Bus B3 + 600 kvar Cap');
case3_power = plot_scope_2x2(out_3.power_scope, 2, 'Power Analysis: +1.5 MW at Bus B3 + 600 kvar Cap');

% Increase the size of the capacitor bank at Bus B2
Q_B2 = Q_B2 + small_cap;
Q_B2 = Q_B2 - large_cap;

% 4. +1.5 MW at Bus_B3 + 900 kvar Cap
out_4 = sim('dist_network_simulink');
case4_a = plot_scope_2x2(out_4.voltage_scope_a, 0, 'Feeder A: +1.5 MW at Bus B3 + 900 kvar Cap');
case4_b = plot_scope_2x2(out_4.voltage_scope_b, 1, 'Feeder B: +1.5 MW at Bus B3 + 900 kvar Cap');
case4_power = plot_scope_2x2(out_4.power_scope, 2, 'Power Analysis: +1.5 MW at Bus B3 + 900 kvar Cap');

% Local Plotting Function
function rms_vals = plot_scope_2x2(raw, type, figTitle)
    
    % Create the subplot titles depending on the type
    if type == 0 % Feeder A Voltages
        subplotTitles = {'V\_Sub\_pu', 'V\_A1\_pu', 'V\_A2\_pu', 'V\_A3\_pu'};
    elseif type == 1 % Feeder B Voltages
        subplotTitles = {'V\_Sub\_pu', 'V\_B1\_pu', 'V\_B2\_pu', 'V\_B3\_pu'};
    elseif type == 2 % Transformer Powers
        subplotTitles = {'P\_before\_xfmr', 'Q\_before\_xfmr', 'P\_after\_xfmr', 'Q\_after\_xfmr'};
    end
    
    % Define a window to avoid startup transients
    t_min_win = 0.05;
    t_max_win = 0.15;
    
    figure('Name', figTitle, 'NumberTitle', 'off');
    nElem = min(4, raw.numElements);
    rms_vals = nan(1, nElem);

    for ch = 1:nElem
        elem = raw{ch};
        t = elem.Values.Time;
        data = elem.Values.Data;

        [t_plot, y_plot] = extract_time_series(t, data);

        % Select samples within the window
        in_win = (t_plot >= t_min_win) & (t_plot <= t_max_win);
        if any(in_win)
            y_win = y_plot(in_win, :);
        else
            % Fallback if simulation ends before window starts
            y_win = y_plot;
        end
        
        % Calculate and save the rms value from the window
        rms_vals(ch) = rms(y_win(:));

        subplot(2, 2, ch);
        plot(t_plot, y_plot, 'LineWidth', 1.2);
        
        hold on;
        hRms  = yline(rms_vals(ch),  '--m', 'LineWidth', 2);
        hold off;
        
        % Set y-axis limits depending on the type
        if type == 2
            ylim([0, 1e7]);
        else
            ylim([-1.5, 1.5]);
        end
        
        grid on;
        xlabel('Time (s)');
        
        % Set y-axis labels depending on the type
        if type == 2
            ylabel('Power (W or var)');
        else
            ylabel('Voltage (pu)');
        end

        title(subplotTitles{ch});

        legend(hRms, {sprintf('RMS over [0.05, 0.15]: %.4f', rms_vals(ch))}, 'Location', 'northeast', 'Box', 'on', 'FontSize', 12);
    end

    sgtitle(figTitle);
end

% Returns t_out as [N x 1] and y_out as [N x nPhases]
function [t_out, y_out] = extract_time_series(t, data)
    t = t(:);
    nTime = numel(t);
    
    % Remove singleton dimensions (e.g., [1 x 3 x N] -> [3 x N] or [N x 3])
    s = squeeze(data);
    
    if isvector(s)
        s = s(:);
        n = min(nTime, size(s, 1));
        t_out = t(1:n);
        y_out = s(1:n, :);
        return;
    end
    
    % Ensure time is along dimension 1 (rows)
    if size(s, 1) ~= nTime && size(s, 2) == nTime
        s = s.';
    end
    
    n = min(nTime, size(s, 1));
    t_out = t(1:n);
    y_out = s(1:n, :);
end

% Build & print summary table using rms values
scenarioNames = [ ...
    "1. Base Case"; ...
    "2. +1.5 MW at Bus_B3"; ...
    "3. +1.5 MW + 600 kvar Cap"; ...
    "4. +1.5 MW + 900 kvar Cap" ...
    ];

cases_a = {case1_a, case2_a, case3_a, case4_a};
cases_b = {case1_b, case2_b, case3_b, case4_b};
cases_p = {case1_power, case2_power, case3_power, case4_power};

nScen = numel(scenarioNames);

% Column headers for table
Sub_P_kW   = nan(nScen, 1);
Sub_Q_kvar = nan(nScen, 1);
Sub_PF     = nan(nScen, 1);
Losses_kW  = nan(nScen, 1);
Loss_pct   = nan(nScen, 1);
Min_Bus    = strings(nScen, 1);
Min_V_pu   = nan(nScen, 1);

bus_sub_pu = nan(nScen, 1);
bus_a1_pu  = nan(nScen, 1);
bus_a2_pu  = nan(nScen, 1);
bus_a3_pu  = nan(nScen, 1);
bus_b1_pu  = nan(nScen, 1);
bus_b2_pu  = nan(nScen, 1);
bus_b3_pu  = nan(nScen, 1);

busNames = ["bus_sub", "bus_a1", "bus_a2", "bus_a3", "bus_b1", "bus_b2", "bus_b3"];

for s = 1:nScen
    va = cases_a{s}; % [V_Sub_pu, V_A1_pu, V_A2_pu, V_A3_pu]
    vb = cases_b{s}; % [V_Sub_pu, V_B1_pu, V_B2_pu, V_B3_pu]
    vp = cases_p{s}; % [P_before_xfmr, Q_before_xfmr, P_after_xfmr, Q_after_xfmr]

    bus_sub_pu(s) = round(va(1), 4);
    bus_a1_pu(s)  = round(va(2), 4);
    bus_a2_pu(s)  = round(va(3), 4);
    bus_a3_pu(s)  = round(va(4), 4);

    bus_b1_pu(s)  = round(vb(2), 4);
    bus_b2_pu(s)  = round(vb(3), 4);
    bus_b3_pu(s)  = round(vb(4), 4);

    p_before_kw   = vp(1) / 1e3;
    q_before_kvar = vp(2) / 1e3;
    p_after_kw    = vp(3) / 1e3;
    
    Sub_P_kW(s)   = round(p_before_kw, 1);
    Sub_Q_kvar(s) = round(q_before_kvar, 1);
    
    % Calculate total power S from P and Q
    s_kva = hypot(p_before_kw, q_before_kvar);
    
    % Calculate power factor
    if s_kva > 0
        Sub_PF(s) = round(p_before_kw / s_kva, 3);
    end

    % Calculate losses
    loss_kw = p_before_kw - p_after_kw;
    Losses_kW(s) = round(loss_kw, 2);
    
    if p_before_kw > 0
        Loss_pct(s) = round((loss_kw / p_before_kw) * 100, 2);
    end

    vals = [bus_sub_pu(s), bus_a1_pu(s), bus_a2_pu(s), bus_a3_pu(s), ...
        bus_b1_pu(s), bus_b2_pu(s), bus_b3_pu(s)];
    [minV, minIdx] = min(vals);
    Min_V_pu(s) = minV;
    Min_Bus(s)  = busNames(minIdx);
end

simSummaryTable = table( ...
    scenarioNames, Sub_P_kW, Sub_Q_kvar, Sub_PF, Losses_kW, Loss_pct, ...
    Min_Bus, Min_V_pu, bus_sub_pu, bus_a1_pu, bus_a2_pu, bus_a3_pu, ...
    bus_b1_pu, bus_b2_pu, bus_b3_pu, ...
    'VariableNames', { ...
    'Scenario', 'Sub_P_kW', 'Sub_Q_kvar', 'Sub_PF', 'Losses_kW', 'Loss_pct', ...
    'Min_Bus', 'Min_V_pu', 'bus_sub_pu', 'bus_a1_pu', 'bus_a2_pu', 'bus_a3_pu', ...
    'bus_b1_pu', 'bus_b2_pu', 'bus_b3_pu'});

fprintf('\n=== SCENARIO COMPARISON SUMMARY ===\n');
disp(simSummaryTable);

fprintf('\n=== FEEDER A VOLTAGE PROFILE (BASE CASE) ===\n');
feedA_buses = ["bus_sub", "bus_a1", "bus_a2", "bus_a3"];
feedA_dist  = [0.0, 0.8, 1.8, 3.2];
feedA_vals  = [bus_sub_pu(1), bus_a1_pu(1), bus_a2_pu(1), bus_a3_pu(1)];

for k = 1:numel(feedA_buses)
    fprintf('  %-8s (%.1f km): %.4f pu\n', feedA_buses{k}, feedA_dist(k), feedA_vals(k));
end
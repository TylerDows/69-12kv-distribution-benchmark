clear; clc;

% 1. Source, Transformer & System Parameters
V_src_base_ll = 69e3;               % Primary / source line-to-line voltage (V)
V_src_pu = 1.04;                    % Regulated source setpoint
V_src_ll = V_src_base_ll * V_src_pu;    
V_ll_base = 12.47e3;                % Secondary / feeder line-to-line voltage (V)
f = 60;                             % System frequency (Hz)
XR_ratio = 10;                      % Source X/R ratio

S_xfmr = 10e6;                      % Transformer power rating (VA)
R_w_pu = 0.0045;                    % Transformer winding resistance (pu)
X_leak_pu = 0.08;                   % Transformer leakage reactance (pu)

% 2. Linecode.ACSR_336 Parameters
R1_km = 0.19;                       % Positive-sequence resistance (Ohm/km)
X1_km = 0.38;                       % Positive-sequence reactance (Ohm/km)
L1_km = X1_km / (2 * pi * f);       % Positive-sequence inductance (H/km)

R0_km = 0.42;                       % Zero-sequence resistance (Ohm/km)
X0_km = 1.05;                       % Zero-sequence reactance (Ohm/km)
L0_km = X0_km / (2 * pi * f);       % Zero-sequence inductance (H/km)

% Mutual & self parameters for symmetric 3-phase line blocks
Rm_km = (R0_km - R1_km) / 3;        % Mutual resistance (Ohm/km)
R_km  = R1_km + Rm_km;              % Self (line) resistance (Ohm/km)

Lm_km = (L0_km - L1_km) / 3;        % Mutual inductance (H/km)
L_km  = L1_km + Lm_km;              % Self (line) inductance (H/km)

% 3. Feeder A Parameters (3.2 km total: 0.8 + 1.0 + 1.4 km)
len_A1 = 0.8;   % Bus_Sub -> Bus_A1
len_A2 = 1.0;   % Bus_A1 -> Bus_A2
len_A3 = 1.4;   % Bus_A2 -> Bus_A3

R_A1 = R_km * len_A1;    L_A1 = L_km * len_A1;
R_A2 = R_km * len_A2;    L_A2 = L_km * len_A2;
R_A3 = R_km * len_A3;    L_A3 = L_km * len_A3;

Rm_A1 = Rm_km * len_A1;  Lm_A1 = Lm_km * len_A1;
Rm_A2 = Rm_km * len_A2;  Lm_A2 = Lm_km * len_A2;
Rm_A3 = Rm_km * len_A3;  Lm_A3 = Lm_km * len_A3;

% Base 3-phase loads at Bus_A1, Bus_A2, Bus_A3 (W and var)
P_A1 = 1200e3;  Q_A1 = 743e3;
P_A2 = 1500e3;  Q_A2 = 1047e3;
P_A3 = 900e3;   Q_A3 = 486e3;

% 4. Feeder B Parameters (4.5 km total: 1.2 + 1.6 + 1.7 km)
len_B1 = 1.2;   % Bus_Sub -> Bus_B1
len_B2 = 1.6;   % Bus_B1 -> Bus_B2
len_B3 = 1.7;   % Bus_B2 -> Bus_B3

R_B1 = R_km * len_B1;    L_B1 = L_km * len_B1;
R_B2 = R_km * len_B2;    L_B2 = L_km * len_B2;
R_B3 = R_km * len_B3;    L_B3 = L_km * len_B3;

Rm_B1 = Rm_km * len_B1;  Lm_B1 = Lm_km * len_B1;
Rm_B2 = Rm_km * len_B2;  Lm_B2 = Lm_km * len_B2;
Rm_B3 = Rm_km * len_B3;  Lm_B3 = Lm_km * len_B3;

% Base 3-phase loads at Bus_B1, Bus_B2, Bus_B3 (W and var)
P_B1 = 800e3;   Q_B1 = 387e3;
P_B2 = 1100e3;  Q_B2 = 594e3;
P_B3 = 1000e3;  Q_B3 = 593e3;

additional_load = 1.5e6;
small_cap = 600e3;
large_cap = 900e3;
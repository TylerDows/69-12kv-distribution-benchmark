# 69/12.47 kV Distribution Feeder Benchmark

Steady-state power-flow, loss, and reactive-compensation benchmark of a **10 MVA, 69/12.47 kV substation** feeding two 3-phase `ACSR_336` distribution feeders (**Feeder A** and **Feeder B**), evaluated against **ANSI C84.1 Range A** voltage limits (`0.95–1.05 pu`) using **OpenDSS (Python)**, **MATLAB/Simulink**, and **AutoCAD**.

## Overview & Scenarios
![Single Line Diagram](drawings/single_line_diagram.png)
- **Substation & Conductors:** 69 kV equivalent source, 10 MVA 69/12.47 kV transformer (`Xhl = 8%`, `%LoadLoss = 0.45`), `ACSR_336` overhead line code.
- **Feeders:** Feeder A (commercial/light industrial, 3.2 km) and Feeder B (residential/mixed, 4.5 km).
- **Scenarios:**
  1. **Base Case**
  2. **+1.5 MW at `Bus_B3`** (`Load_B3_Add` enabled)
  3. **+1.5 MW + 600 kvar Cap** (`Cap_B2` at 600 kvar)
  4. **+1.5 MW + 900 kvar Cap** (`Cap_B2` at 900 kvar)

## Repository Layout
- `opendss/` — `dist_network.dss` feeder deck, `run_scenarios.py` batch runner, exported `scenario_results.csv`, and OpenDSS voltage/loss PNG plots
- `simulink/` — `dist_network_simulink.slx` block diagram, `set_simulation_parameters.m`, `run_simulink_scenarios.m` scenario/plotting script, and Simulink result exports and snapshots
- `drawings/` — Single-line diagram source (`.dwg`) and plotted sheet (`.pdf`)

## How to Run
1. **OpenDSS (Python):** Run `opendss/run_scenarios.py` in an environment with `dss_python`, `pandas`, and `matplotlib`.
2. **MATLAB/Simulink:** Run `setup_params.m` to initialize workspace parameters, then run `run_simulink_scenarios.m` to see plots and other results.

## OpenDSS Results
- [Link to Results Table](opendss/results/scenario_results.csv)

![Feeder A Voltage Profile](opendss/results/feeder_a_voltage_profile.png)
![Feeder B Voltage Profile](opendss/results/feeder_b_voltage_profile.png)
![System Losses Comparison](opendss/results/system_losses_comparison.png)

## MATLAB/Simulink Results
![Results Table](simulink/results/results_table.png)
- [Link to Published Script with Plots](simulink/results/published_results.pdf)

## Conclusions from OpenDSS Results
- **Load addition (1 → 2):** Adding `+1.5 MW` at `Bus_B3` raises substation real power by **+1,534.3 kW** (6,589.2 → 8,123.5 kW) and reactive demand by **+1,082.8 kvar** (4,450.0 → 5,532.8 kvar), driving active losses up **+76.17 kW (+85.4%)** to **165.39 kW (2.04%)** and pulling `bus_b3` down **-0.0285 pu** from **0.9710 pu** to **0.9425 pu** (below the 0.95 pu ANSI Range A floor).
- **Capacitor switching (2 → 3 → 4):** Switching in `Cap_B2` lowers substation reactive demand by **595.3 kvar** (600 kvar step) and **915.5 kvar** (900 kvar step), lifting `Sub_PF` from **0.827** to **0.855** and **0.870**.
- **Loss & voltage recovery:** Relative to Scenario 2, losses drop **10.11 kW (-6.1%)** with 600 kvar and **15.57 kW (-9.4%)** with 900 kvar (down to **149.82 kW / 1.84%**), while `bus_b3` recovers by **+0.0096 pu** (to **0.9521 pu**) and **+0.0150 pu** (to **0.9575 pu**), bringing all buses back inside the **0.95–1.05 pu** ANSI C84.1 Range A band.
- **Net impact vs. Base Case (1 → 4):** Even with 900 kvar compensation, the added load leaves losses **+60.60 kW (+67.9%)** higher than Base Case and `bus_b3` **-0.0135 pu** lower, while **Feeder A** stays healthy across all four scenarios (**0.9644–0.9938 pu**).

## Conclusions from MATLAB/Simulink Results
- **Load addition (1 → 2):** Adding `+1.5 MW` at `Bus_B3` raises substation real power by **+1,590.6 kW** (6,642.6 → 8,233.2 kW) and reactive demand by **+630.4 kvar** (5,164.9 → 5,795.3 kvar), driving active losses up **+28.45 kW (+43.7%)** to **93.62 kW (1.14%)** and pulling `bus_b3` down **-0.0207 pu** from **0.8791 pu** to **0.8584 pu**.
- **Capacitor switching (2 → 3 → 4):** Switching in `Cap_B2` lowers substation reactive demand by **768.9 kvar** (600 kvar step) and **1,140.1 kvar** (900 kvar step), lifting `Sub_PF` from **0.818** to **0.853** and **0.870**.
- **Loss & voltage recovery:** Relative to Scenario 2, losses drop **8.26 kW (-8.8%)** with 600 kvar and **11.81 kW (-12.6%)** with 900 kvar (down to **81.81 kW / 1.00%**), while `bus_b3` recovers by **+0.0194 pu** (to **0.8778 pu**) and **+0.0288 pu** (to **0.8872 pu**).
- **Net impact vs. Base Case (1 → 4):** Even with 900 kvar compensation, the added load leaves losses **+16.64 kW (+25.5%)** higher than Base Case and `bus_b3` **+0.0081 pu** higher, while **Feeder A** spans **0.8739–0.9151 pu** across all four scenarios.

## OpenDSS vs. MATLAB/Simulink Comparison
Both solvers follow the same qualitative patterns across all four scenarios—real and reactive power jump on the `+1.5 MW` load step at `Bus_B3`, losses climb and then partially recover with `Cap_B2` switching, and power factor improves steadily from Scenario 2 to Scenario 4. The main difference is a voltage offset, with the Simulink results sitting roughly **0.08–0.09 pu lower** alongside lower absolute `Losses_kW` (65.17–93.62 kW vs. 89.22–165.39 kW in OpenDSS), likely from source/base scaling, lumped line approximations, and load-model differences.
from pathlib import Path
import math
import pandas as pd
import matplotlib.pyplot as plt
import dss

BASE_DIR = Path(__file__).resolve().parent
DSS_FILE = BASE_DIR / "dist_network.dss"
TARGET_BUSES = ["bus_sub", "bus_b1", "bus_b2", "bus_b3", "bus_a1", "bus_a2", "bus_a3"]

FEEDER_A_PROFILE = ["bus_sub", "bus_a1", "bus_a2", "bus_a3"]
FEEDER_A_DIST_KM = [0.0, 0.8, 1.8, 3.2]

FEEDER_B_PROFILE = ["bus_sub", "bus_b1", "bus_b2", "bus_b3"]
FEEDER_B_DIST_KM = [0.0, 1.2, 2.8, 4.5]

ENGINE = dss.DSS
TEXT = ENGINE.Text
CIRCUIT = ENGINE.ActiveCircuit
SOLUTION = CIRCUIT.Solution

# Return dict of {bus_name: min_phase_pu_voltage} for all buses
def get_bus_pu_voltages():
    voltages = {}
    bus = CIRCUIT.ActiveBus
    all_buses = list(CIRCUIT.AllBusNames)

    for bus_name in all_buses:
        CIRCUIT.SetActiveBus(bus_name)
        vmag_ang = list(bus.VMagAngle)
        mags = [vmag_ang[i] for i in range(0, len(vmag_ang), 2)]
        kv_base = float(bus.kVBase)

        if kv_base > 0 and len(mags) > 0:
            v_ln_base_v = kv_base * 1000.0
            pu_vals = [m / v_ln_base_v for m in mags]
            voltages[bus_name.lower()] = min(pu_vals)

    return voltages

# Run scenario and calculate values for table
def run_scenario(name, add_load_b3=False, cap_b2_kvar=0):
    ENGINE.ClearAll()
    TEXT.Command = f'Compile "{DSS_FILE.as_posix()}"'

    # Toggle +1.5 MW extra load at Bus B3
    load_state = "yes" if add_load_b3 else "no"
    TEXT.Command = f"Edit Load.Load_B3_Add Enabled={load_state}"

    # Toggle and size capacitor bank at Bus B2
    if cap_b2_kvar > 0:
        TEXT.Command = f"Edit Capacitor.Cap_B2 kvar={cap_b2_kvar} Enabled=yes"
    else:
        TEXT.Command = "Edit Capacitor.Cap_B2 Enabled=no"

    CIRCUIT.Solution.Solve()

    # Calculate power values for table
    total_pwr = list(CIRCUIT.TotalPower)
    p_kw = abs(float(total_pwr[0]))
    q_kvar = abs(float(total_pwr[1]))
    s_kva = math.hypot(p_kw, q_kvar)
    pf = p_kw / s_kva if s_kva > 0 else 1.0

    # Calculate losses for table
    losses = list(CIRCUIT.Losses)
    loss_kw = abs(float(losses[0])) / 1000.0
    loss_pct = (loss_kw / p_kw * 100.0) if p_kw > 0 else 0.0

    # Calculate min voltage for table
    bus_pu = get_bus_pu_voltages()
    min_bus = min(TARGET_BUSES, key=lambda b: bus_pu.get(b, 999.0))
    min_pu = bus_pu.get(min_bus, float("nan"))

    # Create the row of the table that will correpsond to this scenario
    row = {
        "Scenario": name,
        "Sub_P_kW": round(p_kw, 1),
        "Sub_Q_kvar": round(q_kvar, 1),
        "Sub_PF": round(pf, 3),
        "Losses_kW": round(loss_kw, 2),
        "Loss_%": round(loss_pct, 2),
        "Min_Bus": min_bus,
        "Min_V_pu": round(min_pu, 4),
    }
    for b in FEEDER_A_PROFILE:
        row[f"{b}_pu"] = round(bus_pu.get(b, float("nan")), 4)
    for b in FEEDER_B_PROFILE:
        row[f"{b}_pu"] = round(bus_pu.get(b, float("nan")), 4)

    return row

# Run each scenario and output visuals
def main():
    scenarios = [
        run_scenario("1. Base Case", add_load_b3=False, cap_b2_kvar=0),
        run_scenario("2. +1.5 MW at Bus_B3", add_load_b3=True, cap_b2_kvar=0),
        run_scenario("3. +1.5 MW + 600 kvar Cap", add_load_b3=True, cap_b2_kvar=600),
        run_scenario("4. +1.5 MW + 900 kvar Cap", add_load_b3=True, cap_b2_kvar=900),
    ]

    df = pd.DataFrame(scenarios)

    # Print table and save to csv file
    print("\n=== SCENARIO COMPARISON SUMMARY ===")
    print(df.to_string(index=False))
    df.to_csv("scenario_results.csv", index=False)

    # Feeder A voltage profile for base case
    base_row = df.iloc[0]
    v_profile_a = [base_row[f"{b}_pu"] for b in FEEDER_A_PROFILE]

    print("\n=== FEEDER A VOLTAGE PROFILE (BASE CASE) ===")
    for bus, dist, v_pu in zip(FEEDER_A_PROFILE, FEEDER_A_DIST_KM, v_profile_a):
        print(f"  {bus:8s} ({dist:.1f} km): {v_pu:.4f} pu")

    # Feeder A voltage profile for base case
    plt.figure(figsize=(8, 5))
    plt.plot(
        FEEDER_A_DIST_KM,
        v_profile_a,
        marker="o",
        linewidth=2,
        label="Feeder A (Base Case)",
    )
    plt.axhline(1.05, color="red", linestyle="--", linewidth=1, label="ANSI Range A Limit (1.05 pu)")
    plt.axhline(0.95, color="orange", linestyle="--", linewidth=1, label="ANSI Range A Limit (0.95 pu)")
    plt.title("Feeder A Voltage Profile (3.2 km)")
    plt.xlabel("Distance from Substation (km)")
    plt.ylabel("Bus Voltage (pu)")
    plt.ylim(0.90, 1.08)
    plt.grid(True, alpha=0.35)
    plt.legend()
    plt.tight_layout()
    plt.savefig("feeder_a_voltage_profile.png", dpi=300)

    # Feeder B voltage profile across all 4 scenarios
    plt.figure(figsize=(8, 5))
    for _, r in df.iterrows():
        v_profile = [r[f"{b}_pu"] for b in FEEDER_B_PROFILE]
        plt.plot(FEEDER_B_DIST_KM, v_profile, marker="o", linewidth=2, label=r["Scenario"])

    plt.axhline(1.05, color="red", linestyle="--", linewidth=1, label="ANSI Range A Limit (1.05 pu)")
    plt.axhline(0.95, color="orange", linestyle="--", linewidth=1, label="ANSI Range A Limit (0.95 pu)")
    plt.title("Feeder B Voltage Profile Across Operating Scenarios")
    plt.xlabel("Distance from Substation (km)")
    plt.ylabel("Bus Voltage (pu)")
    plt.grid(True, alpha=0.35)
    plt.legend()
    plt.tight_layout()
    plt.savefig("feeder_b_voltage_profile.png", dpi=300)

    plt.figure(figsize=(7, 4.5))
    plt.bar(df["Scenario"], df["Losses_kW"], width=0.5)
    plt.title("Total System Active Power Losses by Scenario")
    plt.ylabel("Active Losses (kW)")
    plt.xticks(rotation=15, ha="right")
    plt.grid(True, axis="y", alpha=0.35)
    plt.tight_layout()
    plt.savefig("system_losses_comparison.png", dpi=300)

    print("\nSaved scenario_results.csv, feeder_a_voltage_profile.png, feeder_b_voltage_profile.png, and system_losses_comparison.png")

if __name__ == "__main__":
    main()
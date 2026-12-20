# Protection-Constrained PV Hosting Capacity in Distribution Feeders

Replication package for the manuscript *"Protection-Constrained PV Hosting Capacity in
Distribution Feeders: Adaptive Overcurrent Coordination and Cyber-Resilient SCADA
Monitoring"*, submitted to **Applied Energy**.

**Authors** — Muhammad Umer Mujahid, Malik Intisar Ali Sajjad (University of Engineering
and Technology, Taxila, Pakistan); Hamid Hussain, M. Nouman Mubbasher (Ghulam Ishaq Khan
Institute of Engineering Sciences and Technology, Topi, Pakistan)

**Corresponding author** — Muhammad Umer Mujahid, umer.mujahid@outlook.com

---

## What this deposit contains

Everything needed to reproduce the study: the ETAP exports the results are built on, the
Python cross-validation testbed, the MATLAB/Simulink five-layer SCADA model, and the
derived data tables that appear in the manuscript.

```
code/        Python cross-validation testbed and its outputs
data/        ETAP exports, the 24-scenario matrix, derived tables
matlab/      MATLAB/Simulink project: model, layer functions, drivers
results/     Generated result tables and logs
figures/     Figures as they appear in the manuscript
LICENSE
requirements.txt
```

---

## The study in brief

A 4.16 kV IEEE 13-bus distribution feeder is modelled in **ETAP 19.0.1** with a
**520.35 kW DC / 468.33 kVA AC** photovoltaic plant at Bus 675 and a **1000 kVA** secondary
distributed energy resource at Bus 684 (named `Gen646` in the ETAP schematic).

Three findings:

1. **An islanded protection blind spot.** Across a 24-scenario fault matrix (4 ANSI fault
   types x 2 buses x 3 network states), none of the four islanded faults at Bus 671 clears
   with fixed settings. Two independent causes, isolated at branch level: relay R2 is
   starved (454 A against a 596.2 A pickup) and relay R3 is directionally blocked.
2. **A coordinated fix.** A reverse overcurrent stage on R3 and an ANSI 27 undervoltage
   element at Bus 675, with ten settings across five operating modes jointly optimised by
   differential evolution and particle swarm optimisation. All eight primary-backup pairs
   retain a coordination time interval of at least 200 ms.
3. **A protection-set hosting limit.** PV hosting saturates at **4.0x baseline
   (2082 kW DC)**, not from thermal or voltage headroom but at the point where 246 A of
   reverse load current erodes the security margin of the reverse element. Because the
   scheme selects its setting group from wide-area telemetry, a falsified substation power
   measurement would select the wrong group; five validation gates with a deterministic
   fallback to SG1 prevent this.

---

## Reproducing the results

### Python cross-validation (`code/`)

```bash
pip install -r requirements.txt
cd code
python scada_cyber_cross_validation.py
```

Deterministic (`numpy` default_rng seed 2026). Writes
`Python_SCADA_Cyber_Results.csv`, `State_Confusion_Matrix_24Scenarios.csv` and
`scada_fdi_mitigation_dashboard.png` next to the script. Runtime is a few seconds.

Tested with Python 3.11, numpy >= 1.24, pandas >= 2.0, matplotlib >= 3.7.

### MATLAB/Simulink five-layer model (`matlab/`)

```matlab
>> cd matlab
>> RUN_PROJECT
```

Verified on **R2024b**; the project targets R2020b-R2026a. `RUN_PROJECT` ingests the ETAP
exports, builds `AdaptiveProtection_SCADA_5Layer.slx` from scratch, and sweeps the clean
baseline plus five attack vectors with and without the firewall. Outputs land in
`results/`.

To regenerate the figures as vector PDFs rather than scope screenshots:

```matlab
>> export_layer_figures
```

### Inspecting the model interactively

After `RUN_PROJECT`, set `Attack_Mode` (0 NONE, 1 FDI, 2 REPLAY, 3 DOS, 4 DELAY,
5 SPOOF) and `Defense_Enable` (1 on, 0 off) in the base workspace, then press Run. The
five per-layer Scopes update live.

---

## File inventory

### `code/`
| File | What it is |
|---|---|
| `scada_cyber_cross_validation.py` | Standalone Python testbed: 24-scenario detector, five-layer channel model, six attack modes, five-gate firewall |
| `Python_SCADA_Cyber_Results.csv` | Per-attack summary |
| `State_Confusion_Matrix_24Scenarios.csv` | 3x3 clean-baseline confusion matrix |

### `data/`
| File | What it is |
|---|---|
| `ETAP_Data.zip` | Raw ETAP 19.0.1 workbook exports: load flow, DER output, short-circuit (SA2S) reports |
| `DER_Protection_Phase1.zip` | ETAP project archive |
| `SCADA_24Scenario_Master_Dataset.csv` | The 24-scenario telemetry and fault matrix driving both testbeds |
| `ETAP_State_Validation_8Records.csv` | 8-record network-state validation set |
| `DER_Protection_Phase1_FaultData.csv` | Fault currents, relay pickup and breaker trip times |
| `ETAP_Branch_Phase_Currents.csv` | Per-phase branch currents at the baseline operating point |
| `ETAP_Branch_Topology.csv` | Branch from/to bus map |
| `Paper_Table_XIII_24_Fault_Scenarios.csv` | Manuscript fault-matrix table |
| `Paper_Table_XXIX_Relay_Settings.csv` | Final relay settings |
| `Project_Parameters.csv` | Plant and system parameters with their sources |

### `matlab/`
All files sit directly in `matlab/` (the deposit flattens the original
project's subfolder): `RUN_PROJECT.m`, `RUN_ME.m`,
`AdaptiveProtection_SCADA_5Layer.slx`, `MODEL_SIGNAL_MAP.csv`,
`build_scada_model.m`, `prepare_scada_data.m`,
`import_etap_excel_data.m`, `run_full_validation.m`, `open_model.m`,
`export_layer_figures.m`, and the five layer functions `layer1_field_devices.m` through
`layer5_control_centre.m`.

### `results/`
`IEEE_Table_SCADA_Cyber_Results.csv`, `Scenario_24_Clean_Validation_Log.csv`,
`ETAP_Extracted_Summary.csv`, `Full_SCADA_Validation_Results.mat`.

---

## Key settings

| Relay | Mode | Pickup | TDS |
|---|---|---|---|
| R1 | Grid-connected | 661.6 A | 0.283 |
| R2 | Grid-connected | 596.2 A | 0.179 |
| R2 | Full-feeder island | 260.0 A | 0.100 |
| R2 | PV-local island | structurally isolated | — |
| R3 | OC1 forward | 212.6 A | 0.100 |
| R3 | OC2 reverse | 120.1 A | 0.100 |

ANSI 27 undervoltage at Bus 675: 75 % of nominal, 0.2 s definite time.
Breaker operating time 5 cycles (83.3 ms at 60 Hz). Required CTI 200 ms.

IEEE moderately inverse characteristic:

```
t = TDS x ( 0.0515 / (M^0.02 - 1) + 0.114 ),   M = I / I_pickup
```

---

## Known limitations

These are stated in the manuscript and repeated here so anyone reusing the data is not
misled.

- **Steady-state short-circuit study.** No electromagnetic transient simulation; inverter
  fault contribution is represented by its ETAP steady-state model.
- **Two derived currents.** R2's full-feeder-island LL and LLG branch currents (407 A and
  457 A) are not direct ETAP readings. They are the measured 3-phase/LG branch-to-total
  ratio (~12.7 %) applied to the measured total Bus 671 fault currents. R2 does not operate
  in those scenarios — which is precisely the blind spot the paper reports — so ETAP's
  sequence-of-operation report yields no trip current to read. The dependability ratio
  1.565 therefore rests on the derived 407 A.
- **Attacks are non-adaptive.** The five vectors are injected as specified; no adversary
  adapts to the gates. In particular the cross-signal gate trusts breaker status while the
  adversary falsifies analogue telemetry.
- **Single feeder.** Results are for this topology and loading; they are not a general
  hosting-capacity law.

---

## Citation

If you use this material, please cite the article. Once published:

> M. U. Mujahid, M. I. A. Sajjad, H. Hussain and M. N. Mubbasher,
> "Protection-Constrained PV Hosting Capacity in Distribution Feeders: Adaptive Overcurrent
> Coordination and Cyber-Resilient SCADA Monitoring," *Applied Energy*, 2026.

and this deposit by its Zenodo DOI.

---

## Licence

Code is released under the MIT Licence (see `LICENSE`). Data files and figures are released
under CC BY 4.0. ETAP 19.0.1 and MATLAB/Simulink are commercial products and are not
redistributed here; the exports included are the authors' own model outputs.

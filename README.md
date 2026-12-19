# Design and UVM Verification of an Elevator Controller

Two-elevator controller for a 6-stop building (B, G, F1–F4) in SystemVerilog, with a cost-based dispatcher that considers each car's queue. Verified with a UVM testbench, 11 SVA assertions and a Python reference model in QuestaSim (100% functional, 97.1% code coverage). Synthesized with Design Compiler on TSMC 130 nm at 100 MHz.

---

## Table of Contents

- [Overview](#overview)
- [System Architecture](#system-architecture)
- [RTL Design](#rtl-design)
- [Verification Environment](#verification-environment)
- [Simulation Waveforms](#simulation-waveforms)
- [Results](#results)
- [Repository Structure](#repository-structure)
- [How to Run](#how-to-run)
- [Tools](#tools)
- [Future Work](#future-work)
- [Author](#author)

---

## Overview

| Item | Value |
|---|---|
| Building | 6 stops: Basement (0), Ground (1), F1–F4 (2–5) |
| Cars | 2, each controlled by its own FSM |
| Inputs | Hall UP/DOWN buttons, car panel buttons, position sensors, door sensors |
| Outputs | `up`, `down`, `stop` for each car (motor drives and door mechanisms) |
| Clock | 100 MHz |
| Language | SystemVerilog (RTL + UVM) |

**Main features**

- **Queue-aware dispatcher:** each hall call goes to the car with the lowest cost, based on distance, direction and the number of calls that car already has to serve.
- **Collective control:** a car stops on its way for requests in its direction of travel, then serves the remaining calls.
- **Safety:** a car never moves while its door is open (door interlock).
- **Glitch-free outputs:** the FSM states are output-encoded, so `up`, `down` and `stop` come straight from flip-flops.

---

## System Architecture

The controller reads the buttons and sensors, registers the hall calls, assigns each call to one car, and drives the motors and doors through the two elevator FSMs.

<p align="center">
  <img width="1386" height="890" alt="architecture_block_diagram" src="https://github.com/user-attachments/assets/79109078-47e3-4ba9-90b4-6b61bbc9d1e3" />

</p>

The detailed block diagram shows every signal between the controller and the two elevator FSMs:

<p align="center">
  <img width="1829" height="1297" alt="system_block_diagram" src="https://github.com/user-attachments/assets/6e5a3381-e0fc-4cd8-83bf-e8f106521b36" />

</p>

---

## RTL Design

### Dispatcher (`elevator_controller`)

- Registers the hall calls, so a call stays pending until a car serves it.
- Assigns every new call to one car using a cost function:

| Car situation | Cost |
|---|---|
| Idle | distance |
| Moving towards the call, same direction | distance |
| Busy (opposite direction or already passed) | distance + 6 + pending calls of that car |

  When the costs are equal, the call goes to car 0.
- Applies the door interlock: `up = fsm_up & ~doors_status`.

### Elevator FSM (`elevator_fsm`): 5 states

| State | Role |
|---|---|
| `IDLE` | No work. Waits for a request. |
| `UP` / `DOWN` | Moving. On each new floor, decides whether to stop. |
| `STOP` | Parked with the door open for the dwell time. Goes straight back to `UP`/`DOWN` if work remains in the same direction. |
| `CHECK` | Decides the next move: continue, reverse, re-open, or go idle. |

**Design optimisations**

- The two direction-specific check states are merged into one `CHECK` state.
- Floor masks are built without loops: `here_mask = 1 << location`, `below = here − 1`, `above = ~(here | below)`.
- One shared `stop_here` signal clears car requests and reports served hall calls.
- Unreachable transitions, found with the QuestaSim FSM viewer, were removed.

---

## Verification Environment

<p align="center">
  <img width="1947" height="1819" alt="uvm_hierarchy" src="https://github.com/user-attachments/assets/a9d05567-d8a1-47e9-af49-db498630cccc" />

</p>

| Component | Role |
|---|---|
| `elv_sequence` | Directed, random and corner-case stimulus |
| `elv_driver` | Presses buttons, applies mid-test resets, and forces doors open or glitches the door sensor |
| `elv_monitor` | Reports every press, every stop and every door event, with the cycle number |
| `elv_scoreboard` | Checks that every request is served and writes the logs for the reference model |
| `elv_coverage` | Functional covergroup (46 bins) |
| `elv_if` | Interface with all DUT signals and 11 SVA assertions |
| Building model | Moves each car one floor every 20 cycles and opens its door for 5 cycles at each stop |
| Python reference model | Predicts the order of stops for each car and compares it with the RTL after the run |

**Assertions** cover these rules:
- the door interlock;
- direction and stop consistency;
- one-floor location steps;
- holding the stop while the door is open;
- all outputs at 0 during reset.

**Test scenarios** include:
- hall calls and car requests;
- dispatching between two cars;
- stops on the way and direction reversals;
- dense random traffic;
- mid-run asynchronous resets;
- **safety cases:** a passenger holding the door open, and a faulty door sensor.

---

## Simulation Waveforms

**T6.1:** two hall calls are dispatched to different cars. Each car goes to its own call, stops and opens its door, and the call is then served and cleared.

<p align="center">
  <img width="1882" height="407" alt="T6 1" src="https://github.com/user-attachments/assets/6a9a2366-1c69-473c-9832-a09d21fe708a" />

</p>

**T6.3:** both cars are busy and moving away from a new call. The dispatcher still assigns the call, and the owning car answers it after finishing its current work.

<p align="center">
  <img width="1791" height="442" alt="T6 3" src="https://github.com/user-attachments/assets/d02c0656-5cfc-4c49-9877-afb3ee92b7af" />

</p>

---

## Results

### Regression

All **9/9 tests pass**, with the Python model matching the RTL stop order for both cars.

### Coverage

| Metric | Dispatcher | FSM 0 | FSM 1 |
|---|---|---|---|
| Statement | 100% | 100% | 100% |
| Branch | 100% | 100% | 100% |
| Condition | 100% | 88.9% | 88.9% |
| FSM states / transitions | – | 100% | 100% |
| Toggle | 67.1% | 94.0% | 94.0% |

| Summary | Result |
|---|---|
| Total code coverage | **97.10%** |
| Functional coverage | **100%** (46/46 bins) |
| Assertions | **11/11**, 0 failures |

The remaining gaps are unreachable conditions or bits tied to 0 (there is no UP button on the top floor and no DOWN button in the basement).

### Synthesis

| Item | Value |
|---|---|
| Tool | Synopsys Design Compiler |
| Library | TSMC 130 nm standard cells (slow corner, 1.08 V, 125 °C) |
| Target clock | 100 MHz |
| Latches | None |

---

## Repository Structure

```
.
├── rtl/                 # elevator_controller + elevator_fsm (SystemVerilog)
├── uvm_env/             # interface, agent, env, sequences, tests, tb_top
├── refrence_model/      # Python reference model
├── tb/                  # simple directed testbench for the design
├── syn/                 # Design Compiler script and constraints
├── docs/images/         # figures used in this README
├── logs/                # simulation logs (generated)
├── cov/                 # coverage databases .ucdb (generated)
├── regress.do           # QuestaSim regression script
├── run_uvm.do           # QuestaSim script for one test
└── Makefile             # make targets (Windows / Linux)
```

---

## How to Run

**Requirements:** QuestaSim (2021.1 or later), GNU Make, Python 3.

| Command | What it does |
|---|---|
| `make help` | Lists the targets |
| `make regress` | Runs all tests in batch mode and merges the coverage |
| `make test TEST=elv_corner_test SEED=1` | Runs one test in batch mode |
| `make gui TEST=elv_corner_test` | Runs one test in the QuestaSim GUI with waves |
| `make cov` | Opens the merged coverage database |
| `make clean` | Deletes all generated files |
| `make fresh` | `clean` then `regress` |

**Synthesis** (from the `syn/` folder):

```bash
dc_shell -f syn_script.tcl | tee syn.log
```

---

## Tools

- **QuestaSim:** simulation, UVM, SVA, code and functional coverage, and the FSM viewer.
- **Synopsys Design Compiler:** logic synthesis.
- **Python 3:** reference model.
- **GNU Make:** automation.

---

## Future Work

- **Software-configurable registers:** number of floors, scaling ratio and per-car weights.
- **Enable for each elevator:** if one car is faulty, the other serves alone.
- **Emergency stop button.**
- **More tests:** directed and random tests to close the remaining coverage.
- **Rest of the flow:** place and route, or an FPGA prototype.

---

## Author

**Ahmed Alaa**, Electronics and Communication Engineering, Ain Shams University.

Thanks to Eng. Yara, Eng. Carole and Eng. Amr for their review and recommendations.

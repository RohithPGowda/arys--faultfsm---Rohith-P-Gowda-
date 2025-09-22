# Fault Detection FSM

## Project Overview
This project implements a **Fault Detection Finite State Machine (FSM)** for monitoring critical parameters such as **cell voltage, current, and temperature**. The FSM ensures safe system operation by transitioning through the following states:

# Fault Detection FSM

## Project Overview
This 
- **NORMAL:** All parameters are within safe limits.  
- **WARNING:** Early indication of abnormal behavior; persistence counter starts.  
- **FAULT:** Fault confirmed after persistence cycles.  
- **SHUTDOWN:** System is protected; latched until reset.

## Features
- **Persistence / Debounce:** Avoids false alarms due to transient glitches.  
- **Masking:** Allows selective monitoring of voltage, current, or temperature.  
- **Priority & Escalation:** Escalates from FAULT → SHUTDOWN for safety.  
- **Configurable Thresholds:** Easily adaptable to different systems.

## Inputs
- `cell_voltage` (12-bit): Voltage of the monitored cell.  
- `current` (12-bit): Current through the system.  
- `temp_flags` (2-bit): Temperature status flags `[0]=overtemp, [1]=undertemp`.  
- `mask` (3-bit): Masking for `[0]=voltage, [1]=current, [2]=temp`.  

## Output
- `state` (2-bit): Current FSM state  
  - `00` = NORMAL  
  - `01` = WARNING  
  - `10` = FAULT  
  - `11` = SHUTDOWN  

## Implementation
- Language: **Verilog HDL**  
- Tools: **VS Code**, **ModelSim / Vivado**  
- FSM transitions are based on a **persistence counter** to filter transient faults.  
- Escalation ensures that the system moves from FAULT → SHUTDOWN safely.

## How to Run
1. Open the project folder in **VS Code** or any Verilog simulation tool.  
2. Compile `fsm.v`.  
3. Create a testbench that drives `cell_voltage`, `current`, `temp_flags`, and `mask`.  
4. Simulate and observe `state` transitions.




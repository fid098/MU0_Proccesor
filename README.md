# MU0 Processor

A fully structural SystemVerilog implementation of the MU0 processor that includes a complete datapath, control unit, memory subsystem with memory-mapped I/O, and a multi-slot password manager with strength checking and lockout security written in MU0 assembly.

---

## Architecture Overview

The MU0 is a minimal 16-bit processor with a 12-bit address space. It follows a two-phase fetch–execute cycle and is implemented entirely in structural Verilog using Xilinx Unisim primitive gates.

```
         ┌─────────────┐       ┌──────────────┐
  Din ──►│             │◄─────►│              │
  Dout◄──│  Datapath   │       │   Control    │
  Addr◄──│             │◄─────►│              │
         └─────────────┘       └──────────────┘
                │                      │
         ┌──────▼──────────────────────▼──────┐
         │              Memory                │
         │   RAM (0x000–0xEFF) + I/O (0xF00+) │
         └────────────────────────────────────┘
```

### Datapath Components

| Module      | Description                                                                |
| ----------- | -------------------------------------------------------------------------- |
| `MU0_Reg16` | 16-bit register — used for Accumulator (ACC) and Instruction Register (IR) |
| `MU0_Reg12` | 12-bit register — used for Program Counter (PC)                            |
| `MU0_Mux16` | 16-bit 2-to-1 multiplexer — selects ALU X and Y inputs                     |
| `MU0_Mux12` | 12-bit 2-to-1 multiplexer — selects memory address (PC vs IR[11:0])        |
| `MU0_Alu`   | Combinatorial ALU supporting passthrough, add, increment, subtract         |
| `MU0_Flags` | Generates N (negative) and Z (zero) flags from the accumulator             |

### ALU Operations

| M[1:0] | Operation   | Description                    |
| ------ | ----------- | ------------------------------ |
| `00`   | `Q = Y`     | Passthrough Y                  |
| `01`   | `Q = X + Y` | Addition                       |
| `10`   | `Q = X + 1` | Increment (PC advance)         |
| `11`   | `Q = X − Y` | Subtraction (two's complement) |

### Control Unit

`MU0_Control` implements the fetch/execute FSM using a single flip-flop (`execute` state bit) and structural gate logic. It decodes the top 4 bits of the IR (the opcode field `F[3:0]`) and drives all datapath enable and select signals.

---

## Instruction Set

MU0 instructions are 16 bits wide: `[15:12]` hold the opcode, `[11:0]` hold the operand address S.

| Opcode | Mnemonic | Operation          |
| ------ | -------- | ------------------ |
| `0000` | `LDA S`  | ACC ← mem[S]       |
| `0001` | `STA S`  | mem[S] ← ACC       |
| `0010` | `ADD S`  | ACC ← ACC + mem[S] |
| `0011` | `SUB S`  | ACC ← ACC − mem[S] |
| `0100` | `JMP S`  | PC ← S             |
| `0101` | `JGE S`  | if ACC ≥ 0, PC ← S |
| `0110` | `JNE S`  | if ACC ≠ 0, PC ← S |
| `0111` | `STP`    | Halt               |

---

## Memory Map

The memory module (`MU0_Memory`) implements a 16×4096 synchronous RAM with address-decoded memory-mapped I/O registers in the top of the address space.

| Address         | Peripheral                      |
| --------------- | ------------------------------- |
| `0x000`–`0xEFF` | General-purpose RAM             |
| `0xFF0`         | Simple buttons (4 push-buttons) |
| `0xFF1`         | Buttons A–H                     |
| `0xFF2`         | 16-key keypad                   |
| `0xFF3`         | Buzzer busy flag (read-only)    |
| `0xFF4`         | S7mini LEDs                     |
| `0xFF5`–`0xFFA` | Seven-segment digits 0–5 (BCD)  |
| `0xFFD`         | Buzzer control register         |
| `0xFFF`         | Traffic light LEDs              |

The buzzer register encodes `[15]` program mode, `[11:8]` duration (in 0.1 s steps), `[7:4]` octave, and `[3:0]` note (C4–B5).

---

## Project Structure

```
mu0-processor/
├── MU0_Processor/
│   ├── MU0.sv                    # Top-level processor (structural)
│   ├── MU0_Datapath.sv           # Datapath instantiation
│   ├── MU0_Control.sv            # Control FSM (structural gates)
│   ├── MU0_Alu.sv                # ALU (combinatorial)
│   ├── MU0_Flags.sv              # Flag generator
│   ├── MU0_Reg12.sv              # 12-bit enabled register
│   ├── MU0_Reg16.sv              # 16-bit enabled register
│   ├── MU0_Mux12.sv              # 12-bit 2-to-1 mux
│   ├── MU0_Mux16.sv              # 16-bit 2-to-1 mux
│   ├── MU0_Memory.sv             # RAM + memory-mapped I/O
│   ├── MU0_Board.sv              # FPGA board top-level
│   ├── MU0_Testbench.sv          # Simulation testbench
│   ├── MU0_test.s                # Verification assembly program
│   └── MU0_test.mem              # Assembled hex memory image
└── MU0_Code/
    └── Password_Manager.s        # Password manager source (MU0 assembly)
```

---

## Simulation

The testbench (`MU0_Testbench.sv`) instantiates the MU0 processor alongside `MU0_Memory`, loads `MU0_test.mem`, applies a reset pulse, and runs until the `Halted` signal goes high (after approximately 34 clock cycles for the verification program).

The verification program (`MU0_test.s`) exercises:

- `STA` — store accumulator to memory
- `LDA` — load accumulator from memory
- `ADD` — addition with overflow
- `SUB` — subtraction (produces −1 = `0xFFFF`)
- `JMP` — unconditional branch
- `JNE` — conditional branch (both taken and not-taken paths)

Results are stored in memory and can be inspected in the waveform viewer after simulation. Pass values are `0x1A55`; failure values are `0xFA01`–`0xFA03`.

To simulate in Questa/ModelSim:

```
vlog MU0_Processor/*.sv
vsim MU0_Testbench
```

For Xilinx synthesis, the memory init path switches from the Questa path (`./src/Ex3/MU0_test.mem`) to the synthesis path (`MU0_test.mem`) via the `SYNTHESIS` define guard.

---

## Password Manager

`MU0_Code/Password_Manager.s` is a complete interactive password manager written in MU0 assembly and deployed on the FPGA board.

**Overview**: Manages up to 3 independent 4-digit password slots with strength analysis and a brute-force lockout system.

### How to use

| Key             | Action                                                            |
| --------------- | ----------------------------------------------------------------- |
| `1` / `2` / `3` | Select password slot                                              |
| `0`, `4`–`9`    | Enter a password digit (keys 1–3 are reserved for slot selection) |
| `F`             | Save — checks strength, then stores to current slot               |
| `E`             | Verify — compares entered digits against saved password           |
| `A`             | Clear — erases the saved password for the current slot            |
| Simple buttons  | Unlock — resets lockout after 3 failed attempts                   |

### Program flow

1. **Startup** — initialises all three slots to zero, selects slot 1, and shows `1 0 0 0 0 0` on the display.
2. **Digit entry** — digits are shown on displays 4–1 as they are entered; the active slot number is always shown on display 5. Passwords are encoded as an integer using `P = 10×P + digit` so that each digit position is recoverable for strength checking.
3. **Saving (`F`)** — checks password strength and plays a tone and sets LEDs, displays the rating, then stores the password to the selected slot and shows "SAVED0".
4. **Verifying (`E`)** — compares entered digits to the saved password. Correct: shows "RIGHT0" with green LEDs and a success tone; the attempt counter resets. Wrong: shows "WRONG X" (X = attempt number) with red LEDs and an error tone.
5. **Lockout** — after 3 wrong attempts the system displays "LOCKED" with red LEDs and ignores all keypad input. Press any simple button to show "UNLOCK" and return to normal operation.
6. **Clearing (`A`)** — erases the saved password for the current slot and shows "CLEAR0".

### Password strength

Strength is evaluated when the `F` key is pressed, before saving.

| Rating | Condition                                                                                                           | LED colour | Tone    |
| ------ | ------------------------------------------------------------------------------------------------------------------- | ---------- | ------- |
| `WEAK` | All four digits identical (e.g. `0000`, `5555`) **or** strictly ascending/descending sequence (e.g. `4567`, `9876`) | Red        | Error   |
| `FAIR` | Any two adjacent digits are equal (e.g. `0044`, `5577`)                                                             | Amber      | Neutral |
| `GOOD` | No obvious pattern detected                                                                                         | Green      | Success |

### Display messages

| Display                        | Meaning                                           |
| ------------------------------ | ------------------------------------------------- |
| `SLOT X0`                      | Slot X selected                                   |
| `WEAK00` / `FAIR00` / `GOOD00` | Strength rating while saving                      |
| `SAVED0`                       | Password saved successfully                       |
| `RIGHT0`                       | Password verified — correct                       |
| `WRONG X`                      | Wrong password; X = attempt number (1–3)          |
| `LOCKED`                       | System locked after 3 failed attempts             |
| `UNLOCK`                       | Lockout cleared                                   |
| `CLEAR0`                       | Slot password erased                              |
| `ERR-01`                       | Too few digits entered before saving or verifying |
| `ERR-02`                       | No password saved in current slot                 |

---

## Target Hardware

- **FPGA board**: Xilinx S7mini (Spartan-7)
- **Clock**: 25 MHz system clock
- **Peripherals used**: 16-key keypad, 6 seven-segment digits, traffic light LEDs, piezo buzzer, simple push-buttons

---

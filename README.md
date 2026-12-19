# Digital Combination Lock (FPGA — EDGE Artix-7)

A 3-state Finite State Machine (FSM) digital combination lock designed in **Verilog HDL** and implemented on the **EDGE Artix-7 FPGA board** using **Xilinx Vivado**.

---

## Features
- **4-bit Static Password Entry** via onboard slide switches (`SW3:SW0`), set to `4'b1011` (`0xB` / decimal `11`) by default.
- **Button Debouncing & Edge Detection** (`button_debouncer`) to prevent mechanical bounce from triggering multiple password submissions.
- **3-State FSM (`lock_fsm`):**
  - `S_LOCK` (`2'b00`): Default locked state; tracks consecutive failed attempts.
  - `S_UNLOCK` (`2'b01`): Unlocked state upon entering the correct password.
  - `S_ALARM` (`2'b10`): Lockout state triggered after 3 consecutive wrong attempts, flashing the alarm LED and ignoring all further password inputs until reset.
- **Attempt Counter:** Displays the current number of failed strikes in binary (`00` to `11`) on two LEDs.

---

## Architecture & Modules
| File / Module | Description |
| :--- | :--- |
| `digital_lock_top` | Top-level wrapper connecting the debouncers, edge detectors, and core FSM. |
| `button_debouncer` | 2-flip-flop synchronizer, debounce counter, and single-cycle rising-edge detector. |
| `lock_fsm` | Core 3-state FSM (`S_LOCK`, `S_UNLOCK`, `S_ALARM`) with attempt counter and alarm LED flasher. |
| `tb_digital_locker.v` | Behavioral simulation testbench verifying all 3 FSM cases. |
| `constraint.xdc` | Pin location (`PACKAGE_PIN`) and I/O standard (`LVCMOS33`) constraints for the EDGE Artix-7. |

---

## Hardware Pin Mapping (EDGE Artix-7)
| Port Name | Direction | Board Component | FPGA Pin | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `clk` | Input | Onboard Clock | `N11` | 50 MHz system clock |
| `sw[3:0]` | Input | Slide Switches `SW3`–`SW0` | `M2, M4, L4, L5` | Secret code: `1011` (`SW3=UP, SW2=DOWN, SW1=UP, SW0=UP`) |
| `btn_enter` | Input | Center Push Button | `M14` | Submit switch combination (`PULLDOWN true`) |
| `btn_rst` | Input | Top Push Button | `K13` | Reset / Re-lock / Clear alarm (`PULLDOWN true`) |
| `led_locked` | Output | `LED 0` | `J3` | ON when in `S_LOCK` state |
| `led_unlocked` | Output | `LED 1` | `H3` | ON when in `S_UNLOCK` state |
| `led_alarm` | Output | `LED 2` | `J1` | Blinks when in `S_ALARM` state |
| `led_attempts[1:0]` | Output | `LED 4`, `LED 3` | `L3, K1` | Binary count of failed attempts (`0` to `3`) |

---

## Simulation Test Cases & Waveform Verification

The design was verified in Vivado Behavioral Simulation (`tb_digital_locker.v`) across three sequential test cases:

### Case 1: Initial Reset, 2 Failed Attempts, Then Unlock
- **Stimulus:** Pulse `btn_rst` to initialize the system. Enter wrong code `4'h1` (`0001`), press `btn_enter`, enter wrong code `4'h5` (`0101`), press `btn_enter`. Then enter the correct password `4'hB` (`1011`) and press `btn_enter`.
- **Expected & Observed Result:**
  - After reset, `led_locked = 1`, `led_unlocked = 0`, `led_alarm = 0`, and `led_attempts = 0`.
  - Wrong codes `1` and `5` increment `led_attempts` from `0` → `1` → `2` while keeping `led_locked = 1`.
  - Submitting `4'hB` transitions the FSM to `S_UNLOCK` (`led_unlocked = 1`, `led_locked = 0`) and clears `led_attempts` back to `0`.
  - Pressing `btn_rst` returns the system to `S_LOCK`.

![Case 1 waveform: two wrong codes, then unlock](sim_case1.png)

> **Reading the waveform:** `sw` steps through `0 → 1 → 5 → b`. Each `btn_enter` pulse advances `led_attempts` `0 → 1 → 2`. On the third press, with `sw = b`, `led_locked` falls and `led_unlocked` rises, and `led_attempts` clears to `0`. The `btn_rst` pulse near ~950 ns brings `led_locked` back to `1`. The red `X` on `led_attempts` at time 0 only means the register is uninitialized until the first `btn_rst`.

### Case 2: Two Incorrect Attempts After Re-Lock
- **Stimulus:** After re-locking via `btn_rst`, enter wrong code `4'hF` (`1111`), press `btn_enter`, then enter wrong code `4'h2` (`0010`), and press `btn_enter`.
- **Expected & Observed Result:**
  - Submitting `4'hF` increments `led_attempts` to `1`.
  - Submitting `4'h2` increments `led_attempts` to `2`.
  - The system remains safely locked (`led_locked = 1`) and `led_alarm` remains `0` because the 3-strike threshold has not been reached.

![Case 2 waveform: two wrong attempts after re-lock](sim_case2.png)

> **Reading the waveform:** after the re-lock at ~950 ns, `sw = f` is submitted and `led_attempts` goes `0 → 1` (cursor at ~1,194 ns). Then `sw = 2` is submitted and it goes `1 → 2`. `led_locked` stays `1` and `led_alarm` stays `0` the whole time.

### Case 3: 3rd Incorrect Attempt & Alarm Lockout
- **Stimulus:** With `led_attempts = 2`, enter a third wrong code `4'h8` (`1000`) and press `btn_enter`. Afterward, switch to the **correct password** `4'hB` (`1011`) and press `btn_enter`. Finally, pulse `btn_rst`.
- **Expected & Observed Result:**
  - The 3rd wrong attempt increments `led_attempts` to `3`, drops `led_locked` to `0`, and enters `S_ALARM`, causing `led_alarm` to toggle (blink).
  - Entering the correct password `4'hB` while in `S_ALARM` is **ignored**—`led_unlocked` stays `0` and `led_alarm` continues blinking.
  - Pulsing `btn_rst` clears the lockout, stops the alarm (`led_alarm = 0`), resets `led_attempts` to `0`, and returns the system to `S_LOCK` (`led_locked = 1`).

![Case 3 waveform: third wrong attempt triggers the alarm](sim_case3.png)

> **Reading the waveform** (same signal order as the earlier screenshots, from top: `clk`, `btn_rst`, `btn_enter`, `sw`, `sw[3:0]`, `led_locked`, `led_unlocked`, `led_alarm`, `led_attempts`):
> - `sw = 8` is submitted and `led_attempts` goes `2 → 3`. `led_locked` drops to `0`, and `led_alarm` starts **blinking** (the repeating pulses).
> - `sw = b` (the correct code) is then submitted, but `led_unlocked` **stays `0`** and the alarm keeps blinking, so the lockout holds.
> - The final `btn_rst` pulse stops the alarm, clears `led_attempts` to `0`, and sets `led_locked` back to `1`.

> **Note on timing:** the button presses in the testbench last only tens of nanoseconds, so the debounce count is shortened for simulation. On the board, the full debounce time applies.

---

## How to Run on Hardware
1. Open the project in **Xilinx Vivado** and ensure `digital_lock_top` is set as the **Top Module** under *Design Sources*.
2. Add `constraint.xdc` under *Constraints (`constrs_1`)* and set it as the **Target Constraint File**.
3. Run **Generate Bitstream** (Synthesis → Implementation → Write Bitstream).
4. Open **Hardware Manager** → **Open Target** → **Auto Connect** → **Program Device** with the generated `.bit` file.
5. Flip `SW3, SW1, SW0` UP and `SW2` DOWN (`1011`), then press the **Center Button (`M14`)** to unlock (`LED 1` turns ON).
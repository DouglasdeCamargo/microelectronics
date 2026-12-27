# Extra lab — Programmable signal generator and frequency meter

Two instruments in one FPGA. A signal generator produces a 50 % duty-cycle square wave at
1, 2, … 9 kHz, stepping to the next frequency on each button press. A frequency meter
counts that signal and shows the result, 0000 to 9999 Hz, on the four seven-segment
displays. They are built and verified separately, then wired together as components in a
top level.

```mermaid
flowchart LR
  B["freq (BTN0)"] --> G["gerador_sinal"]
  G -- sig_out --> M["medidor_freq (JANELA)"]
  M -- "milhar centena dezena unidade" --> X["mux_display (DIV_REF)"]
  X -- bcd --> D["decod_ssd"]
  D --> S["seg(6..0)"]
  X --> A["an(3..0)"]
```

| Folder | Assignment part | Top entity | What it does |
| --- | --- | --- | --- |
| [signal_generator](signal_generator) | Project 1 | `gerador_sinal` | Square wave at 1–9 kHz, selected by a debounced push button |
| [frequency_meter](frequency_meter) | Project 2 | `medidor_freq` | Counts rising edges in a 1 s window and outputs four BCD digits |
| [full_system](full_system) | Project 3 | `sistema` | Generator → meter → display multiplexer → seven-segment decoder |

Each folder is a self-contained ISE project, so the shared blocks (`divisor`,
`detector_borda`) appear in more than one of them. They are identical to the copies in
[`common/`](../../common).

## Design notes

**Choosing the dividers.** The wave toggles every `meio` clock cycles, so its period is
N = 2 · `meio` cycles. N must therefore be **even**: an odd divider cannot split the period
into equal high and low halves, and the 50 % duty cycle would be lost. Each N is
50 MHz / f rounded to the nearest even integer, which keeps every frequency inside the
±1 Hz tolerance from the assignment:

| f (Hz) | N | meio | Actual frequency (Hz) | Error (Hz) |
| --- | --- | --- | --- | --- |
| 1000 | 50000 | 25000 | 1000.00 | 0 |
| 2000 | 25000 | 12500 | 2000.00 | 0 |
| 3000 | 16666 | 8333 | 3000.12 | +0.12 |
| 4000 | 12500 | 6250 | 4000.00 | 0 |
| 5000 | 10000 | 5000 | 5000.00 | 0 |
| 6000 | 8334 | 4167 | 5999.52 | −0.48 |
| 7000 | 7142 | 3571 | 7000.84 | +0.84 |
| 8000 | 6250 | 3125 | 8000.00 | 0 |
| 9000 | 5556 | 2778 | 8999.28 | −0.72 |

The comparison is `cont >= meio-1` rather than `=`: when the user switches to a higher
frequency, the counter may already be past the new limit, and the `>=` makes it wrap at
once instead of running all the way around.

**Simulation mode.** A `SIMULACAO` generic swaps the table for the dividers 2, 4 and 6
requested by the assignment, so each frequency step is visible within a few clock cycles.
The generator's own project defaults to simulation; the full system defaults to the real
table.

**Measuring by time window.** The meter counts rising edges of `sig_in` for exactly one
second (`JANELA = 50 000 000` cycles): the count is the frequency in hertz. Counting happens
directly in four BCD digits, so no binary-to-decimal conversion is needed for the displays.
At the end of each window the count is copied to output registers, which hold a steady
reading while the next window is counted.

## Verification

| Testbench | What it checks |
| --- | --- |
| `gerador_sinal_simu` | Each press moves `sig_out` to the next divider — periods of 2, 4 and 6 cycles (40, 80, 120 ns) — and the third press wraps back to the first |
| `medidor_freq_simu` | The testbench generates 50 MHz/2, /4 and /6 itself. With `JANELA = 120`, a multiple of 2, 4 and 6, every window holds a whole number of periods and the readings must be exactly 0060, 0030 and 0020 |
| `sistema_simu` | The complete system in simulation mode: button presses change the frequency and the reading follows from the next window (0060 → 0030 → 0020 → 0060) |

## Board mapping (Nexys 2) — full system

| Signal | Pin |
| --- | --- |
| clk | 50 MHz oscillator (B8), constrained to a 20 ns period |
| rst | SW0 |
| freq | BTN0 (next frequency) |
| seg(6..0) | CA..CG (segments, active low) |
| an(3..0) | AN3..AN0 (anodes, active low; an(0) is the rightmost digit) |

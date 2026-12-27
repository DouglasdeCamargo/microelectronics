# Lab 5 — Coffee vending machine (FSM)

A coffee vending machine controlled by a finite state machine. The customer picks a drink
with `sel`, inserts R$ 1 and R$ 2 notes on two push buttons, and the machine lights
`pronto` when the drink is paid for and `troco` when R$ 1 of change is due. First design
of the course built around an explicit FSM, and the first one to debounce real buttons.

```mermaid
flowchart LR
  CLK["clk / rst"] --> DIV["divisor (DIV_DEB)"]
  DIV -- tique --> D1["detector_borda"]
  DIV -- tique --> D2["detector_borda"]
  B1["nota1 (BTN0)"] --> D1
  B2["nota2 (BTN1)"] --> D2
  D1 -- p_nota1 --> F["fsm_cafe (DIV_ENTREGA)"]
  D2 -- p_nota2 --> F
  S["sel (SW1)"] --> F
  F --> O["pronto (LD0) / troco (LD1)"]
```

| File | Role |
| --- | --- |
| [maquina_cafe.vhd](maquina_cafe.vhd) | Structural top level: one prescaler, two edge detectors and the FSM |
| [fsm_cafe.vhd](fsm_cafe.vhd) | The state machine: tracks the amount inserted and drives the outputs |
| [divisor.vhd](divisor.vhd) | Prescaler: one-cycle `tique` every `DIV` clock cycles |
| [detector_borda.vhd](detector_borda.vhd) | Button debounce: samples on `tique`, one-cycle pulse per press |
| [fsm_cafe_simu.vhd](fsm_cafe_simu.vhd) | Testbench for the FSM alone, with ideal one-cycle note pulses |
| [maquina_cafe_simu.vhd](maquina_cafe_simu.vhd) | Testbench for the full machine, with long button presses |
| [pins.ucf](pins.ucf) | Pin assignments and the 20 ns clock period constraint |

## Design notes

**Prices and states.** Filter coffee (`sel = '0'`) costs R$ 3 and cappuccino
(`sel = '1'`) costs R$ 5. Each state stores the amount inserted so far, so the machine
needs one state per reachable value plus two delivery states:

| State | Meaning | pronto | troco |
| --- | --- | --- | --- |
| ESPERA | R$ 0 — waiting for the first note | 0 | 0 |
| E1 … E4 | R$ 1 … R$ 4 inserted (E3 and E4 are only reachable for cappuccino) | 0 | 0 |
| ENTREGA | Exact amount paid, drink delivered | 1 | 0 |
| ENTREGA_TROCO | R$ 1 over the price, drink delivered with change | 1 | 1 |

Seven states with sequential binary encoding take ⌈log₂ 7⌉ = **3 flip-flops**. The
largest overpayment possible is R$ 1 (2 + 2 for coffee, 4 + 2 for cappuccino), so a single
change output is enough.

**Moore outputs.** `pronto` and `troco` depend only on the current state, so they never
glitch with the inputs and stay stable for the whole delivery. The delivery states hold
for `DIV_ENTREGA` cycles (2 s on the board) so the LEDs are visible, then the machine
returns to ESPERA on its own.

**Debouncing.** A press on the Nexys 2 buttons lasts around 100 ms — five million clock
cycles — and bounces at both edges. Fed straight into the FSM, one press would insert
many notes. `detector_borda` samples the button only on the `tique` from `divisor`
(every 10 ms) and emits a single-cycle pulse on the sampled rising edge. The detector has
no counter of its own, so both buttons share one prescaler.

**Operating assumption.** As in the assignment, the customer selects the drink before the
first note and keeps `sel` steady during the transaction; `rst` returns to ESPERA
asynchronously at any point.

## Verification

| Testbench | What it checks |
| --- | --- |
| `fsm_cafe_simu` | Six transactions with one-cycle note pulses: coffee with 1+1+1 (exact) and 2+2 (change); cappuccino with 2+2+1 (exact), 1+1+2+2 (change) and 1+2+2 (through E3); reset in the middle of a transaction discarding the R$ 2 already inserted |
| `maquina_cafe_simu` | The assembled machine with long, realistic button presses: each press, however long, counts as exactly one note |

Both testbenches shorten the generics (`DIV_DEB = 4`, `DIV_ENTREGA = 4`) so a whole
transaction fits in a few hundred nanoseconds of simulated time.

## Board mapping (Nexys 2)

| Signal | Pin |
| --- | --- |
| clk | 50 MHz oscillator (B8), constrained to a 20 ns period |
| rst, sel | SW0, SW1 |
| nota1, nota2 | BTN0, BTN1 |
| pronto, troco | LD0, LD1 |

`divisor` and `detector_borda` were reused unchanged in the later designs; the shared
copies live in [`common/`](../../common).

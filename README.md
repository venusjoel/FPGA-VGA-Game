# FPGA VGA Arcade Game

A Pokémon-inspired arcade game implemented directly in SystemVerilog and Quartus block diagrams for the Terasic DE10-Standard FPGA board. The design produces 640×480 VGA video, reads a PS/2 keyboard, performs movement and collision logic in hardware, and drives the board's audio codec.

[View the presentation (PDF)](docs/FPGA-VGA-Game-Presentation.pdf) · [Download the original presentation (PPTX)](docs/FPGA-VGA-Game-Presentation.pptx)

## What the project implements

- 640×480 VGA timing and an RGB332 graphics pipeline
- A full-screen background stored in on-chip block RAM
- Hardware sprite drawing, layer priority, movement, gravity, and boundary handling
- A 16-angle aiming arrow and Poké Ball throw behavior
- Target selection, collision detection, score/life graphics, and seven-segment output
- PS/2 keyboard input
- Melody control, sine-wave lookup, tone generation, and DE10-Standard audio-codec output

```mermaid
flowchart LR
    K[PS/2 keyboard] --> C[Input decode and game-control FSM]
    C --> G[Movement, aiming, targets, and collision]
    B[Background ROM and sprite bitmaps] --> M[Layer-priority compositor]
    G --> M
    M --> V[VGA timing and RGB output]
    C --> A[Melody FSM and waveform synthesis]
    A --> W[WM8731 audio codec]
```

## Hardware and controls

The project targets a **Terasic DE10-Standard** with an Intel Cyclone V `5CSXFC6D6F31C6`. It is not compatible with the DE10-Lite/MAX 10 bitstream format.

Required hardware:

- DE10-Standard board
- VGA monitor and cable
- PS/2 keyboard
- Audio output is optional

Controls in this revision:

| Input | Function |
| --- | --- |
| Numpad `8` | Change vertical direction |
| `Enter` | Toggle horizontal direction and lock/unlock the aiming arrow |
| `KEY0` | Active-low reset |

## Build and program

The project was developed with Quartus Prime Lite 17.0.

1. Open `Lab1Demo.qpf` in Quartus, or compile from the repository root:

   ```powershell
   quartus_sh --flow compile Lab1Demo
   ```

2. Confirm that JTAG reports a DE10-Standard/Cyclone V:

   ```powershell
   jtagconfig
   ```

3. Program the generated image:

   ```powershell
   quartus_pgm -m jtag -o "p;output_files/Lab1Demo.sof"
   ```

Do not program this image onto a DE10-Lite; it uses a different FPGA family and pinout.

## Build results

The clean repository was rebuilt from scratch with Quartus Prime Lite 17.0 on July 23, 2026. Full compilation, fitting, assembly, and TimeQuest analysis completed successfully with **0 errors**.

| Resource | Usage |
| --- | ---: |
| ALMs | 1,696 / 41,910 |
| Registers | 656 |
| Block-memory bits | 2,457,600 / 5,662,720 |
| RAM blocks | 300 / 553 |
| DSP blocks | 6 |
| PLLs | 1 |

TimeQuest reports positive slack on the paths it analyzes, but also reports that the design is not fully constrained for setup and hold requirements. The repository therefore describes the design as buildable and hardware-demonstrated, not fully timing-closed.

## Repository layout

- `RTL/VGA/` — video timing, drawing, movement, collision, and game control
- `RTL/KEYBOARDX/` — PS/2 input and keypad decoding
- `RTL/AUDIO/` — melody, waveform, and codec control
- `constraints/` and `Lab1Demo.qsf` — board pin and Quartus assignments
- `CLK_31P5*` — generated 31.5 MHz VGA-clock PLL files
- `docs/` — privacy-checked project presentation

Generated Quartus databases, reports, stale bitstreams, conversion experiments, and unrelated coursework are intentionally excluded.

## Attribution and rights

This was an academic team project built on Technion course framework files and Terasic reference code. Copyright notices in those files have been preserved. The game also contains Pokémon-inspired imagery used for a non-commercial educational demonstration. Pokémon and related marks and artwork belong to their respective owners; this project is not affiliated with or endorsed by Nintendo, Game Freak, or The Pokémon Company.

See [NOTICE.md](NOTICE.md) before reusing any source or media. No blanket open-source license is granted by this repository.

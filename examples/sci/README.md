# examples/sci — a showcase run through the scientific generators

`showcase.cmd` renders one picture per phenomenon class, each from a command
that was run and looked at before it was listed (u645, CPU rig). Pass extra
flags through: `examples\sci\showcase.cmd --res 1200x1200`.

What it covers, and why each command is the one chosen:

- **ODE attractors** — lorenz (atmospheric convection), rikitake (the
  two-disc dynamo, a published model of the Earth's magnetic-field
  reversals: the orbit flipping between the two lobes IS the reversal),
  thomas and halvorsen (cyclically symmetric systems — a fair test that the
  integrator favours no axis), aizawa with `--gen-3d` (genuinely 3D: the
  torus-with-a-spike). All eight named systems: `--name lorenz | rossler |
  henon | chua | halvorsen | thomas | aizawa | rikitake`; any other system
  via `--gen-formula "dx=...; dy=...; dz=..."`.
- **Basins** — a repeated root, where Newton's linear convergence shows as a
  visibly fatter, noisier basin (the method's own failure mode as a
  picture), and Chebyshev T6 under Halley, whose roots are where
  approximation theory puts its nodes.
- **The Hurst sweep** — fBm at H 0.3 / 0.5 / 0.8: the same statistics at the
  three regimes the rough-interface literature distinguishes. Three images,
  one figure.
- **Quasicrystals** — 5, 7 and 12 plane waves: the crystallographically
  forbidden orders (fivefold is the Shechtman case). 4kfract's escape modes
  cannot reach these (a field, not an orbit — see
  docs/u644_cross_mode_showcase.md); this generator is the one that can.
- **Chladni (7,4) and the Markus "Jewel"** — plate modes and the forced
  logistic map, both named after the figures in the original papers.
- **Venation** — leaf and canopy domains of the Runions space-colonization
  model; `--ven-influence`/`--ven-kill`'s ratio decides open vs reticulate.
- **Pascal mod 3 / Vicsek** — the run log prints the measured fractal
  dimension next to its closed form, so every run is its own cross-check.

The preset bank behind the CGI's science menu (`sci_presets.lua`,
`SCI_GEN_PRESETS`) carries these and more; `luajit sci.lua --help generators`
documents every flag used here. Molecule and biopolymer examples live in
`examples/mol` (see its README).

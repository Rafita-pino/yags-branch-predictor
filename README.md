# Branch Prediction Study and a YAGS Predictor in SimpleScalar

![Course](https://img.shields.io/badge/Course-Computer%20Architecture-blue)
![Simulator](https://img.shields.io/badge/Simulator-SimpleScalar%203.0-orange)
![Language](https://img.shields.io/badge/Language-C-informational)
![Benchmarks](https://img.shields.io/badge/Benchmarks-SPEC%20CPU2000-green)
![University](https://img.shields.io/badge/URV-2024%2F25-lightgrey)

This project has two phases:
1. **Evaluation**: we compare static and dynamic branch predictors on an out-of-order superscalar core.
2. **Implementation**: we add a new **YAGS** (*Yet Another Global Scheme*) predictor to the **SimpleScalar 3.0** `sim-outorder` simulator.

> **Course:** *Arquitectura de Computadors* (Computer Architecture), Universitat Rovira i Virgili (URV), Tarragona. Academic year 2024/25.
>
> **Authors:** Rafael Pino Rodríguez and Daniel Córdoba Rodríguez (pair project).

---

## Table of contents
1. [Methodology](#methodology)
2. [Phase 1: predictor evaluation](#phase-1-predictor-evaluation)
3. [Phase 2: YAGS implementation](#phase-2-yags-implementation)
4. [Repository structure](#repository-structure)
5. [How to build and run](#how-to-build-and-run)
6. [License note](#license-note)

---

## Methodology
| Parameter | Value |
|---|---|
| Simulator | SimpleScalar 3.0, `sim-outorder` (out-of-order superscalar) |
| Benchmarks | SPEC CPU2000: `ammp`, `applu`, `eon`, `equake`, `vpr` (reference inputs) |
| Simulation window | 100 M instructions after a 100 M fast-forward |
| Memory latency | 300 cycles (first chunk) / 2 cycles (inter-chunk) |
| Metrics | Branch prediction accuracy and IPC |

Every simulation is automated with the Bash scripts in [`scripts/`](scripts/). They sweep the predictor type and the table sizes.

## Phase 1: predictor evaluation

### Average results (mean over the 5 benchmarks)

| Predictor | Configuration | Accuracy | IPC |
|---|---|---|---|
| Not-Taken (static) | — | 30.3 % | 0.712 |
| Taken (static) | — | 30.3 % | 0.719 |
| Perfect (oracle) | — | 100 % | 1.138 |
| Bimodal | 8 → 2048-entry PHT | 79.9 % → **91.2 %** | 0.926 → 1.049 |
| Gshare (GHR ⊕ PC) | 8 → 2048-entry PHT | 77.1 % → **97.0 %** | 0.907 → **1.098** |
| GAg / Gselect | 8 → 2048-entry PHT | 72.9 % → 82.5 % | 0.897 → 0.964 |
| PAg | BHT/PHT 4/4 → 64/1024 | 77.4 % → 93.5 % | 0.904 → 1.046 |

### Key observations
- **Static predictors** stay around 30 %, because they ignore branch history. *Taken* is slightly better than *Not-Taken*, since loop back-edges are mostly taken.
- **Bimodal** improves steadily with table size, because fewer branches alias onto the same 2-bit counter.
- **Gshare** gives the best accuracy and IPC with large tables. With small tables it is worse than Bimodal, because global history needs a minimum capacity to avoid destructive aliasing.
- **Gselect / GAg** indexes only by global history and suffers heavy aliasing, staying about 10 points below Gshare.
- **PAg** (per-branch histories) gets close to Gshare, but only once the BHT is large enough. Its storage cost is higher.
- **`ammp`** stays at an IPC of about 0.1 with every predictor: it is **memory-bound**, so the 300-cycle memory latency dominates.

Full charts are in [`results/charts.xlsx`](results/charts.xlsx) and the analysis is in [`docs/report_ca.pdf`](docs/report_ca.pdf).

## Phase 2: YAGS implementation

YAGS (Eden & Mudge, 1998) keeps a main choice table plus **two smaller tagged caches** of exceptions:
- one for branches that are usually *taken*;
- one for branches that are usually *not taken*.

The caches are indexed with global history, so the predictor captures correlation while reducing destructive aliasing.

In this project we **integrated YAGS as a new predictor class** across the whole SimpleScalar predictor framework: type definitions, table allocation, configuration, command-line options, statistics and the lookup/update hooks.

> **Implementation status:** the predictor allocates its own *taken* / *not-taken* direction tables and is fully selectable from the command line. Its prediction path currently reuses the two-level (global-history) indexing. The tag-matching logic of the exception caches is the natural next step.

### Changes to SimpleScalar

| File | Changes |
|---|---|
| [`bpred.h`](simplesim-mods/bpred.h) | New predictor class `BPredYAGS` in `enum bpred_class`, plus the separate *taken* and *not-taken* pattern tables (`l2table_taken` / `l2table_nottaken`) in the direction-predictor structure. |
| [`bpred.c`](simplesim-mods/bpred.c) | YAGS cases in `bpred_create` and `bpred_dir_create` (allocation of the main table and of the taken / not-taken tables), in `bpred_dir_config`, `bpred_config` and `bpred_reg_stats` (configuration output and statistics), and in `bpred_dir_lookup`, `bpred_lookup` and `bpred_update` (prediction and global-history update). |
| [`sim-outorder.c`](simplesim-mods/sim-outorder.c) | New option `-bpred yags` with `-bpred:yags <l1size> <l2size> <hist_size> <xor>`. The configuration is registered with `opt_reg_int_list`, validated in `sim_check_options`, and its defaults match `2lev`. |

### Usage
```bash
sim-outorder -bpred yags -bpred:yags 1 2048 11 0 <benchmark> <args>
#            l1size = 1 (one global history register)
#            l2size = main PHT size
#            hist_size = global history length (g)
#            xor = 0 (concatenation) / 1 (XOR indexing)
```

### Comparison with classic two-level schemes
Of the GAg, PAg, GAp and PAp schemes, **GAp** is the closest to YAGS:
- both use a **global history register**;
- both split predictions across separate tables to reduce aliasing (YAGS does it with tagged taken / not-taken caches).

PAp is the most different, because it uses only local structures and no global correlation.

## Repository structure
```
.
├── simplesim-mods/   # Only the SimpleScalar source files we modified
│   ├── bpred.c
│   ├── bpred.h
│   └── sim-outorder.c
├── scripts/          # Bash scripts that run every experiment
├── results/
│   └── charts.xlsx   # Accuracy and IPC charts
└── docs/
    └── report_ca.pdf # Full report (Catalan)
```

## How to build and run
1. Get a **SimpleScalar 3.0** source tree configured for your target (PISA or Alpha).
2. Copy the files from `simplesim-mods/` over the originals.
3. Build: `make config-alpha` (or `config-pisa`) and then `make`.
4. Run `sim-outorder` with `-bpred yags`, or use the scripts in `scripts/`. Update the hard-coded benchmark and result paths to match your system.

## License note
SimpleScalar is © 1994–2003 Todd M. Austin, Ph.D. and SimpleScalar, LLC. It is used here **for non-commercial, academic purposes only**, as its license allows. This repository contains only the files we modified, with their original copyright headers. Our modifications are shared for educational purposes.

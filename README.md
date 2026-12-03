# Data Cache Controller

Direct-mapped, write-back, write-allocate data cache controller in SystemVerilog.

- 64 lines, 1 word (32 bits) per line, 24-bit tag
- Address split: `tag[31:8]`, `idx[7:2]`, `offset[1:0]` (unused)
- 5-state FSM: `IDLE`, `PR` (probe), `CA` (cache allocate), `WB` (write back), `FL` (flush)
- Flush support: writes back every dirty line, then signals `flush_done`

## Repo structure

```
.
├── rtl/               # SystemVerilog design (datapath, FSM, top)
├── tb/                # Testbench
├── doc/               # PDF guide: how the D-cache controller is built
├── pictures/          # Diagrams used in this README
│   ├── dcache_block.png      # cache block level view
│   ├── dcache_datapath.png   # datapath
│   └── dcache_fsm.png        # controller FSM
├── Makefile
├── .gitignore
└── README.md
```

## Documentation

The full design write-up (how the cache controller is made) is in
[`doc/Data_Cache_Controller spec docoment.pdf`]

## Requirements

- Linux (tested on Ubuntu)
- Verilator (TODO: version)
- GTKWave (optional, for waveforms)
- GNU Make, Git

```bash
sudo apt install verilator gtkwave make
```

## How to run

```bash
make          # build and run the simulation   (TODO: match your default target)
make wave     # open waveform in GTKWave       (TODO: remove if no such target)
make clean    # remove build files
```

Top module: `dcache_ctrl.sv`
Testbench: `tb/tb_dcache_ctrl.sv`

## Block-level view

![D-cache block diagram](pictures/Dcache-BlockLevel.jpeg)

The cache sits between the CPU and main memory. The CPU side has
`cpu_req`, `cpu_we`, `cpu_flush`, `cpu_addr`, `cpu_wdata`, `cpu_rdata`,
`cpu_ready` and `cpu_flush_done`. The memory side has `mem_req`, `mem_we`,
`mem_ack`, `mem_addr`, `mem_wdata` and `mem_rdata`.

## Datapath

![Data cache datapath](pictures/Dcache-BlockDiagram.png)

| Block | Purpose |
|---|---|
| Address splitter | Splits `cpu_addr` into tag, index and offset |
| Index mux + decoder | Picks `idx` or `flush_idx`, decodes to `line_sel[63:0]` |
| Tag / data / valid / dirty arrays | 64-entry storage, each with a 64:1 read mux |
| Hit logic | `cache_hit = (tag == tag_rd) & valid_rd` |
| Memory address mux | Selects the fetch address or the write-back address |
| Flush logic | Priority encoder finds the next dirty line; `flush_done` when none remain |

## Controller FSM

![Cache controller FSM](pictures/fsm.jpeg)

| State | What it does |
|---|---|
| `IDLE` | Waits for `cpu_req` or `cpu_flush` |
| `PR` | Checks hit. Hit: reply and return to `IDLE`. Miss: `WB` if dirty, else `CA` |
| `CA` | Reads the line from memory, fills tag, data and valid, clears dirty |
| `WB` | Writes the dirty line back to memory |
| `FL` | Flush: goes to `WB` for each dirty line until `flush_done` |

## Tests

The self-checking testbench runs 13 tests, and all of them pass. They cover reset, read and write hits and misses (including write-allocate), dirty-victim write-back, conflict thrashing, memory wait states, back-to-back requests, flush with and without dirty lines, and reset mid-transaction.
Every result is checked against an expected-value array. A final random loop of a few hundred reads, writes and flushes with random memory latency runs against the same array.
Run it with `make`.

## Author

Zain Saeed, UET Lahore
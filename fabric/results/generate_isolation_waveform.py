import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

vcd_file = "fabric/results/tile_isolation_waveform.vcd"
out_file = "fabric/results/tile_isolation_waveform.png"

targets = {
    "Clock": "tile_isolation_tb.clk",
    "Reset": "tile_isolation_tb.rst",
    "Configuration Write Enable": "tile_isolation_tb.cfg_we",
    "Tile Address [1:0]": "tile_isolation_tb.cfg_tile",
    "Configuration Data [23:0]": "tile_isolation_tb.cfg_data",
    "Tile 10 Configuration Memory [23:0]":
        "tile_isolation_tb.dut.u_tile10.cfg_mem",
}

scopes = []
id_to_name = {}
selected_ids = {}
events = {}
time_ps = 0
end_time = 0

with open(vcd_file) as f:
    for line in f:
        line = line.strip()

        if line.startswith("$scope"):
            parts = line.split()
            scopes.append(parts[2])

        elif line.startswith("$upscope"):
            if scopes:
                scopes.pop()

        elif line.startswith("$var"):
            m = re.match(r"\$var\s+\S+\s+(\d+)\s+(\S+)\s+(.+?)\s+\$end", line)
            if m:
                width, ident, name = m.groups()
                full_name = ".".join(scopes + [name.split()[0]])
                id_to_name[ident] = (full_name, int(width))

                for label, target in targets.items():
                    if full_name == target:
                        selected_ids[ident] = label
                        events[label] = []

        elif line.startswith("#"):
            time_ps = int(line[1:])
            end_time = max(end_time, time_ps)

        elif line.startswith("$"):
            continue

        else:
            value = None
            ident = None

            if line.startswith(("b", "B")):
                parts = line.split()
                if len(parts) == 2:
                    value, ident = parts[0][1:].lower(), parts[1]
            elif line[0] in "01xXzZ":
                value, ident = line[0].lower(), line[1:]

            if ident in selected_ids and value is not None:
                events[selected_ids[ident]].append((time_ps, value))

if len(events) != len(targets):
    print("ERROR: Some requested signals were not found in VCD.")
    print("Found:", list(events.keys()))
    raise SystemExit(1)

fig, axes = plt.subplots(
    len(targets), 1, figsize=(15, 9), sharex=True
)
fig.suptitle(
    "Multi-Tile Fabric - Configuration Isolation Waveform",
    fontsize=15, fontweight="bold"
)

end_ns = end_time / 1000.0

for ax, (label, target) in zip(axes, targets.items()):
    ident = next(k for k, v in selected_ids.items() if v == label)
    width = id_to_name[ident][1]
    data = events[label]

    if not data:
        continue

    times = [t / 1000.0 for t, v in data]
    values = [v for t, v in data]

    if width == 1:
        y = []
        for v in values:
            if v == "1":
                y.append(0.85)
            elif v == "0":
                y.append(0.15)
            else:
                y.append(0.5)

        ax.step(times, y, where="post", linewidth=1.5)
        ax.set_yticks([0.15, 0.85])
        ax.set_yticklabels(["0", "1"])
        ax.set_ylim(-0.05, 1.05)

    else:
        ax.set_ylim(0, 1)
        ax.set_yticks([])
        for i, (t, v) in enumerate(zip(times, values)):
            next_t = times[i + 1] if i + 1 < len(times) else end_ns
            if next_t <= t:
                continue

            ax.hlines(0.5, t, next_t, linewidth=2)
            if all(c in "01" for c in v):
                display = f"0x{int(v, 2):0{(width + 3)//4}X}"
            else:
                display = v.upper()

            if next_t - t > 0.15:
                ax.text(
                    (t + next_t) / 2, 0.58, display,
                    ha="center", va="bottom", fontsize=8
                )

    ax.set_ylabel(label, fontsize=8, rotation=0, labelpad=95, va="center")
    ax.grid(True, axis="x", linestyle=":", alpha=0.6)
    ax.set_xlim(0, end_ns)

axes[-1].set_xlabel("Simulation Time (ns)")
fig.tight_layout(rect=[0.08, 0.02, 1, 0.95])
fig.savefig(out_file, dpi=180, bbox_inches="tight")
print("Waveform PNG generated:", out_file)
print("Simulation duration:", end_ns, "ns")
print("Signals plotted:", len(events))

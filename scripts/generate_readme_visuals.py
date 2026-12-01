from pathlib import Path
import re
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]

def parse_vcd(path, codes):
    data = {c: [] for c in codes}
    now = 0
    for raw in path.read_text(errors="replace").splitlines():
        s = raw.strip()
        if s.startswith("#"):
            now = int(s[1:])
            continue
        m = re.match(r"([01xXzZ])(.+)$", s)
        if m:
            value, code = m.group(1).lower(), m.group(2).strip()
        else:
            m = re.match(r"[bB]([01xXzZ]+)\s+(\S+)", s)
            if not m:
                continue
            value, code = m.group(1).lower(), m.group(2)
        if code in data:
            data[code].append((now, value))
    return data

def plot_vcd(source, destination, title, signals, end_time):
    events = parse_vcd(ROOT/source, [s[0] for s in signals])
    fig, ax = plt.subplots(figsize=(15, max(4, len(signals)*0.72)))
    for i, (code, label, kind) in enumerate(signals):
        y = len(signals)-i-1
        changes = [(0, "x")] + events[code]
        compact = []
        for t, v in changes:
            if compact and compact[-1][0] == t:
                compact[-1] = (t, v)
            elif not compact or compact[-1][1] != v:
                compact.append((t, v))
        if kind == "bus":
            for j, (t, v) in enumerate(compact):
                right = compact[j+1][0] if j+1 < len(compact) else end_time
                if t >= end_time:
                    continue
                right = min(right, end_time)
                ax.plot([t, right], [y+.3, y+.3], linewidth=2)
                if right-t > end_time*.025 and not any(c in v for c in "xz"):
                    ax.text((t+right)/2, y+.42, f"0x{int(v,2):X}",
                            ha="center", fontsize=8,
                            bbox=dict(boxstyle="round", fc="white", ec="0.7"))
        else:
            xs, ys = [], []
            for t, v in compact:
                if t <= end_time:
                    xs.append(t)
                    ys.append(y + (0.5 if v == "1" else 0 if v == "0" else .25))
            if not xs:
                xs, ys = [0], [y+.25]
            xs.append(end_time)
            ys.append(ys[-1])
            ax.step(xs, ys, where="post", linewidth=1.6)
        ax.text(-end_time*.012, y+.25, label, ha="right", va="center", fontsize=9)
    ax.set_xlim(0, end_time)
    ax.set_ylim(-.2, len(signals))
    ax.set_yticks([])
    ax.set_xlabel("Time (ps)")
    ax.set_title(title, weight="bold")
    ax.grid(axis="x", linestyle=":", alpha=.5)
    for side in ("left", "right", "top"):
        ax.spines[side].set_visible(False)
    fig.tight_layout()
    out = ROOT/destination
    fig.savefig(out, dpi=180, bbox_inches="tight")
    plt.close(fig)
    print("Created:", out.relative_to(ROOT), out.stat().st_size, "bytes")

def bar_chart(destination, title, ylabel, labels, values, unit, note):
    fig, ax = plt.subplots(figsize=(10, 5))
    bars = ax.bar(labels, values)
    ax.set_title(title, weight="bold")
    ax.set_ylabel(ylabel)
    ax.grid(axis="y", linestyle=":", alpha=.5)
    ax.set_axisbelow(True)
    for b, v in zip(bars, values):
        ax.text(b.get_x()+b.get_width()/2, v, f"{v:.2f} {unit}",
                ha="center", va="bottom", fontsize=9)
    fig.text(.5, .015, note, ha="center", fontsize=8, wrap=True)
    fig.tight_layout(rect=(0, .07, 1, 1))
    out = ROOT/destination
    fig.savefig(out, dpi=180, bbox_inches="tight")
    plt.close(fig)
    print("Created:", out.relative_to(ROOT), out.stat().st_size, "bytes")

plot_vcd(
    "fabric/physical_design/results/lut4_waveform.vcd",
    "docs/member5/images/lut4_functional_waveform.png",
    "LUT4 Functional Verification Waveform",
    [("$","Input in[3:0]","bus"),('"',"Configuration cfg[15:0]","bus"),
     ("#","Expected output","digital"),("!","DUT output","digital")],
    640000)

plot_vcd(
    "fabric/physical_design/results/lut4_tile_waveform.vcd",
    "docs/member5/images/lut4_tile_waveform.png",
    "LUT4 Tile Configuration and Functional Waveform",
    [("$","Clock","digital"),("'","Reset","digital"),("#","Config write enable","digital"),
     ('"',"Configuration data[15:0]","bus"),("&","LUT input[3:0]","bus"),
     ("!","LUT output","digital")],
    700000)

plot_vcd(
    "docs/member5/integration/efpga_chiplet_top.vcd",
    "docs/member5/images/soc_fabric_integration_waveform.png",
    "SoC-to-eFPGA Fabric Integration Waveform",
    [("%","Clock","digital"),("'","Resetn","digital"),("/","Config start","digital"),
     (".","Config valid","digital"),("+","Fabric config write","digital"),
     (",","Target tile[1:0]","bus"),("-","Fabric config data[23:0]","bus"),
     ("=","Per-tile write enables","bus"),("]","Tile 10 config memory","bus"),
     ("$","Config done","digital"),("#","Config error","digital"),("!","CPU trap","digital")],
    306000)

bar_chart(
    "fabric/physical_design/images/sky130_mapped_area.png",
    "SKY130 HDLL Mapped Area", "Mapped cell area (µm²)",
    ["Standalone LUT4","LUT4 Tile hierarchy"],
    [152.6464,834.5504], "µm²",
    "Unconstrained mapped-area totals; tile hierarchy includes LUT and configuration logic.")

bar_chart(
    "fabric/physical_design/images/abc_estimated_timing.png",
    "ABC Estimated Combinational Path Delay", "Estimated delay (ps)",
    ["Standalone LUT4 data","Tile LUT data","Tile config/control"],
    [899.28,869.87,642.32], "ps",
    "Pre-layout ABC estimates. Config/control path ends at an internal mux, not full register-to-register STA.")

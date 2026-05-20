#!/bin/sh
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
project_dir=$(CDPATH= cd "$script_dir/.." && pwd)
bio_apps_dir=$(CDPATH= cd "$project_dir/../.." && pwd)

for target_dir in \
    "$bio_apps_dir/tools/samtools/target" \
    "$bio_apps_dir/tools/mosdepth/target" \
    "$bio_apps_dir/tools/multiqc/target"
do
    if [ -d "$target_dir" ]; then
        PATH="$target_dir:$PATH"
    fi
done
export PATH

if ! command -v taf >/dev/null 2>&1; then
    echo "smoke: taf command not found in PATH." >&2
    exit 127
fi

if ! command -v taffish >/dev/null 2>&1; then
    echo "smoke: taffish command not found in PATH." >&2
    exit 127
fi

for dep in \
    taf-samtools-v1.23.1-r1 \
    taf-mosdepth-v0.3.14-r1 \
    taf-multiqc-v1.35-r2
do
    if ! command -v "$dep" >/dev/null 2>&1; then
        echo "smoke: dependency wrapper not found in PATH: $dep" >&2
        exit 127
    fi
done

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND

tmpdir=$(mktemp -d "$project_dir/.taf-smoke.XXXXXX")
cleanup() {
    cd "$project_dir" 2>/dev/null || :
    rm -rf "$tmpdir"
}
trap cleanup EXIT INT TERM HUP

fixture_dir="$tmpdir/fixture"
run_dir="$tmpdir/run"
mkdir -p "$fixture_dir" "$run_dir"

cp "$project_dir/testdata/tiny.sam" "$fixture_dir/tiny.sam"
cp "$project_dir/testdata/targets.bed" "$fixture_dir/targets.bed"

echo "[SMOKE] prepare tiny sorted BAM"
taf-samtools-v1.23.1-r1 samtools view -bS "$fixture_dir/tiny.sam" -o "$fixture_dir/tiny.unsorted.bam"
taf-samtools-v1.23.1-r1 samtools sort "$fixture_dir/tiny.unsorted.bam" -o "$fixture_dir/tiny.sorted.bam"
taf-samtools-v1.23.1-r1 samtools index "$fixture_dir/tiny.sorted.bam"
cat > "$fixture_dir/samples.tsv" <<EOF
sample_id	bam	index
tiny	tiny.sorted.bam	tiny.sorted.bam.bai
EOF

cd "$project_dir"

echo "[SMOKE] taf check"
taf check

echo "[SMOKE] taf build"
taf build

flow_cmd="$project_dir/target/taf-bam-qc-flow-v0.1.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "smoke: built flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

echo "[SMOKE] help and version"
"$flow_cmd" --help >/dev/null
"$flow_cmd" --version >/dev/null

echo "[SMOKE] dependency versions"
taf-samtools-v1.23.1-r1 samtools --version 2>&1 | grep -F 'samtools 1.23.1' >/dev/null
taf-mosdepth-v0.3.14-r1 mosdepth --version 2>&1 | grep -Fx 'mosdepth 0.3.14' >/dev/null
taf-multiqc-v1.35-r2 multiqc --version 2>&1 | grep -F '1.35' >/dev/null

echo "[SMOKE] bam-qc-flow --samples --regions-bed"
(
    cd "$run_dir"
    "$flow_cmd" \
        --samples "$fixture_dir/samples.tsv" \
        --regions-bed "$fixture_dir/targets.bed" \
        --outdir smoke-out \
        --threads 1
)
cd "$project_dir"

out="$run_dir/smoke-out"

echo "[SMOKE] output checks"
test -s "$out/00_inputs/samples.normalized.tsv"
test -s "$out/00_inputs/input_files.tsv"
test -s "$out/01_logs/flow.log"
test -s "$out/03_results/samtools/quickcheck/tiny.quickcheck.txt"
test -s "$out/03_results/samtools/flagstat/tiny.flagstat.txt"
test -s "$out/03_results/samtools/stats/tiny.stats.txt"
test -s "$out/03_results/samtools/idxstats/tiny.idxstats.tsv"
test -s "$out/03_results/samtools/coverage/tiny.coverage.tsv"
test -s "$out/03_results/mosdepth/genome/tiny.genome.mosdepth.summary.txt"
test -s "$out/03_results/mosdepth/genome/tiny.genome.mosdepth.global.dist.txt"
test -s "$out/03_results/mosdepth/regions/tiny.regions.mosdepth.summary.txt"
test -s "$out/03_results/mosdepth/regions/tiny.regions.regions.bed.gz"
test -s "$out/03_results/mosdepth/regions/tiny.regions.thresholds.bed.gz"
test -s "$out/04_reports/multiqc_report.html"
test -s "$out/04_reports/multiqc_data/multiqc_data.json"
test -s "$out/04_reports/flow_summary.tsv"
test -s "$out/04_reports/versions.tsv"
test -s "$out/04_reports/commands.sh"
test -s "$out/04_reports/methods.txt"
test -s "$out/run.manifest.json"

grep -F 'taf-samtools-v1.23.1-r1' "$out/04_reports/commands.sh" >/dev/null
grep -F 'taf-mosdepth-v0.3.14-r1' "$out/04_reports/commands.sh" >/dev/null
grep -F 'taf-multiqc-v1.35-r2' "$out/04_reports/commands.sh" >/dev/null
grep -F 'taf-mosdepth	0.3.14-r1' "$out/04_reports/versions.tsv" >/dev/null
grep -F '"name": "bam-qc-flow"' "$out/run.manifest.json" >/dev/null
grep -F '"regions_bed": "' "$out/run.manifest.json" >/dev/null
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$out/run.manifest.json" >/dev/null
fi

stray=$(find "$run_dir" -mindepth 1 -maxdepth 1 ! -name smoke-out -print)
if [ -n "$stray" ]; then
    echo "smoke: flow wrote unexpected files outside outdir:" >&2
    printf '%s\n' "$stray" >&2
    exit 1
fi

echo "[SMOKE] ok"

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

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND

cd "$project_dir"
taf check
taf build

flow_cmd="$project_dir/target/taf-bam-qc-flow-v0.2.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "test-real-run: built flow command is missing: $flow_cmd" >&2
    exit 1
fi

outdir="$project_dir/tests/test-real-run-out"
fixture_dir="$project_dir/tests/test-real-run-fixture"

rm -rf "$outdir" "$fixture_dir"
mkdir -p "$fixture_dir"

cp "$project_dir/testdata/tiny.sam" "$fixture_dir/tiny.sam"
cp "$project_dir/testdata/targets.bed" "$fixture_dir/targets.bed"

taf-samtools-v1.23.1-r1 samtools view -bS "$fixture_dir/tiny.sam" -o "$fixture_dir/tiny.unsorted.bam"
taf-samtools-v1.23.1-r1 samtools sort "$fixture_dir/tiny.unsorted.bam" -o "$fixture_dir/tiny.sorted.bam"
taf-samtools-v1.23.1-r1 samtools index "$fixture_dir/tiny.sorted.bam"

cat > "$fixture_dir/samples.tsv" <<EOF
sample_id	bam	index
tiny	tiny.sorted.bam	tiny.sorted.bam.bai
EOF

"$flow_cmd" \
    --samples "$fixture_dir/samples.tsv" \
    --regions-bed "$fixture_dir/targets.bed" \
    @mosdepth-genome-step: --fast-mode @: \
    @multiqc-step: --title BAM_QC_example @: \
    --outdir "$outdir" \
    --threads 1

rm -rf "$fixture_dir"

printf 'Report: %s\n' "$outdir/04_reports/bam_qc_report.html"

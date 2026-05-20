# bam-qc-flow

`taf-bam-qc-flow` is a foundation TAFFISH flow for quality-control assessment
of already aligned, coordinate-sorted, indexed BAM files. It runs Samtools
integrity and alignment statistics, mosdepth coverage summaries, and MultiQC
aggregation without modifying the input BAMs.

Package identity:

- name: `bam-qc-flow`
- command: `taf-bam-qc-flow`
- kind: `flow`
- version: `0.1.0-r1`
- license: Apache-2.0

## Scope

r1 supports:

- coordinate-sorted BAM inputs
- single-sample `--bam` mode
- multi-sample `samples.tsv`
- index existence checks with `.bai` / `.csi` inference
- `samtools quickcheck`
- `samtools flagstat`
- `samtools stats`
- `samtools idxstats`
- `samtools coverage`
- mosdepth genome-level summary with `-n`
- optional `--regions-bed` target / panel / exome coverage summaries
- MultiQC report generation
- fixed output tree under `<outdir>/`
- provenance files: `commands.sh`, `versions.tsv`, `methods.txt`,
  `flow_summary.tsv`, and `run.manifest.json`

r1 does not sort BAMs, create indexes, process CRAM, mark duplicates, run BQSR,
call variants, run Picard insert-size or alignment metrics, manage complex
capture-kit intervals, or emit per-base depth by default.

## Dependencies

The flow depends only on version-pinned TAFFISH tool apps for biological work:

| Dependency | Version | Role |
| --- | --- | --- |
| `taf-samtools` | `1.23.1-r1` | BAM integrity and alignment statistics |
| `taf-mosdepth` | `0.3.14-r1` | genome and optional region coverage summary |
| `taf-multiqc` | `1.35-r2` | final report aggregation |

The script also uses ordinary shell utilities (`sh`, `awk`, `sed`, `date`,
`dirname`, `mkdir`, `ln`, and `chmod`) for validation, tabular bookkeeping,
symlink setup, and provenance. It does not call host-installed `samtools`,
`mosdepth`, or `multiqc`.

`taf-mosdepth 0.3.14-r1` is a native `linux/amd64` container app. Its own
wrapper requests `--platform linux/amd64` for Docker and Podman, so this flow
does not add another platform flag. On arm64 hosts this means amd64 emulation,
not native arm64 mosdepth execution.

## Usage

Single sample:

```sh
taf-bam-qc-flow \
  --bam sample.sorted.bam \
  --sample sample1 \
  --outdir bam-qc-out \
  --threads 4
```

Multi-sample:

```sh
taf-bam-qc-flow \
  --samples samples.tsv \
  --outdir bam-qc-out \
  --threads 8
```

With target regions:

```sh
taf-bam-qc-flow \
  --samples samples.tsv \
  --regions-bed targets.bed \
  --outdir bam-qc-out \
  --threads 8
```

## Sample Table

`samples.tsv` must be tab-delimited with exactly this header:

```text
sample_id	bam	index
S1	data/S1.sorted.bam	data/S1.sorted.bam.bai
S2	data/S2.sorted.bam	
```

Rules:

- `sample_id` is required and must be unique.
- `sample_id` may contain only letters, digits, `.`, `_`, and `-`.
- `bam` is required.
- `index` may be empty. Empty index cells are inferred from adjacent
  `BAM.bai`, `BAM-without-.bam.bai`, `BAM.csi`, or `BAM-without-.bam.csi`.
- Relative BAM and index paths are resolved relative to the directory
  containing `samples.tsv`.
- BAM and index files must already exist and be readable.

For one-off single-sample mode, use `--bam`, optional `--index`, and `--sample`
instead of `--samples`. Relative paths in single-sample mode and
`--regions-bed` are resolved from the current working directory.

## Parameters

Required input/output:

- `--samples PATH`: multi-sample TSV.
- `--bam PATH`: single-sample BAM.
- `--index PATH`: optional single-sample BAM index.
- `--sample NAME`: sample name for `--bam` mode.
- `--outdir PATH`: output directory; r1 refuses to run if it already exists.

Common controls:

- `--threads N`: threads passed to Samtools subcommands that support `-@`;
  default `1`.
- `--regions-bed PATH`: optional BED file for mosdepth region and threshold
  summaries.
- `--keep-intermediate`: keep internal helper JSON under `02_intermediate/`.

## Outputs

All flow-created outputs are written under `<outdir>/`:

```text
<outdir>/
  00_inputs/
    samples.normalized.tsv
    input_files.tsv
  01_logs/
    flow.log
    steps/
  02_intermediate/
    bam_links/
  03_results/
    samtools/
      quickcheck/
      flagstat/
      stats/
      idxstats/
      coverage/
    mosdepth/
      genome/
      regions/
  04_reports/
    multiqc_report.html
    multiqc_data/
    flow_summary.tsv
    versions.tsv
    commands.sh
    methods.txt
  run.manifest.json
```

Key files:

- `04_reports/multiqc_report.html`: the main report to open first.
- `04_reports/flow_summary.tsv`: per-sample paths to primary outputs.
- `03_results/samtools/*/`: Samtools text/TSV metrics for each sample.
- `03_results/mosdepth/genome/`: mosdepth genome summaries and distributions.
- `03_results/mosdepth/regions/`: region and threshold outputs when
  `--regions-bed` is supplied.
- `04_reports/commands.sh`: exact commands executed by the flow.
- `04_reports/versions.tsv`: flow and dependency version pins.
- `run.manifest.json`: machine-readable parameters, dependencies, samples, and
  key output paths.

`02_intermediate/bam_links/` contains symlinks to the declared BAM and index
files. This keeps inputs untouched while allowing tools that expect adjacent
BAM indexes to use a samples-table index path reliably.

## Data Flow

1. Validate command-line inputs and normalize the sample table.
2. Resolve or infer BAM indexes and create `<outdir>/02_intermediate/bam_links/`.
3. Run `taf-samtools-v1.23.1-r1 samtools quickcheck`.
4. Run Samtools `flagstat`, `stats`, `idxstats`, and `coverage`.
5. Run `taf-mosdepth-v0.3.14-r1 mosdepth -n` for genome summaries.
6. If `--regions-bed` is set, run mosdepth with `--by` and thresholds
   `1,10,20,30`.
7. Run `taf-multiqc-v1.35-r2 multiqc` on `03_results/`.
8. Write reports and provenance files.

## Resource Notes

Small test: 2 CPU, 4 GB RAM, and less than 1 GB extra disk.

Typical run: 4-8 CPU, 8-16 GB RAM. WGS-sized BAMs are usually limited by BAM
read time and storage I/O rather than CPU alone.

Disk output is usually far smaller than the BAM itself because r1 uses
`mosdepth -n` and does not emit per-base depth by default. Region mode adds
compressed region and threshold outputs whose size scales with the BED file and
sample count.

## Troubleshooting

If the flow stops early, check `01_logs/flow.log` first and then the matching
file under `01_logs/steps/`. Step names include `quickcheck.<sample_id>`,
`flagstat.<sample_id>`, `mosdepth_genome.<sample_id>`, and `multiqc`.

If a dependency wrapper such as `taf-samtools-v1.23.1-r1` is missing, install or
expose the dependency app before running the flow. If `<outdir>` already exists,
choose a new output directory; r1 does not implement `--resume` or `--force`.

If mosdepth fails with an index-related message, confirm that the BAM and the
declared index match. The flow can link an index from another path, but it does
not create or repair BAM indexes.

## Smoke Test

`tests/smoke.sh` builds the flow, creates a tiny sorted and indexed BAM from
`testdata/tiny.sam` using `taf-samtools`, then runs the flow with a tiny BED
target. It checks help, dependency versions, Samtools outputs, mosdepth genome
and region outputs, MultiQC output, provenance files, JSON manifest validity,
and current directory cleanliness. It is a packaging and integration smoke
test, not a full scientific validation of BAM quality metrics. The smoke
respects an existing `TAFFISH_CONTAINER_BACKEND` and otherwise defaults to
Podman.

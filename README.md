# bam-qc-flow

`taf-bam-qc-flow` is a foundation TAFFISH flow for quality-control assessment
of already aligned, coordinate-sorted, indexed BAM files. It runs Samtools
integrity and alignment statistics, mosdepth coverage summaries, MultiQC
aggregation, and a TAFFISH standalone HTML report without modifying the input
BAMs.

Package identity:

- name: `bam-qc-flow`
- command: `taf-bam-qc-flow`
- kind: `flow`
- version: `0.2.0-r1`
- license: Apache-2.0

## Scope

This release supports:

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
- standalone `04_reports/bam_qc_report.html` based on the TAFFISH flow-report
  template contract
- embedded native MultiQC payload inside the standalone HTML report
- advanced child-tool passthrough via empty `@...-step:` argument domains
- fixed output tree under `<outdir>/`
- provenance files: `commands.sh`, `versions.tsv`, `methods.txt`,
  `flow_summary.tsv`, `quality_gates.tsv`, `module_status.tsv`,
  `report.manifest.json`, and `run.manifest.json`

It does not sort BAMs, create indexes, process CRAM, mark duplicates, run BQSR,
call variants, run Picard insert-size or alignment metrics, manage complex
capture-kit intervals, or emit per-base depth by default.

## Dependencies

The flow depends only on version-pinned TAFFISH tool apps for biological work:

| Dependency | Version | Role |
| --- | --- | --- |
| `taf-samtools` | `1.23.1-r1` | BAM integrity and alignment statistics |
| `taf-mosdepth` | `0.3.14-r2` | genome and optional region coverage summary |
| `taf-multiqc` | `1.35-r2` | native report aggregation |

The script also uses ordinary shell utilities (`awk`, `sed`, `date`, `dirname`,
`mkdir`, `ln`, `wc`, `grep`, `cat`, and `rm`) for validation, tabular
bookkeeping, symlink setup, and provenance. It does not call host-installed
`samtools`, `mosdepth`, or `multiqc`.

`taf-mosdepth 0.3.14-r2` is a native `linux/amd64` container app. Its own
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

Advanced child-tool passthrough:

```sh
taf-bam-qc-flow \
  --samples samples.tsv \
  --regions-bed targets.bed \
  @mosdepth-genome-step: --fast-mode @: \
  @multiqc-step: --title BAM_QC @: \
  --outdir bam-qc-out
```

The advanced `@...-step:` domains are empty by default. They are intended for
rare cases where a user needs to pass a native option directly to one child
tool without forcing the flow to expose every upstream flag as a normal flow
parameter. Because these domains are raw argument append slots, prefer
shell-token-safe values such as `--title BAM_QC` instead of a title containing
spaces.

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
- `--outdir PATH`: output directory; the flow refuses to run if it already
  exists.

Common controls:

- `--threads N`: threads passed to Samtools subcommands that support `-@`;
  default `1`.
- `--regions-bed PATH`: optional BED file for mosdepth region and threshold
  summaries.
- `--keep-intermediate`: keep internal helper JSON under `02_intermediate/`.

Advanced passthrough domains:

- `@samtools-quickcheck-step: ... @:`
- `@samtools-flagstat-step: ... @:`
- `@samtools-stats-step: ... @:`
- `@samtools-idxstats-step: ... @:`
- `@samtools-coverage-step: ... @:`
- `@mosdepth-genome-step: ... @:`
- `@mosdepth-regions-step: ... @:`
- `@multiqc-step: ... @:`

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
    bam_qc_report.html
    multiqc_report.html
    multiqc_report_data/
    flow_summary.tsv
    quality_gates.tsv
    module_status.tsv
    html_reports.tsv
    embedded_html_reports.tsv
    report_files.tsv
    report.manifest.json
    versions.tsv
    commands.sh
    methods.txt
  run.manifest.json
```

Open `04_reports/bam_qc_report.html` first. It is a single-file standalone
report with the TAFFISH logo, bilingual text, quality-gate summaries, key
tables, provenance links, and an embedded native MultiQC subreport. The original
`04_reports/multiqc_report.html` and its companion `04_reports/multiqc_report_data/`
directory remain beside it for audit and troubleshooting.

`02_intermediate/bam_links/` contains symlinks to the declared BAM and index
files. This keeps inputs untouched while allowing tools that expect adjacent
BAM indexes to use a samples-table index path reliably.

## Biological and Technical Interpretation

This flow checks whether aligned BAMs are technically plausible for downstream
work. Samtools quickcheck catches truncated or obviously invalid BAMs. Flagstat
and stats summarize read categories, mapped read fractions, pairing behavior,
duplicates, secondary and supplementary alignments, insert-size hints, and
other alignment-level signals. Idxstats and coverage help detect unexpected
reference-contig usage or broad coverage anomalies. Mosdepth adds compact
genome-level and optional interval-level coverage evidence.

The results are QC evidence, not a biological conclusion. Whether a BAM is
acceptable depends on the assay, organism, library type, read length, expected
depth, target-capture design, and downstream question.

## Testing

The smoke test builds the flow, prepares a tiny indexed BAM from the bundled
SAM fixture, runs the real flow target, checks the standalone report and
provenance outputs, and verifies advanced `@...-step:` passthrough does not
break execution:

```sh
cd repos/apps/bio/flows/bam-qc-flow
tests/smoke.sh
```

A local visual run can be generated with:

```sh
cd repos/apps/bio/flows/bam-qc-flow
tests/test-real-run.sh
```

That script writes `tests/test-real-run-out/`, which is ignored by git and can
be opened locally for report review.

## Troubleshooting

If the flow stops early, check `01_logs/flow.log` first and then the matching
file under `01_logs/steps/`. Step names include `quickcheck.<sample_id>`,
`flagstat.<sample_id>`, `mosdepth_genome.<sample_id>`, and `multiqc`.

If `<outdir>` already exists, choose a new output directory. This release does
not implement `--resume` or `--force`.

If mosdepth fails with an index-related message, confirm that the BAM and the
declared index match. The flow can link an index from another path, but it does
not rebuild an incorrect index.

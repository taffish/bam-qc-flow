bam-qc-flow 0.2.0-r1

Quality-control flow for already aligned, coordinate-sorted, indexed BAM
files. The flow runs Samtools integrity/alignment metrics, mosdepth coverage
summaries, MultiQC aggregation, and a TAFFISH standalone HTML report.

Usage:
  taf-bam-qc-flow --samples samples.tsv --outdir bam-qc-out [options]
  taf-bam-qc-flow --bam sample.sorted.bam --sample sample1 --outdir bam-qc-out [options]

Required input modes:
  --samples PATH
      Multi-sample tab-delimited table with header:
      sample_id<TAB>bam<TAB>index

  --bam PATH
      Single-sample BAM. Use with --sample and optional --index.

  --sample NAME
      Sample identifier for --bam mode. Allowed characters:
      letters, digits, dot, underscore, and dash.

Output:
  --outdir, -o PATH
      Output directory. It must not already exist.

Common options:
  --index PATH
      Optional BAM index for --bam mode. If omitted, the flow searches for
      BAM.bai, BAM-without-.bam.bai, BAM.csi, or BAM-without-.bam.csi.

  --regions-bed PATH
      Optional BED file for mosdepth region and threshold summaries.

  --threads, -t N
      Threads for Samtools subcommands that support -@. Default: 1.

  --keep-intermediate
      Keep internal helper JSON files under 02_intermediate/.

Advanced child-tool passthrough:
  @samtools-quickcheck-step: ... @:
  @samtools-flagstat-step: ... @:
  @samtools-stats-step: ... @:
  @samtools-idxstats-step: ... @:
  @samtools-coverage-step: ... @:
  @mosdepth-genome-step: ... @:
  @mosdepth-regions-step: ... @:
  @multiqc-step: ... @:

These domains are empty by default. Use them only when a native Samtools,
mosdepth, or MultiQC option is needed and the flow-level interface does not
expose that option directly. Normal users do not need them. Prefer
shell-token-safe values such as BAM_QC instead of a title containing spaces.

Examples:
  taf-bam-qc-flow \
    --bam sample.sorted.bam \
    --sample sample1 \
    --outdir bam-qc-out \
    --threads 4

  taf-bam-qc-flow \
    --samples samples.tsv \
    --regions-bed targets.bed \
    --outdir bam-qc-out \
    --threads 8

  taf-bam-qc-flow \
    --samples samples.tsv \
    @mosdepth-genome-step: --fast-mode @: \
    @multiqc-step: --title BAM_QC @: \
    --outdir bam-qc-out

Main outputs:
  04_reports/bam_qc_report.html
      Standalone TAFFISH report. This is the file to open first.

  04_reports/multiqc_report.html
      Native MultiQC report, also embedded inside bam_qc_report.html.

  04_reports/flow_summary.tsv
      Per-sample index of Samtools and mosdepth outputs.

  04_reports/quality_gates.tsv
  04_reports/module_status.tsv
  04_reports/report.manifest.json
  04_reports/commands.sh
  04_reports/versions.tsv
  run.manifest.json
      Machine-readable QC, report, and provenance files.

Scope boundaries:
  This flow does not sort BAMs, create indexes, process CRAM, mark duplicates,
  run BQSR, call variants, run Picard metrics, manage complex capture-kit
  interval logic, or emit per-base depth by default.

More information:
  README: https://github.com/taffish/bam-qc-flow

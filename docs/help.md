bam-qc-flow 0.1.0-r1

Purpose:
  Standard quality-control flow for coordinate-sorted, indexed BAM files after
  alignment. r1 validates inputs, runs Samtools quickcheck/flagstat/stats/
  idxstats/coverage, computes mosdepth coverage summaries, creates a MultiQC
  report, and records provenance.

Usage:
  taf-bam-qc-flow --samples samples.tsv --outdir bam-qc-out [options]

  taf-bam-qc-flow \
    --bam sample.sorted.bam \
    --sample sample1 \
    --outdir bam-qc-out \
    [options]

Required input:
  --samples PATH
      Tab-delimited sample table with columns: sample_id, bam, index.
      Use either --samples or --bam/--index/--sample.

  --bam PATH
      Single-sample coordinate-sorted BAM. Requires --sample.

  --index PATH
      Optional single-sample BAM index. If omitted, the flow tries adjacent
      .bai and .csi paths.

  --sample NAME
      Sample name for --bam mode. Allowed characters are letters, digits, dot,
      underscore, and dash.

  --outdir PATH, -o PATH
      Output directory. r1 refuses to run if PATH already exists.

Common options:
  --threads N, -t N
      Threads passed to Samtools subcommands that support -@. Default: 1.

  --regions-bed PATH
      Optional BED file for target, exome, or panel coverage summaries with
      mosdepth --by and thresholds 1,10,20,30.

  --keep-intermediate
      Keep internal helper JSON under 02_intermediate/.

Sample table format:
  sample_id<TAB>bam<TAB>index
  S1<TAB>data/S1.sorted.bam<TAB>data/S1.sorted.bam.bai
  S2<TAB>data/S2.sorted.bam<TAB>

Rules:
  sample_id is required and unique.
  sample_id may contain only letters, digits, dot, underscore, and dash.
  bam is required.
  index may be empty; empty index paths are inferred from adjacent .bai or .csi.
  Relative BAM and index paths in samples.tsv are resolved from the samples.tsv
  directory.
  BAM and index files must already exist and be readable.
  BAMs must already be coordinate-sorted and indexed.

Output tree:
  <outdir>/00_inputs/
  <outdir>/01_logs/
  <outdir>/02_intermediate/bam_links/
  <outdir>/03_results/samtools/quickcheck/
  <outdir>/03_results/samtools/flagstat/
  <outdir>/03_results/samtools/stats/
  <outdir>/03_results/samtools/idxstats/
  <outdir>/03_results/samtools/coverage/
  <outdir>/03_results/mosdepth/genome/
  <outdir>/03_results/mosdepth/regions/
  <outdir>/04_reports/
  <outdir>/run.manifest.json

Primary reports:
  <outdir>/04_reports/multiqc_report.html
  <outdir>/04_reports/flow_summary.tsv
  <outdir>/04_reports/versions.tsv
  <outdir>/04_reports/commands.sh
  <outdir>/04_reports/methods.txt

Dependencies:
  taf-samtools 1.23.1-r1
  taf-mosdepth 0.3.14-r1
  taf-multiqc 1.35-r2

Boundaries:
  r1 does not sort BAMs, create BAM indexes, process CRAM, mark duplicates, run
  BQSR, call variants, run Picard metrics, manage capture-kit interval logic,
  or emit per-base depth by default.

Wrapper options:
  -h, --help       Show this help.
  -v, --version    Show package and command version.
  --compile        Print generated shell code instead of running it.

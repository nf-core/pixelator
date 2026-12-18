process PIXELATOR_GRAPH {
    tag "${meta.id}"
    label 'process_high_memory'
    label 'process_long'

    // TODO: Temporary pin to a pixelator dev build (dev @ 1ee7f41), which has graph-collapse
    // --distance-metric/--distance-threshold (PixelgenTechnologies/pixelator#587). Switch back to
    // the released pixelator version once it is out, and update the pixelator version in the
    // nf-test snapshots (tests/*.nf.test.snap, modules/local/pixelator/*/tests/*.snap).
    container "${params.pixelator_container?:workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container
        ? 'ghcr.io/pixelgentechnologies/pixelator:sha-1ee7f41'
        : 'ghcr.io/pixelgentechnologies/pixelator:sha-1ee7f41'}"

    input:
    tuple val(meta), path(edge_list), path(panel_file)

    output:
    tuple val(meta), path("graph/*"),              emit: all_results
    tuple val(meta), path("graph/*.pxl"),          emit: pixelfile
    tuple val(meta), path("graph/*.report.json"),  emit: report_json
    tuple val(meta), path("graph/*.meta.json"),    emit: metadata_json
    tuple val(meta), path("*pixelator-graph.log"), emit: log
    tuple val('graph'), path("graph/*.{meta.json,report.json,pxl}"), topic: all_results_for_reports

    tuple val("${task.process}"), val('pixelator'), eval("pixelator --version 2>/dev/null | sed 's/pixelator, version //g'"), emit: versions_pixelator, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:

    prefix = task.ext.prefix ?: "${meta.id}"
    def args = task.ext.args ?: ''
    // The samplesheet schema requires exactly one of `panel` and `panel_file`
    def panel_opt = "--panel ${meta.panel ?: panel_file}"

    """
    pixelator \\
        --cores ${task.cpus} \\
        --log-file ${prefix}.pixelator-graph.log \\
        --verbose \\
        single-cell-pna \\
        graph \\
        ${panel_opt} \\
        --output . \\
        ${args} \\
        ${edge_list}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"

    """
    mkdir graph
    touch graph/${prefix}.report.json
    touch graph/${prefix}.meta.json
    touch graph/${prefix}.pxl
    touch ${prefix}.pixelator-graph.log
    """
}

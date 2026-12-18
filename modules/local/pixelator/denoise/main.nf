process PIXELATOR_DENOISE {
    tag "$meta.id"
    label 'process_high'

    // TODO: Temporary pin to a pixelator dev build (dev @ 1ee7f41), which has graph-collapse
    // --distance-metric/--distance-threshold (PixelgenTechnologies/pixelator#587). Switch back to
    // the released pixelator version once it is out, and update the pixelator version in the
    // nf-test snapshots (tests/*.nf.test.snap, modules/local/pixelator/*/tests/*.snap).
    container "${params.pixelator_container?:workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container
        ? 'ghcr.io/pixelgentechnologies/pixelator:sha-1ee7f41'
        : 'ghcr.io/pixelgentechnologies/pixelator:sha-1ee7f41'}"

    input:
    tuple val(meta), path(data)

    output:
    tuple val(meta), path("denoise/*.pxl")             , emit: pixelfile
    tuple val(meta), path("denoise/*.report.json")     , emit: report_json
    tuple val(meta), path("denoise/*.meta.json")       , emit: metadata_json
    tuple val(meta), path("denoise/*")                 , emit: all_results
    tuple val(meta), path("*pixelator-denoise.log")    , emit: log
    tuple val('denoise'), path("denoise/*.{meta.json,report.json,pxl}"), topic: all_results_for_reports

    tuple val("${task.process}"), val('pixelator'), eval("pixelator --version 2>/dev/null | sed 's/pixelator, version //g'"), emit: versions_pixelator, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:

    prefix = task.ext.prefix ?: "${meta.id}"
    def args = task.ext.args ?: ''

    """
    pixelator \\
        --cores $task.cpus \\
        --log-file ${prefix}.pixelator-denoise.log \\
        --verbose \\
        single-cell-pna \\
        denoise \\
        --output . \\
        $args \\
        $data
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"

    """
    mkdir denoise
    touch denoise/${prefix}.report.json
    touch denoise/${prefix}.meta.json
    touch denoise/${prefix}.pxl
    touch ${prefix}.pixelator-denoise.log
    """
}

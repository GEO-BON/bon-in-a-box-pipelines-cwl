cwlVersion: v1.2
class: Workflow

# To run this workflow:
# cwltool <path/url to cwl file> --envFolder="./env" [optional inputs] --environment="path/to/runner.env"
# envFolder will keep conda environments between runs.
# environment file is necessary when the script requires credentials.

label: Species distribution modeling with ewlgcpSDM
doc:
  - |
    Description:
    **This pipeline is not actively maintained. Please refrain from using.**   
      
      This
    pipeline generates predictions from a species distribution model  using a point process approach and the effort-weighted Log-Gaussian  Cox Process (ewlgcp) implemented in the R package [ewlgcpSDM](https://github.com/BiodiversiteQuebec/ewlgcpSDM).
  - "Lifecycle tag: Stale. This pipeline is not actively maintained. It might be non-functional."
  - |
    Authors:
    François Rousseu (Pipeline development, https://orcid.org/0000-0002-2400-2479)
    Guillaume Blanchet (Pipeline development, https://orcid.org/0000-0001-5149-2488)
    Dominique Gravel (Pipeline development, https://orcid.org/0000-0002-4498-7076)
  - "External link: https://github.com/GEO-BON/biab-2.0/blob/main/scripts/SDM/runewlgcp.R"


requirements:
  StepInputExpressionRequirement:
    class: StepInputExpressionRequirement
  InlineJavascriptRequirement:
    class: InlineJavascriptRequirement
  MultipleInputFeatureRequirement:
    class: MultipleInputFeatureRequirement

inputs:
  #################
  # Script inputs #
  #################
  pipeline@121:
    type: string[]?
    label: Taxa list
    doc: Array of taxa values
    default:
    - Acer saccharum

  pipeline@149:
    label: Bounding and CRS
    doc: Select a bounding box and CRS
    type:
      type: record
      name: bboxCRS
      fields:
      - name: country
        type:
          name: countryDefinition
          type: record
          fields:
          - name: englishName
            type: string?
          - name: ISO3
            type: string?
          - name: bboxWGS84
            type: float[]?
      - name: CRS
        type:
          name: CRSDefinition
          type: record
          fields:
          - name: unit
            type: string?
          - name: code
            type: int?
          - name: authority
            type: string?
          - name: name
            type: string?
          - name: CRSBboxWGS84
            type: float[]?
          - name: proj4Def
            type: string?
          - name: wktDef
            type: string?
      - name: bbox
        type: float[]
      - name: region
        type:
          name: regionDefinition
          type: record
          fields:
          - name: countryEnglishName
            type: string?
          - name: regionID
            type: string?
          - name: regionName
            type: string?
          - name: bboxWGS84
            type: float[]?

  SDM>selectBackground.yml@40|method_background:
    type:
      type: enum
      symbols:
        - random
        - inclusion_buffer
        - weighted_raster
        - unweighted_raster
    label: Method background
    doc: Method used to sample background points
    default: weighted_raster

  SDM>selectBackground.yml@40|n_background:
    type: int?
    label: Number of background points
    doc: Number of background points
    default: 100000

  data>loadFromStac.yml@140|stac_url:
    type: string?
    label: STAC URL
    doc: URL of the STAC catalog to pull predictor layers.
    default: https://stac.geobon.org/

  data>loadFromStac.yml@140|collections_items:
    type: string[]?
    label: STAC collection items
    doc: Collection name of STAC layers followed by '|' followed by item id
    default:
    - chelsa-clim|bio5
    - earthenv_landcover|class_1
    - earthenv_landcover|class_7
    - earthenv_landcover|class_3

  data>loadFromStac.yml@140|study_area:
    type: File?
    label: Study area
    doc: Polygon of study area used to crop output layers

  pipeline@46:
    type: int?
    label: Number of blocks
    doc: Number of blocks (for crossvalidation method, currently ignored)
    default: 2

  pipeline@128:
    type: float?
    label: Spatial resolution
    doc: >
      Integer, spatial resolution of the rasters in the same units as the coordinate reference system (meters for projected reference systems and degrees for reference systems in lat long). 
      
      If this is left blank it will use the native resolution of the rasters. 
      
      If the spatial resolution is coarser than the native resolution of the rasters, the layers will be resampled with the resampling method chosen below.
    default: 1000

  data>getGBIFObservations>getGBIFObservations.yml@139|min_year:
    type: int?
    label: minimum year
    doc: Min year observations wanted
    default: 2010

  data>getGBIFObservations>getGBIFObservations.yml@139|max_year:
    type: int?
    label: maximum year
    doc: Max year observations wanted
    default: 2024

  data>GBIFHeatmapFromSTAC.yml@145|taxa:
    type:
      type: enum
      symbols:
        - reptiles
        - plants
        - mammals
        - birds
        - arthropods
        - amphibians
        - all
    label: Taxa
    doc: taxonomic group for which to retrieve GBIF heatmap
    default: plants



  ###################
  # Run environment #
  ###################

  envFolder:
    type: Directory?
    doc: Optional folder for conda-pack environments, allowing reuse between runs.
      If omitted, environments are prepared in a CWL-managed temporary directory
      and shared between steps for this run only.

  runFolder:
    type: Directory?
    doc:
      Optional. This folder will keep the input.json, output.json, logs.txt, and any other file saved by the script.
      If left blank, a temporary folder will be used and discarded after the run.

  environment:
    type: string?
    doc:
      Optional. URL (http/https) or file:// URI pointing to a BON in a Box runner.env
      file, necessary for scripts requiring credentials. If not provided, an empty one will be used.
      Relative paths are not supported.
      An example file is provided at https://github.com/GEO-BON/bon-in-a-box-pipelines/blob/main/runner-sample.env
      Note that server configurations do not apply when running as CWL, only the top part of the file is relevant.

  #################################################################
  # The following inputs should not be changed in a regular setup #
  #################################################################

  condaPackURL:
    type: string
    doc: Base URL to check for conda-pack environments.
    default: https://object-arbutus.alliancecan.ca/swift/v1/3857940e33774dca8ae21e4999fe402e/conda-pack/

  scripts_root:
    type: Directory?
    doc: Root folder for scripts. Use this to override the image's scripts while debugging.



steps:
  prepareRunnerEnv:
    doc:
      Copy or download environment file (runner.env) into a CWL output.
      This step is a patch to go around issue https://github.com/common-workflow-language/cwltool/issues/1842.
    when: $(inputs.environment != null)
    in:
      environment: environment
    out: [ environmentFile ]
    run:
      class: CommandLineTool
      requirements:
        NetworkAccess:
          networkAccess: true
        InlineJavascriptRequirement: { }
        EnvVarRequirement:
          envDef:
            RUNNER_ENV_URI: $(inputs.environment)
      baseCommand: [ sh, -c ]
      arguments:
        - |
          echo "Preparing runner.env..."

          case "$RUNNER_ENV_URI" in
            http://*|https://*|file://*)
              if ! curl -fsSL "$RUNNER_ENV_URI" -o runner.env; then
                echo "ERROR: failed to download runner.env from $RUNNER_ENV_URI" >&2
                exit 1
              fi

              if ! . ./runner.env; then
                echo "ERROR: failed to source runner.env" >&2
                exit 1
              fi
              ;;
            *)
              echo "ERROR: environment file input, BON in a Box's "runner.env", was not provided as an URI." >&2
              echo "Please use the format file:// or https://" >&2
              exit 1
              ;;
          esac
      inputs:
        environment:
          type: string
      outputs:
        environmentFile:
          type: File?
          outputBinding:
            glob: runner.env


  # This step prepares the environments for all the following steps
  preparePackedEnvs:
    run:
      class: CommandLineTool
      requirements:
        InplaceUpdateRequirement:
          inplaceUpdate: true
        NetworkAccess:
          networkAccess: true
        InlineJavascriptRequirement: {}
        InitialWorkDirRequirement:
          listing: |
            ${
              return [
                {
                  entry: inputs.envFolderWrite || { "class": "Directory", "listing": [] },
                  entryname: "packed-envs",
                  writable: true
                },
                {
                  entry: { "class": "Directory", "basename": "conda-env-yml", "listing": [] },
                  entryname: "/conda-env-yml",
                  writable: true
                }
              ].concat(
                inputs.runFolderWrite
                  ? [{ entry: inputs.runFolderWrite, writable: true }]
                  : []
              );
            }
        DockerRequirement:
          dockerPull: ghcr.io/geo-bon/bon-in-a-box-pipelines/runner-conda-cwl:sha-5f300f2
        EnvVarRequirement:
          envDef:
            CONDA_PKGS_DIRS: /conda-env-yml/pkgs
            CONDA_ENVS_PATH: /opt/conda/envs:/conda-env-yml/envs
            SCRIPT_STUBS_LOCATION: /script-stubs
            OUTPUT_LOCATION: "$(inputs.runFolderWrite ? inputs.runFolderWrite.path : runtime.outdir)"
            PACKED_ENVS_LOCATION: "$(inputs.envFolderWrite ? inputs.envFolderWrite.path : runtime.outdir + '/packed-envs')"
            CONDA_PACK_URL: $(inputs.condaPackURL)
      baseCommand: [bash, -c]
      arguments:
        - |
          echo "Exporting all environments"
          mkdir -p "$OUTPUT_LOCATION" "$CONDA_PKGS_DIRS" /conda-env-yml/envs || exit 1

          function getPackedEnv {
            condaEnvName=$1
            condaEnvYml=$2
            # We use a dedicated env folder to avoid copying the whole env folder between steps in a k8 context
            dedicatedEnvFolder="$PACKED_ENVS_LOCATION/$condaEnvName"
            mkdir -p "$dedicatedEnvFolder" || return 1

            echo "Exporting $condaEnvName..."
            source $SCRIPT_STUBS_LOCATION/system/condaEnvironment.sh "$OUTPUT_LOCATION" "$condaEnvName" \
              "$condaEnvYml" "$dedicatedEnvFolder" "$CONDA_PACK_URL" --noActivate || return 1
            source $SCRIPT_STUBS_LOCATION/system/condaPackEnvironment.sh "$condaEnvName" "$dedicatedEnvFolder" || return 1
            echo "Done."
          }
          export -f getPackedEnv

          bash -c 'getPackedEnv "filtering__cleanCoordinates" "channels: [conda-forge, r]
          dependencies: [r-terra, r-rjson, r-raster, r-dplyr, r-CoordinateCleaner, r-gdalcubes]
          name: filtering__cleanCoordinates
          "' || exit 1
          
          bash -c 'getPackedEnv "SDM__selectBackground" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-terra, r-dplyr, r-raster, r-CoordinateCleaner, r-stars,
            r-rstac, r-gdalcubes]
          name: SDM__selectBackground
          "' || exit 1
          
          bash -c 'getPackedEnv "SDM__setupDataSdm" "channels: [conda-forge, r]
          dependencies: [r-gdalcubes, r-terra, r-rjson, r-raster, r-dplyr, r-ENMeval, r-devtools]
          name: SDM__setupDataSdm
          "' || exit 1
          
          bash -c 'getPackedEnv "SDM__removeCollinearity" "channels: [conda-forge, r]
          dependencies: [r-terra, r-rjson, r-dplyr, r-gdalcubes]
          name: SDM__removeCollinearity
          "' || exit 1
          
          bash -c 'getPackedEnv "data__getGBIFObservations__getGBIFObservations" "channels: [conda-forge]
          dependencies: [pygbif=0.6.6, pandas, pyproj]
          name: data__getGBIFObservations__getGBIFObservations
          "' || exit 1
          
          bash -c 'getPackedEnv "data__loadFromStac" "channels: [conda-forge, r]
          dependencies: [libgdal, r-lubridate, proj, r-proj, r-gdalcubes=0.7.4, r-rstac, r-dplyr,
            r-rcurl, r-rjson, r-sf, r-stars, r-terra]
          name: data__loadFromStac
          "' || exit 1
          
          bash -c 'getPackedEnv "SDM__runewlgcp" "channels: [conda-forge, r]
          dependencies: [r-terra, r-rjson, r-raster, r-dplyr, r-gdalcubes, r-ENMeval, r-devtools,
            r-sf, r-FNN, r-stars]
          name: SDM__runewlgcp
          "' || exit 1
      inputs:
        envFolderWrite:
          type: Directory?
        runFolderWrite:
          type: Directory?
        condaPackURL:
          type: string
      outputs:
        envFolder:
          type: Directory
          outputBinding:
            glob: packed-envs
    in:
      envFolderWrite: envFolder
      runFolder:
        source: runFolder
        valueFrom: "$({ class: 'Directory', location: (self ? self.location : '/tmp/cwl' ) + '/preparePackedEnvs' })"
      condaPackURL: condaPackURL
    out: [envFolder]

  filtering>cleanCoordinates.yml@34:
    run: ../../tools/filtering/cleanCoordinates.cwl
    in:
      presence: data>getGBIFObservations>getGBIFObservations.yml@139/observations_file_out
      predictors: SDM>removeCollinearity.yml@97/rasters_selected_out
      tests: { default: [equal, zeros, duplicates, same_pixel, capitals, centroids, gbif, institutions] }
      env_threshold: { default: 0.8 }
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/filtering__cleanCoordinates' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/filtering__cleanCoordinates/34' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [n_presence_out, n_clean_out, clean_presence_out]


  SDM>selectBackground.yml@40:
    run: ../../tools/SDM/selectBackground.cwl
    in:
      presence: filtering>cleanCoordinates.yml@34/clean_presence_out
      extent: SDM>studyExtent.yml@104/study_extent_out
      method_background: SDM>selectBackground.yml@40|method_background
      n_background: SDM>selectBackground.yml@40|n_background
      predictors: SDM>removeCollinearity.yml@97/rasters_selected_out
      raster: data>GBIFHeatmapFromSTAC.yml@145/rasters_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__selectBackground' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__selectBackground/40' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [n_background_out, background_out]


  SDM>setupDataSdm.yml@44:
    run: ../../tools/SDM/setupDataSdm.cwl
    in:
      presence: filtering>cleanCoordinates.yml@34/clean_presence_out
      background: SDM>selectBackground.yml@40/background_out
      predictors: SDM>removeCollinearity.yml@97/rasters_selected_out
      partition_type: { default: bootstrap }
      runs_n: pipeline@46
      boot_proportion: { default: 0.7 }
      cv_partitions: { default: 5 }
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__setupDataSdm' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__setupDataSdm/44' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [presence_background_out]


  SDM>removeCollinearity.yml@97:
    run: ../../tools/SDM/removeCollinearity.cwl
    in:
      rasters: data>loadFromStac.yml@140/rasters_out
      method: { default: vif.cor }
      method_cor_vif: { default: pearson }
      nb_sample: { default: 5000 }
      cutoff_cor: { default: 0.75 }
      cutoff_vif: { default: 8 }
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__removeCollinearity' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__removeCollinearity/97' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_selected_out]


  SDM>studyExtent.yml@104:
    run: ../../tools/SDM/studyExtent.cwl
    in:
      presence: filtering>cleanCoordinates.yml@34/clean_presence_out
      bbox_crs: pipeline@149
      method: { default: bbox }
      width_buffer: { default: 0 }
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__studyExtent/104' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [area_study_extent_out, study_extent_out]


  data>getGBIFObservations>getGBIFObservations.yml@139:
    run: ../../tools/data/getGBIFObservations/getGBIFObservations.cwl
    in:
      taxa: pipeline@121
      bbox_crs: pipeline@149
      min_year: data>getGBIFObservations>getGBIFObservations.yml@139|min_year
      max_year: data>getGBIFObservations>getGBIFObservations.yml@139|max_year
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getGBIFObservations__getGBIFObservations' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getGBIFObservations__getGBIFObservations/139' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [observations_file_out, total_records_out, gbif_doi_out]


  data>loadFromStac.yml@140:
    run: ../../tools/data/loadFromStac.cwl
    in:
      bbox_crs: pipeline@149
      stac_url: data>loadFromStac.yml@140|stac_url
      collections_items: data>loadFromStac.yml@140|collections_items
      t0: { default: null }
      t1: { default: null }
      temporal_res: { default: null }
      spatial_res: pipeline@128
      resampling: { default: average }
      aggregation: { default: first }
      study_area: data>loadFromStac.yml@140|study_area
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac/140' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  data>GBIFHeatmapFromSTAC.yml@145:
    run: ../../tools/data/GBIFHeatmapFromSTAC.cwl
    in:
      taxa: data>GBIFHeatmapFromSTAC.yml@145|taxa
      bbox_crs: pipeline@149
      spatial_res: pipeline@128
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__GBIFHeatmapFromSTAC/145' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  SDM>runewlgcp.yml@151:
    run: ../../tools/SDM/runewlgcp.cwl
    in:
      presence_background: SDM>setupDataSdm.yml@44/presence_background_out
      predictors: SDM>removeCollinearity.yml@97/rasters_selected_out
      orientation_block: { default: lat_lon }
      crs: pipeline@149
      n_folds: pipeline@46
      spatial_res: pipeline@128
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__runewlgcp' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SDM__runewlgcp/151' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [sdm_pred_out, sdm_unc_out, sdm_ci_out, sdm_obs_out, sdm_bg_out, sdm_dmesh_out]


outputs:
  pipeline@121|default_output_out:
    type: string[]
    label: Species name
    doc: Species for which distribution is being modeled
    outputSource: pipeline@121

  SDM>removeCollinearity.yml@97|rasters_selected_out:
    type: File[]
    label: Environmental predictors
    doc: Environmental layers used as predictors in species distribution modeling
    outputSource: SDM>removeCollinearity.yml@97/rasters_selected_out

  data>getGBIFObservations>getGBIFObservations.yml@139|gbif_doi_out:
    type: string
    label: DOI of GBIF download
    doc: DOI of GBIF download. Used for citing downloaded data.
    outputSource: data>getGBIFObservations>getGBIFObservations.yml@139/gbif_doi_out

  data>loadFromStac.yml@140|rasters_out:
    type: File[]
    label: Rasters
    doc: array of output raster paths
    outputSource: data>loadFromStac.yml@140/rasters_out

  SDM>runewlgcp.yml@151|sdm_pred_out:
    type: File
    label: predictions
    doc: model predictions while trained on the whole dataset
    outputSource: SDM>runewlgcp.yml@151/sdm_pred_out

  SDM>runewlgcp.yml@151|sdm_unc_out:
    type: File
    label: uncertainty
    doc: model uncertainty metrics
    outputSource: SDM>runewlgcp.yml@151/sdm_unc_out

  SDM>runewlgcp.yml@151|sdm_ci_out:
    type: File[]
    label: CI range
    doc: difference between the upper and the lower CI bound
    outputSource: SDM>runewlgcp.yml@151/sdm_ci_out

  SDM>runewlgcp.yml@151|sdm_obs_out:
    type: File
    label: observations
    doc: GBIF observations used for the sdm model
    outputSource: SDM>runewlgcp.yml@151/sdm_obs_out

  SDM>runewlgcp.yml@151|sdm_bg_out:
    type: File
    label: background
    doc: background points used for the sdm model
    outputSource: SDM>runewlgcp.yml@151/sdm_bg_out

  SDM>runewlgcp.yml@151|sdm_dmesh_out:
    type: File
    label: dmesh
    doc: dual mesh used by the sdm model
    outputSource: SDM>runewlgcp.yml@151/sdm_dmesh_out


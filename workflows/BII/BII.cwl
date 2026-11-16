cwlVersion: v1.2
class: Workflow

# To run this workflow:
# cwltool <path/url to cwl file> --envFolder="./env" [optional inputs] --environment="path/to/runner.env"
# envFolder will keep conda environments between runs.
# environment file is necessary when the script requires credentials.

label: Biodiversity Intactness Index
doc:
  - |
    Description:
    ## Introduction 
    The Biodiversity Intactness Index (BII) is a metric designed to assess the degree to which terrestrial ecosystems are intact and functioning relative to their natural state. It measures the abundance of originally present species in a given area compared to what would be expected in an undisturbed ecosystem. The BII accounts for the effects of land use and human pressure on species abundance, providing a broad view of biodiversity health. A higher BII value indicates a community closer to its natural composition, while a lower value suggests significant ecological disruption. The BII is a complementary indicator to help assess Goal A in the Kunming-Montreal Global Biodiversity Framework (GBF). 
    
    This pipeline does not calculate the BII; it summarises the BII layers produced by the Natural History Museum over space and time. The BII was created by the Natural History Museum, London, and uses their PREDICTS database, which aggregates data from studies comparing terrestrial biodiversity at sites experiencing varying levels of human pressure (Newbold et al., 2016). 
    
    The following describes how the layers are produced. The database is used to establish a reference state using the biodiversity patterns in habitats with minimal disturbance levels. Then, it assigns sensitivity scores to each species based on their vulnerability to human pressure. Intactness is calculated by comparing the observed species abundance in a given area to what is expected under reference conditions with low human impact. PREDICTS contained over 3 million records from more than 26,000 sites across 94 countries, representing over 45,000 plant, invertebrate, and vertebrate species.
    ## Uses  
    
    This pipeline summarises the Natural History Museum's global 10 x 10 km BII layers for a country or region of interest. 
    
    It can be used to: 
      
    
      - calculate a summary statistic of BII (mean, median or
    mode) for each available year 
    - see how BII in an area has changed over time 
    - map where BII has increased or decreased between two chosen years
    
    BII is expressed as a percentage, with higher percentages indicating a more intact ecosystem.
    ## Pipeline limitations 
    The pipeline does not model the Biodiversity Intactness Index from the data, it calculates summary statistics over the 10 x 10 km BII layer pre-calcuated by the Natural History Museum calculated global layer. Therefore, you cannot customize the model or input custom data. Additionally, because BII is a modelled data layer, the values may be less accurate in areas where there is a lack of data. To learn more about the PREDICTS database, visit the [page on the Natural History Museum website](https://www.nhm.ac.uk/our-science/research/projects/predicts/science.html).
    ## Before you start 
    There are no data or API keys required for this analysis. To view the global layer, go to our [STAC catalog](https://stac.geobon.org/viewer/bii_nhm/bii_nhm_10km_2020).
  - |
    Authors:
    Jory Griffith (Pipeline development, jory.griffith@mcgill.ca, https://orcid.org/0000-0001-6020-6690)
    Laetitia Tremblay (Pipeline documentation, laetita.tremblay@mcgill.ca, https://www.linkedin.com/in/laetitia-tremblay-b0619b273/)
  - |
    References:
    De Palma et al. 2024
    null

    Newbold et al. 2016
    null

    Bastion 2023
    null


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
  pipeline@67:
    label: Bounding box and CRS
    doc: Select a country/region and a CRS to obtain the associated bounding box. You may also draw/input a custom bounding box along with a CRS.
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

  data>load_polygons.yml@68|polygon_type:
    type:
      type: enum
      symbols:
        - Country or region
        - Polygon of bounding box
    label: Polygon type
    doc: >
      Type of polygon to load. 
      
      - `Country or region` loads a polygon of the selected country or region.
      - `Polygon of bounding box` loads a polygon of the bounding box associated with the selected country or region, or the drawn bounding box.
    default: Country or region

  zonal_statistics>zonal_stats.yml@25|summary_statistic:
    type:
      type: array
      items:
        type: enum
        symbols:
          - mean
          - median
          - sum
          - min
          - max
          - stdev
          - variance
          - mode
    label: Summary statistic
    doc: Summary statistic taken across the polygon. Choose one or more.
    default:
    - mean

  data>loadFromStac.yml@56|spatial_res:
    type: float?
    label: Spatial resolution (optional)
    doc: Integer, spatial resolution of the rasters in the same units as the coordinate reference system (meters for projected reference systems and degrees for reference systems in lat long). If this is left blank it will use the native resolution of the rasters. If the spatial resolution is coarser than the native resolution of the rasters, the layers will be resampled using method "near".
    default: 0.00833

  pipeline@63:
    type: string?
    label: Start year (optional)
    doc: >
      Start year for time series layers. Leave blank if using all available dates.
      
      Must be one of: 2000, 2005, 2010, 2015, 2020

  pipeline@64:
    type: string?
    label: End year (optional)
    doc: >
      End year for time series layers. Leave blank if using all available dates.
      
      Must be one of: 2000, 2005, 2010, 2015, 2020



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

          bash -c 'getPackedEnv "zonal_statistics__zonal_stats" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-terra, r-dplyr, r-sf, r-exactextractr, r-tidyr]
          name: zonal_statistics__zonal_stats
          "' || exit 1
          
          bash -c 'getPackedEnv "data__loadFromStac" "channels: [conda-forge, r]
          dependencies: [libgdal, r-lubridate, proj, r-proj, r-gdalcubes=0.7.4, r-rstac, r-dplyr,
            r-rcurl, r-rjson, r-sf, r-stars, r-terra]
          name: data__loadFromStac
          "' || exit 1
          
          bash -c 'getPackedEnv "data__load_polygons" "channels: [conda-forge]
          dependencies: [r-rjson, r-dbplyr=2.5.2, r-dplyr=1.2.1, r-duckdb=1.4.4, r-fs=2.1.0,
            r-arrow=24.0.0, r-nanoarrow=0.8.0, r-geoarrow=0.4.2, r-sf=1.1-0, r-stringi=1.8.7,
            r-stringr=1.6.0, r-tidyr=1.3.2, r-uuid=1.2_2, r-remotes=2.5.0]
          name: data__load_polygons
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

  BII>BIIChange.yml@14:
    run: ../../tools/BII/BIIChange.cwl
    in:
      rasters: data>loadFromStac.yml@56/rasters_out
      start_year: pipeline@63
      end_year: pipeline@64
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/BII__BIIChange/14' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [bii_change_out]


  zonal_statistics>zonal_stats.yml@25:
    run: ../../tools/zonal_statistics/zonal_stats.cwl
    in:
      rasters: data>loadFromStac.yml@56/rasters_out
      bbox_crs: pipeline@67
      study_area_polygon: data>load_polygons.yml@68/polygon_out
      summary_statistic: zonal_statistics>zonal_stats.yml@25|summary_statistic
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/zonal_statistics__zonal_stats' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/zonal_statistics__zonal_stats/25' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [zonal_stats_out]


  data>loadFromStac.yml@56:
    run: ../../tools/data/loadFromStac.cwl
    in:
      bbox_crs: data>load_polygons.yml@68/bbox_crs_out
      stac_url: { default: https://stac.geobon.org/ }
      collections_items: { default: [bii_nhm] }
      t0: pipeline@63
      t1: pipeline@64
      temporal_res: { default: P5Y }
      spatial_res: data>loadFromStac.yml@56|spatial_res
      resampling: { default: near }
      aggregation: { default: first }
      study_area: data>load_polygons.yml@68/polygon_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac/56' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  data>load_polygons.yml@68:
    run: ../../tools/data/load_polygons.cwl
    in:
      polygon_type: data>load_polygons.yml@68|polygon_type
      country_region_bbox: pipeline@67
      buffer: { default: 0.0 }
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__load_polygons' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__load_polygons/68' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [polygon_out, bbox_crs_out]


outputs:
  zonal_statistics>zonal_stats.yml@25|zonal_stats_out:
    type: File
    label: Summary statistic
    doc: Summary statistic over the polygon.
    outputSource: zonal_statistics>zonal_stats.yml@25/zonal_stats_out

  BII>BIIChange.yml@14|bii_change_out:
    type: File[]
    label: Change in BII
    doc: Raster plot of change in BII. Higher numbers indicate greater BII loss.
    outputSource: BII>BIIChange.yml@14/bii_change_out

  data>load_polygons.yml@68|polygon_out:
    type: File
    label: Polygon
    doc: Polygons of the country, WDPA, EEZs for the country or region of interest
    outputSource: data>load_polygons.yml@68/polygon_out

  data>loadFromStac.yml@56|rasters_out:
    type: File[]
    label: Rasters
    doc: Output raster files in geotiff format.
    outputSource: data>loadFromStac.yml@56/rasters_out


cwlVersion: v1.2
class: Workflow

# To run this workflow:
# cwltool <path/url to cwl file> --envFolder="./env" [optional inputs] --environment="path/to/runner.env"
# envFolder will keep conda environments between runs.
# environment file is necessary when the script requires credentials.

label: Bioclimatic Ecosystem Resilience Index (BERI)
doc:
  - |
    Description:
    ## Introduction
    The CSIRO Bioclimatic Ecosystem Resilience Index (BERI) is a recognized complementary indicator within the Kunming-Montreal Global Biodiversity Framework (GBF). It supports monitoring of Target 8 of the GBF, which aims to minimize the impacts of climate change on biodiversity and build resilience. BERI measures the capacity of natural ecosystems to retain biodiversity in the face of climate change (Ferrier et al., 2020). The indicator is a function of ecosystem area, connectivity and integrity. BERI is a global 30 arc-second product for the years 2000, 2005, 2010, 2015, and 2020 and is modelled from data for more than 400,000 species of plants, vertebrates, and invertebrates (Harwood et al., 2022).
    
    BERI assesses how well a landscape's configuration of natural habitat is able to accommodate climate-driven shifts in species distributions. For each grid-cell of natural habitat, the index evaluates the cell's functional connectivity to surrounding areas that are projected to be able to support an assemblage of species similar to the one currently associated with that cell, in the face of climate change. Cells with well-connected habitat score highly, while isolated areas with no accessible climatic analogue score poorly. The indicator can then be aggregated and reported by any desired spatial unit (e.g. an ecosystem type, a country, or the entire planet).
    
    This pipeline does not calculate BERI. It summarises the CSIRO BERI layers as a weighted geometric mean over a region of interest. The code to calculate the weighted mean was adapted from the "Calculating weighted geometric means of CSIRO BILBI (Biogeographic modelling Infrastructure for Large-scale Biodiversity Indicators) indicator" script on the [CSIRO data access portal](https://doi.org/10.25919/4vvz-4j96).
    ## Uses
    BERI can be used to monitor and report past-to-present trends in the resilience of ecosystem condition and connectivity in the face of ongoing climate change, in support of Target 8 of the GBF. BERI is calculated separately for each time point using the best available mapping of ecosystem condition (integrity) for that year.
    ## Pipeline limitations
    - BERI is a modeled layer, therefore there are greater uncertainties in areas with less data. Interpret the results with caution.
    - The pipeline summarises existing BERI layers; it cannot use custom data.
    - BERI is only available for 2000, 2005, 2010, 2015 and 2020, at 30 arc-second (roughly 1 km) resolution.
  - "Lifecycle tag: In review."
  - |
    Authors:
    Jory Griffith (jory.griffith@mcgill.ca, https://orcid.org/0000-0001-6020-6690)
    Nina Obiar (nina.obiar@mcgill.ca, https://orcid.org/0009-0002-6555-9908)
    Samara Manzin (samara.manzin@mcgill.ca, https://orcid.org/0009-0005-9134-9981)
  - |
    References:
    Ferrier et al. 2020
    null

    Harwood et al. 2022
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
  pipeline@24:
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

  data>load_polygons.yml@25|polygon_type:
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

  data>loadFromStac.yml@1|t0:
    type: string?
    label: Start year (optional)
    doc: >
      Start year for time series layers. Leave blank if using all available dates.
      
      Must be one of: 2000, 2005, 2015, 2010, 2020

  data>loadFromStac.yml@1|t1:
    type: string?
    label: End year (optional)
    doc: >
      End year for time series layers. Leave blank if using all available dates.
      
      Must be one of: 2000, 2005, 2015, 2010, 2020

  data>loadFromStac.yml@1|temporal_res:
    type: string?
    label: Temporal resolution (optional)
    doc: >
      Temporal resolution to use when querying STAC items by date, in the format ("P", time interval, and time unit, e.g. "P1Y" is yearly, "P1M" is monthly, and "P1D" is daily). Leave blank if not querying by date. 
      
      Must be one of: P5Y, P10Y, P15Y, P20Y
      
      If the temporal resolution is coarser than the temporal resolution of the time series, the layers will be aggregated with the aggregation method chosen below.

  pipeline@19:
    type: float?
    label: Spatial resolution
    doc: >
      Integer, spatial resolution of the rasters in the same units as the coordinate reference system (meters for projected reference systems and degrees for reference systems in lat long). 
      
      If this is left blank it will use the native resolution of the rasters. 
      
      If the spatial resolution is coarser than the native resolution of the rasters, the layers will be resampled with the resampling method chosen below.
    default: 0.008833

  pipeline@18:
    type:
      type: enum
      symbols:
        - near
        - bilinear
        - average
        - mode
        - cubic
        - cubicspline
        - lanczos
        - rms
        - min
        - max
        - sum
        - med
        - q1
        - q3
    label: Resampling method
    doc: >
      Resampling method used when rescaling and/or reprojecting the raster layers. See [gdalwarp](https://gdal.org/en/latest/programs/gdalwarp.html) for description.
      
      Will be ignored if not resampling.
    default: near

  pipeline@20:
    type:
      type: enum
      symbols:
        - first
        - min
        - max
        - mean
        - median
    label: Aggregation method
    doc: >
      Method used to aggregate items when layers combining over time.
      
      Will be ignored if not aggregating.
    default: first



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

          bash -c 'getPackedEnv "bilbi_indicators__bilbi_weighted_mean" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-terra, r-tidyverse]
          name: bilbi_indicators__bilbi_weighted_mean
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

  bilbi_indicators>bilbi_weighted_mean.yml@0:
    run: ../../tools/bilbi_indicators/bilbi_weighted_mean.cwl
    in:
      bilbi_indicator: data>loadFromStac.yml@1/rasters_out
      bilbi_denominator: data>loadFromStac.yml@2/rasters_out
      study_area: data>load_polygons.yml@25/polygon_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/bilbi_indicators__bilbi_weighted_mean' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/bilbi_indicators__bilbi_weighted_mean/0' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [summarised_values_out, time_series_plot_out]


  data>loadFromStac.yml@1:
    run: ../../tools/data/loadFromStac.cwl
    in:
      bbox_crs: pipeline@24
      stac_url: { default: https://stac.geobon.org/ }
      collections_items: { default: [csiro_beri] }
      t0: data>loadFromStac.yml@1|t0
      t1: data>loadFromStac.yml@1|t1
      temporal_res: data>loadFromStac.yml@1|temporal_res
      spatial_res: pipeline@19
      resampling: pipeline@18
      aggregation: pipeline@20
      study_area: data>load_polygons.yml@25/polygon_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac/1' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  data>loadFromStac.yml@2:
    run: ../../tools/data/loadFromStac.cwl
    in:
      bbox_crs: data>load_polygons.yml@25/bbox_crs_out
      stac_url: { default: https://stac.geobon.org/ }
      collections_items: { default: [csiro_denominator] }
      t0: { default: null }
      t1: { default: null }
      temporal_res: { default: null }
      spatial_res: pipeline@19
      resampling: pipeline@18
      aggregation: pipeline@20
      study_area: data>load_polygons.yml@25/polygon_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac/2' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  data>load_polygons.yml@25:
    run: ../../tools/data/load_polygons.cwl
    in:
      polygon_type: data>load_polygons.yml@25|polygon_type
      country_region_bbox: pipeline@24
      buffer: { default: 0.0 }
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__load_polygons' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__load_polygons/25' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [polygon_out, bbox_crs_out]


outputs:
  bilbi_indicators>bilbi_weighted_mean.yml@0|time_series_plot_out:
    type: File
    label: Time series plot
    doc: Plot of the geometric mean of the indicator over time in the study area of interest
    outputSource: bilbi_indicators>bilbi_weighted_mean.yml@0/time_series_plot_out

  bilbi_indicators>bilbi_weighted_mean.yml@0|summarised_values_out:
    type: File
    label: BERI summary
    doc: >
      Yearly weighted geometric mean of BERI in the study area polygon.
      
      
      The value, ranging from 0 to 1 represents the proportion of connected habitat expected to remain under climate change compared to what would exist without human modification or climate change.
    outputSource: bilbi_indicators>bilbi_weighted_mean.yml@0/summarised_values_out

  data>loadFromStac.yml@1|rasters_out:
    type: File[]
    label: Raster layers of indicator for each year
    doc: Output raster files in geotiff format.
    outputSource: data>loadFromStac.yml@1/rasters_out


cwlVersion: v1.2
class: Workflow

# To run this workflow:
# cwltool <path/url to cwl file> --envFolder="./env" [optional inputs] --environment="path/to/runner.env"
# envFolder will keep conda environments between runs.
# environment file is necessary when the script requires credentials.

label: Species Habitat Score
doc:
  - |
    Description:
    ## Introduction   
    The Species Habitat Index (SHI) is a component indicator for the Global Biodiversity Framework (GBF).  SHI tracks changes in ecological integrity by measuring the change in the quality and connectivity of habitats of species.  It is a composite of Species Habitat Scores (SHS), which measure the amount of suitable area for a single species of interest, relative to its total range size.  
    This pipeline measures the Species Habitat Score (SHS), for the species used as inputs. It uses the range maps, the elevation ranges and the habitat categories available from The International Union for Conservation of Nature (IUCN). Changes in the habitat are measured using the Global Forest Watch layers and soon other land cover layers will be added. For the specific case of Quebec it has range maps available from the Ministère de l’Environnement.  The outputs are a table with the changes in the area of the habitat by year requested and a graph with a timeseries of these values. Rasters of the habitat available for each year can also be requested.  
    ## Uses  
    SHI is an important indicator for assessing progress towards Goal A of the GBF, which calls for the enhanced integrity of natural ecosystems. [Read more about how SHI can be used to assess progress toward goal A](https://cdn.mol.org/static/files/indicators/habitat/WCMC-species_habitat_index-15Feb2022.pdf).  
    ## Pipeline limitations  
    Currently, the pipeline uses only Global Forest Watch data to measure change in habitat, so the pipeline is limited to calcualting SHS for forest species.  
    ## Before you start  
    To use this pipeline, you’ll need an [IUCN token](https://api.iucnredlist.org/users/sign_up) to access data on the International Union for Conservation of Nature (IUCN) species range polygons.
  - |
    Authors:
    Maria Isabel Arce-Plata (Pipeline development, https://orcid.org/0000-0003-4024-9268)
    Guillaume Larocque (Pipeline development, guillaume.larocque@mcgill.ca, https://orcid.org/0000-0002-5967-9156)
  - "External link: https://github.com/GEO-BON/biab-2.0/tree/main/scripts/SHI"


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
  pipeline@76:
    type: string[]?
    label: Species
    doc: >
      Scientific name of the species. Multiple species names can be specified, separated with a comma.
      
      The name must exactly match the name used by the chosen expert source range map seen later in the user inputs; synonyms and common names will not be found.
    default:
    - Myrmecophaga tridactyla

  pipeline@93:
    label: Bounding box and CRS
    doc: Select a country/region and a CRS to obtain the associated bounding box. Please ensure that the CRS matches the resolution.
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

  data>getAreaOfHabitat.yml@80|buff_size:
    type: int?
    label: Buffer for study area
    doc: Size of the buffer around the study area. If it is not defined it will be estimated as half of the total width of the study area.
    default: 0

  pipeline@90:
    type: File?
    label: Study area
    doc: >
      Custom polygon of study area used to mask output layers, in geopackage format (e.g. /userdata/studyarea.gpkg).   
      
      This input is for user's to input their own polygon rather than inputing a country/region.

  SHI>habitatChange_GFW.yml@67|t_0:
    type: int?
    label: Start year
    doc: Year where the analysis should start. Starts in 2000, check the time interval available for the Global Forest Watch data at https://stac.geobon.org/collections/gfw-lossyear.
    default: 2000

  SHI>habitatChange_GFW.yml@67|t_n:
    type: int?
    label: End year
    doc: Year where the analysis should end (it should be later than Initial time). It should be inside the time interval for the Global Forest Watch data at https://stac.geobon.org/collections/gfw-lossyear.
    default: 2020

  SHI>habitatChange_GFW.yml@67|time_step:
    type: int?
    label: Time step
    doc: Temporal resolution for analysis given in number of years. To get values for the end year, time step should fit evenly into the given analysis range.
    default: 10

  data>getAreaOfHabitat.yml@80|range_map_type:
    type:
      type: enum
      symbols:
        - Polygon
        - Raster
        - Both
    label: Type of range map
    doc: Select type of range map according to the type of the source file: 1) polygon, 2) raster, 3) an intersection between the raster and polygon files.
    default: Polygon

  pipeline@77:
    type:
      type: enum
      symbols:
        - MOL
        - IUCN
        - QC
    label: Source of expert range map
    doc: >
      Source of the expert range map for the species. The options are:
      Map of Life (MOL), International union for conservation of nature (IUCN) and range maps from the Ministère de l’Environnement du Québec (QC).
      
      Check that your species is listed in the source's lookup table before running:
      
        - IUCN (International Union for Conservation of Nature): mammals, amphibians, reptiles and some plants (only plants with digitised IUCN range maps).
        [Species list (column "binomial")](https://object-arbutus.alliancecan.ca/86e1f3d5df8442d39450533329f621ae:stac/IUCN_rangemaps/iucn_fid_binomials.csv)
      
        - MOL (Map of Life): mammals only.
        [Species list (column "sciname")](https://object-arbutus.alliancecan.ca/86e1f3d5df8442d39450533329f621ae:stac/mol_range_maps/mol_mammals.csv)
      
        - QC (Ministère de l'Environnement du Québec): mammals, reptiles and amphibians, Québec extent only. Type names without accents.
        [Species list (column "NOM_SCIENT")](https://object-arbutus.alliancecan.ca/86e1f3d5df8442d39450533329f621ae:stac/qc_range_maps/qc_range_maps.csv)
      
        Birds are not currently available from any source.
    default: IUCN

  data>getAreaOfHabitat.yml@80|r_range_map:
    type: File[]?
    label: Range map (raster)
    doc: Raster with expected area for the species if choosing option "Raster"
    default:
    - null

  SHI>habitatChange_GFW.yml@67|min_forest:
    type: int[]?
    label: Minimum forest cover percentage
    doc: Minimum tree cover percentage required for each species, based on suitable habitat of the species. Acts as a filter for the Global Forest Watch Data. If not available, use Map of Life Values (e.g. [https://mol.org/species/range/Saguinus_oedipus])
    default:
    - 50

  SHI>habitatChange_GFW.yml@67|max_forest:
    type: int[]?
    label: Maximum forest cover percentage
    doc: Maximum tree cover percentage required for each species, based on suitable habitat of the species. Acts as a filter for the Global Forest Watch Data. If not available, use Map of Life Values (e.g. [https://mol.org/species/range/Saguinus_oedipus])
    default:
    - 100

  pipeline@79:
    type: int?
    label: Spatial resolution
    doc: >
      Integer, spatial resolution of the rasters in the same units as the coordinate reference system (meters for projected reference systems and degrees for reference systems in lat long). 
      
      If this is left blank it will use the native resolution of the rasters. 
      
      If the spatial resolution is coarser than the native resolution of the rasters, the layers will be resampled with the resampling method chosen below.
    default: 1000

  data>getAreaOfHabitat.yml@80|elevation_filter:
    type:
      type: enum
      symbols:
        - Yes
        - No
    label: Filter by elevation
    doc: If 'yes' an elevation filter using IUCN information is applied, if 'no' the range map is taken as the area of habitat.
    default: 'Yes'

  data>getAreaOfHabitat.yml@80|elev_buffer:
    type: int?
    label: Elevation buffer
    doc: Elevation buffer in meters to add (or substract) to the reported species elevation range. Default is zero. Positive values will increase the range in that value in meters and negative values will reduce the range in that value.

  data>loadFromStac.yml@84|resampling:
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
    doc: Resampling method used when rescaling and/or reprojecting the raster layers. See [gdalwarp](https://gdal.org/en/latest/programs/gdalwarp.html) for description.
    default: near

  data>loadFromStac.yml@84|aggregation:
    type:
      type: enum
      symbols:
        - first
        - min
        - max
        - mean
        - median
    label: Aggregation method
    doc: Method used to aggregate items when layers combining over time.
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

          bash -c 'getPackedEnv "data__getRangeMap" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-dplyr, r-tidyr, r-purrr, r-sf, r-stringr]
          name: data__getRangeMap
          "' || exit 1
          
          bash -c 'getPackedEnv "SHI__habitatChange_GFW" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-dplyr, r-tidyr, r-purrr, r-terra, r-stars, r-sf, r-readr,
            r-geodata, r-gdalcubes, r-rredlist, r-stringr, r-tmaptools, r-ggplot2, r-rstac,
            r-lubridate, r-RCurl]
          name: SHI__habitatChange_GFW
          "' || exit 1
          
          bash -c 'getPackedEnv "data__getAreaOfHabitat" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-rstac, r-dplyr, r-tidyr, r-purrr, r-terra, r-stars, r-sf,
            r-readr, r-geodata, r-gdalcubes, r-rredlist=1.0.0, r-stringr, r-httr2, r-geojsonsf,
            r-sp, r-lwgeom]
          name: data__getAreaOfHabitat
          "' || exit 1
          
          bash -c 'getPackedEnv "data__loadFromStac" "channels: [conda-forge, r]
          dependencies: [libgdal, r-lubridate, proj, r-proj, r-gdalcubes=0.7.4, r-rstac, r-dplyr,
            r-rcurl, r-rjson, r-sf, r-stars, r-terra]
          name: data__loadFromStac
          "' || exit 1
          
          bash -c 'getPackedEnv "data__getCountryPolygon" "channels: [conda-forge, r]
          dependencies: [r-rjson, r-jsonlite, r-sf, r-remotes, r-dplyr, r-countrycode, r-httr2,
            r-jsonlite]
          name: data__getCountryPolygon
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

  data>getRangeMap.yml@65:
    run: ../../tools/data/getRangeMap.cwl
    in:
      species: pipeline@76
      expert_source: pipeline@77
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getRangeMap' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getRangeMap/65' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [sf_range_map_out]


  SHI>habitatChange_GFW.yml@67:
    run: ../../tools/SHI/habitatChange_GFW.cwl
    in:
      spat_res: pipeline@79
      crs: pipeline@93
      species: pipeline@76
      r_area_of_habitat: data>getAreaOfHabitat.yml@80/r_area_of_habitat_out
      sf_bbox: data>getAreaOfHabitat.yml@80/sf_bbox_out
      min_forest: SHI>habitatChange_GFW.yml@67|min_forest
      max_forest: SHI>habitatChange_GFW.yml@67|max_forest
      t_0: SHI>habitatChange_GFW.yml@67|t_0
      t_n: SHI>habitatChange_GFW.yml@67|t_n
      time_step: SHI>habitatChange_GFW.yml@67|time_step
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SHI__habitatChange_GFW' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/SHI__habitatChange_GFW/67' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [img_shs_map_out, r_habitat_by_tstep_out, img_shs_timeseries_out, df_shs_out, df_shs_tidy_out, habitat_change_map_out]


  data>getAreaOfHabitat.yml@80:
    run: ../../tools/data/getAreaOfHabitat.cwl
    in:
      spat_res: pipeline@79
      crs: pipeline@93
      study_area: pipeline@90
      country_region_polygon: data>getCountryPolygon.yml@92/country_region_polygon_out
      buff_size: data>getAreaOfHabitat.yml@80|buff_size
      species: pipeline@76
      range_map_type: data>getAreaOfHabitat.yml@80|range_map_type
      sf_range_map: data>getRangeMap.yml@65/sf_range_map_out
      r_range_map: data>getAreaOfHabitat.yml@80|r_range_map
      elevation_filter: data>getAreaOfHabitat.yml@80|elevation_filter
      elev_buffer: data>getAreaOfHabitat.yml@80|elev_buffer
      rasters: data>loadFromStac.yml@84/rasters_out
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getAreaOfHabitat' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getAreaOfHabitat/80' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [r_area_of_habitat_out, sf_bbox_out, df_aoh_areas_out]


  data>loadFromStac.yml@84:
    run: ../../tools/data/loadFromStac.cwl
    in:
      bbox_crs: pipeline@93
      stac_url: { default: https://stac.geobon.org/ }
      collections_items: { default: [earthenv_topography|elevation_min, earthenv_topography|elevation_max] }
      t0: { default: null }
      t1: { default: null }
      temporal_res: { default: null }
      spatial_res: pipeline@79
      resampling: data>loadFromStac.yml@84|resampling
      aggregation: data>loadFromStac.yml@84|aggregation
      study_area: pipeline@90
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__loadFromStac/84' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [rasters_out]


  data>getCountryPolygon.yml@92:
    run: ../../tools/data/getCountryPolygon.cwl
    in:
      bbox_crs: pipeline@93
      envFolder:
        source: preparePackedEnvs/envFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getCountryPolygon' } : null)"
      envFolderWritable:
        default: false
      runFolder:
        source: runFolder
        valueFrom: "$(self ? { class: 'Directory', location: self.location + '/data__getCountryPolygon/92' } : null)"
      environment: prepareRunnerEnv/environmentFile
      condaPackURL: condaPackURL
      scripts_root: scripts_root
    out: [country_out, region_out, country_region_polygon_out]


outputs:
  SHI>habitatChange_GFW.yml@67|img_shs_map_out:
    type: File[]
    label: SHS map
    doc: Figure showing a map with changes in the habitat for the time range for each species.
    outputSource: SHI>habitatChange_GFW.yml@67/img_shs_map_out

  SHI>habitatChange_GFW.yml@67|df_shs_out:
    type: File[]
    label: SHS table
    doc: A TSV (Tab Separated Values) file containing Area Score, Connectivity Score and SHS by time step for each species. Percentage of change, 100% being equal to the reference year.
    outputSource: SHI>habitatChange_GFW.yml@67/df_shs_out

  SHI>habitatChange_GFW.yml@67|img_shs_timeseries_out:
    type: File[]
    label: SHS time series
    doc: Figure showing a time series of SHS values per time step for each species.
    outputSource: SHI>habitatChange_GFW.yml@67/img_shs_timeseries_out

  SHI>habitatChange_GFW.yml@67|habitat_change_map_out:
    type: File[]
    label: SHS Map (raster)
    doc: Figure showing a map with changes in the habitat for the time range for each species (raster).
    outputSource: SHI>habitatChange_GFW.yml@67/habitat_change_map_out

  SHI>habitatChange_GFW.yml@67|r_habitat_by_tstep_out:
    type: File[]
    label: Habitat by time step
    doc: Raster of habitat by time step.
    outputSource: SHI>habitatChange_GFW.yml@67/r_habitat_by_tstep_out


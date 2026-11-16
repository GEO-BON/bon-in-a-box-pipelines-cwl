{
    "$graph": [
        {
            "class": "CommandLineTool",
            "label": "Get tree canopy cover over time",
            "doc": [
                "Description:\nThis Script loads Tree Canopy Cover and forest Cover loss from STAC, crops rasters to the study area, and returns a stack of rasters describing forest presence/absence over time.\n",
                "Authors:\nSimon Pahls\nOliver Selmoni\n"
            ],
            "requirements": [
                {
                    "dockerPull": "ghcr.io/geo-bon/bon-in-a-box-pipelines/runner-conda-cwl:sha-5f300f2",
                    "class": "DockerRequirement"
                },
                {
                    "envDef": [
                        {
                            "envValue": "/opt/conda/envs:/tmp/conda-env-yml/envs",
                            "envName": "CONDA_ENVS_PATH"
                        },
                        {
                            "envValue": "$(inputs.condaPackURL)",
                            "envName": "CONDA_PACK_URL"
                        },
                        {
                            "envValue": "/tmp/conda-env-yml/pkgs",
                            "envName": "CONDA_PKGS_DIRS"
                        },
                        {
                            "envValue": "$(inputs.runFolder ? inputs.runFolder.path : runtime.outdir)",
                            "envName": "OUTPUT_LOCATION"
                        },
                        {
                            "envValue": "1",
                            "envName": "PYTHONUNBUFFERED"
                        },
                        {
                            "envValue": "/scripts",
                            "envName": "SCRIPT_LOCATION"
                        },
                        {
                            "envValue": "$(inputs.scriptPath)",
                            "envName": "SCRIPT_PATH"
                        },
                        {
                            "envValue": "/script-stubs",
                            "envName": "SCRIPT_STUBS_LOCATION"
                        },
                        {
                            "envValue": "/userdata",
                            "envName": "USERDATA_LOCATION"
                        }
                    ],
                    "class": "EnvVarRequirement"
                },
                {
                    "listing": "${\n  return (\n    inputs.envFolder\n      ? [{\n          entry: inputs.envFolder,\n          entryname: \"/conda-envs\",\n          writable: inputs.envFolderWritable\n        }]\n      : []\n  ).concat(\n    inputs.environment\n      ? [{ entry: inputs.environment, entryname: \"/runner.env\" }]\n      : []\n  ).concat(\n    inputs.runFolder\n      ? [{ entry: inputs.runFolder, writable: true }]\n      : []\n  ).concat( // For debugging, overrides /scripts\n    inputs.scripts_root\n      ? [{ entry: inputs.scripts_root, entryname: \"/scripts\" }]\n      : []\n  );\n}\n",
                    "class": "InitialWorkDirRequirement"
                },
                {
                    "expressionLib": [
                        "function extractOutput(outputFiles, key) {\n  if (!outputFiles || outputFiles.length === 0) return null;\n  var value = JSON.parse(outputFiles[0].contents)[key]\n  if (value === undefined) return null\n\n  if(inputs.runFolder != null) {\n    if(Array.isArray(value)) {\n      value = value.map(function (item) {\n        if(typeof item.replace === \"function\")\n          return item.replace(inputs.runFolder.path, runtime.outdir);\n        else return item\n      });\n    } else if(typeof value.replace === \"function\") {\n      value = value.replace(inputs.runFolder.path, runtime.outdir);\n    }\n  }\n  return value;\n}\n"
                    ],
                    "class": "InlineJavascriptRequirement"
                },
                {
                    "inplaceUpdate": true,
                    "class": "InplaceUpdateRequirement"
                },
                {
                    "networkAccess": true,
                    "class": "NetworkAccess"
                },
                {
                    "ramMin": 5120,
                    "class": "ResourceRequirement"
                }
            ],
            "baseCommand": [
                "bash",
                "-c"
            ],
            "arguments": [
                "log=$OUTPUT_LOCATION/logs.txt\nrm -f $log\ntouch \"$log\"\ntail -f \"$log\" &\ntailPid=$!\ncleanupTail() {\n  kill \"$tailPid\" 2>/dev/null\n  wait \"$tailPid\" 2>/dev/null\n}\ntrap cleanupTail EXIT\n\nmkdir -p /tmp/conda-env-yml/pkgs /tmp/conda-env-yml/envs\n\ncat > \"$OUTPUT_LOCATION/input.json\" <<'JSON'\n${\n  return JSON.stringify({\n    population_polygons: inputs.population_polygons ? inputs.population_polygons.path : null,\n    res: inputs.res,\n    yoi: inputs.yoi,\n  }, null, 2);\n}\nJSON\necho \"Running in $OUTPUT_LOCATION\" >> \"$log\"\necho \"Inputs:\" >> \"$log\"\ncat \"$OUTPUT_LOCATION/input.json\" >> \"$log\"\n\nsource $SCRIPT_STUBS_LOCATION/system/condaEnvironment.sh $OUTPUT_LOCATION \"rbase\" \\\n\"\" /conda-envs \"$CONDA_PACK_URL\" >> \"$log\" 2>&1\n\nRscript \\\n  $SCRIPT_STUBS_LOCATION/system/scriptWrapper.R \\\n  $OUTPUT_LOCATION \\\n  \"$SCRIPT_LOCATION/$SCRIPT_PATH\" \\\n  >> \"$log\" 2>&1\nscriptExitCode=$?\necho \"Script exited with code $scriptExitCode\" >> \"$log\"\n\nif [[ \"$OUTPUT_LOCATION\" != \"$(runtime.outdir)\" ]]; then\n  echo \"Copying results from run folder to CWL output directory\" >> \"$log\"\n  cp -a \"$OUTPUT_LOCATION\"/. \"$(runtime.outdir)\"/\nfi\n\nsource $SCRIPT_STUBS_LOCATION/system/condaPackEnvironment.sh rbase /conda-envs >> \"$log\" 2>&1\n\nexit \"$scriptExitCode\"\n"
            ],
            "inputs": [
                {
                    "type": "string",
                    "doc": "Base URL to check for conda-pack environments.",
                    "default": "https://object-arbutus.alliancecan.ca/swift/v1/3857940e33774dca8ae21e4999fe402e/conda-pack/",
                    "id": "#get_TCY.cwl/condaPackURL"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Folder for conda-pack to export environments. This avoids downloading/resolving the same environment multiple times.",
                    "id": "#get_TCY.cwl/envFolder"
                },
                {
                    "type": "boolean",
                    "doc": "Whether the envFolder should be writable. If false, the folder will be mounted read-only. In that case, the conda environment needs to be present as an unpacked conda-pack beforehand otherwise the script can't run. envFolderWritable must be false when running in a workflow, but can be true when ran as an individual tool.",
                    "default": true,
                    "id": "#get_TCY.cwl/envFolderWritable"
                },
                {
                    "type": [
                        "null",
                        "File"
                    ],
                    "doc": "Optional. BON in a Box runner.env file, necessary for scripts requiring credentials. If not provided, an empty one will be used. An example file is provided at https://github.com/GEO-BON/bon-in-a-box-pipelines/blob/main/runner-sample.env Note that server configurations do not apply when running as CWL, only the top part of the file is relevant.",
                    "id": "#get_TCY.cwl/environment"
                },
                {
                    "type": [
                        "null",
                        "File"
                    ],
                    "label": "Polygons of populations",
                    "doc": "Path to geojson file storing polygons of populations.",
                    "default": "/userdata/population_polygons.geojson",
                    "id": "#get_TCY.cwl/population_polygons"
                },
                {
                    "type": [
                        "null",
                        "float"
                    ],
                    "label": "Resolution of tree cover map",
                    "doc": "Desired resolution for tree cover map, will be obtained via resampling. To be specified in decimal degrees (0.01 ~ 1 km). Minimal value 0.001 (~100m).",
                    "default": 0.01,
                    "id": "#get_TCY.cwl/res"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Optional. This folder will keep the input.json, output.json, logs.txt, and any other file saved by the script. If left blank, a temporary folder will be used and discarded after the run.",
                    "id": "#get_TCY.cwl/runFolder"
                },
                {
                    "type": "string",
                    "doc": "Path to the script, relative to scripts root.",
                    "default": "GFS_IndicatorsTool/get_TCY.R",
                    "id": "#get_TCY.cwl/scriptPath"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Root folder for scripts. Use this to override the image's scripts while debugging.",
                    "id": "#get_TCY.cwl/scripts_root"
                },
                {
                    "type": [
                        "null",
                        {
                            "type": "array",
                            "items": "int"
                        }
                    ],
                    "label": "Years of interest",
                    "doc": "List of years for which tree cover should be extracted (maximum range 2000 - 2023).",
                    "default": [
                        2000,
                        2005,
                        2010,
                        2015,
                        2020
                    ],
                    "id": "#get_TCY.cwl/yoi"
                }
            ],
            "id": "#get_TCY.cwl",
            "outputs": [
                {
                    "type": "File",
                    "outputBinding": {
                        "glob": "logs.txt"
                    },
                    "id": "#get_TCY.cwl/logs"
                },
                {
                    "type": "File",
                    "label": "Tree cover year-by-year",
                    "doc": "Tif file of year-by-year tree cover, cropped to bbox extent",
                    "outputBinding": {
                        "glob": "output.json",
                        "loadContents": true,
                        "outputEval": "${\n  var value = extractOutput(self, \"tcyy\");\n  if (value === null) return null;\n  return { class: \"File\", location: \"file://\" + value };\n}\n"
                    },
                    "id": "#get_TCY.cwl/tcyy_out"
                },
                {
                    "type": {
                        "type": "array",
                        "items": "string"
                    },
                    "label": "Years with tree cover information",
                    "doc": "List of years for which tree cover information is available.",
                    "outputBinding": {
                        "glob": "output.json",
                        "loadContents": true,
                        "outputEval": "${\n  var value = extractOutput(self, \"time_points\");\n  if (value === null) return null;\n  var items = Array.isArray(value) ? value : [value];\n  return items.map(function (value) {\n    return value;\n  });\n}\n"
                    },
                    "id": "#get_TCY.cwl/time_points_out"
                }
            ]
        },
        {
            "class": "Workflow",
            "label": "Get GFW forest cover change 2000-2023",
            "doc": [
                "Description:\nComponent of the Genes from Space tool. Given an area of interest, the tool creates a raster stack describing forest habitat presence for the years of interest (maximum range: from 2000 to 2023). Forest habitat presence made available by the Global Forest Watch (https://www.globalforestwatch.org/)\n",
                "Lifecycle tag: subpipeline.",
                "Authors:\nOliver Selmoni (oliver.selmoni@gmail.com)\n",
                "External link: https://teams.issibern.ch/genesfromspace/",
                "References:\nSchuman et al., EcoEvoRxiv.\nnull\n\nHansen et al., Science (2013)\nnull\n"
            ],
            "requirements": [
                {
                    "class": "InlineJavascriptRequirement"
                },
                {
                    "class": "MultipleInputFeatureRequirement"
                },
                {
                    "class": "StepInputExpressionRequirement"
                }
            ],
            "inputs": [
                {
                    "type": [
                        "null",
                        "File"
                    ],
                    "label": "Polygons of populations",
                    "doc": "Path to geojson file storing polygons of populations.",
                    "default": "/userdata/populations.geojson",
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23|population_polygons"
                },
                {
                    "type": [
                        "null",
                        "float"
                    ],
                    "label": "Resolution of tree cover map",
                    "doc": "Desired resolution for tree cover map, will be obtained via resampling. To be specified in decimal degrees (0.01 ~ 1 km). Minimal value 0.001 (~100m).",
                    "default": 0.01,
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23|res"
                },
                {
                    "type": [
                        "null",
                        {
                            "type": "array",
                            "items": "int"
                        }
                    ],
                    "label": "Years of interest",
                    "doc": "List of years for which tree cover should be extracted (maximum range 2000 - 2023).",
                    "default": [
                        2000,
                        2005,
                        2010,
                        2015,
                        2020
                    ],
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23|yoi"
                },
                {
                    "type": "string",
                    "doc": "Base URL to check for conda-pack environments.",
                    "default": "https://object-arbutus.alliancecan.ca/swift/v1/3857940e33774dca8ae21e4999fe402e/conda-pack/",
                    "id": "#main/condaPackURL"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Optional folder for conda-pack environments, allowing reuse between runs. If omitted, environments are prepared in a CWL-managed temporary directory and shared between steps for this run only.",
                    "id": "#main/envFolder"
                },
                {
                    "type": [
                        "null",
                        "string"
                    ],
                    "doc": "Optional. URL (http/https) or file:// URI pointing to a BON in a Box runner.env file, necessary for scripts requiring credentials. If not provided, an empty one will be used. Relative paths are not supported. An example file is provided at https://github.com/GEO-BON/bon-in-a-box-pipelines/blob/main/runner-sample.env Note that server configurations do not apply when running as CWL, only the top part of the file is relevant.",
                    "id": "#main/environment"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Optional. This folder will keep the input.json, output.json, logs.txt, and any other file saved by the script. If left blank, a temporary folder will be used and discarded after the run.",
                    "id": "#main/runFolder"
                },
                {
                    "type": [
                        "null",
                        "Directory"
                    ],
                    "doc": "Root folder for scripts. Use this to override the image's scripts while debugging.",
                    "id": "#main/scripts_root"
                }
            ],
            "steps": [
                {
                    "run": "#get_TCY.cwl",
                    "in": [
                        {
                            "source": "#main/condaPackURL",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/condaPackURL"
                        },
                        {
                            "source": "#main/prepareRunnerEnv/environmentFile",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/environment"
                        },
                        {
                            "source": "#main/GFS_IndicatorsTool>get_TCY.yml@23|population_polygons",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/population_polygons"
                        },
                        {
                            "source": "#main/GFS_IndicatorsTool>get_TCY.yml@23|res",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/res"
                        },
                        {
                            "source": "#main/runFolder",
                            "valueFrom": "$(self ? { class: 'Directory', location: self.location + '/GFS_IndicatorsTool__get_TCY/23' } : null)",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/runFolder"
                        },
                        {
                            "source": "#main/scripts_root",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/scripts_root"
                        },
                        {
                            "source": "#main/GFS_IndicatorsTool>get_TCY.yml@23|yoi",
                            "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23/yoi"
                        }
                    ],
                    "out": [
                        "#main/GFS_IndicatorsTool>get_TCY.yml@23/tcyy_out",
                        "#main/GFS_IndicatorsTool>get_TCY.yml@23/time_points_out"
                    ],
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23"
                },
                {
                    "run": {
                        "class": "CommandLineTool",
                        "requirements": [
                            {
                                "dockerPull": "ghcr.io/geo-bon/bon-in-a-box-pipelines/runner-conda-cwl:sha-5f300f2",
                                "class": "DockerRequirement"
                            },
                            {
                                "envDef": [
                                    {
                                        "envValue": "/opt/conda/envs:/conda-env-yml/envs",
                                        "envName": "CONDA_ENVS_PATH"
                                    },
                                    {
                                        "envValue": "$(inputs.condaPackURL)",
                                        "envName": "CONDA_PACK_URL"
                                    },
                                    {
                                        "envValue": "/conda-env-yml/pkgs",
                                        "envName": "CONDA_PKGS_DIRS"
                                    },
                                    {
                                        "envValue": "$(inputs.runFolderWrite ? inputs.runFolderWrite.path : runtime.outdir)",
                                        "envName": "OUTPUT_LOCATION"
                                    },
                                    {
                                        "envValue": "$(inputs.envFolderWrite ? inputs.envFolderWrite.path : runtime.outdir + '/packed-envs')",
                                        "envName": "PACKED_ENVS_LOCATION"
                                    },
                                    {
                                        "envValue": "/script-stubs",
                                        "envName": "SCRIPT_STUBS_LOCATION"
                                    }
                                ],
                                "class": "EnvVarRequirement"
                            },
                            {
                                "listing": "${\n  return [\n    {\n      entry: inputs.envFolderWrite || { \"class\": \"Directory\", \"listing\": [] },\n      entryname: \"packed-envs\",\n      writable: true\n    },\n    {\n      entry: { \"class\": \"Directory\", \"basename\": \"conda-env-yml\", \"listing\": [] },\n      entryname: \"/conda-env-yml\",\n      writable: true\n    }\n  ].concat(\n    inputs.runFolderWrite\n      ? [{ entry: inputs.runFolderWrite, writable: true }]\n      : []\n  );\n}\n",
                                "class": "InitialWorkDirRequirement"
                            },
                            {
                                "class": "InlineJavascriptRequirement"
                            },
                            {
                                "inplaceUpdate": true,
                                "class": "InplaceUpdateRequirement"
                            },
                            {
                                "networkAccess": true,
                                "class": "NetworkAccess"
                            }
                        ],
                        "baseCommand": [
                            "bash",
                            "-c"
                        ],
                        "arguments": [
                            "echo \"Exporting all environments\"\nmkdir -p \"$OUTPUT_LOCATION\" \"$CONDA_PKGS_DIRS\" /conda-env-yml/envs || exit 1\n\nfunction getPackedEnv {\n  condaEnvName=$1\n  condaEnvYml=$2\n  # We use a dedicated env folder to avoid copying the whole env folder between steps in a k8 context\n  dedicatedEnvFolder=\"$PACKED_ENVS_LOCATION/$condaEnvName\"\n  mkdir -p \"$dedicatedEnvFolder\" || return 1\n\n  echo \"Exporting $condaEnvName...\"\n  source $SCRIPT_STUBS_LOCATION/system/condaEnvironment.sh \"$OUTPUT_LOCATION\" \"$condaEnvName\" \\\n    \"$condaEnvYml\" \"$dedicatedEnvFolder\" \"$CONDA_PACK_URL\" --noActivate || return 1\n  source $SCRIPT_STUBS_LOCATION/system/condaPackEnvironment.sh \"$condaEnvName\" \"$dedicatedEnvFolder\" || return 1\n  echo \"Done.\"\n}\nexport -f getPackedEnv\n"
                        ],
                        "inputs": [
                            {
                                "type": "string",
                                "id": "#main/preparePackedEnvs/run/condaPackURL"
                            },
                            {
                                "type": [
                                    "null",
                                    "Directory"
                                ],
                                "id": "#main/preparePackedEnvs/run/envFolderWrite"
                            },
                            {
                                "type": [
                                    "null",
                                    "Directory"
                                ],
                                "id": "#main/preparePackedEnvs/run/runFolderWrite"
                            }
                        ],
                        "outputs": [
                            {
                                "type": "Directory",
                                "outputBinding": {
                                    "glob": "packed-envs"
                                },
                                "id": "#main/preparePackedEnvs/run/envFolder"
                            }
                        ]
                    },
                    "in": [
                        {
                            "source": "#main/condaPackURL",
                            "id": "#main/preparePackedEnvs/condaPackURL"
                        },
                        {
                            "source": "#main/envFolder",
                            "id": "#main/preparePackedEnvs/envFolderWrite"
                        },
                        {
                            "source": "#main/runFolder",
                            "valueFrom": "$({ class: 'Directory', location: (self ? self.location : '/tmp/cwl' ) + '/preparePackedEnvs' })",
                            "id": "#main/preparePackedEnvs/runFolder"
                        }
                    ],
                    "out": [
                        "#main/preparePackedEnvs/envFolder"
                    ],
                    "id": "#main/preparePackedEnvs"
                },
                {
                    "doc": "Copy or download environment file (runner.env) into a CWL output. This step is a patch to go around issue https://github.com/common-workflow-language/cwltool/issues/1842.",
                    "when": "$(inputs.environment != null)",
                    "in": [
                        {
                            "source": "#main/environment",
                            "id": "#main/prepareRunnerEnv/environment"
                        }
                    ],
                    "out": [
                        "#main/prepareRunnerEnv/environmentFile"
                    ],
                    "run": {
                        "class": "CommandLineTool",
                        "requirements": [
                            {
                                "envDef": [
                                    {
                                        "envValue": "$(inputs.environment)",
                                        "envName": "RUNNER_ENV_URI"
                                    }
                                ],
                                "class": "EnvVarRequirement"
                            },
                            {
                                "class": "InlineJavascriptRequirement"
                            },
                            {
                                "networkAccess": true,
                                "class": "NetworkAccess"
                            }
                        ],
                        "baseCommand": [
                            "sh",
                            "-c"
                        ],
                        "arguments": [
                            "echo \"Preparing runner.env...\"\n\ncase \"$RUNNER_ENV_URI\" in\n  http://*|https://*|file://*)\n    if ! curl -fsSL \"$RUNNER_ENV_URI\" -o runner.env; then\n      echo \"ERROR: failed to download runner.env from $RUNNER_ENV_URI\" >&2\n      exit 1\n    fi\n\n    if ! . ./runner.env; then\n      echo \"ERROR: failed to source runner.env\" >&2\n      exit 1\n    fi\n    ;;\n  *)\n    echo \"ERROR: environment file input, BON in a Box's \"runner.env\", was not provided as an URI.\" >&2\n    echo \"Please use the format file:// or https://\" >&2\n    exit 1\n    ;;\nesac\n"
                        ],
                        "inputs": [
                            {
                                "type": "string",
                                "id": "#main/prepareRunnerEnv/run/environment"
                            }
                        ],
                        "outputs": [
                            {
                                "type": [
                                    "null",
                                    "File"
                                ],
                                "outputBinding": {
                                    "glob": "runner.env"
                                },
                                "id": "#main/prepareRunnerEnv/run/environmentFile"
                            }
                        ]
                    },
                    "id": "#main/prepareRunnerEnv"
                }
            ],
            "outputs": [
                {
                    "type": "File",
                    "label": "Tree cover year-by-year",
                    "doc": "Tif file of year-by-year tree cover, cropped to bbox extent",
                    "outputSource": "#main/GFS_IndicatorsTool>get_TCY.yml@23/tcyy_out",
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23|tcyy_out"
                },
                {
                    "type": {
                        "type": "array",
                        "items": "string"
                    },
                    "label": "Years with tree cover information",
                    "doc": "List of years for which tree cover information is available.",
                    "outputSource": "#main/GFS_IndicatorsTool>get_TCY.yml@23/time_points_out",
                    "id": "#main/GFS_IndicatorsTool>get_TCY.yml@23|time_points_out"
                }
            ],
            "id": "#main"
        }
    ],
    "cwlVersion": "v1.2"
}

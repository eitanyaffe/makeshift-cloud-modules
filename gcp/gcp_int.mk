units:=gcp_dsub.mk gcp_env.mk gcp_sync.mk gcp_image.mk gcp_buckets.mk gcp_download.mk \
gcp_purge.mk gcp_logs.mk gcp_tools.mk

GCP_VER?=v1.00
$(call _register_module,gcp,GCP_VER,$(units))

# json key file
GCP_KEY_FILE?=$(if $(GOOGLE_APPLICATION_CREDENTIALS),$(GOOGLE_APPLICATION_CREDENTIALS),$(MAKESHIFT_ROOT)/keys/makeshift.json)

GCP_PIPELINE_RELATIVE_DIR:=$(subst $(MAKESHIFT_ROOT)/,,$(CURDIR))

###############################################################################################
# makeshift bucket
###############################################################################################

# makeshift code
GCP_MAKESHIFT_BUCKET_BASE?=ms-$(GCP_PROJECT_ID)-$(PIPELINE_NAME)-code
GCP_MAKESHIFT_BUCKET?=gs://$(GCP_MAKESHIFT_BUCKET_BASE)

# project config files
GCP_MAKESHIFT_CONFIG_BUCKET_BASE?=ms-$(GCP_PROJECT_ID)-$(PROJECT_NAME)-config
GCP_MAKESHIFT_CONFIG_BUCKET?=gs://$(GCP_MAKESHIFT_CONFIG_BUCKET_BASE)

# pipeline compiled programs
BINARY_BUCKET?=gs://ms-$(GCP_PROJECT_ID)-$(PIPELINE_NAME)-bin

# explicitely include all relevant modules
GCP_MAKESHIFT_MODULES?=par gcp

GCP_MAKESHIFT_EXTRA?=

###############################################################################################
# account details
###############################################################################################

# default dsub regions
GCP_REGION?=us-west1
GCP_ZONE?=$(GCP_REGION)-a

# default bucket location
GCP_LOCATION?=us-west1

###############################################################################################
# mdocker image
###############################################################################################

GCP_IMAGE_BASE?=mdocker-metagenomics
GCP_UBUNTU_VER?=22.04
GCP_PLATFORM?=linux/amd64

GCP_IMAGE_NAME?=$(GCP_IMAGE_BASE)-$(GCP_UBUNTU_VER)
GCP_GCR_HOSTNAME?=gcr.io
# image reference is version-tagged so each config pins a specific image (see
# MAKESHIFT_PATTERNS.md §19). without the tag every pull resolved to :latest, causing silent
# drift across configs that pin different GCP_IMAGE_VER values.
GCP_GCR_IMAGE_PATH?=$(GCP_GCR_HOSTNAME)/$(GCP_PROJECT_ID)/$(GCP_IMAGE_NAME):$(GCP_IMAGE_VER)

# service account used for pushing mdocker to GCR. keeps pushes working across
# stanford workspace reauth expiries (user tokens expire; SA tokens don't).
GCP_PUSH_ACCOUNT?=makeshift@$(GCP_PROJECT_ID).iam.gserviceaccount.com

# per-image assets (Dockerfile, entrypoint scripts, tools_versions.sh, etc.)
GCP_CONTAINER_DIR?=$(_md)/containers/$(GCP_IMAGE_NAME)

# mdocker image version: bump when the Dockerfile actually changes tool behavior
# (see modules/dev/MAKESHIFT_PATTERNS.md sec 20 for the bump policy).
GCP_IMAGE_VER?=v1.11

GCP_DOCKERHUB_BASE?=eitanyaffe
GCP_DOCKERHUB_IMAGE?=$(GCP_DOCKERHUB_BASE)/$(GCP_IMAGE_NAME):$(GCP_IMAGE_VER)

# GCP_DSUB_PROVIDER?=google-cls-v2
GCP_DSUB_PROVIDER?=google-batch

###############################################################################################
# basic input/output dirs
###############################################################################################

GCP_MOUNT_BASE_DIR?=/makeshift-mnt

# root of input and output
INPUT_DIR?=$(GCP_MOUNT_BASE_DIR)/input
OUTPUT_DIR?=$(GCP_MOUNT_BASE_DIR)/output

# makeshift binary files
BIN_DIR?=$(GCP_MOUNT_BASE_DIR)/bin

###############################################################################################
# mount buckets
###############################################################################################

# relevant when creating bucket
GCP_CLASS?=standard

# full bucket path to mount
GCP_MOUNT_BUCKET?=gs://$(USER)-test-bucket

# variable name of mounted path
GCP_MOUNT_VAR?=OUTPUT_DIR

# multiple mounts supported using classes
$(call _class,gmount,GCP_MOUNT_BUCKET GCP_CLASS GCP_MOUNT_VAR)

# example with two mounts:
# $(call _class_instance,gmount,C1,gs://bucket1 standard OUTPUT_DIR1)
# $(call _class_instance,gmount,C2,gs://bucket2 standard OUTPUT_DIR2)

###############################################################################################
# mount bucket internal
###############################################################################################

GCP_MOUNT_FILE_MODE?=755

# local dir of path, used in containers run directly with docker
# dsub have their own private directory structure
GCP_MOUNT_DIR?=$($(GCP_MOUNT_VAR))

# bucket short name
GCP_MOUNT_BUCKET_SHORT?=$(subst gs://,,$(GCP_MOUNT_BUCKET))

# lists are needed for dsub
GCP_MOUNT_BUCKETS=$(call _class_variable_list,gmount,GCP_MOUNT_BUCKET)
GCP_MOUNT_VARS=$(call _class_variable_list,gmount,GCP_MOUNT_VAR)

GCP_GCSFUSE_IMPLICIT_DIRS?=T

ifeq ($(GCP_GCSFUSE_IMPLICIT_DIRS), T)
GCP_GCSFUSE_EXTRA?=--implicit-dirs
else
GCP_GCSFUSE_EXTRA?=
endif

###############################################################################################
# VM with mdocker image
###############################################################################################

GCP_VM_IMAGE_NAME=makeshift-image
GCP_VM_NAME=makeshift-control-vm

###############################################################################################
# machine spec
###############################################################################################

# style can be custom or defined
GCP_DSUB_SPEC_STYLE?=$(PAR_SPEC_STYLE)
GCP_DSUB_MACHINE?=$(PAR_MACHINE)

# spec relevant for custom only
GCP_DSUB_CPU_COUNT?=$(PAR_CPU_COUNT)
GCP_DSUB_RAM_GB?=$(PAR_RAM_GB)

# boot disk
GCP_DSUB_BOOT_GB?=$(PAR_BOOT_GB)

# data disk
GCP_DSUB_DISK_TYPE?=$(PAR_DISK_TYPE)
GCP_DSUB_DISK_GB?=$(PAR_DISK_GB)

###############################################################################################
# dsub
###############################################################################################

# which module to use
GCP_DSUB_MODULE?=$(PAR_MODULE)

# wait for job
GCP_DSUB_WAIT?=T

# variable name of the output directory
GCP_DSUB_ODIR_VAR?=specify_outdir_variable_name

# bump up this version to output to new bucket
OBUCKET_VERSION?=1

# bucket of the output directory
GCP_DSUB_ODIR_BUCKET?=gs://$(PROJECT_NAME)-$(GCP_PROJECT_ID)-work-$(OBUCKET_VERSION)

# mount base dir
GCP_DSUB_ODIR_BUCKET_BASE?=$(OUTPUT_DIR)

# must be defined by call
GCP_DSUB_TARGET?=target

# label of dsub job
GCP_DSUB_NAME?=dsub_name

# label of dsub job
GCP_MS_PROJECT_NAME?=$(PROJECT_NAME)

# mount locally under here
GCP_LOCAL_MOUNT_PATH?=$(HOME)/$(PROJECT_NAME)

# label of the read-write denv container: its name and shell prompt
DENV_LABEL?=$(PROJECT_NAME)

# these directories are downloaded (and not mounted)
GCP_DSUB_IDIR_VARS?=NA
GCP_DSUB_IDIR_BUCKETS?=NA
GCP_DSUB_IDIR_BASEDIRS?=NA

GCP_DSUB_DROP_PARAMS=$(PAR_DROP_PARAMS)

GCP_DSUB_PREEMTIBLE?=$(PAR_PREEMTIBLE)
GCP_DSUB_NON_PREEMTIBLE?=$(PAR_NON_PREEMTIBLE)

GCP_DSUB_DOWNLOAD_INTERMEDIATES?=$(PAR_DOWNLOAD_INTERMEDIATES)
GCP_DSUB_UPLOAD_INTERMEDIATES?=$(PAR_UPLOAD_INTERMEDIATES)

# relevant for download intermediates
GCP_RSYNC_SRC_VAR?=not_defined
GCP_RSYNC_SRC?=$($(GCP_RSYNC_SRC_VAR))
GCP_RSYNC_TARGET_BUCKET?=target_bucket

GCP_DSUB_LOG_INTERVAL?=1m

# max tasks run in parallel
GCP_BATCH_SIZE?=$(PAR_BATCH_SIZE)

###############################################################################################
# dsub tasks
###############################################################################################

# input table with variables as columns
GCP_DSUB_TASK_TABLE?=some_table

###############################################################################################
# dsub direct
###############################################################################################

# directly call command without makeshift

# where to keep logs
GCP_DSUB_DIRECT_LOGDIR?=log_path

# list of variable names of input files
GCP_DSUB_DIRECT_IFN_VARS?=i_vars

# list of input files
GCP_DSUB_DIRECT_IFNS?=ifns

# list of variable names of output files
GCP_DSUB_DIRECT_OFN_VARS?=$(PAR_DIRECT_OFN_VARS)

# list of variable names of output directories
GCP_DSUB_DIRECT_ODIR_VARS?=$(PAR_DIRECT_ODIR_VARS)

# list of output files
GCP_DSUB_DIRECT_OFNS?=ofns

# command to execute
GCP_DSUB_DIRECT_COMMAND?=command

# typically save job stats but some images don't have nproc or getconf
DSUB_SAVE_JOB_STATS?=$(PAR_SAVE_JOB_STATS)

###############################################################################################
# batch job cleanup
###############################################################################################

# batch keeps finished job records forever, and every list/poll call pages over all of
# them, so job submission and dstat get slower over time. jobs_clean removes the records
# of finished jobs (bucket data and logs are untouched).

# job states that are done and can be discarded. the states are selected locally and not
# through a gcloud --filter, which evaluates client-side anyway and costs ~25% throughput
GCP_JOBS_CLEAN_STATES?=SUCCEEDED FAILED CANCELLED

# jobs fetched per api call. the gcloud default of 100 is about half as fast as 500+
GCP_JOBS_CLEAN_PAGE_SIZE?=1000

# concurrent delete workers. deletes are throttled by the api write quota, and pushing
# past it only produces http 429 and reset connections, so keep this modest. at this
# rate clearing a large backlog takes hours, which is fine since it runs unattended
GCP_JOBS_CLEAN_PARALLEL?=16

# all jobs and their states, as listed
GCP_JOBS_CLEAN_RAW?=/tmp/gcp_jobs_all_$(GCP_PROJECT_ID).txt

# the (location, job) pairs selected for deletion
GCP_JOBS_CLEAN_LIST?=/tmp/gcp_jobs_clean_$(GCP_PROJECT_ID).txt

###############################################################################################
# remove files and dirs
###############################################################################################

# list of paths to remove
GCP_REMOVE_PATHS?=some_files

###############################################################################################
# bucket disk usage
###############################################################################################

# bucket depth table
GCP_DU_DEPTH_TABLE?=some_file

# also include buckets not mentioned in depth table
GCP_DU_CHECK_ALL?=T

# du expansion depth
GCP_DU_DEPTH?=2

# when printing total space
GCP_DU_TOTAL_UNIT?=TiB

GCP_DU_WORK_DIR?=$(OUTPUT_DIR)/gcp_du

###############################################################################################
# download sequence data
###############################################################################################

# url of the a tarball compressed by bz2 data files
GCP_DOWNLOAD_URL?="specify_download_url"

# multiple URLs
$(call _class,url,GCP_DOWNLOAD_URL GCP_DOWNLOAD_DESTINATION_BUCKET)

# files will be stored on this bucket
GCP_DOWNLOAD_DESTINATION_BUCKET?=specify_destination_bucket

# tab-delimited table with one row per tarball, fields: id, dest, md5 (NA if unknown), url
GCP_DOWNLOAD_TABLE?=specify_download_table

# table ids to download with d_download, one cloud job per id
id?=

# accepted md5sums of the downloaded tarballs, no check if empty
GCP_DOWNLOAD_MD5S?=

GCP_DOWNLOAD_MACHINE?=n2-standard-32
GCP_DOWNLOAD_DISK_GB?=1500

# work dir will contain download logs
GCP_DOWNLOAD_ID?=d1
GCP_DOWNLOAD_ROOT_DIR?=$(OUTPUT_DIR)
GCP_DOWNLOAD_WORK_DIR?=$(GCP_DOWNLOAD_ROOT_DIR)/download/$(GCP_DOWNLOAD_ID)

###############################################################################################
# gcp_tools.mk
###############################################################################################

# output dir for mdocker tool-version snapshots (versioned subdir per MAKESHIFT_PATTERNS.md sec 2)
GCP_TOOLS_DIR?=$(OUTPUT_DIR)/image_tool_versions/$(GCP_IMAGE_NAME)/$(GCP_IMAGE_VER)/$(PAR_TYPE)

# snapshot file: one per image name; bump GCP_IMAGE_VER to land in a new dir
GCP_TOOLS_FILE?=$(GCP_TOOLS_DIR)/details.txt

# shared bucket for tool-version snapshots: project-scoped, same across users/configs.
# re-running overwrites the file at the same path (intentional).
GCP_TOOLS_BUCKET?=gs://$(GCP_PROJECT_ID)-image-tool-versions
GCP_TOOLS_BUCKET_PATH?=$(GCP_TOOLS_BUCKET)/$(GCP_IMAGE_NAME)/$(GCP_IMAGE_VER)/$(PAR_TYPE)/details.txt

###############################################################################################
# gcp_logs.mk
###############################################################################################

GCP_LOG_BASEDIR?=$(MAKESHIFT_ROOT)/logs

# identifier of run
RUN_KEY?=specify_run_key

# keep run files here
GCP_LOG_RUN_DIR?=$(GCP_LOG_BASEDIR)/runs/$(RUN_KEY)

# file with run details
GCP_LOG_RUN_FILE?=$(GCP_LOG_RUN_DIR)/run.info

# path to log file
GCP_LOG_PATH?=specify_log_file

# follow downloads into log
GCP_LOG_RECURSIVE?=T


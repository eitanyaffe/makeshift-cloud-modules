GCP_DOWNLOAD_TMP_DIR?=$(GCP_DOWNLOAD_WORK_DIR)/tmp
GCP_DOWNLOAD_INFO_DIR?=$(GCP_DOWNLOAD_WORK_DIR)/info
LOCAL_TAR?=$(GCP_DOWNLOAD_TMP_DIR)/data.tar

download_seq:
	$(_start)
	mkdir -p $(GCP_DOWNLOAD_TMP_DIR)
	curl -s -o $(LOCAL_TAR).dl -L "$(GCP_DOWNLOAD_URL)"
# when md5sums are given the tarball must match one of them
	md5=$$(md5sum $(LOCAL_TAR).dl | cut -d' ' -f1) && echo "md5: $$md5" && \
	if [ -n "$(GCP_DOWNLOAD_MD5S)" ]; then \
		echo " $(GCP_DOWNLOAD_MD5S) " | grep -q " $$md5 " || { echo "md5 not in GCP_DOWNLOAD_MD5S"; exit 1; }; \
	fi
# the tarball arrives either bz2-compressed or plain
	if [ "$$(head -c 3 $(LOCAL_TAR).dl)" = "BZh" ]; then \
		mv $(LOCAL_TAR).dl $(LOCAL_TAR).bz2 && lbzip2 -n 32 -d $(LOCAL_TAR).bz2; \
	else \
		mv $(LOCAL_TAR).dl $(LOCAL_TAR); \
	fi
	tar tf $(LOCAL_TAR)
	cd $(GCP_DOWNLOAD_TMP_DIR) && tar xvf $(LOCAL_TAR) && rm $(LOCAL_TAR)
#	gsutil -m rsync -x ".dsub*" -R $(GCP_DOWNLOAD_TMP_DIR) $(GCP_DOWNLOAD_DESTINATION_BUCKET)
	gsutil -mq cp -R "$(GCP_DOWNLOAD_TMP_DIR)/*" $(GCP_DOWNLOAD_DESTINATION_BUCKET)
	rm -rf $(GCP_DOWNLOAD_TMP_DIR)/*
	$(_end)

# multiple URLs
download_seqs:
	$(MAKE) class_loop class=url t=download_seq

DOWNLOAD_TARGET?=download_seq
d_download_seq:
	mkdir -p $(GCP_DOWNLOAD_INFO_DIR)
	$(MAKE) m=par par \
		PAR_WORK_DIR=$(GCP_DOWNLOAD_INFO_DIR) \
		PAR_MODULE=gcp \
		PAR_MACHINE=$(GCP_DOWNLOAD_MACHINE) \
		PAR_DISK_TYPE=pd-ssd \
		PAR_DISK_GB=$(GCP_DOWNLOAD_DISK_GB) \
		PAR_NAME=gcp_download \
		PAR_ODIR_VAR=GCP_DOWNLOAD_TMP_DIR \
		PAR_TARGET=$(DOWNLOAD_TARGET) \
		PAR_PREEMTIBLE=0 \
		PAR_WAIT=$(TOP_WAIT) \
		PAR_MAKEFLAGS="$(PAR_MAKEOVERRIDES)"

d_download_seqs:
	$(MAKE) d_download_seq DOWNLOAD_TARGET=download_seqs

###############################################################################################
# table of tarballs
###############################################################################################

# field $1 of the table row of GCP_DOWNLOAD_ID
_download_field=$(shell awk -F'\t' -v id=$(GCP_DOWNLOAD_ID) -v field=$1 \
	'NR==1 {for (i=1; i<=NF; i++) if ($$i == field) c=i; next} $$1 == id {print $$c}' $(GCP_DOWNLOAD_TABLE))

# fails unless GCP_DOWNLOAD_ID has a single table row with a url and a destination
download_row_check:
	@awk -F'\t' -v id=$(GCP_DOWNLOAD_ID) \
		'NR==1 {for (i=1; i<=NF; i++) c[$$i]=i; next} \
		 $$1 == id {n++; ok = ($$c["url"] ~ /^https?:/ && $$c["dest"] ~ /^gs:/)} \
		 END {if (n != 1 || !ok) {printf "id %s: %d rows in %s, or bad url/dest\n", id, n, FILENAME; exit 1}}' \
		$(GCP_DOWNLOAD_TABLE)

# download the tarball of GCP_DOWNLOAD_ID
download_row: download_row_check
	$(MAKE) download_seq \
		GCP_DOWNLOAD_URL="$(call _download_field,url)" \
		GCP_DOWNLOAD_DESTINATION_BUCKET=$(call _download_field,dest) \
		GCP_DOWNLOAD_MD5S=$(filter-out NA,$(call _download_field,md5))

# each id has its own work dir, so ids run side by side
d_download:
	$(call _assert,id)
	$(foreach I,$(id),$(MAKE) download_row_check GCP_DOWNLOAD_ID=$I; $(ASSERT);)
	$(foreach I,$(id),$(MAKE) d_download_seq DOWNLOAD_TARGET=download_row GCP_DOWNLOAD_ID=$I id=$I; $(ASSERT);)

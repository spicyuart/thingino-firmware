################################################################################
#
# hisilicon-mpp-libs
#
################################################################################

# The prebuilt MPP libraries of the Hi3516CV6xx SDK as OpenIPC ships them. The
# commit is the one the files were taken from; later commits still carry them.
HISILICON_MPP_LIBS_VERSION = 720c309dc6bdc9e64e55c308c8acd429cbf925b1
HISILICON_MPP_LIBS_SITE = $(call github,openipc,firmware,$(HISILICON_MPP_LIBS_VERSION))
HISILICON_MPP_LIBS_LICENSE = PROPRIETARY
HISILICON_MPP_LIBS_REDISTRIBUTE = NO

HISILICON_MPP_LIBS_SRCPATH = general/package/hisilicon-osdrv-hi3516cv6xx/files/lib

# The load closure of libss_mpi, libss_mpi_isp, libot_mpi_isp, libss_mpi_ae,
# libss_mpi_awb and libss_mpi_sysbind. The libraries name only libc in
# DT_NEEDED and take each other's symbols from the global scope, so none can
# be left out. The AAC, IVE and SVP libraries are not used.
HISILICON_MPP_LIBS_FILES = \
	libsecurec libacs libbnr libcalcflicker libdehaze libdrc libextend_stats \
	libir_auto libldci libss_mpi libss_mpi_sysmem libss_mpi_sysbind \
	libot_mpi_isp libss_mpi_isp libss_mpi_ae libss_mpi_awb

# Audio through the inner codec (raptor-hal loads them in rad): the MPI audio
# library and the three it takes symbols from. Not part of libss_mpp_all.
HISILICON_MPP_LIBS_AUDIO = libvoice_engine libdnvqe libupvqe libss_mpi_audio

# libss_mpp_all.so is empty and names all of them in DT_NEEDED. libot_mpi_isp
# and the ISP algorithm libraries need each other, so musl cannot dlopen them
# one at a time; one dlopen of this file loads the set and binds it together.
# Headers are not shipped here: the streamer takes them from hisilicon-sdk.
define HISILICON_MPP_LIBS_INSTALL_TARGET_CMDS
	$(foreach l,$(HISILICON_MPP_LIBS_FILES),\
		$(INSTALL) -D -m 0755 $(@D)/$(HISILICON_MPP_LIBS_SRCPATH)/$(l).so \
			$(TARGET_DIR)/usr/lib/$(l).so$(sep))
	$(foreach l,$(HISILICON_MPP_LIBS_AUDIO),\
		$(INSTALL) -D -m 0755 $(@D)/$(HISILICON_MPP_LIBS_SRCPATH)/$(l).so \
			$(TARGET_DIR)/usr/lib/$(l).so$(sep))
	printf '' | $(TARGET_CC) -x c -shared -o $(TARGET_DIR)/usr/lib/libss_mpp_all.so - \
		-Wl,--no-as-needed -L$(TARGET_DIR)/usr/lib \
		$(addprefix -l,$(patsubst lib%,%,$(HISILICON_MPP_LIBS_FILES)))
endef

$(eval $(generic-package))

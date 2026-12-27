obj-m += open_pm_stub.o
open_pm_stub-objs := pm_stub.o

# cmpi_register_module comes from open_base, built in ../kernel by
# hisilicon-opensdk; modpost reads this when it includes this Makefile.
KBUILD_EXTRA_SYMBOLS := $(src)/../kernel/Module.symvers

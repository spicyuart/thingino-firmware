// SPDX-License-Identifier: GPL-2.0
/*
 * open_pm_stub: registers the PM module id (0x3a) with open_base so that
 * cmpi_init_modules() ("please load ot_pm.ko!") lets MPI sys init succeed,
 * without the vendor ot_pm's SVB core-voltage PWM tuning and temperature
 * compensation. On the Ruision HQ-X06 (Hi3516CV610) loading the vendor
 * open_pm hard-freezes the board.
 *
 * shortcut: no PM export functions (export_funcs = NULL); modules that ask
 * for PM functions get none. Upgrade to the real open_pm once its voltage
 * setup is made safe for this board.
 *
 * Layout mirrors umap_module in openhisilicon
 * kernel/include/hi3516cv6xx/exp_inc/mod_ext.h (checked against hi_pm.o .data).
 */
#include <linux/module.h>
#include <linux/list.h>

#define PM_MOD_ID     0x3a
#define VERSION_MAGIC 20250329

struct umap_module {
	struct list_head list;
	char mod_name[16];
	int mod_id;
	int (*pfn_init)(void *);
	void (*pfn_exit)(void);
	void (*pfn_query_state)(int *state);
	void (*pfn_notify)(int notice_id);
	unsigned int (*pfn_ver_checker)(void);
	int inited;
	void *export_funcs;
	void *data;
	char *version;
};

extern int cmpi_register_module(struct umap_module *module);
extern void cmpi_unregister_module(int mod_id);

static int stub_init(void *arg) { return 0; }
static void stub_exit(void) { }
static unsigned int stub_ver(void) { return VERSION_MAGIC; }

static struct umap_module g_pm_stub = {
	.mod_name = "pm",
	.mod_id = PM_MOD_ID,
	.pfn_init = stub_init,
	.pfn_exit = stub_exit,
	.pfn_ver_checker = stub_ver,
};

static int __init pm_stub_init(void)
{
	int ret = cmpi_register_module(&g_pm_stub);

	pr_info("load pm_stub.ko ....%s (%d)\n", ret ? "fail!" : "OK!", ret);
	return ret ? -EIO : 0;
}

static void __exit pm_stub_exit(void)
{
	cmpi_unregister_module(PM_MOD_ID);
}

module_init(pm_stub_init);
module_exit(pm_stub_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("PM module-id stub for Hi3516CV6xx MPI sys init");

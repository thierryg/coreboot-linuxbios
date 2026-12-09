/* SPDX-License-Identifier: GPL-2.0-only */
#include <console/console.h>

void myfeature_hello(void);

void myfeature_hello(void)
{
	if (CONFIG(MYFEATURE_HELLO))
		printk(BIOS_INFO, "MYFEATURE: hello from ramstage\n");
}

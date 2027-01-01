/* EXA boot probe. No game addresses, hooks or patches. */
#include <pspmoduleinfo.h>
#include <pspiofilemgr.h>

PSP_MODULE_INFO("EXA_BootProbe", PSP_MODULE_USER, 0, 5);

int module_start(SceSize args, void *argp) {
    (void)args;
    (void)argp;
    static const char record[] = "EXA_BOOT_PROBE 0.5 module_start\n";
    SceUID fd = sceIoOpen("ms0:/PSP/PLUGINS/EXABootProbe/start.log",
                          PSP_O_WRONLY | PSP_O_CREAT | PSP_O_APPEND, 0666);
    if (fd < 0)
        return 1;
    int written = sceIoWrite(fd, record, sizeof(record) - 1);
    int closed = sceIoClose(fd);
    return (written == (int)sizeof(record) - 1 && closed == 0) ? 0 : 1;
}

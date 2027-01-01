/* Japanese UMD ULJM05698. No persistent game writes. */
#include <pspmoduleinfo.h>
#include <pspiofilemgr.h>
#include <psputils.h>
#include <stdint.h>
#include "sha256.h"
PSP_MODULE_INFO("EXA_Elevation", PSP_MODULE_USER, 0, 6);

#define SPAWN ((volatile uint32_t *)0x08812474)
#define UPDATE ((volatile uint32_t *)0x08813574)
#define LOG_PATH "ms0:/PSP/PLUGINS/EXAElevation/status.txt"

static int matches(const volatile void *addr, unsigned size, const char *hex) {
    SHA256_CTX ctx;
    BYTE digest[32];
    const char digits[]="0123456789abcdef";
    sha256_init(&ctx);
    sha256_update(&ctx, (const BYTE *)addr, size);
    sha256_final(&ctx,digest);
    for (unsigned i=0;i<32;i++)
        if (digits[digest[i]>>4]!=hex[i*2] || digits[digest[i]&15]!=hex[i*2+1]) return 0;
    return 1;
}

static int check(int applied) {
    return matches(SPAWN,268,applied ?
       "ded887aec29f68abf808ebb4eeecf42c42718d3b7c34d29d589e56a9c91152db":
       "d5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7") &&
       matches(UPDATE,176,applied ?
       "0c0f5fe1a9e414fb2891470e86dac754b3f88f05577847d1ffdfcff4f050e8ac":
       "d807b6d03cc207a14523d561bc7ff7b774e0e9d5969584d7817a1f16ebeb49af") &&
       matches((void *)0x08b53c00,28,"cc04db63410fddccbc06f8bb6e21ec747bc5658d015b0bc0e6676efae518c4d3") &&
       matches((void *)0x08b53d08,32,"27baa3bfef0daa0b6970416785dfd497732f837ac2f878b301b0dd2aebdca2de") &&
       matches((void *)0x08b53dd0,48,"6cabcb3faa8586b4589c4803c6e327483d601f08ba7ddf7a23e065447833d128");
}

static void sync_code(void) {
    sceKernelDcacheWritebackRange((void *)SPAWN,268);
    sceKernelDcacheWritebackRange((void *)UPDATE,176);
    sceKernelIcacheInvalidateRange((void *)SPAWN,268);
    sceKernelIcacheInvalidateRange((void *)UPDATE,176);
}

static const char *install(void) {
    if (!check(0)) return check(1) ? "ALREADY_ACTIVE" : "SKIPPED_BUILD";
    uint32_t save[44],next[44];
    for(unsigned i=0;i<44;i++) next[i]=save[i]=UPDATE[i];
    uint32_t reset=SPAWN[8];
    /* Preserve the original call, move the floor decision to age zero,
       retain a per-round flag in W and clear it at allocation. */
    next[37]=save[35];
    next[2]=0x8e2701a4; next[3]=0x45010026; next[4]=0x8e2900bc;
    next[14]=0x340a0001; next[17]=0x27a40020; next[21]=0x27a60020;
    next[32]=0x0147480a; next[35]=0x55200005; next[36]=0xae2900bc;
    if (!matches(next,176,"0c0f5fe1a9e414fb2891470e86dac754b3f88f05577847d1ffdfcff4f050e8ac"))
        return "SKIPPED_PAYLOAD";
    SPAWN[8]=0xafa000ac;
    for(unsigned i=0;i<44;i++) if(next[i]!=save[i]) UPDATE[i]=next[i];
    sync_code();
    if(check(1)) return "APPLIED";
    for(unsigned i=0;i<44;i++) if(next[i]!=save[i]) UPDATE[i]=save[i];
    SPAWN[8]=reset;
    sync_code();
    return check(0) ? "ROLLED_BACK":"RESET_REQUIRED";
}

int module_start(SceSize args, void *argp) {
    (void)args; (void)argp;
    const char *msg=install();
    SceUID fd=sceIoOpen(LOG_PATH,PSP_O_WRONLY|PSP_O_CREAT|PSP_O_TRUNC,0666);
    if(fd>=0){
        unsigned len=0;
        while(msg[len]) len++;
        sceIoWrite(fd,msg,len);
        sceIoClose(fd);
    }
    return 0;
}

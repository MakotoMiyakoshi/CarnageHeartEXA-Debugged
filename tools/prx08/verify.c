/* Lab only. Replay the loaded arithmetic on private scratch data. */
#define module_start unused_installer
#include "combined.c"
#undef module_start
#include <pspthreadman.h>
#include <string.h>
#define DIR "ms0:/PSP/PLUGINS/EXATest/"
static uint32_t work[52] __attribute__((aligned(64)));
static float obj[116] __attribute__((aligned(16)));
extern void replay(void *,float *,float *,unsigned);
extern void outline(void *,float *,float *,unsigned);
static int boxes(void){
    for(unsigned i=0;i<22;i++) work[i]=SITE[i];
    work[22]=0x02000008;
    work[23]=0;
    sceKernelDcacheWritebackRange(work,sizeof work);
    sceKernelIcacheInvalidateRange(work,sizeof work);
    int in=sceIoOpen(DIR "poses.bin",PSP_O_RDONLY,0);
    if(in<0) return 5;
    int out=sceIoOpen(DIR "bounds.bin",PSP_O_CREAT|PSP_O_TRUNC|PSP_O_WRONLY,0666);
    if(out<0) return 6;
    unsigned n;
    static float matrix[32][16] __attribute__((aligned(16)));
    float aggregate[6];
    while(sceIoRead(in,&n,4)==4){
        if(!n || n>32 || sceIoRead(in,matrix,64*n)!=(int)(64*n)) return 7;
        memset(aggregate,0,sizeof aggregate);
        for(unsigned j=0;j<n;j++) outline(work,matrix[j],aggregate,j);
        if(sceIoWrite(out,aggregate,24)!=24) return 8;
    }
    sceIoClose(in);sceIoClose(out);
    return 0;
}
extern void steering(void *,int *,void *);
extern void point_token(void);
static int turns(int active){
    static int unit[0x10000/4] __attribute__((aligned(16)));
    int (*getter)(void *)=(void *)0x0883d578;
    for(unsigned j=0;j<11;j++) work[j]=TURN[IDX(0x4b4)+j];
    work[11]=0x02200008; work[12]=0; /* jr s1 */
    unsigned k=16;
    if(active){
        for(unsigned j=0;j<28;j++) work[k++]=TURN[IDX(0x56c)+j];
        /* One controlled substitute in the scratch copy only. */
        work[16+15]=0x0c000000|((uintptr_t)point_token>>2);
    }
    work[k++]=0x00a0c025; /* save transform argument in t8 */
    for(unsigned j=0;j<3;j++) work[k++]=TURN[IDX(0x654)+j];
    work[k++]=0x02200008; work[k++]=0;
    sceKernelDcacheWritebackRange(work,sizeof work);
    sceKernelIcacheInvalidateRange(work,sizeof work);
    int in=sceIoOpen(DIR "turns.bin",PSP_O_RDONLY,0);
    int out=sceIoOpen(DIR "selected.bin",PSP_O_CREAT|PSP_O_TRUNC|PSP_O_WRONLY,0666);
    if(in<0 || out<0) return 9;
    int row[25];
    while(sceIoRead(in,row,20)==20){
        unit[0x9f74/4]=row[0];
        unit[0x9f78/4]=row[1];
        unit[0xb118/4]=row[2];
        unit[0xaf60/4]=-99;
        for(int j=0;j<16;j++) unit[12+j]=j+1234;
        memset(row+5,0,80);
        steering(unit,row,work);
        if(unit[0x9f74/4]!=row[0] || unit[0x9f78/4]!=row[1] ||
           unit[0xaf60/4]!=-99 || unit[0xb118/4]!=row[2]) return 10;
        if(active){
            if(row[8]!=48) return 11;
            for(int j=0;j<16;j++) if(row[9+j]!=1234+j) return 12;
        }
        row[7]=row[7]==64;
        row[8]=getter(unit);
        if(sceIoWrite(out,row+5,16)!=16) return 13;
    }
    sceIoClose(in);sceIoClose(out);
    return 0;
}
static int test(SceSize args,void *argp){
    (void)args;(void)argp;
    sceKernelDelayThread(500000);
    int active=check(1);
    if(!active && !check(0)) return 1;
    if(!matches(UPDATE+44,24,"744839017b5bf4932d33446de2fde4d8c0bd7b3722220764154519208d5c62ea") ||
       !matches((void *)0x08b53bc8,28,"1b71c83176848f24b4a7b8065889f62eee57b57343a62633b92674798ad62dd6")) return 2;
    for(unsigned i=0;i<50;i++) work[i]=UPDATE[i];
    work[50]=0x02000008; /* return through s0 */
    work[51]=0;
    sceKernelDcacheWritebackRange(work,sizeof work);
    sceKernelIcacheInvalidateRange(work,sizeof work);
    int in=sceIoOpen(DIR "input.bin",PSP_O_RDONLY,0);
    if(in<0) return 3;
    int out=sceIoOpen(DIR "output.bin",PSP_O_CREAT|PSP_O_TRUNC|PSP_O_WRONLY,0666);
    if(out<0) return 4;
    sceIoWrite(out,&active,4);
    float row[10],param[8]={0};
    union {float f;unsigned u;} dt={1.f/30.f};
    while(sceIoRead(in,row,sizeof row)==sizeof row){
        if(!row[0]){
            memset(obj,0,sizeof obj);
            memcpy(obj+20,row+1,12);
            memcpy(obj+24,row+4,12);
            param[3]=row[7];
            param[6]=row[8];
            obj[44]=row[1]*row[7];
            obj[46]=row[3]*row[7];
        }
        obj[45]=row[9];
        obj[105]=row[0];
        replay(work,obj,param,dt.u);
        sceIoWrite(out,obj+24,12);
        sceIoWrite(out,obj+44,16);
    }
    sceIoClose(in);sceIoClose(out);
    int result=boxes();
    return result?result:turns(active);
}
int module_start(SceSize args,void *argp){
    (void)args;(void)argp;
    int id=sceKernelCreateThread("measure",test,0x20,32768,PSP_THREAD_ATTR_USER|PSP_THREAD_ATTR_VFPU,0);
    return id<0?id:sceKernelStartThread(id,0,0);
}

/* Japanese UMD ULJM05698. No persistent game writes. */
#include <pspmoduleinfo.h>
#include <pspiofilemgr.h>
#include <psputils.h>
#include <stdint.h>
#include "sha256.h"
PSP_MODULE_INFO("EXA_Combined", PSP_MODULE_USER, 1, 3);

#define SPAWN ((volatile uint32_t *)0x08812474)
#define UPDATE ((volatile uint32_t *)0x08813574)
#define LOG_PATH "ms0:/PSP/PLUGINS/EXACombined/status.txt"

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

#define OUTLINE ((volatile uint32_t *)0x0883f7f8)
#define SITE (OUTLINE+53)
static int prepare_box(uint32_t *out) {
    static const unsigned pair[3][2]={{4,16},{8,32},{24,36}};
    for(unsigned i=0;i<3;i++){
        unsigned a=pair[i][0],b=pair[i][1];
        out[4*i]=0x8fa80000|a;
        out[4*i+1]=0x8fa90000|b;
        out[4*i+2]=0xafa90000|a;
        out[4*i+3]=0xafa80000|b;
    }
    /* Transpose only the scaled basis, initialize once and union later parts.
       Reuse both calls from the already verified Japanese build. */
    out[12]=0x02a02025; out[13]=0x0274200a; out[14]=0x02e02825;
    out[15]=SITE[2]; out[16]=0x03a03025; out[17]=0x12800004;
    out[18]=0x02602025; out[19]=0x02602825; out[20]=SITE[20];
    out[21]=0x02a03025;
    return matches(out,88,"ee8c6ee92356b2781314619b504719e62192a77561da935710e3b4c0ffbcd183");
}

#define TURN ((volatile uint32_t *)0x088503fc)
#define ROT_HASH "e640e52525ac722cdf78b459a3191952a0a4a9e7a40e6175fb79c995f7532e51"
#define IDX(offset) (((offset)-0x3fc)/4)
static uint32_t old_turn[374],new_turn[374];
static int prepare_turn(void) {
    for(unsigned i=0;i<374;i++) old_turn[i]=new_turn[i]=TURN[i];
    /* Keep the availability check and shared getter. Prefer lock for the cone. */
    uint32_t cone[]={0x00402025,0x8e859f74,0x04a20001,0x8e859f78,
        TURN[IDX(0x4c0)],TURN[IDX(0x4c4)],TURN[IDX(0x4c8)],TURN[IDX(0x4cc)],
        TURN[IDX(0x4d4)],TURN[IDX(0x4dc)],0};
    /* Only a conflicting Auto Rotate request uses a temporary lock point.
       Preserve explicit firing turns and restore the matrix source argument. */
    uint32_t heading[]={
        0x3417af60,0x0217b821,0x16600010,0x8e88b118,0x1515000e,
        0x8e869f74,0x04c0000c,0x8e899f78,0x0520000a,0x02002025,
        0x11260008,0x27a50040,0x2407ffff,0x34080000,0x44806000,
        0x0c000000|(0x0881efe4>>2),0,0x54400001,0x27b70040,
        0x26050030,0x03a03025,0x27a70040,0x8ca80000,0x24c60004,
        0x24a50004,0x14c7fffc,0xacc8fffc,0x26050030,TURN[IDX(0x5d4)],0,0,0,0};
    for(unsigned i=0;i<11;i++) new_turn[IDX(0x4b4)+i]=cone[i];
    for(unsigned i=0;i<33;i++) new_turn[IDX(0x56c)+i]=heading[i];
    new_turn[IDX(0x654)]=0x02e02825;
    new_turn[IDX(0x65c)]=0;
    return matches(new_turn,sizeof new_turn,ROT_HASH);
}
static void write_turn(const uint32_t *src){
    for(unsigned i=0;i<374;i++) if(old_turn[i]!=new_turn[i]) TURN[i]=src[i];
}

/* Only the firing category of Halt Action. Reuse the original weapon
   cleanup for every active fire script. Keep the active-state guard,
   cooldown, shot cancellation and normal duplicate-command policy. */
#define HALT ((volatile uint32_t *)0x08844290)
#define SKIP_CLEAR (0x178/4)
/* JP UMD 1.01. One immutable read view per OKE-program pass. */
typedef unsigned char *Unit;
typedef int (*Query)(Unit);
typedef int (*Category)(Unit,int);
#define CLASSIFY ((Category)0x0884cf00)
#define ACTION ((Query)0x0883f174)
#define SHIELD ((Query)0x0883e0d4)
#define LOCK ((Query)0x0883d558)
struct View { Unit u; int code,lock; unsigned mask; };
static struct View view[6];
/* Unmodified Japanese UMD 1.01. Allocate each object on the same heap
 * as the stock loaders. Roster teardown owns every published pointer. */
typedef struct { uint16_t op, mode, value, frames; } Command;
typedef struct { Command cmd[48]; uint32_t count,pc,type,extra; } Motion;
typedef struct { uint32_t word[140]; } Pose;
_Static_assert(sizeof(Motion)==0x190 && sizeof(Pose)==0x230,"layout");
#define GAME_ALLOC ((void *(*)(unsigned))0x08b2218c)
#define GAME_FREE ((void (*)(void *))0x08b221b8)

static int movement_layout(void){
    return matches((void*)0x08b2218c,128,"c4f870e9f876f3badd4d706d3a67bfdd1fcba4b803fbacf320378bc77517d175") &&
           matches((void*)0x08859520,220,"d0426599a375684baa671a284d37f24e28917bb3bcb8314e39c1b5c1628fa843") &&
           matches((void*)0x08a6c4b0,144,"71a5cc0a59d666b97f398bec4c9dcb607128b47e76f9de06ec2a4dda9c701b12");
}
static void reflect(Pose *dst,const Pose *src){
    /* Sagittal reflection. All Nidhogg bones are on the center chain.
     * Negate translation X and the Y,Z components of each quaternion. */
    *dst=*src;
    dst->word[0]^=0x80000000u;
    for(unsigned i=4;i<132;i+=4){
        dst->word[i+1]^=0x80000000u;
        dst->word[i+2]^=0x80000000u;
    }
}
static void fill_left_back(Unit u){
    Motion **table=(Motion**)(u+0x1af0);
    if(table[10] || !table[9]) return;
    unsigned id=*(unsigned*)(*(Unit*)(u+0x94)+0x270);
    if(id!=3 && id!=33) return;
    Motion *src=table[9];
    unsigned count=id==3?11:13;
    if(src->count!=count || !matches(src,count*sizeof(Command),id==3?
       "a6ed899c1f3a96b6df36c8749bc17051c57732a5ae5dce42f0fe1ed9194cfd19":
       "237fe9d2149ccf50bd6bbf14bb23aab9bcf40d8c0a93d1607add11ab95c3ba42")) return;
    Pose **pose=(Pose**)(u+0xf30);
    unsigned indices[5]={30,31,32,33,1};
    if(id==3){
        for(unsigned j=152;j<160;j++) if(!pose[j]) return;
    }else{
        for(unsigned j=0;j<5;j++) if(!pose[indices[j]] || pose[96+j]) return;
    }
    Motion *m=GAME_ALLOC(sizeof *m);
    if(!m) return;
    *m=*src;
    m->pc=m->type=m->extra=0;
    for(unsigned i=0;i<count;i++){
        Command *c=m->cmd+i;
        if(id==3){
            if(c->op==0x20f) c->value=3-c->value;
            else if(c->op>=152 && c->op<=155) c->op+=4;
        }else{
            if(c->op==0x203) c->op=0x202;
            else if(c->op>=30 && c->op<=33) c->op+=66;
            else if(c->op==1) c->op=100;
        }
    }
    if(id==33){
        Pose *copy[5];
        for(unsigned j=0;j<5;j++){
            copy[j]=GAME_ALLOC(sizeof(Pose));
            if(!copy[j]){
                while(j) GAME_FREE(copy[--j]);
                GAME_FREE(m);
                return;
            }
            reflect(copy[j],pose[indices[j]]);
        }
        for(unsigned j=0;j<5;j++) pose[96+j]=copy[j];
    }
    table[10]=m;
}
static unsigned active;

void snapshot_begin(unsigned *manager){
    active=0;
    unsigned n=manager[1];
    if(n>6) return;
    for(unsigned i=0;i<n;i++){
        Unit u=(Unit)manager[2+i];
        if(!u || !*(unsigned *)(u+0x94)) return;
        fill_left_back(u);
        unsigned m=0;
        for(int k=0;k<9;k++){
            int c=k==2?28:k;
            if(CLASSIFY(u,c)) m|=1u<<c;
        }
        if(SHIELD(u)) m|=1u<<9;
        view[i].u=u;
        view[i].mask=m;
        view[i].code=ACTION(u);
        view[i].lock=LOCK(u);
    }
    active=n;
}
void snapshot_end(void){ active=0; }
static const struct View *find_view(Unit u){
    for(unsigned i=0;i<active;i++) if(view[i].u==u) return &view[i];
    return 0;
}
static int target_category(Unit u,int c){
    const struct View *s=find_view(u);
    return s ? (int)((s->mask>>c)&1) : CLASSIFY(u,c);
}
static int target_code(Unit u){
    const struct View *s=find_view(u);
    return s ? s->code : ACTION(u);
}
static int target_lock(Unit u){
    const struct View *s=find_view(u);
    return s ? s->lock : LOCK(u);
}
static int target_shield(Unit u){
    const struct View *s=find_view(u);
    return s ? (int)((s->mask>>9)&1) : SHIELD(u);
}
extern void enter_phase(void),leave_phase(void);
typedef struct {volatile uint32_t *site; void (*dest)(void); uint32_t original;} Hook;
#define HOOK(a,f) {(volatile uint32_t *)(a),(void (*)(void))(f),0}
static Hook hooks[]={
    HOOK(0x08820c1c,enter_phase),HOOK(0x08820c5c,leave_phase),
    HOOK(0x08846d0c,target_category),HOOK(0x08846d4c,target_shield),
    HOOK(0x08846d88,target_lock),HOOK(0x08855098,target_code)
};
#define NHOOK (sizeof hooks/sizeof hooks[0])
static uint32_t call_word(Hook *h){
    return 0x0c000000u|((uint32_t)h->dest>>2);
}
static int snapshot_check(int applied){
    if(!applied){
        if(!matches((void*)0x08820a2c,756,"aa02fdcefee8d707298cc8a2d8be8ed1c7f4bfe2ce354e2a1789f159385195b0") ||
           !matches((void*)0x08846cac,340,"aa390e19aa1bd67c7ceb0498e1e3a8062c59712e7face31650d840ff44c33eae") ||
           !matches((void*)0x08854c34,2444,"1bbf4a19105039c536dd72b109db64e34a3d636a8ae2d2246532d8baa9d47c14")) return 0;
    }
    for(unsigned i=0;i<NHOOK;i++){
        Hook *h=&hooks[i];
        if(((uint32_t)h->dest&0xf0000003u)!=0) return 0;
        if(applied && *h->site!=call_word(h)) return 0;
    }
    return matches((void*)0x0883f00c,556,"16f9c1651757e4e782ceef35c0e9b9b1324c4c50e57ce535314e3c179cd4e200") &&
           matches((void*)0x0884cf00,1056,"ae0ebfcb0522188ab54fd8995db8101623434fac2e634b8347588c09920eca23") &&
           matches((void*)0x0883e0d4,220,"4de7773f7c42c3e1b462371f91e388e26ef99b9f51abac98b82d16b75a254ad9");
}
static void write_hooks(int on){
    for(unsigned i=0;i<NHOOK;i++){
        Hook *h=&hooks[i];
        if(on) h->original=*h->site;
        *h->site=on?call_word(h):h->original;
        sceKernelDcacheWritebackRange((void*)h->site,4);
        sceKernelIcacheInvalidateRange((void*)h->site,4);
    }
}
static int check(int applied) {
    return movement_layout() && snapshot_check(applied) && matches(HALT,472,applied ?
        "4eddca17f9950a2e4c24e7e52e18267ecebc14e763ff54ce2bccdb1ed897f063":
        "8e90414938259107727f22625c23a3afd00b212d21d0bb57692a45c292a5dbc7") &&
       matches((void *)0x088434c0,96,"83f4016f2f2491a3ab23fd463e445cbcc41c80b04b5593982d911f534b24d330") &&
       matches((void *)0x0884cf00,160,"5bc36f073fbe59087b117c5569540303cda4b7263ddfc2c2660c853bbe5f065b") &&
       matches((void *)0x088429b4,248,"8e999812d4b2c549c433b55f5846fe6b79d5ee97b180a2067fb82766e682d233") &&
       matches(TURN,1496,applied ? ROT_HASH :
        "06035cd7b40e0a3ee97f130cdd3d2a47100a497768719010c1c49ded4e452806") &&
       matches((void *)0x0883d558,124,"38e1838ba81f66243eb27debbeeaa176ff1536d4b39a534bd82bab6a3732ed90") &&
       matches((void *)0x0881efe4,176,"573374405b741b92289ba72f37ace3eee6a862aac603890fe71e71c57340e172") &&
       matches(OUTLINE,448,applied ?
       "98916b3b45c83f408fbdf18302d70c6250b1aa589b5997fe8163542a7ea14c21":
       "d6175a6a15af65816a459ee216e4b1228af1a97e608c14b0bbf228ee2a784009") &&
       matches((void *)0x08b0d32c,176,"f4b9d9fd131baf55932a4f1890d825e23e55de1f5963cab70052df2d6c785016") &&
       matches((void *)0x08b0d2e0,76,"02c75339862e2845e93747485062ad2baa2f1b12688bc965d02fd055e892ade9") &&
       matches(SPAWN,268,applied ?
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
    sceKernelDcacheWritebackRange((void *)HALT,472);
    sceKernelIcacheInvalidateRange((void *)HALT,472);
    sceKernelDcacheWritebackRange((void *)TURN,1496);
    sceKernelIcacheInvalidateRange((void *)TURN,1496);
    sceKernelDcacheWritebackRange((void *)SITE,88);
    sceKernelIcacheInvalidateRange((void *)SITE,88);
    sceKernelDcacheWritebackRange((void *)SPAWN,268);
    sceKernelDcacheWritebackRange((void *)UPDATE,176);
    sceKernelIcacheInvalidateRange((void *)SPAWN,268);
    sceKernelIcacheInvalidateRange((void *)UPDATE,176);
}

static const char *install(void) {
    if (!check(0)) return check(1) ? "ALREADY_ACTIVE" : "SKIPPED_BUILD";
    uint32_t save[44],next[44];
    for(unsigned i=0;i<44;i++) next[i]=save[i]=UPDATE[i];
    uint32_t skip=HALT[SKIP_CLEAR];
    uint32_t reset=SPAWN[8];
    /* Preserve the original call, move the floor decision to age zero,
       retain a per-round flag in W and clear it at allocation. */
    next[37]=save[35];
    next[2]=0x8e2701a4; next[3]=0x45010026; next[4]=0x8e2900bc;
    next[14]=0x340a0001; next[17]=0x27a40020; next[21]=0x27a60020;
    next[32]=0x0147480a; next[35]=0x55200005; next[36]=0xae2900bc;
    if (!matches(next,176,"0c0f5fe1a9e414fb2891470e86dac754b3f88f05577847d1ffdfcff4f050e8ac"))
        return "SKIPPED_PAYLOAD";
    uint32_t box[22],original[22];
    if(!prepare_box(box) || !prepare_turn()) return "SKIPPED_PAYLOAD";
    for(unsigned i=0;i<22;i++) original[i]=SITE[i];
    for(unsigned i=0;i<22;i++) SITE[i]=box[i];
    HALT[SKIP_CLEAR]=0; /* nop */
    write_turn(new_turn);
    SPAWN[8]=0xafa000ac;
    for(unsigned i=0;i<44;i++) if(next[i]!=save[i]) UPDATE[i]=next[i];
    sync_code();
    write_hooks(1);
    if(check(1)) return "APPLIED";
    write_hooks(0);
    for(unsigned i=0;i<44;i++) if(next[i]!=save[i]) UPDATE[i]=save[i];
    HALT[SKIP_CLEAR]=skip;
    write_turn(old_turn);
    SPAWN[8]=reset;
    for(unsigned i=0;i<22;i++) SITE[i]=original[i];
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

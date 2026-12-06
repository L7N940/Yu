#import "Core.h"
#import "Menu.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <stdint.h>
#include <sys/types.h>
#include <dlfcn.h>
#include <math.h>

extern "C" int DobbyHook(void *address, void *fake_func, void **out_origin_func);

CheatState gC = { .speedMul = 2.0f, .aimFov = 40.0f, .aimSmooth = 14.0f,
                  .headOff = 0.55f, .damage = 2.0f, .fireRate = 2.0f,
                  .camFov = 95.0f, .timeVal = 1.0f, .flySpeed = 7.0f, .jumpPow = 5.0f };

Il2CppDomain* (*i_domain)(void);
const Il2CppAssembly** (*i_asm)(const Il2CppDomain*, size_t*);
Il2CppImage* (*i_img)(const Il2CppAssembly*);
const char* (*i_img_name)(Il2CppImage*);
size_t (*i_img_count)(Il2CppImage*);
Il2CppClass* (*i_img_class)(Il2CppImage*, size_t);
Il2CppClass* (*i_class)(const Il2CppImage*, const char*, const char*);
MethodInfo* (*i_method)(Il2CppClass*, const char*, int);
const MethodInfo* (*i_methods)(Il2CppClass*, void**);
const char* (*i_m_name)(const MethodInfo*);
uint32_t (*i_m_params)(const MethodInfo*);
const char* (*i_c_name)(Il2CppClass*);
Il2CppType* (*i_c_type)(Il2CppClass*);
Il2CppObject* (*i_t_obj)(Il2CppType*);
void (*i_attach)(Il2CppDomain*);
FieldInfo* (*i_field)(Il2CppClass*, const char*);
size_t (*i_off)(FieldInfo*);

static void *lib;
static bool rdy;
static void *S(const char *n) { void *p = lib ? dlsym(lib, n) : NULL; return p ? p : dlsym(RTLD_DEFAULT, n); }
#define B(x) x = (__typeof__(x))S(#x)

static void ST(NSString *s) { dispatch_sync(dispatch_get_main_queue(), ^{ [Menu status:s]; }); }

static Il2CppImage* Img(const char *n) {
    size_t c = 0;
    Il2CppDomain *d = i_domain ? i_domain() : NULL;
    if (!d || !i_asm || !i_img || !i_img_name) return NULL;
    const Il2CppAssembly **a = i_asm(d, &c);
    for (size_t i = 0; i < c; i++) {
        Il2CppImage *im = i_img(a[i]);
        if (im && !strcmp(i_img_name(im), n)) return im;
    }
    return NULL;
}
static void *M(Il2CppClass *k, const char *n, int argc) {
    if (!k || !i_method) return NULL;
    MethodInfo *m = i_method(k, n, argc);
    return m ? *(void**)m : NULL;
}
static void *FindM(const char *cls, const char *meth, int argc) {
    if (!i_img_count || !i_methods) return NULL;
    Il2CppImage *im = Img("Assembly-CSharp");
    if (!im) return NULL;
    size_t n = i_img_count(im);
    for (size_t i = 0; i < n; i++) {
        Il2CppClass *k = i_img_class(im, i);
        if (!k) continue;
        const char *cn = i_c_name(k);
        if (!cn || !strstr(cn, cls)) continue;
        void *it = NULL; const MethodInfo *m;
        while ((m = i_methods(k, &it))) {
            const char *mn = i_m_name(m);
            if (!mn || !strstr(mn, meth)) continue;
            if ((int)i_m_params(m) != argc) continue;
            void *p = *(void**)m;
            if (p) return p;
        }
    }
    return NULL;
}

static Il2CppClass *k_Tr, *k_Comp, *k_Coll, *k_Rend, *k_Cam, *k_Obj, *k_Quat, *k_Time, *k_App, *k_Player;
static void *m_tr, *m_gp, *m_sp, *m_fw, *m_sr, *m_look, *m_w2s, *m_cam, *m_find, *m_getc,
            *m_setEn, *m_setRendEn, *m_getHp, *m_getMaxHp, *m_setFov, *m_setFps,
            *m_setTS, *m_shoot, *m_jump, *m_ammo, *m_reload, *m_recoil, *m_spread, *m_dmg,
            *m_fire, *m_canBuild, *m_material;
static void *o_sp, *o_gp, *o_ammo, *o_hp, *o_reload, *o_recoil, *o_spread, *o_dmg, *o_fire,
            *o_jump, *o_canBuild, *o_material;

static Il2CppObject *me, *myTr, *myColl, *myRend;
static float flyY;
static Vector3 slot[3];
static double lastFire, lastRefresh;
static const Vector3 UP = {0, 1, 0};
static bool lastNoclip;
static CADisplayLink *gLink;

static Il2CppObject* FindLocal(void) {
    if (!k_Player || !m_find || !i_field || !i_off || !i_c_type || !i_t_obj) return NULL;
    Il2CppObject *t = i_t_obj(i_c_type(k_Player));
    Il2CppArray *a = ((Il2CppArray*(*)(void*,void*))m_find)(NULL, t);
    if (!a || a->max_length == 0) return NULL;
    const char *f[] = {"isLocalPlayer","IsLocalPlayer","isMine","IsLocal","isOwner","Local"};
    for (int i = 0; i < 6; i++) {
        FieldInfo *fi = i_field(k_Player, f[i]);
        if (!fi) continue;
        size_t off = i_off(fi);
        for (size_t j = 0; j < a->max_length; j++)
            if (a->vector[j] && *(bool*)((char*)a->vector[j] + off)) return a->vector[j];
    }
    return a->vector[0];
}

static void Refresh(void) {
    double n = CACurrentMediaTime();
    if (me && n - lastRefresh < 1.0) return;
    lastRefresh = n;
    Il2CppObject *p = FindLocal();
    if (!p || p == me) return;
    me = p;
    myTr = ((void*(*)(void*))m_tr)(p);
    if (m_getc && k_Coll && i_c_type && i_t_obj) myColl = ((void*(*)(void*,void*))m_getc)(p, i_t_obj(i_c_type(k_Coll)));
    if (m_getc && k_Rend && i_c_type && i_t_obj) myRend = ((void*(*)(void*,void*))m_getc)(p, i_t_obj(i_c_type(k_Rend)));
}

@interface EspBox : UIView
@property (nonatomic, strong) UILabel *nm, *ds;
@property (nonatomic, strong) UIView *hp;
@end
@implementation EspBox
@end

static UIView *espLayer;
static NSMutableArray<EspBox*> *boxes;
static CAShapeLayer *tracer;

static void EspDraw(void) {
    if (!boxes || !espLayer) return;
    if (!gC.esp || !k_Cam || !m_cam || !m_w2s || !k_Player || !m_find) {
        for (EspBox *b in boxes) b.hidden = YES;
        tracer.path = nil;
        return;
    }
    Il2CppObject *cam = ((void*(*)(void))m_cam)();
    if (!cam) return;
    CGSize sc = espLayer.bounds.size;
    CGFloat s = [UIScreen mainScreen].scale;
    CGMutablePathRef path = CGPathCreateMutable();

    Il2CppArray *a = ((Il2CppArray*(*)(void*,void*))m_find)(NULL, i_t_obj(i_c_type(k_Player)));
    NSUInteger idx = 0;
    if (a) for (size_t i = 0; i < a->max_length; i++) {
        Il2CppObject *e = a->vector[i];
        if (!e || e == me) continue;
        Il2CppObject *tr = ((void*(*)(void*))m_tr)(e);
        if (!tr) continue;
        Vector3 wp = ((Vector3(*)(void*))o_gp)(tr);
        Vector3 p = ((Vector3(*)(void*,Vector3))m_w2s)(cam, wp);
        if (p.z <= 0) continue;
        CGFloat x = p.x / s, y = sc.height - p.y / s;
        if (x < -300 || x > sc.width + 300) continue;
        CGFloat h = MAX(46, 1500.0 / MAX(p.z, 1.0));
        CGRect r = CGRectMake(x - h / 4, y - h / 2, h / 2, h);

        EspBox *b;
        if (idx < boxes.count) b = boxes[idx];
        else {
            b = [EspBox new];
            b.backgroundColor = UIColor.clearColor;
            b.layer.borderWidth = 1.6;
            b.userInteractionEnabled = NO;
            b.nm = [UILabel new];
            b.nm.font = [UIFont boldSystemFontOfSize:9];
            b.nm.textColor = [UIColor colorWithRed:.3 green:1 blue:.45 alpha:1];
            b.nm.textAlignment = NSTextAlignmentCenter;
            [b addSubview:b.nm];
            b.ds = [UILabel new];
            b.ds.font = [UIFont systemFontOfSize:8];
            b.ds.textColor = UIColor.whiteColor;
            b.ds.textAlignment = NSTextAlignmentCenter;
            [b addSubview:b.ds];
            b.hp = [UIView new];
            b.hp.backgroundColor = [UIColor colorWithRed:.2 green:1 blue:.3 alpha:.9];
            [b addSubview:b.hp];
            [espLayer addSubview:b];
            [boxes addObject:b];
        }
        b.hidden = NO;
        b.frame = r;
        b.layer.borderColor = [UIColor colorWithRed:.3 green:1 blue:.45 alpha:.95].CGColor;
        b.nm.hidden = !gC.espName;
        b.nm.frame = CGRectMake(0, -12, r.size.width, 11);
        b.nm.text = gC.espName ? @"ENEMY" : @"";
        b.ds.hidden = !gC.espDist;
        b.ds.frame = CGRectMake(0, r.size.height + 1, r.size.width, 10);
        b.ds.text = gC.espDist ? [NSString stringWithFormat:@"%.0fm", p.z] : @"";
        b.hp.hidden = !gC.espHealth;
        if (gC.espHealth && o_hp && m_getMaxHp) {
            float hp = ((float(*)(void*))o_hp)(e);
            float mx = ((float(*)(void*))m_getMaxHp)(e);
            float r2 = mx > 0 ? MAX(0.02f, MIN(1.0f, hp / mx)) : 1.0f;
            b.hp.frame = CGRectMake(-5, 0, 3, r.size.height * r2);
        }
        if (gC.espLine) {
            CGPathMoveToPoint(path, NULL, sc.width / 2, sc.height);
            CGPathAddLineToPoint(path, NULL, r.origin.x + r.size.width / 2, r.origin.y + r.size.height);
        }
        idx++;
    }
    for (NSUInteger i = idx; i < boxes.count; i++) boxes[i].hidden = YES;
    tracer.path = path;
    CGPathRelease(path);
}

static void Tick(void) {
    if (!rdy) return;
    @autoreleasepool {
        Refresh();
        if (!myTr || !o_gp || !o_sp) return;
        double n = CACurrentMediaTime();

        if (gC.noclip != lastNoclip) {
            lastNoclip = gC.noclip;
            if (myColl && m_setEn) ((void(*)(void*,bool))m_setEn)(myColl, !lastNoclip);
        }
        if (gC.fly) {
            Vector3 p = ((Vector3(*)(void*))o_gp)(myTr);
            p.y = flyY;
            ((void(*)(void*,Vector3))o_sp)(myTr, p);
        }
        if (gC.antiFall) {
            Vector3 p = ((Vector3(*)(void*))o_gp)(myTr);
            if (p.y < gC.antiFallY) { p.y = gC.antiFallY + 0.5f; ((void(*)(void*,Vector3))o_sp)(myTr, p); }
        }
        if (gC.infJump && m_jump && n - lastFire > 0.25) {
            lastFire = n;
            ((void(*)(void*))m_jump)(me);
        }
        if (gC.camFovOn && m_setFov && m_cam) {
            Il2CppObject *c = ((void*(*)(void))m_cam)();
            if (c) ((void(*)(void*,float))m_setFov)(c, gC.camFov);
        }
        if (gC.timeScale && m_setTS) ((void(*)(float))m_setTS)(gC.freeze ? 0.0f : gC.timeVal);
        if (gC.fpsUnlock && m_setFps) ((void(*)(int))m_setFps)(120);

        if (gC.aimbot && k_Player && m_find && m_tr && m_look) {
            Vector3 mp = ((Vector3(*)(void*))o_gp)(myTr);
            Vector3 fw = ((Vector3(*)(void*))m_fw)(myTr);
            Il2CppArray *a = ((Il2CppArray*(*)(void*,void*))m_find)(NULL, i_t_obj(i_c_type(k_Player)));
            float best = gC.aimFov; Vector3 bd = {0,0,0}; bool hit = false;
            if (a) for (size_t i = 0; i < a->max_length; i++) {
                Il2CppObject *e = a->vector[i];
                if (!e || e == me) continue;
                Il2CppObject *tr = ((void*(*)(void*))m_tr)(e);
                if (!tr) continue;
                Vector3 tp = ((Vector3(*)(void*))o_gp)(tr);
                if (gC.head) tp.y += gC.headOff;
                Vector3 d = {tp.x-mp.x, tp.y-mp.y, tp.z-mp.z};
                float L = sqrtf(d.x*d.x + d.y*d.y + d.z*d.z);
                if (L < 0.6f) continue;
                Vector3 u = {d.x/L, d.y/L, d.z/L};
                float ang = acosf(fmaxf(-1, fminf(1, u.x*fw.x + u.y*fw.y + u.z*fw.z))) * 57.2958f;
                if (ang < best) { best = ang; bd = d; hit = true; }
            }
            if (hit) {
                Quaternion q = ((Quaternion(*)(Vector3,Vector3))m_look)(bd, UP);
                ((void(*)(void*,Quaternion))m_sr)(myTr, q);
                if (gC.autoFire && m_shoot && n - lastFire > 0.10) {
                    lastFire = n;
                    ((void(*)(void*))m_shoot)(me);
                }
            }
        }
        EspDraw();
    }
}

@interface Ticker : NSObject
- (void)tick;
@end
@implementation Ticker
- (void)tick { Tick(); }
@end

static void hook_sp(void *self, Vector3 p) {
    if (gC.speed && self == myTr && !gC.fly && o_gp) {
        Vector3 c = ((Vector3(*)(void*))o_gp)(self);
        p.x = c.x + (p.x - c.x) * gC.speedMul;
        p.z = c.z + (p.z - c.z) * gC.speedMul;
        p.y = c.y + (p.y - c.y) * gC.speedMul;
    }
    ((void(*)(void*,Vector3))o_sp)(self, p);
}
static int hook_ammo(void *s) { return gC.infAmmo ? 9999 : ((int(*)(void*))o_ammo)(s); }
static float hook_hp(void *s) { return gC.godMode ? 99999.0f : ((float(*)(void*))o_hp)(s); }
static void hook_reload(void *s) { if (!gC.noReload) ((void(*)(void*))o_reload)(s); }
static void hook_recoil(void *s, float v) { ((void(*)(void*,float))o_recoil)(s, gC.noRecoil ? 0.0f : v); }
static void hook_spread(void *s, float v) { ((void(*)(void*,float))o_spread)(s, gC.noSpread ? 0.0f : v); }
static void hook_dmg(void *s, float v) { ((void(*)(void*,float))o_dmg)(s, v * gC.damage); }
static float hook_fire(void *s) { return ((float(*)(void*))o_fire)(s) / MAX(gC.fireRate, 0.01f); }
static bool hook_build(void *s) { return gC.instantBuild ? true : ((bool(*)(void*))o_canBuild)(s); }
static int hook_material(void *s) { return gC.infMaterial ? 9999 : ((int(*)(void*))o_material)(s); }
static void hook_jump(void *s) {
    ((void(*)(void*))o_jump)(s);
    if (gC.jump && myTr && o_gp && o_sp) {
        Vector3 p = ((Vector3(*)(void*))o_gp)(myTr);
        p.y += gC.jumpPow;
        ((void(*)(void*,Vector3))o_sp)(myTr, p);
    }
}

void Core_Start(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ [Menu show]; });
    usleep(400000);

    ST(@"1 dlopen");
    lib = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_NOW);
    if (!lib) lib = dlopen("UnityFramework", RTLD_NOW);
    if (!lib) { ST(@"1 dlopen FAIL"); return; }

    ST(@"2 symbols");
    B(i_domain); B(i_asm); B(i_img); B(i_img_name); B(i_img_count); B(i_img_class); B(i_class);
    B(i_method); B(i_methods); B(i_m_name); B(i_m_params); B(i_c_name); B(i_c_type); B(i_t_obj);
    B(i_attach); B(i_field); B(i_off);
    if (!i_domain || !i_asm || !i_class) { ST(@"2 symbols FAIL"); return; }

    ST(@"3 domain wait");
    Il2CppImage *core = NULL, *ac = NULL;
    for (int i = 0; i < 900; i++) {
        if (i_domain() && i_attach) { Il2CppDomain *d = i_domain(); if (d) i_attach(d); }
        core = Img("UnityEngine.CoreModule");
        ac = Img("Assembly-CSharp");
        if (core && ac) break;
        usleep(100000);
    }
    if (!core || !ac) { ST(@"3 domain FAIL"); return; }

    ST(@"4 classes");
    k_Tr = i_class(core, "UnityEngine", "Transform");
    k_Comp = i_class(core, "UnityEngine", "Component");
    k_Coll = i_class(core, "UnityEngine", "Collider");
    k_Rend = i_class(core, "UnityEngine", "Renderer");
    k_Cam = i_class(core, "UnityEngine", "Camera");
    k_Obj = i_class(core, "UnityEngine", "Object");
    k_Quat = i_class(core, "UnityEngine", "Quaternion");
    k_Time = i_class(core, "UnityEngine", "Time");
    k_App = i_class(core, "UnityEngine", "Application");

    m_tr = M(k_Comp, "get_transform", 0);
    m_gp = M(k_Tr, "get_position", 0);
    m_sp = M(k_Tr, "set_position", 1);
    m_fw = M(k_Tr, "get_forward", 0);
    m_sr = M(k_Tr, "set_rotation", 1);
    m_look = M(k_Quat, "LookRotation", 2);
    m_w2s = M(k_Cam, "WorldToScreenPoint", 1);
    m_cam = M(k_Cam, "get_main", 0);
    m_setFov = M(k_Cam, "set_fieldOfView", 1);
    m_find = M(k_Obj, "FindObjectsOfType", 1);
    m_getc = M(k_Comp, "GetComponent", 1);
    m_setRendEn = M(k_Rend, "set_enabled", 1);
    m_setEn = M(k_Coll, "set_enabled", 1);
    m_setFps = M(k_App, "set_targetFrameRate", 1);
    m_setTS = M(k_Time, "set_timeScale", 1);

    ST(@"5 player class");
    const char *pc[] = {"LocalPlayer","PlayerController","Player","Character","FPController","BP_Player","Hero"};
    for (int i = 0; i < 7 && !k_Player; i++) k_Player = i_class(ac, "", pc[i]);
    if (!k_Player) k_Player = i_class(ac, "Game", "Player");
    if (!k_Player) k_Player = i_class(ac, "Player", "Player");

    if (k_Player) {
        m_shoot = M(k_Player, "Shoot", 0);
        if (!m_shoot) m_shoot = M(k_Player, "Fire", 0);
        m_jump = M(k_Player, "Jump", 0);
        m_getHp = M(k_Player, "get_health", 0);
        if (!m_getHp) m_getHp = M(k_Player, "get_Health", 0);
        m_getMaxHp = M(k_Player, "get_maxHealth", 0);
    }

    ST(@"6 weapon scan");
    m_ammo = FindM("Weapon", "get_ammo", 0);
    m_reload = FindM("Weapon", "Reload", 0);
    m_recoil = FindM("Weapon", "Recoil", 1);
    m_spread = FindM("Weapon", "Spread", 1);
    m_dmg = FindM("Player", "TakeDamage", 1);
    if (!m_dmg) m_dmg = FindM("Health", "TakeDamage", 1);
    m_fire = FindM("Weapon", "get_fireRate", 0);
    m_canBuild = FindM("Build", "CanBuild", 0);
    m_material = FindM("Build", "get_material", 0);

    ST(@"7 hooks");
    o_gp = m_gp;
    if (m_sp && m_gp) { if (DobbyHook(m_sp, (void*)hook_sp, &o_sp) != 0) o_sp = m_sp; }
    ST(@"7.1");
    if (m_ammo) DobbyHook(m_ammo, (void*)hook_ammo, &o_ammo);
    ST(@"7.2");
    if (m_getHp) DobbyHook(m_getHp, (void*)hook_hp, &o_hp);
    ST(@"7.3");
    if (m_reload) DobbyHook(m_reload, (void*)hook_reload, &o_reload);
    ST(@"7.4");
    if (m_recoil) DobbyHook(m_recoil, (void*)hook_recoil, &o_recoil);
    ST(@"7.5");
    if (m_spread) DobbyHook(m_spread, (void*)hook_spread, &o_spread);
    ST(@"7.6");
    if (m_dmg) DobbyHook(m_dmg, (void*)hook_dmg, &o_dmg);
    ST(@"7.7");
    if (m_fire) DobbyHook(m_fire, (void*)hook_fire, &o_fire);
    ST(@"7.8");
    if (m_jump) DobbyHook(m_jump, (void*)hook_jump, &o_jump);
    ST(@"7.9");
    if (m_canBuild) DobbyHook(m_canBuild, (void*)hook_build, &o_canBuild);
    ST(@"7.10");
    if (m_material) DobbyHook(m_material, (void*)hook_material, &o_material);

    ST(@"8 ui");
    boxes = [NSMutableArray array];

    dispatch_sync(dispatch_get_main_queue(), ^{
        UIWindow *kw = nil;
        for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
            if (![s isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *x in ((UIWindowScene *)s).windows) if (x.isKeyWindow) { kw = x; break; }
        }
        if (!kw) kw = UIApplication.sharedApplication.keyWindow;
        if (!kw) kw = UIApplication.sharedApplication.windows.firstObject;
        if (kw) {
            espLayer = [[UIView alloc] initWithFrame:kw.bounds];
            espLayer.userInteractionEnabled = NO;
            espLayer.backgroundColor = UIColor.clearColor;
            espLayer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [kw addSubview:espLayer];
            tracer = [CAShapeLayer layer];
            tracer.strokeColor = [UIColor colorWithRed:.3 green:1 blue:.45 alpha:.8].CGColor;
            tracer.fillColor = UIColor.clearColor.CGColor;
            tracer.lineWidth = 1;
            [espLayer.layer addSublayer:tracer];
        }
    });

    rdy = true;
    ST(@"9 ready");
    dispatch_sync(dispatch_get_main_queue(), ^{
        gLink = [CADisplayLink displayLinkWithTarget:[Ticker new] selector:@selector(tick)];
        [gLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    });
}

void Core_Fly(bool on) {
    gC.fly = on;
    if (on && myTr && o_gp) flyY = ((Vector3(*)(void*))o_gp)(myTr).y;
}
void Core_FlyMove(float dy) { flyY += dy; }
void Core_Invisible(bool on) {
    gC.invisible = on;
    if (myRend && m_setRendEn) ((void(*)(void*,bool))m_setRendEn)(myRend, !on);
}
void Core_SaveSlot(int i) {
    if (!myTr || !o_gp) return;
    slot[i] = ((Vector3(*)(void*))o_gp)(myTr);
    gC.antiFallY = slot[i].y;
}
void Core_LoadSlot(int i) {
    if (!myTr || !o_sp) return;
    ((void(*)(void*,Vector3))o_sp)(myTr, slot[i]);
}

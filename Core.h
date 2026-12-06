#pragma once
#import <Foundation/Foundation.h>
#include <stdint.h>

typedef void Il2CppDomain;
typedef void Il2CppAssembly;
typedef void Il2CppImage;
typedef void Il2CppClass;
typedef void Il2CppObject;
typedef void Il2CppType;
typedef void MethodInfo;
typedef void FieldInfo;

typedef struct { float x, y, z; } Vector3;
typedef struct { float x, y, z, w; } Quaternion;
typedef struct { void *klass; void *monitor; void *bounds; size_t max_length; void *vector[1]; } Il2CppArray;

typedef struct {
    bool fly, speed, jump, infJump, noclip, antiFall;
    bool aimbot, autoFire, head;
    bool esp, espName, espDist, espLine, espHealth, invisible;
    bool noRecoil, noSpread, infAmmo, noReload, godMode;
    bool timeScale, freeze, instantBuild, infMaterial, fpsUnlock, camFovOn;
    float speedMul, aimFov, aimSmooth, headOff, damage, fireRate;
    float camFov, timeVal, flySpeed, jumpPow, antiFallY;
} CheatState;

extern CheatState gC;

void Core_Start(void);
void Core_Fly(bool on);
void Core_FlyMove(float dy);
void Core_Invisible(bool on);
void Core_SaveSlot(int i);
void Core_LoadSlot(int i);

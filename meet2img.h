#pragma once
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
// which: 0 brightness, 1 contrast, 2 saturation, 3 sharpness (values 0-100)
int m2_img_set(int which, int value);
int m2_img_get(int which);       // current value, -1 on error
int m2_img_default(int which);   // camera default, -1 on error
int m2_wb(int type);             // 0 auto, 1 daylight, 2 fluorescent, 3 tungsten
int m2_antiflick(int freq);      // 0 off, 1 50Hz, 2 60Hz, 3 auto
#ifdef __cplusplus
}
#endif

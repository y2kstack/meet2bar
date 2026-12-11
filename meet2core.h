#pragma once
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef void (*m2_conn_cb)(bool connected);
void m2_init(m2_conn_cb cb);
int m2_face_ae(bool on);
int m2_face_focus(bool on);
int m2_hdr(bool on);
int m2_framing(int mode);   // 0 off, 1 auto (single, upper body)
int m2_fov(int fov);        // 0 wide 86, 1 medium 78, 2 narrow 65
int m2_zoom(float z);       // 1.0 - 2.0
int m2_get_face_ae(void);   // 1 on, 0 off, -1 no camera
int m2_get_hdr(void);
int m2_bg(int mode);        // 0 off, 1 green screen, 2 blur, 3 replace image
int m2_bg_color(int color); // 0 blue, 1 green, 2 red, 3 black, 4 white (mode 1)
int m2_bg_blur(int level);  // 0-100 (mode 2)
int m2_get_bg_mode(void);   // 0-3 as above, -1 no camera
#ifdef __cplusplus
}
#endif
#include "meet2img.h"

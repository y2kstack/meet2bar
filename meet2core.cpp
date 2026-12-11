#include "meet2core.h"
#include "dev/devs.hpp"
#include <thread>
#include <mutex>
#include <chrono>
using namespace std;

static shared_ptr<Device> g_dev;
static mutex g_mx;
static m2_conn_cb g_cb = nullptr;

static shared_ptr<Device> dev() { lock_guard<mutex> l(g_mx); return g_dev; }
#define WITH_DEV auto d = dev(); if (!d) return -1;

void m2_init(m2_conn_cb cb) {
    g_cb = cb;
    thread([] {
        bool was = false;
        for (;;) {
            auto list = Devices::get().getDevList();
            shared_ptr<Device> d = list.empty() ? nullptr : list.front();
            { lock_guard<mutex> l(g_mx); g_dev = d; }
            bool now = d != nullptr;
            if (now != was) {
                if (now) this_thread::sleep_for(chrono::milliseconds(500));
                was = now;
                if (g_cb) g_cb(now);
            }
            this_thread::sleep_for(chrono::seconds(1));
        }
    }).detach();
}

int m2_face_ae(bool on)    { WITH_DEV return d->cameraSetFaceAER(on ? 1 : 0); }
int m2_face_focus(bool on) { WITH_DEV return d->cameraSetFaceFocusR(on); }
int m2_hdr(bool on)        { WITH_DEV return d->cameraSetWdrR(on ? 1 : 0); }
int m2_fov(int f)          { WITH_DEV return d->cameraSetFovU(static_cast<Device::FovType>(f)); }
int m2_zoom(float z)       { WITH_DEV return d->cameraSetZoomAbsoluteR(z); }

int m2_framing(int mode) {
    WITH_DEV
    if (mode == 0) return d->cameraSetMediaModeU(Device::MediaModeNormal);
    int r = d->cameraSetMediaModeU(Device::MediaModeAutoFrame);
    if (r != 0) return r;
    this_thread::sleep_for(chrono::milliseconds(100));
    return d->cameraSetAutoFramingModeU(Device::AutoFrmSingle, Device::AutoFrmUpperBody);
}

int m2_get_face_ae(void) { WITH_DEV return d->cameraStatus().tiny.face_ae ? 1 : 0; }
int m2_get_hdr(void) {
    WITH_DEV
    int32_t w = 0;
    if (d->cameraGetWdrR(w) != 0) return -1;
    return w ? 1 : 0;
}

// ---------- image controls ----------
int m2_img_set(int which, int v) {
    WITH_DEV
    switch (which) {
        case 0: return d->cameraSetImageBrightnessR(v);
        case 1: return d->cameraSetImageContrastR(v);
        case 2: return d->cameraSetImageSaturationR(v);
        case 3: return d->cameraSetImageSharpR(v);
    }
    return -2;
}

int m2_img_get(int which) {
    WITH_DEV
    int32_t v = 0, r = -2;
    switch (which) {
        case 0: r = d->cameraGetImageBrightnessR(v); break;
        case 1: r = d->cameraGetImageContrastR(v); break;
        case 2: r = d->cameraGetImageSaturationR(v); break;
        case 3: r = d->cameraGetImageSharpR(v); break;
    }
    return r == 0 ? v : -1;
}

int m2_img_default(int which) {
    WITH_DEV
    Device::UvcParamRange rg;
    int32_t r = -2;
    switch (which) {
        case 0: r = d->cameraGetRangeImageBrightnessR(rg); break;
        case 1: r = d->cameraGetRangeImageContrastR(rg); break;
        case 2: r = d->cameraGetRangeImageSaturationR(rg); break;
        case 3: r = d->cameraGetRangeImageSharpR(rg); break;
    }
    return r == 0 ? (int)rg.default_ : -1;
}

int m2_wb(int type)       { WITH_DEV return d->cameraSetWhiteBalanceR(static_cast<Device::DevWhiteBalanceType>(type), 0); }
int m2_antiflick(int f)   { WITH_DEV return d->cameraSetAntiFlickR(f); }

// ---------- virtual background ----------
int m2_bg(int mode) {
    WITH_DEV
    if (mode == 0) {
        d->cameraSetBgEnableU(false);
        return d->cameraSetMediaModeU(Device::MediaModeNormal);
    }
    int r = d->cameraSetMediaModeU(Device::MediaModeBackground);
    if (r != 0) return r;
    r = d->cameraSetBgEnableU(true);
    if (r != 0) return r;
    this_thread::sleep_for(chrono::milliseconds(100));
    Device::MediaBgMode m = mode == 1 ? Device::MediaBgModeColor
                           : mode == 2 ? Device::MediaBgModeBlur
                           : Device::MediaBgModeReplace;
    return d->cameraSetBgModeU(m);
}

int m2_bg_color(int c) { WITH_DEV return d->cameraSetBgColorU(static_cast<Device::MediaBgModeColorType>(c)); }
int m2_bg_blur(int lv)  { WITH_DEV return d->cameraSetMaskLevelU(lv); }

int m2_get_bg_mode(void) {
    WITH_DEV
    auto s = d->cameraStatus();
    if (s.meet.media_mode != Device::MediaModeBackground || s.meet.mask_disable) return 0;
    switch (s.meet.bg_mode) {
        case Device::MediaBgModeColor:   return 1;
        case Device::MediaBgModeBlur:    return 2;
        case Device::MediaBgModeReplace: return 3;
        default: return 0;
    }
}

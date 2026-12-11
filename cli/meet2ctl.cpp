#include "dev/devs.hpp"
#include <iostream>
#include <thread>
#include <chrono>
#include <string>
using namespace std;

static shared_ptr<Device> findDev(int timeoutMs = 10000) {
    for (int t = 0; t < timeoutMs; t += 100) {
        auto list = Devices::get().getDevList();
        if (!list.empty()) return list.front();
        this_thread::sleep_for(chrono::milliseconds(100));
    }
    return nullptr;
}

static bool on(const string &s) { return s == "on" || s == "1" || s == "true"; }

int main(int argc, char **argv) {
    if (argc < 2) {
        cout << "usage: meet2ctl status | faceae on|off | facefocus on|off\n";
        return 1;
    }
    string cmd = argv[1];
    auto dev = findDev();
    if (!dev) { cerr << "no OBSBOT camera found\n"; _Exit(2); }
    this_thread::sleep_for(chrono::milliseconds(500)); // let SDK finish init

    int32_t ret = 0;
    if (cmd == "faceae" && argc > 2) {
        ret = dev->cameraSetFaceAER(on(argv[2]) ? 1 : 0);
    } else if (cmd == "facefocus" && argc > 2) {
        ret = dev->cameraSetFaceFocusR(on(argv[2]));
    } else if (cmd == "status") {
        auto st = dev->cameraStatus();
        bool ae = st.tiny.face_ae;
        cout << "Face AE: " << (ae ? "on" : "off") << "\n";
    } else {
        cerr << "unknown command\n";
        return 1;
    }
    cout << (ret == 0 ? "ok" : "failed, code " + to_string(ret)) << "\n";
    cout.flush(); _Exit(ret == 0 ? 0 : 3);
}

#include "zygisk.hpp"

#include <android/log.h>
#include <cstdlib>
#include <cstring>
#include <errno.h>
#include <sys/system_properties.h>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "RequazaZygisk", __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, "RequazaZygisk", __VA_ARGS__)

namespace {

using NativeGetIntFn = jint (*)(JNIEnv *, jclass, jstring, jint);
NativeGetIntFn g_orig_native_get_int = nullptr;

jclass g_throwable_cls = nullptr;
jmethodID g_throwable_ctor = nullptr;
jmethodID g_get_stack_trace = nullptr;
jmethodID g_get_class_name = nullptr;

struct ReadIntCtx {
    jint def_val;
    jint out_val;
};

void read_int_cb(void *cookie, const char * /*name*/, const char *value, uint32_t /*serial*/) {
    auto *ctx = static_cast<ReadIntCtx *>(cookie);
    if (!value || !value[0]) {
        ctx->out_val = ctx->def_val;
        return;
    }
    char *end = nullptr;
    errno = 0;
    long parsed = std::strtol(value, &end, 0);
    if (errno == 0 && end != value && *end == '\0') {
        ctx->out_val = static_cast<jint>(parsed);
    } else {
        ctx->out_val = ctx->def_val;
    }
}

jint read_prop_int_fallback(const char *key, jint def_val) {
    const prop_info *pi = __system_property_find(key);
    if (!pi) return def_val;
    ReadIntCtx ctx{def_val, def_val};
    __system_property_read_callback(pi, read_int_cb, &ctx);
    return ctx.out_val;
}

bool is_prop_enabled(const char *prop_name, bool default_on) {
    char val[PROP_VALUE_MAX] = {0};
    int len = __system_property_get(prop_name, val);
    if (len <= 0) return default_on;
    return val[0] != '0' && std::strcmp(val, "false") != 0;
}

bool is_called_from_charge_anim(JNIEnv *env) {
    if (!g_throwable_cls || !g_throwable_ctor || !g_get_stack_trace || !g_get_class_name) {
        return false;
    }
    if (env->PushLocalFrame(16) != JNI_OK) {
        return false;
    }

    bool matched = false;
    jobject err = env->NewObject(g_throwable_cls, g_throwable_ctor);
    if (err && !env->ExceptionCheck()) {
        auto frames = static_cast<jobjectArray>(env->CallObjectMethod(err, g_get_stack_trace));
        if (frames && !env->ExceptionCheck()) {
            jsize n = env->GetArrayLength(frames);
            jsize limit = n < 8 ? n : 8;
            for (jsize i = 0; i < limit; ++i) {
                jobject ste = env->GetObjectArrayElement(frames, i);
                if (!ste) continue;
                auto cname = static_cast<jstring>(env->CallObjectMethod(ste, g_get_class_name));
                if (cname && !env->ExceptionCheck()) {
                    const char *utf = env->GetStringUTFChars(cname, nullptr);
                    if (utf) {
                        if (std::strstr(utf, "OplusChargeAnimImpl") != nullptr) {
                            matched = true;
                        }
                        env->ReleaseStringUTFChars(cname, utf);
                    }
                }
                if (env->ExceptionCheck()) env->ExceptionClear();
                env->DeleteLocalRef(ste);
                if (cname) env->DeleteLocalRef(cname);
                if (matched) break;
            }
        }
    }
    if (env->ExceptionCheck()) env->ExceptionClear();
    env->PopLocalFrame(nullptr);
    return matched;
}

jint hook_native_get_int(JNIEnv *env, jclass clazz, jstring keyJ, jint def_val) {
    constexpr jsize kAnimLevelLen = static_cast<jsize>(sizeof("persist.sys.oplus.anim_level") - 1);
    bool check_target = false;
    if (keyJ && env->GetStringLength(keyJ) == kAnimLevelLen) {
        const char *key = env->GetStringUTFChars(keyJ, nullptr);
        if (key) {
            check_target = (std::strcmp(key, "persist.sys.oplus.anim_level") == 0);
            env->ReleaseStringUTFChars(keyJ, key);
        }
    }

    if (check_target && is_prop_enabled("persist.sys.requaza.charge_ripple", true)) {
        if (is_called_from_charge_anim(env)) {
            LOGI("OplusChargeAnimImpl.allowWaterWave -> returning anim_level=1");
            return 1;
        }
    }

    if (g_orig_native_get_int && g_orig_native_get_int != hook_native_get_int) {
        return g_orig_native_get_int(env, clazz, keyJ, def_val);
    }

    if (!keyJ) return def_val;
    const char *key = env->GetStringUTFChars(keyJ, nullptr);
    if (!key) return def_val;
    jint out = read_prop_int_fallback(key, def_val);
    env->ReleaseStringUTFChars(keyJ, key);
    return out;
}

class RequazaZygiskModule : public zygisk::ModuleBase {
public:
    void onLoad(zygisk::Api *api, JNIEnv *env) override {
        api_ = api;
        env_ = env;
    }

    void preAppSpecialize(zygisk::AppSpecializeArgs *args) override {
        is_systemui_ = false;
        if (args && args->nice_name) {
            const char *name = env_->GetStringUTFChars(args->nice_name, nullptr);
            if (name) {
                if (std::strcmp(name, "com.android.systemui") == 0) {
                    is_systemui_ = true;
                }
                env_->ReleaseStringUTFChars(args->nice_name, name);
            }
        }
        if (!is_systemui_) {
            api_->setOption(zygisk::DLCLOSE_MODULE_LIBRARY);
        }
    }

    void postAppSpecialize(const zygisk::AppSpecializeArgs * /*args*/) override {
        if (!is_systemui_) return;

        LOGI("Loaded in com.android.systemui");

        jclass t_cls = env_->FindClass("java/lang/Throwable");
        if (t_cls) {
            g_throwable_cls = static_cast<jclass>(env_->NewGlobalRef(t_cls));
            g_throwable_ctor = env_->GetMethodID(g_throwable_cls, "<init>", "()V");
            g_get_stack_trace = env_->GetMethodID(g_throwable_cls, "getStackTrace", "()[Ljava/lang/StackTraceElement;");
            env_->DeleteLocalRef(t_cls);
        }
        jclass ste_cls = env_->FindClass("java/lang/StackTraceElement");
        if (ste_cls) {
            g_get_class_name = env_->GetMethodID(ste_cls, "getClassName", "()Ljava/lang/String;");
            env_->DeleteLocalRef(ste_cls);
        }
        if (env_->ExceptionCheck()) env_->ExceptionClear();

        JNINativeMethod methods[] = {
            {"native_get_int", "(Ljava/lang/String;I)I", reinterpret_cast<void *>(hook_native_get_int)}
        };
        api_->hookJniNativeMethods(env_, "android/os/SystemProperties", methods, 1);
        g_orig_native_get_int = reinterpret_cast<NativeGetIntFn>(methods[0].fnPtr);
        LOGI("hookJniNativeMethods registered (orig=%p, hook=%p)",
             reinterpret_cast<void *>(g_orig_native_get_int),
             reinterpret_cast<void *>(hook_native_get_int));
    }

private:
    zygisk::Api *api_ = nullptr;
    JNIEnv *env_ = nullptr;
    bool is_systemui_ = false;
};

} // namespace

REGISTER_ZYGISK_MODULE(RequazaZygiskModule)

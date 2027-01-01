// Minimal official Zygisk API v4 header (matches Magisk / Zygisk Next API v4)
#pragma once

#include <jni.h>
#include <sys/types.h>
#include <stdint.h>

#define ZYGISK_API_VERSION 4

namespace zygisk {

struct Api;
class AppSpecializeArgs;
class ServerSpecializeArgs;

class ModuleBase {
public:
    virtual void onLoad([[maybe_unused]] Api *api, [[maybe_unused]] JNIEnv *env) {}
    virtual void preAppSpecialize([[maybe_unused]] AppSpecializeArgs *args) {}
    virtual void postAppSpecialize([[maybe_unused]] const AppSpecializeArgs *args) {}
    virtual void preServerSpecialize([[maybe_unused]] ServerSpecializeArgs *args) {}
    virtual void postServerSpecialize([[maybe_unused]] const ServerSpecializeArgs *args) {}
};

struct AppSpecializeArgs {
    jint &uid;
    jint &gid;
    jintArray &gids;
    jint &runtime_flags;
    jobjectArray &rlimits;
    jint &mount_external;
    jstring &se_info;
    jstring &nice_name;
    jstring &instruction_set;
    jstring &app_data_dir;

    jintArray *const fds_to_ignore;
    jboolean *const is_child_zygote;
    jboolean *const is_top_app;
    jobjectArray *const pkg_data_info_list;
    jobjectArray *const whitelisted_data_info_list;
    jboolean *const mount_data_mirror;
    jboolean *const mount_storage_mirror;

    AppSpecializeArgs() = delete;
};

struct ServerSpecializeArgs {
    jint &uid;
    jint &gid;
    jintArray &gids;
    jint &runtime_flags;
    jlong &permitted_capabilities;
    jlong &effective_capabilities;

    ServerSpecializeArgs() = delete;
};

enum Option : int {
    FORCE_DENYLIST_UNMOUNT = 0,
    DLCLOSE_MODULE_LIBRARY = 1,
};

enum StateFlag : uint32_t {
    PROCESS_GRANTED_ROOT = (1u << 0),
    PROCESS_ON_DENYLIST = (1u << 1),
};

namespace internal {

struct module_abi {
    long api_version;
    ModuleBase *impl;
    void (*preAppSpecialize)(ModuleBase *, AppSpecializeArgs *);
    void (*postAppSpecialize)(ModuleBase *, const AppSpecializeArgs *);
    void (*preServerSpecialize)(ModuleBase *, ServerSpecializeArgs *);
    void (*postServerSpecialize)(ModuleBase *, const ServerSpecializeArgs *);
};

struct api_table {
    void *impl;
    bool (*registerModule)(api_table *, module_abi *);

    void (*hookJniNativeMethods)(JNIEnv *, const char *, JNINativeMethod *, int);
    void (*pltHookRegister)(dev_t, ino_t, const char *, void *, void **);
    bool (*exemptFd)(int);
    bool (*pltHookCommit)();
    int (*connectCompanion)(void *);
    void (*setOption)(void *, Option);
    int (*getModuleDir)(void *);
    uint32_t (*getFlags)(void *);
};

template <class T>
void entry_impl(api_table *table, JNIEnv *env);

} // namespace internal

struct Api {
    void hookJniNativeMethods(JNIEnv *env, const char *className, JNINativeMethod *methods, int numMethods) {
        tbl->hookJniNativeMethods(env, className, methods, numMethods);
    }
    void pltHookRegister(dev_t dev, ino_t inode, const char *symbol, void *newFunc, void **oldFunc) {
        tbl->pltHookRegister(dev, inode, symbol, newFunc, oldFunc);
    }
    bool exemptFd(int fd) {
        return tbl->exemptFd(fd);
    }
    bool pltHookCommit() {
        return tbl->pltHookCommit();
    }
    int connectCompanion() {
        return tbl->connectCompanion(tbl->impl);
    }
    void setOption(Option opt) {
        tbl->setOption(tbl->impl, opt);
    }
    int getModuleDir() {
        return tbl->getModuleDir(tbl->impl);
    }
    uint32_t getFlags() {
        return tbl->getFlags(tbl->impl);
    }

    template <class T>
    friend void internal::entry_impl(internal::api_table *, JNIEnv *);

private:
    internal::api_table *tbl;
};

namespace internal {

template <class T>
void entry_impl(api_table *table, JNIEnv *env) {
    static Api api_instance{};
    static T module{};
    static module_abi abi{
        ZYGISK_API_VERSION,
        &module,
        [](ModuleBase *m, AppSpecializeArgs *args) { static_cast<T *>(m)->preAppSpecialize(args); },
        [](ModuleBase *m, const AppSpecializeArgs *args) { static_cast<T *>(m)->postAppSpecialize(args); },
        [](ModuleBase *m, ServerSpecializeArgs *args) { static_cast<T *>(m)->preServerSpecialize(args); },
        [](ModuleBase *m, const ServerSpecializeArgs *args) { static_cast<T *>(m)->postServerSpecialize(args); },
    };
    api_instance.tbl = table;
    if (!table->registerModule(table, &abi)) return;
    module.onLoad(&api_instance, env);
}

} // namespace internal

} // namespace zygisk

#define REGISTER_ZYGISK_MODULE(clazz) \
    extern "C" [[gnu::visibility("default")]] \
    void zygisk_module_entry(zygisk::internal::api_table *table, JNIEnv *env) { \
        zygisk::internal::entry_impl<clazz>(table, env); \
    }

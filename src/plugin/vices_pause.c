/* VICES pause entry: one row in the game's pause menu that opens the VICES
 * screen. The row only sends the "vices.open" event; the VICES Luau script
 * draws everything. The script sends "vices.label" with the row text in the
 * game's language. */
#include <stdint.h>
#include <stddef.h>
#include "vise.h"

static const vise_host_api_v1 *g_host;
static vise_handle_t g_entry;
static int g_have_entry;
static char g_label[128] = "VICES";
static size_t g_label_len = 5;

static vise_str_view_t sv(const char *s, size_t n) { vise_str_view_t v; v.data = s; v.len = n; return v; }
static size_t slen(const char *s) { size_t n = 0; while (s[n]) n++; return n; }

static void say(const char *s) { g_host->log(g_host->ctx, VISE_LOG_INFO, sv(s, slen(s))); }

/* The game's alert screens do not draw while the pause menu is up, so the row
 * also presses Esc once to leave the pause menu; the script opens its screen
 * a moment later. */
__declspec(dllimport) void __stdcall keybd_event(unsigned char vk, unsigned char scan, unsigned long flags, uintptr_t extra);

__declspec(dllimport) void *__stdcall CreateThread(void *attr, size_t stack, unsigned long (__stdcall *fn)(void *), void *arg, unsigned long flags, unsigned long *id);
__declspec(dllimport) int __stdcall CloseHandle(void *h);
__declspec(dllimport) void __stdcall Sleep(unsigned long ms);

/* The game reads the key state once a frame: a press and release in the same
 * instant is missed, so the release comes a few frames later. */
static unsigned long __stdcall press_esc(void *arg) {
    (void)arg;
    Sleep(30);
    keybd_event(0x1B, 0x01, 0, 0);
    Sleep(120);
    keybd_event(0x1B, 0x01, 0x0002, 0);
    return 0;
}

static int32_t VISE_CALL on_select(void *user, vise_handle_t entry) {
    (void)user; (void)entry;
    void *th = CreateThread(0, 0, press_esc, 0, 0, 0);
    if (th) CloseHandle(th);
    g_host->emit_event(g_host->ctx, sv("vices.open", 10), sv("", 0), VISE_EVENT_EMIT_DEFERRED);
    return 1;
}

static void add_entry(void) {
    vise_pause_entry_desc_v1 d;
    unsigned char *p = (unsigned char *)&d;
    for (size_t i = 0; i < sizeof d; i++) p[i] = 0;
    d.size = sizeof d;
    d.flags = VISE_PAUSE_ENTRY_FLAG_TOP_LEVEL;
    d.label = sv(g_label, g_label_len);
    d.on_select = on_select;
    d.icon_kind = VISE_PAUSE_ICON_DEFAULT;
    if (g_host->register_pause_entry(g_host->ctx, &d, &g_entry) == VISE_OK) {
        g_have_entry = 1;
        say("[vices-pause] pause row added");
    } else {
        say("[vices-pause] pause row refused");
    }
}

/* payload is a JSON string such as "\"ПОРОКИ\"" (no escapes expected). */
static void VISE_CALL on_label(void *user, vise_str_view_t name, vise_str_view_t payload) {
    (void)user; (void)name;
    const char *s = payload.data;
    size_t n = payload.len;
    if (n >= 2 && s[0] == '"' && s[n - 1] == '"') { s++; n -= 2; }
    if (n == 0 || n >= sizeof g_label) return;
    for (size_t i = 0; i < n; i++) { if ((unsigned char)s[i] < 0x20 || s[i] == '\\') return; }
    if (n == g_label_len) {
        size_t i = 0;
        while (i < n && g_label[i] == s[i]) i++;
        if (i == n && g_have_entry) return;
    }
    for (size_t i = 0; i < n; i++) g_label[i] = s[i];
    g_label[n] = 0;
    g_label_len = n;
    if (g_have_entry) {
        g_host->unregister_pause_entry(g_host->ctx, g_entry);
        g_have_entry = 0;
    }
    add_entry();
}

VISE_PLUGIN_EXPORT vise_status_t VISE_CALL vise_plugin_init(const vise_host_api_v1 *host, vise_plugin_info_v1 *info) {
    if (!host || !info) return VISE_ERR_INVALID_ARG;
    if (host->abi_minor < 5 || host->size < offsetof(vise_host_api_v1, set_pause_page_active)) return VISE_ERR_ABI_MISMATCH;
    g_host = host;
    info->size = sizeof *info;
    info->abi_major = VISE_ABI_MAJOR;
    info->abi_minor = 5;
    info->name = sv("VICES pause row", 15);
    info->version = sv("0.1.0", 5);
    info->author = sv("VICES", 5);
    int32_t present = 0;
    host->query_capability(host->ctx, sv("pause_menu", 10), &present);
    if (!present) { say("[vices-pause] no pause_menu capability"); return VISE_OK; }
    vise_handle_t sub;
    host->subscribe_event(host->ctx, sv("vices.label", 11), on_label, NULL, &sub);
    add_entry();
    return VISE_OK;
}

int __stdcall DllMain(void *h, unsigned long reason, void *r) { (void)h; (void)reason; (void)r; return 1; }

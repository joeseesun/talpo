#ifndef VOCO_BRIDGE_H
#define VOCO_BRIDGE_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

// ---- Event IDs returned by voco_poll_event ----
#define VOCO_EV_NONE            0
#define VOCO_EV_SHOW_WINDOW     1
#define VOCO_EV_OPEN_SETTINGS   2
#define VOCO_EV_QUIT            3
#define VOCO_EV_TRANSCRIPT      4
#define VOCO_EV_AI_REQUEST      5
#define VOCO_EV_CLOUD_ASR_REQ   6
#define VOCO_EV_SPEAK_LAST      7
#define VOCO_EV_TOGGLE_ENABLED  8
#define VOCO_EV_TOGGLE_PASTE    9
#define VOCO_EV_TOGGLE_FLICK    10
#define VOCO_EV_SET_LANG        11
#define VOCO_EV_TTS_DONE        12
#define VOCO_EV_PERMS_CHANGED   13
#define VOCO_EV_CLEAR_HISTORY   14
#define VOCO_EV_SET_HOTKEY      15
#define VOCO_EV_RETRY_LAST      16
#define VOCO_EV_DL_PROGRESS     17
#define VOCO_EV_DL_DONE         18

// Local ASR wrappers (native/voco_asr.c)
const void *voco_asr_open(const char *model_path, const char *tokens_path, const char *language);
int32_t voco_asr_decode_pcm16(const void *handle, const int16_t *audio, int32_t count, char *out_buf, int32_t out_cap);
void voco_asr_close(const void *handle);

int32_t voco_tinyasr_decode_pcm16(const char *model_path, const char *vad_path, const char *lang, const char *hotwords, const int16_t *audio, int32_t count, char *out_buf, int32_t out_cap);
void voco_tinyasr_shutdown(void);

int32_t voco_cohere_decode_pcm16(const char *model_path, const char *runtime_dir, const char *lang, const char *hotwords, const int16_t *audio, int32_t count, char *out_buf, int32_t out_cap);
void voco_cohere_shutdown(void);

int32_t voco_file_magic_ok(const char *path, const char *engine);

// Async local ASR & model downloads (native/voco_mac.m)
void voco_local_asr_transcribe_async(const char *engine, const char *model_path, const char *runtime_dir, const char *lang, const char *hotwords, const char *fallback_text);
int32_t voco_asr_download_start(const char *model_id);
void voco_asr_download_cancel(const char *model_id);

// Runtime lifecycle
int32_t voco_mac_ping(void);
void voco_init_runtime(uint64_t ui_host);
void voco_shutdown_runtime(void);
void voco_request_quit(void);
int32_t voco_should_quit(void);
void voco_show_main_window(void);
void voco_hide_main_window(void);
void voco_set_window_theme(int32_t is_dark);
void voco_install_close_to_hide(void);
void voco_sync_config(
    int32_t enabled,
    const char *lang_code,
    int32_t auto_paste,
    int32_t hotkey_mode,      // 0=right_option, 1=left_option, 2=right_command, 3=fn, 4=right_control, 5=opt_space, 6=ctrl_space, 7=off, 8=left_command, 9=left_control
    int32_t hotkey_single_tap,
    int32_t translate_hotkey, // 0=opt_shift_space, 1=ctrl_shift_t, 2=off
    int32_t hold_ms,          // 0=off, 250, 350, 500, 800
    int32_t quick_button,     // 0=side, 1=middle, 2=off
    int32_t flick_enabled,
    int32_t haptics_enabled,
    int32_t sound_enabled,
    int32_t mute_during_record,
    int32_t asr_backend_mode, // 0=sensevoice_builtin, 1=apple_only, 2=delegate_to_blood
    const char *vocab_csv,
    const char *proxy_url
);
void voco_sync_history_json(const char *json_lines);

// Event queue (Blood polls on tick)
int32_t voco_poll_event(char *out_a, int32_t cap_a, char *out_b, int32_t cap_b, int32_t *out_int);
void voco_complete_ai(const char *text, const char *fallback_err);
void voco_complete_ai_for_session(int32_t session_id, const char *text, const char *fallback_err);
void voco_ai_http_async(
    int32_t session_id,
    const char *url,
    const char *headers_nl,
    const char *body,
    const char *proto,
    const char *fallback_text,
    int32_t timeout_sec
);
void voco_ai_cli_async(
    int32_t session_id,
    const char *exe_path,
    const char *args_json,
    const char *fallback_text,
    int32_t timeout_sec
);
void voco_complete_cloud_asr(const char *text, const char *fallback_err);
void voco_get_last_wav(uint8_t *out_buf, int32_t cap, int32_t *out_len);
int32_t voco_has_last_wav(void);
void voco_retry_last_audio(void);
int32_t voco_frontmost_bundle_id(char *out_buf, int32_t out_cap);
void voco_hud_toast(const char *msg);

// Permissions
int32_t voco_has_mic_permission(void);
int32_t voco_has_ax_permission(void);
int32_t voco_sensevoice_ready(void);
void voco_request_mic_permission(void);
void voco_request_ax_permission(void);

// Keychain ("ai.qiaomu.voco")
int32_t voco_keychain_set(const char *account, const char *secret);
int32_t voco_keychain_get(const char *account, char *out_buf, int32_t out_cap);
int32_t voco_keychain_del(const char *account);
int32_t voco_keychain_has(const char *account);

// HTTP / HTTPS client (proxy-aware, no redirects)
int32_t voco_http_request(
    const char *method,
    const char *url,
    const char *headers_nl,  // "Key: Value\nKey2: Value2"
    const uint8_t *body,
    int32_t body_len,
    uint8_t *resp_buf,
    int32_t resp_cap,
    int32_t *out_status,
    int32_t timeout_sec
);
int32_t voco_http_multipart_wav(
    const char *url,
    const char *auth_header,
    const char *model_field,
    const uint8_t *wav_data,
    int32_t wav_len,
    char *resp_buf,
    int32_t resp_cap,
    int32_t *out_status,
    int32_t timeout_sec
);

// Audio & TTS
void voco_tts_speak_system(const char *text, const char *voice_name, double rate);
void voco_tts_play_bytes(const uint8_t *data, int32_t len, double rate);
void voco_tts_stop(void);
int32_t voco_tts_is_speaking(void);

// System utilities
void voco_clipboard_set(const char *text);
int32_t voco_clipboard_get(char *out_buf, int32_t out_cap);
int32_t voco_list_dir_files(const char *dir_path, char *out_buf, int32_t out_cap);
void voco_open_url(const char *url);
void voco_reveal_app(void);
int32_t voco_pick_executable(char *out_path, int32_t out_cap);
void voco_set_launch_at_login(int32_t enabled);
int32_t voco_set_app_icon(const char *png_path);
int32_t voco_resource_dir(char *out_path, int32_t out_cap);
int32_t voco_load_png_rgba(const char *png_path, uint8_t *out_rgba, int32_t max_bytes, int32_t *out_w, int32_t *out_h);
int32_t voco_get_status_code(void); // bit0=mic, bit1=ax, bit2=sensevoice, bit3=listening, bit4=speaking

#ifdef __cplusplus
}
#endif

#endif

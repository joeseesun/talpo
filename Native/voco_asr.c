#include "voco_bridge.h"
#include "c-api.h"
#include <stdlib.h>
#include <string.h>

const void *voco_asr_open(const char *model_path, const char *tokens_path, const char *language) {
    if (!model_path || !tokens_path) return NULL;
    SherpaOnnxOfflineRecognizerConfig c = {0};
    c.feat_config.sample_rate = 16000;
    c.feat_config.feature_dim = 80;
    c.model_config.sense_voice.model = model_path;
    c.model_config.sense_voice.language = language ? language : "auto";
    c.model_config.sense_voice.use_itn = 1;
    c.model_config.tokens = tokens_path;
    c.model_config.provider = "cpu";
    c.model_config.num_threads = 4;
    c.decoding_method = "greedy_search";
    return SherpaOnnxCreateOfflineRecognizer(&c);
}

int32_t voco_asr_decode_pcm16(const void *handle, const int16_t *audio, int32_t count, char *out_buf, int32_t out_cap) {
    if (!handle || !audio || !out_buf || out_cap <= 1 || count < 1600 || count > 480000) return -1;
    const SherpaOnnxOfflineStream *stream = SherpaOnnxCreateOfflineStream(handle);
    if (!stream) return -1;
    float *samples = (float *)calloc((size_t)count + 2400, sizeof(float));
    int32_t written = -1;
    if (samples) {
        for (int32_t i = 0; i < count; i++) samples[i] = audio[i] / 32768.0f;
        SherpaOnnxAcceptWaveformOffline(stream, 16000, samples, count + 2400);
        SherpaOnnxDecodeOfflineStream(handle, stream);
        const SherpaOnnxOfflineRecognizerResult *r = SherpaOnnxGetOfflineStreamResult(stream);
        if (r && r->text) {
            size_t len = strlen(r->text);
            if ((int32_t)len >= out_cap) len = (size_t)(out_cap - 1);
            memcpy(out_buf, r->text, len);
            out_buf[len] = '\0';
            written = (int32_t)len;
        }
        if (r) SherpaOnnxDestroyOfflineRecognizerResult(r);
        free(samples);
    }
    SherpaOnnxDestroyOfflineStream(stream);
    return written;
}

void voco_asr_close(const void *handle) {
    if (handle) SherpaOnnxDestroyOfflineRecognizer(handle);
}

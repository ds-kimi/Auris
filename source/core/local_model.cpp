// Mirrors the path each backend opens at Init, so "missing" here means Init would fail
#include "core/local_model.h"
#include "core/auris_config.h"
#include "transcribe/onnx/onnx_model_paths.h"
#include <cstdio>

static bool FileReadable(const std::string& path) {
    FILE* f = path.empty() ? nullptr : fopen(path.c_str(), "rb");
    if (!f) return false;
    fclose(f);
    return true;
}

bool LocalModelPresent(const std::string& modelPath) {
    WhisperConfig cfg = GetWhisperConfig();
#ifdef AURIS_WITH_ONNX
    if (cfg.backend == "onnx") {
        OnnxModelPaths paths;
        return ResolveOnnxModelPaths(cfg, paths);
    }
#endif
    // 32-bit builds fall back to whisper for "onnx", so cfg.model is what loads
    return FileReadable(modelPath);
}

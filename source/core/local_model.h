// Lets Lua decide on capture-only mode before Init tries to load a model
#pragma once
#include <string>

// True when the configured local backend finds its model files: modelPath for
// whisper, onnx_model_dir for the ONNX backend (64-bit builds only)
bool LocalModelPresent(const std::string& modelPath);

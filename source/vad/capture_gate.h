// Speech gate for capture-only delivery, where no worker pool exists
#pragma once
#include <vector>

// Same two gates a transcribing worker applies (energy, then Silero when its
// model file is present), run on the calling thread. False = no speech.
// The audio is never cropped: capture consumers want what was actually said.
bool GateCapturedAudio(const std::vector<float>& audio);
// Frees the lazily created Silero context
void ShutdownCaptureGate();

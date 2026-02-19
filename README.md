# Local Whisper Dictation

Local push-to-talk dictation on macOS with fully local transcription (`whisper.cpp`) and direct text insertion at the cursor.

## What this does

- Trigger dictation by double-tapping `right_command`.
- First trigger starts microphone transcription.
- Second trigger stops transcription and types the last finalized utterance into the focused app.
- No clipboard dependency and no cloud transcription service.

## Stack

- [whisper.cpp](https://github.com/ggml-org/whisper.cpp) for local ASR.
- [Karabiner-Elements](https://karabiner-elements.pqrs.org/) for double-tap hotkey remap.
- [Hammerspoon](https://www.hammerspoon.org/) for process orchestration and keystroke injection.

## Repository layout

- `configs/hammerspoon.init.sample.lua`: sample `~/.hammerspoon/init.lua`.
- `configs/karabiner.sample.json`: sample Karabiner profile/rule JSON.
- `whisper.cpp/`: runtime checkout, build, and models (ignored by git).

## Prerequisites

Install tools:

```bash
brew install sdl2 cmake
brew install --cask hammerspoon karabiner-elements
```

## Setup

### 1) Get and build whisper.cpp

From repo root:

```bash
git clone https://github.com/ggml-org/whisper.cpp.git whisper.cpp
cd whisper.cpp
cmake -B build -DWHISPER_SDL2=ON
cmake --build build -j --config Release
```

Download one model (or more for testing):

```bash
./models/download-ggml-model.sh small.en
./models/download-ggml-model.sh large-v3
```

Model guidance:

- `small.en`: good quality/latency balance.
- `large-v3`: best quality, highest latency and resource usage.

### 2) Install Hammerspoon config

Copy the sample config into place:

```bash
mkdir -p "$HOME/.hammerspoon"
cp configs/hammerspoon.init.sample.lua "$HOME/.hammerspoon/init.lua"
```

If needed, edit this line in `~/.hammerspoon/init.lua` to match your local model:

```lua
local WHISPER_MODEL = WHISPER_DIR .. "/models/ggml-large-v3.bin"
```

### 3) Install Karabiner rule

If you do not already maintain a custom Karabiner profile, you can copy the sample:

```bash
mkdir -p "$HOME/.config/karabiner"
cp configs/karabiner.sample.json "$HOME/.config/karabiner/karabiner.json"
```

If you already have a Karabiner setup, merge only the rule under:

- `profiles[].complex_modifications.rules[]`

Do not overwrite unrelated existing rules unless intended.

### 4) Reload apps

- Open Karabiner-Elements.
- Open Hammerspoon and use menu bar -> `Reload Config`.

## macOS permissions

Grant/confirm these permissions:

- Hammerspoon -> Accessibility.
- Hammerspoon -> Input Monitoring (recommended).
- Microphone access for the dictation workflow.

Without these permissions, hotkeys or keystroke insertion may fail.

## Usage

1. Double-tap `right_command` to start dictation.
2. Speak.
3. Double-tap `right_command` again to stop and insert text at cursor.

Text insertion is skipped when Secure Input is enabled. You will receive a notification instead.

## Tuning

Edit args in `~/.hammerspoon/init.lua`:

- `-t` controls thread count.
- `--length` and `-vth` affect chunking and VAD behavior.
- Swap model file path to test quality/latency tradeoffs.

## Troubleshooting

- If `whisper-stream` fails after moving directories, rebuild in the new location.
- If Karabiner hotkey is not firing, open Karabiner-Elements and verify active profile/rule.
- If no text is inserted, check Hammerspoon permissions and Secure Input status.

## Public repo safety checklist

Before publishing:

```bash
git ls-files
git status
```

Confirm only expected files are tracked (`README`, `configs`, `LICENSE`, `.gitignore`).

This repo intentionally ignores `whisper.cpp/` so downloaded models and build artifacts are not committed.

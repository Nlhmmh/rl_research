.DEFAULT_GOAL := help
GODOT ?= $(or $(shell command -v godot),$(wildcard /Applications/Godot.app/Contents/MacOS/Godot),godot)
export GODOT
PYTHON ?= python3
VENV := ai-training/.venv
PY := $(VENV)/bin/python
ALGORITHM ?= q-learning
STEPS ?= 3000
AGENTS ?= 1
SEED ?= 11
PLATFORM ?= web

preset_web := Web
preset_android := Android
preset_ios := iOS
preset_macos := macOS
preset_windows := Windows Desktop
preset_linux := Linux
PRESET := $(preset_$(PLATFORM))

.PHONY: help setup check-godot run train build pack apk a w check-platform
help:
	@printf '%s\n' \
	  'make setup    Import Godot assets and install Python training dependencies' \
	  'make run      Launch Zawgyi fullscreen (Godot 4.8 only, no Python needed)' \
	  'make train    Train Q-learning for 3000 steps with seed 11 and save charts' \
	  'make train ALGORITHM=dqn STEPS=100000 AGENTS=2 SEED=11' \
	  'make build    Export a release build to builds/ (requires 4.8 templates)' \
	  'make build PLATFORM=macos    Choose web (default), android, ios, macos, windows or linux' \
	  'make apk      Build the Android APK to builds/Android/Zawgyi.apk (requires 4.8 templates + Android SDK/JDK)' \
	  'make a        Install + launch on a connected phone, else boot the emulator, build and install' \
	  'make w        Build the Web export and serve builds/Web on http://localhost:8000' \
	  'make pack     Create a resource ZIP without a platform executable' \
	  'Override GODOT and PYTHON with executable paths if needed.'

check-godot:
	@version=$$("$(GODOT)" --version) && case "$$version" in \
	  4.8.*) exit 0 ;; esac; \
	  echo 'Godot 4.8 required. Set GODOT to the editor executable.' >&2; exit 1

setup: check-godot $(VENV)/.ready
	"$(GODOT)" --headless --path godot-game --import

$(VENV)/.ready: ai-training/requirements.txt
	@test -x "$(PY)" || "$(PYTHON)" -m venv "$(VENV)"
	"$(PY)" -m pip install -r "$<"
	@touch "$@"

run: check-godot
	@test -f godot-game/.godot/uid_cache.bin || "$(GODOT)" --headless --path godot-game --import
	"$(GODOT)" --path godot-game --fullscreen $(RUN_ARGS)

train: check-godot $(VENV)/.ready
	"$(PY)" ai-training/train.py --algorithm "$(ALGORITHM)" --steps "$(STEPS)" \
	  --agents "$(AGENTS)" --seed "$(SEED)" --charts

check-platform:
	@test -n "$(PRESET)" || { echo 'Unknown PLATFORM. See make help.' >&2; exit 1; }

build pack: prepare-export
.PHONY: prepare-export
prepare-export: check-platform check-godot
	@mkdir -p "builds/$(PRESET)"

build:
	@if [ "$(PRESET)" = "Android" ]; then \
		sh tools/export-android.sh "$(GODOT)" "$(PRESET)"; \
	else \
		"$(GODOT)" --headless --path godot-game --export-release "$(PRESET)"; \
	fi

pack:
	"$(GODOT)" --headless --path godot-game --export-pack "$(PRESET)" "../builds/$(PRESET)/resources.zip"

apk: check-godot
	@mkdir -p builds/Android
	sh tools/export-android.sh "$(GODOT)" Android
	@test -f builds/Android/Zawgyi.apk

.PHONY: a
a:
	@sh tools/run-android.sh

# Build the single-threaded Web export, then serve it. Godot web exports
# must be served over HTTP (not file://) and require COOP/COEP headers
# only for threaded builds; this preset is single-threaded.
WEB_PORT ?= 8000
w: check-godot
	@mkdir -p builds/Web
	"$(GODOT)" --headless --path godot-game --export-release Web
	@test -f builds/Web/index.html
	@printf '\nZawgyi (Web) at http://localhost:$(WEB_PORT)/ — Ctrl+C to stop\n\n'
	cd builds/Web && $(PYTHON) -m http.server $(WEB_PORT)

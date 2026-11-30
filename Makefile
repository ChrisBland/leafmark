BUILD_DIR ?= build
ARCH ?= $(shell uname -m)
APP := $(BUILD_DIR)/Leafmark.app
CONTENTS := $(APP)/Contents
BINARY := $(BUILD_DIR)/bin/$(ARCH)/Leafmark
SWIFTC := xcrun swiftc -swift-version 5 -module-cache-path "$(BUILD_DIR)/module-cache" -target $(ARCH)-apple-macos14.0
SOURCES := $(wildcard Sources/*.swift)
ASSETS := $(wildcard Resources/* Resources/Vendor/*)

ifdef SPARKLE_DIR
UPDATE_FLAGS := -D LEAFMARK_UPDATES -F "$(SPARKLE_DIR)" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks
endif

.PHONY: all binary run test
all: $(CONTENTS)/_CodeSignature/CodeResources
binary: $(BINARY)

$(BINARY): $(SOURCES) Makefile
	mkdir -p "$(@D)" "$(BUILD_DIR)/module-cache"
	$(SWIFTC) -O $(UPDATE_FLAGS) $(SOURCES) -o "$@"

$(CONTENTS)/_CodeSignature/CodeResources: $(BINARY) $(ASSETS) Info.plist Makefile
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	cp "$(BINARY)" "$(CONTENTS)/MacOS/Leafmark"
	cp Info.plist "$(CONTENTS)/Info.plist"
	cp -R Resources/ "$(CONTENTS)/Resources/"
	codesign --force --sign - "$(APP)"
	touch "$@"

run: all
	open "$(APP)"

test: $(BUILD_DIR)/check-documents
	"$(BUILD_DIR)/check-documents"
	node Tests/render.cjs
	plutil -lint Info.plist

$(BUILD_DIR)/check-documents: Sources/Document.swift Sources/FileMonitor.swift Tests/main.swift Makefile
	mkdir -p "$(BUILD_DIR)/module-cache"
	$(SWIFTC) Sources/Document.swift Sources/FileMonitor.swift Tests/main.swift -o "$@"

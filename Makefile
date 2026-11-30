APP := build/Leafmark.app
CONTENTS := $(APP)/Contents
SWIFTC := xcrun swiftc -swift-version 5 -module-cache-path build/module-cache -target $(shell uname -m)-apple-macos14.0
SOURCES := $(wildcard Sources/*.swift)
ASSETS := $(wildcard Resources/* Resources/Vendor/*)

.PHONY: all run test
all: $(CONTENTS)/_CodeSignature/CodeResources

$(CONTENTS)/_CodeSignature/CodeResources: $(SOURCES) $(ASSETS) Info.plist Makefile
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources" build/module-cache
	$(SWIFTC) -O $(SOURCES) -o "$(CONTENTS)/MacOS/Leafmark"
	cp Info.plist "$(CONTENTS)/Info.plist"
	cp -R Resources/ "$(CONTENTS)/Resources/"
	codesign --force --sign - "$(APP)"
	touch "$@"

run: all
	open "$(APP)"

test: build/check-documents
	./build/check-documents
	node Tests/render.cjs
	plutil -lint Info.plist

build/check-documents: Sources/Document.swift Sources/FileMonitor.swift Tests/main.swift Makefile
	mkdir -p build/module-cache
	$(SWIFTC) Sources/Document.swift Sources/FileMonitor.swift Tests/main.swift -o "$@"

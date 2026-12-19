.PHONY: build universal test integration fields preview
build:
	Scripts/build.sh

universal:
	Scripts/build.sh --universal

test:
	Scripts/swiftc.sh Sources/Codes.swift Tests/Core.swift -o .build/tests
	.build/tests
	node --test Tests/Worker.mjs

integration:
	Scripts/swiftc.sh Sources/Browser.swift Sources/Codes.swift Sources/Vault.swift Tests/Integration.swift -o .build/integration
	.build/integration --keychain

fields:
	Tests/Chrome.sh

preview:
	Scripts/swiftc.sh Sources/Codes.swift Sources/Vault.swift Sources/Picker.swift Tests/Render.swift -o .build/render
	.build/render

.PHONY: demo
demo:
	node Scripts/demo.mjs

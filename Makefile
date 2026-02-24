.PHONY: project clean

# Generate the Xcode project from project.yml using XcodeGen
project:
	@command -v xcodegen >/dev/null 2>&1 || { echo "XcodeGen is required. Install via: brew install xcodegen"; exit 1; }
	xcodegen generate
	@echo "Letra.xcodeproj generated. Open it in Xcode."

# Open in Xcode
open: project
	open Letra.xcodeproj

# Remove generated project
clean:
	rm -rf Letra.xcodeproj

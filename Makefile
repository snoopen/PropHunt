# PropHunt Makefile
# Builds the PropHunt SourceMod plugin

PLUGIN_NAME = prophunt
SCRIPTS_PATH = addons/sourcemod/scripting
PLUGINS_PATH = addons/sourcemod/plugins
INCLUDE_PATH = $(SCRIPTS_PATH)/include

# SourcePawn compiler
SPCOMP = spcomp
SPCOMP_FLAGS = -v2 -E -i "include"

# Source files
SOURCE_FILE = $(SCRIPTS_PATH)/$(PLUGIN_NAME).sp
OUTPUT_FILE = $(PLUGINS_PATH)/$(PLUGIN_NAME).smx

# Include file URLs
INCLUDE_URLS = \
	https://raw.githubusercontent.com/FlaminSarge/tf2attributes/master/scripting/include/tf2attributes.inc \
	https://raw.githubusercontent.com/asherkin/TF2Items/master/pawn/tf2items.inc \
	https://raw.githubusercontent.com/nosoop/SM-TFUtils/master/scripting/include/tf2utils.inc \
	https://raw.githubusercontent.com/nosoop/SM-TFEconData/master/scripting/include/tf_econ_data.inc \
	https://raw.githubusercontent.com/DoctorMcKay/sourcemod-plugins/master/scripting/include/morecolors.inc \
	https://raw.githubusercontent.com/sigsegv-mvm/StaticProps/master/scripting/include/StaticProps.inc

.PHONY: all deps clean dist help

# Default target
all: $(OUTPUT_FILE)

# Compile the plugin
$(OUTPUT_FILE): $(SOURCE_FILE)
	@echo "Compiling $(PLUGIN_NAME)..."
	@mkdir -p $(PLUGINS_PATH)
	@cd $(SCRIPTS_PATH) && $(SPCOMP) $(SPCOMP_FLAGS) -o "../plugins/$(PLUGIN_NAME).smx" "$(PLUGIN_NAME).sp"
	@echo "Successfully compiled to $(OUTPUT_FILE)"

# Download dependencies
deps:
	@echo "Downloading include dependencies..."
	@mkdir -p $(INCLUDE_PATH)
	@for url in $(INCLUDE_URLS); do \
		echo "  Downloading $$url"; \
		curl -sSL -o $(INCLUDE_PATH)/$$(basename $$url) $$url; \
	done
	@echo "Dependencies installed to $(INCLUDE_PATH)"

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	@rm -f $(OUTPUT_FILE)
	@echo "Clean complete"

# Clean dependencies
clean-deps:
	@echo "Cleaning dependencies..."
	@rm -f $(INCLUDE_PATH)/tf2attributes.inc
	@rm -f $(INCLUDE_PATH)/tf2items.inc
	@rm -f $(INCLUDE_PATH)/tf2utils.inc
	@rm -f $(INCLUDE_PATH)/tf_econ_data.inc
	@rm -f $(INCLUDE_PATH)/morecolors.inc
	@rm -f $(INCLUDE_PATH)/StaticProps.inc
	@echo "Dependencies cleaned"

# Create distribution zip
dist: $(OUTPUT_FILE)
	@echo "Creating distribution archive..."
	@zip -qq -r PropHunt.zip addons/sourcemod
	@echo "Distribution created: PropHunt.zip"

# Show help
help:
	@echo "PropHunt Makefile Targets:"
	@echo ""
	@echo "  make all        - Compile the plugin (default)"
	@echo "  make deps       - Download required include dependencies"
	@echo "  make clean      - Remove compiled plugin"
	@echo "  make clean-deps - Remove downloaded dependencies"
	@echo "  make dist       - Create distribution zip file"
	@echo "  make help       - Show this help message"
	@echo ""
	@echo "Requirements:"
	@echo "  - SourceMod compiler (spcomp) must be in PATH"
	@echo "  - curl for downloading dependencies"
	@echo "  - zip for creating distributions"
	@echo ""
	@echo "Quick start:"
	@echo "  make deps       # Download dependencies (first time only)"
	@echo "  make            # Compile the plugin"

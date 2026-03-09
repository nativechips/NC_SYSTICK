RTL_FLIST ?= $(RTL_DIR)/nc_systick.f
VERIF_FLIST ?= $(TB_DIR)/nc_systick_verify.f

# Copyright (c) 2025 nativechips.ai
# Author: Mohamed Shalan (shalan@nativechips.ai)
# License: Apache License 2.0

#==============================================================================
# nc_systick Build and Verification
#==============================================================================

#------------------------------------------------------------------------------
# Paths and Directories
#------------------------------------------------------------------------------

PROJECT := nc_systick
RTL_DIR := rtl
TB_DIR := tb
DOC_DIR := docs
SYN_DIR := synth
FW_DIR := fw
TMP_DIR := tmp

# Source files
RTL_SOURCES := $(RTL_DIR)/nc_systick.v
TB_SOURCES := $(TB_DIR)/tb_nc_systick.sv

# Output files
VVP_FILE := $(TMP_DIR)/$(PROJECT).vvp
VCD_FILE := $(TMP_DIR)/$(PROJECT).vcd
LOG_FILE := $(TMP_DIR)/$(PROJECT).log
LOG_VERIFY_SYN := $(TMP_DIR)/$(PROJECT)_synth.log

# Synthesis outputs
SYN_OUT := $(SYN_DIR)/$(PROJECT)_synth.v
SYN_VVP := $(SYN_DIR)/$(PROJECT)_synth.vvp

#------------------------------------------------------------------------------
# Tools
#------------------------------------------------------------------------------

# Verilog simulation
IVERILOG := iverilog -g2012
VVP := vvp

# Synthesis
YOSYS := yosys

# Python
PYTHON := python3

# Verification script
VERIF_SCRIPT := ../scripts/update_verification_md.py
VERIF_SYNTH_ENV := iverilog-synth

#------------------------------------------------------------------------------
# Targets
#------------------------------------------------------------------------------

.PHONY: verify verify_vcd synth-only verify-synth ppa ppa_vcd clean help all check-rtl-v2005

# Default target
all: verify

# Verification (RTL simulation)
verify: | $(TMP_DIR)
	@echo "======================================"
	@echo "Running $(PROJECT) Verification"
	@echo "======================================"
	$(IVERILOG) -o $(VVP_FILE) $(RTL_SOURCES) $(TB_SOURCES)
	@set -o pipefail; $(VVP) $(VVP_FILE) | tee "$(LOG_FILE)"
	$(PYTHON) "$(VERIF_SCRIPT)" --ip "$(abspath .)" --log "$(LOG_FILE)" --env "iverilog"
	@echo ""
	@echo "======================================"
	@echo "$(PROJECT) Verification Complete"
	@echo "======================================"

# Verification with VCD output
verify_vcd: | $(TMP_DIR)
	@echo "Running $(PROJECT) Verification with VCD..."
	$(IVERILOG) -o $(VVP_FILE) $(RTL_SOURCES) $(TB_SOURCES)
	$(VVP) $(VVP_FILE)
	@echo "VCD saved to $(VCD_FILE)"

# Synthesis only (no gate-level verification)
synth-only: | $(SYN_DIR)
	@echo "======================================"
	@echo "Running $(PROJECT) Synthesis"
	@echo "======================================"
	cd $(SYN_DIR) && $(YOSYS) synthesis.ys
	@echo ""
	@echo "======================================"
	@echo "$(PROJECT) Synthesis Complete"
	@echo "======================================"

# Gate-level verification
verify-synth: $(SYN_VVP) | $(TMP_DIR)
	@echo "======================================"
	@echo "Running $(PROJECT) Gate-Level Verification"
	@echo "======================================"
	@set -o pipefail; $(VVP) $(SYN_VVP) | tee $(LOG_VERIFY_SYN)
	$(PYTHON) "$(VERIF_SCRIPT)" --ip "$(abspath .)" --log "$(LOG_VERIFY_SYN)" --env "$(VERIF_SYNTH_ENV)"
	@echo ""
	@echo "======================================"
	@echo "$(PROJECT) Gate-Level Verification Complete"
	@echo "======================================"

# PPA analysis (if LMS flow is available)
ppa:
	@echo "Running PPA analysis..."
	@if [ -x ./run_lms_ppa.sh ]; then \
		./run_lms_ppa.sh; \
	else \
		echo "PPA script not found. Skipping PPA analysis."; \
	fi

# PPA with VCD
ppa_vcd:
	@echo "Running PPA analysis with VCD..."
	@if [ -x ./run_lms_ppa.sh ]; then \
		./run_lms_ppa.sh; \
	else \
		echo "PPA script not found. Skipping PPA analysis."; \
	fi

# Clean build outputs
clean:
	@echo "Cleaning $(PROJECT)..."
	rm -rf $(TMP_DIR)
	rm -f $(VCD_FILE)

# Clean everything including synthesis
cleanall: clean
	@echo "Cleaning synthesis outputs..."
	rm -rf $(SYN_DIR)/*_synth.v $(SYN_DIR)/*.log

# Help target
help:
	@echo "======================================"
	@echo "$(PROJECT) Build Targets"
	@echo "======================================"
	@echo ""
	@echo "Verification:"
	@echo "  make verify      - Run RTL simulation and verify"
	@echo "  make verify_vcd  - Run verification with VCD output"
	@echo ""
	@echo "Synthesis:"
	@echo "  make synth       - Synthesize RTL only"
	@echo "  make verify-synth - Synthesize and run gate-level verification"
	@echo ""
	@echo "PPA:"
	@echo "  make ppa         - Run PPA analysis (if available)"
	@echo "  make ppa_vcd     - Run PPA with VCD (if available)"
	@echo ""
	@echo "Clean:"
	@echo "  make clean       - Remove build outputs"
	@echo "  make cleanall     - Remove build and synthesis outputs"
	@echo ""
	@echo "Other:"
	@echo "  make all         - Default: run verification"
	@echo "  make help        - Show this help message"
	@echo ""
	@echo "Files:"
	@echo "  RTL:      $(RTL_SOURCES)"
	@echo "  Testbench: $(TB_SOURCES)"
	@echo ""
	@echo "Outputs:"
	@echo "  Simulation:   $(VVP_FILE)"
	@echo "  Log:          $(LOG_FILE)"
	@echo "  Waveform:     $(VCD_FILE)"
	@echo "  Synthesis:    $(SYN_OUT)"
	@echo ""

#------------------------------------------------------------------------------
# Directory creation
#------------------------------------------------------------------------------

$(TMP_DIR) $(SYN_DIR):
	@mkdir -p $@

#------------------------------------------------------------------------------
# Dependencies
#------------------------------------------------------------------------------

$(SYN_OUT): | $(SYN_DIR)
	@echo "Generating synthesized netlist..."
	cd $(SYN_DIR) && $(YOSYS) synthesis.ys

$(SYN_VVP): $(SYN_OUT)
	@echo "Compiling gate-level testbench..."
	$(IVERILOG) -o $(SYN_VVP) $(SYN_OUT) $(TB_SOURCES)

check-rtl-v2005:
	iverilog -g2005-sv -tnull -f $(RTL_FLIST)

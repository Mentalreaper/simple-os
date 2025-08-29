# =================================================================================================================== #
# Simple OS Makefile                                                                                                  #
# =================================================================================================================== #
# This Makefile automates the build process for our operating system.
# It will grow more complex as we add features, but starts simple.

# Tools we'll use
NASM = nasm                      # The Netwide Assembler for x86 assembly
QEMU = qemu-system-x86_64       # QEMU emulator for testing
DD = dd                          # Disk dump utility for creating disk images

# Directories
BUILD_DIR = build
BOOT_DIR = boot

# Output files
BOOT_BIN = $(BUILD_DIR)/boot.bin
DISK_IMG = $(BUILD_DIR)/disk.img

# =================================================================================================================== #
# Build targets                                                                                                       #
# =================================================================================================================== #

# Default target - build everything
all: $(DISK_IMG)

# Create the build directory if it doesn't exist
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Assemble the boot sector
# -f bin: Output raw binary (no headers, just machine code)
# -o: Output file
$(BOOT_BIN): $(BOOT_DIR)/boot.asm | $(BUILD_DIR)
	@echo "Assembling boot sector..."
	$(NASM) -f bin $< -o $@
	@echo "Boot sector size: $$(stat -c%s $(BOOT_BIN)) bytes (must be 512)"

# Create a disk image with our boot sector
# For now, this is just our boot sector, but later we'll add more
$(DISK_IMG): $(BOOT_BIN)
	@echo "Creating disk image..."
	cp $(BOOT_BIN) $(DISK_IMG)
	# Pad the disk image to at least 1MB (QEMU likes larger disks)
	# bs=1M: Block size of 1 megabyte
	# seek=1: Skip 1 block before writing
	# count=0: Write zero blocks (just extends the file)
	$(DD) if=/dev/zero of=$(DISK_IMG) bs=1M seek=1 count=0 2>/dev/null
	@echo "Disk image created: $(DISK_IMG)"

# =================================================================================================================== #
# Utility targets                                                                                                       #
# =================================================================================================================== #

# Run the OS in QEMU
run: $(DISK_IMG)
	@echo "Starting QEMU..."
	@echo "Press Ctrl+Alt+G to release mouse, Ctrl+Alt+F to fullscreen"
	$(QEMU) -drive file=$(DISK_IMG),format=raw

# Run in QEMU with debugging enabled
debug: $(DISK_IMG)
	@echo "Starting QEMU in debug mode..."
	@echo "Connect GDB with: target remote localhost:1234"
	$(QEMU) -drive file=$(DISK_IMG),format=raw -s -S

# Clean all build artifacts
clean:
	@echo "Cleaning build artifacts..."
	rm -rf $(BUILD_DIR)

# Hexdump the boot sector (useful for debugging)
hexdump: $(BOOT_BIN)
	@echo "Boot sector hexdump:"
	hexdump -C $(BOOT_BIN) | head -n 33  # Show first 512 bytes

# Verify the boot signature
verify: $(BOOT_BIN)
	@echo "Checking boot signature..."
	@if hexdump -s 510 -n 2 -e '1/2 "%04x"' $(BOOT_BIN) | grep -q "aa55"; then \
		echo "✓ Boot signature (0xAA55) found at offset 510"; \
	else \
		echo "✗ ERROR: Boot signature not found!"; \
		exit 1; \
	fi

# Show help
help:
	@echo "Simple OS Makefile targets:"
	@echo "  make         - Build the OS disk image"
	@echo "  make run     - Build and run in QEMU"
	@echo "  make debug   - Run in QEMU with GDB server"
	@echo "  make clean   - Remove all build artifacts"
	@echo "  make hexdump - Show hexadecimal dump of boot sector"
	@echo "  make verify  - Verify boot sector signature"
	@echo "  make help    - Show this help message"

# These targets don't create files with their names
.PHONY: all run debug clean hexdump verify help
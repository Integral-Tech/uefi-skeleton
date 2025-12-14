TARGET := main.efi
SHARED_LIB := $(TARGET:.efi=.so)
OBJS := $(TARGET:.efi=.o)

LDS := /usr/lib/elf_x86_64_efi.lds
CRT0 := /usr/lib/crt0-efi-x86_64.o

OVMF_CODE := /usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS := /usr/share/edk2/x64/OVMF_VARS.4m.fd
ESP_DIR := esp

CC := gcc
LD := ld
OBJCOPY := objcopy

override CFLAGS := -fpic \
                   -ffreestanding \
                   -fno-stack-protector \
                   -fno-stack-check \
                   -fshort-wchar \
                   -mno-red-zone \
                   -maccumulate-outgoing-args
        
override LDFLAGS := -shared \
                    -Bsymbolic \
                    -T $(LDS) \
                    -L /usr/lib \
                    -lefi \
                    -lgnuefi

$(TARGET): $(SHARED_LIB)
	objcopy -j .text \
                -j .sdata \
                -j .data \
                -j .rodata \
                -j .dynamic \
                -j .dynsym \
                -j .rel \
                -j .rela \
                -j .rel.* \
                -j .rela.* \
                -j .reloc \
                --target efi-app-x86_64 \
                --subsystem=10 \
                $^ $@

$(SHARED_LIB): $(OBJS)
	$(LD) $^ $(CRT0) $(LDFLAGS) -o $@

.PHONY: qemu-run clean
qemu-run: $(TARGET)
	cp $(OVMF_VARS) .
	install -Dm755 $^ $(ESP_DIR)/efi/boot/bootx64.efi
	qemu-system-x86_64 -enable-kvm \
                           -drive if=pflash,format=raw,index=0,file=$(OVMF_CODE),readonly=on \
                           -drive if=pflash,format=raw,index=1,file=$(notdir $(OVMF_VARS)) \
                           -drive format=raw,file=fat:rw:$(ESP_DIR)

clean:
	rm -rf $(OBJS) $(SHARED_LIB) $(TARGET) $(ESP_DIR) $(notdir $(OVMF_VARS))

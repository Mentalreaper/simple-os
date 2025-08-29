; =================================================================================================================== ;
; Simple OS Boot Sector                                                                                               ;
; =================================================================================================================== ;
; This boot sector is loaded by the BIOS at address 0x7C00.
; We're in 16-bit real mode with access to BIOS services.
;
; Memory Map at this point:
; 0x00000 - 0x003FF: Real mode interrupt vector table.
; 0x00400 - 0x004FF: BIOS data area.
; 0x07C00 - 0x07DFF: Our boot sector (512 bytes).
; 0x07E00 - 0x9FFFF: Free for our use (almost 600KB!).

[BITS 16]                   ; Tell NASM that we're writing 16-bit code.
[ORG 0x7C00]                ; Tell NASM that this code is to be loaded at address 0x7C00.

; =================================================================================================================== ;
; Entry Point | The CPU execution begins here                                                                         ;
; =================================================================================================================== ;
boot_start:
    ; The BIOS has left us in an undefined state, so we need to setup our own known-good environment.
    ; Clear interrupts while we set up the STACK
    cli                     ; Clear interrupt flag (disables interrupts)

    ; Setup segment registers:
    ; In real mode, physical address = segment * 16 + offset
    ; We'll use a flat model where all segments are 0!
    xor ax, ax              ; AX (A Extended Register) = 0 (XOR is smaller than `mov ax, 0`)
    mov ds, ax              ; Data Segment = AX (so 0)
    mov es, ax              ; Extra Segment = AX (so 0 again)
    mov ss, ax              ; Stack Segment = AX (and again 0)

    ; Setup the stack
    ; The stack grows downward, so we should start at our boot sector (or just below)
    mov sp, 0x7C00          ; Stack pointer is set to 0x7C00

    ; Re-enable interrupts now that the stack is setup
    sti                     ; Set interrupt flag (enable/reenable interrupts)

    ; =============================================================================================================== ;
    ; Print a character to show the boot worked                                                                       ;
    ; =============================================================================================================== ;
    ; We'll use the BIOS interrupt 0x10 (video service interrupt)
    ; Function AH=0x0E: Teletype output (i.e., print the character and advance the cursor
    mov ah, 0x0E            ; Set the AH (A High Register) to BIOS Teletype
    mov al, 'B'             ; Set the AL (A Low Register) to the character we want to print, in this case B
    mov bh, 0x00            ; Set the BH (B High Register) to Page number (0 for default) ???
    mov bl, 0x07            ; Set the BL (B Low Register) to Text attribute we want (in this case, white on black)
    int 0x10                ; Call the BIOS video interrupt

    ; Then we'll print a few more characters to the screen, we don't need to modify AH/BH/BL, just change the AL
    mov al, 'O'             ; This plus the interrupt is enough to print the character, as the previous settings are still in 
                            ;     the register.
    int 0x10                ; As above, we need to still call the video interrupt to print before changing the character
    mov al, 'O'
    int 0x10
    mov al, 'T'
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 'C'
    int 0x10
    mov al, 'O'
    int 0x10
    mov al, 'M'
    int 0x10
    mov al, 'P'
    int 0x10
    mov al, 'L'
    int 0x10
    mov al, 'E'
    int 0x10
    mov al, 'T'
    int 0x10
    mov al, 'E'
    int 0x10
    mov al, '!'
    int 0x10

; =================================================================================================================== ;
; Halt the CPU                                                                                                        ;
; =================================================================================================================== ;
; We'll use HLT in a loop because some events can wake the CPU from HLT
halt:
    hlt                     ; Halt the processor.
    jmp halt                ; If we somehow wake up, repeat this function.

; =================================================================================================================== ;
; Boot sector padding and signature                                                                                   ;
; =================================================================================================================== ;
; The boot sector must be exactly 512 bytes with 0xAA55 signature at the end

; Calculate the number of bytes we need to pad with our current code
; $ Means `current position`. $$ means `start of section`
times 510-($-$$)    db  0   ; Pad with zerores until byte 510

; Boot sector signature (this is just how the BIOS recognises a boottable)
dw  0xAA55                  ; Boottable signature at bytes 511-512 (double word, little-endian)
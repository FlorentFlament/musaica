;;;-----------------------------------------------------------------------------
;;; Header

	PROCESSOR 6502
	INCLUDE "vcs.h"		; Provides RIOT & TIA memory map
	INCLUDE "macro.h"	; This file includes some helper macros

;;; A few constants
LINE_HEIGHT = 7                 ; including one spacing line
RNG_BUFFER_LEN = 6

;;;-----------------------------------------------------------------------------
;;; RAM segment
	SEG.U   ram
	ORG     $0080
RAM_START equ *
rng_buf         ds.b RNG_BUFFER_LEN     ; 6 bytes pseudo-random number generator
rng_seed        ds.b RNG_BUFFER_LEN     ; RNG seed
frame_cnt       ds.b 2
hdr_cnt         ds.b 1                  ; Picture header counter - for
                                        ; smooth scrolling
mask            ds.b 3
audv0_proxy     ds.b 1
tmp             ds.b 1
        echo "Used RAM:", (* - RAM_START)d, "bytes"

    MAC WAIT_TIMINT
.wait_timint
	lda TIMINT
	beq .wait_timint
    ENDM


;;;-----------------------------------------------------------------------------
;;; Code segment
	SEG code
	ORG $F000

init:   SUBROUTINE
        CLEAN_START		; Initializes Registers & Memory
        lda #$01
        sta CTRLPF              ; Mirror playfield

;;; Initialize rng_seed (Random Number Generator Seed)
        ldx #(RNG_BUFFER_LEN - 1)
.rng_init:      SUBROUTINE
        txa
        sta rng_seed,Y
        dex
        bpl .rng_init

        ;lda #$06                ; div 31 : pure tone
        lda #$0c                ; div 6 : pure tone
        ;lda #$01                ; 4 bit poly
        sta AUDC0
;;; End initialization

main_loop:	SUBROUTINE
	VERTICAL_SYNC		; 4 scanlines Vertical Sync signal

.vblank:
;;; 47 vblank scanlines - 48th will be first kernel line
        lda #55
        sta TIM64T

        ;; Manages frame counter
        clc
        lda frame_cnt
        adc #1
        sta frame_cnt
        lda frame_cnt+1
        adc #0
        sta frame_cnt+1

        ;; Reinitialize RNG buffer with seed every frame
        ldx #(RNG_BUFFER_LEN - 1)
.copy_rng_seed:
        lda rng_seed,X
        sta rng_buf,X
        dex
        bpl .copy_rng_seed

        lda hdr_cnt
        bpl .same_line
        ;; Each time a line disappears

        ;; Reset header count
        lda #(LINE_HEIGHT - 1)
        sta hdr_cnt

        jsr rng_next_4         ; Update RNG buffer
        ;; Copy updated RNG buffer back to seed
        ldx #(RNG_BUFFER_LEN - 1)
.copy_rng_buf:
        lda rng_buf,X
        sta rng_seed,X
        dex
        bpl .copy_rng_buf

        lda mask
        and #$f0
        ora mask+2
        beq .line_updated

        ;; Play new notes
        lda rng_buf
        and #$0f
        cmp audv0_proxy
        bmi .same_line
        sta audv0_proxy
        sta AUDV0

        lda rng_buf+1
        and mask+1
        and #$0f
        tax
        lda scale_table,X
        sta AUDF0

        jmp .line_updated
.same_line:
        ldx audv0_proxy
        beq .line_updated
        dex
        stx audv0_proxy
        stx AUDV0

.line_updated:
        ;; Update Playfield mask - once a while
        sec
        lda frame_cnt
        and #$3f
        bne .dont_update_mask
        lda frame_cnt+1
        and #$08
        beq .update_mask
        clc
.update_mask:
        ror mask+2
        rol mask+1
        ror mask
.dont_update_mask:

;        ;; Update music instrument once a while
;        lda mask
;        cmp #$ff
;        bne .same_instrument
;        lda #$07
;        sta AUDC0
;.same_instrument:

        WAIT_TIMINT
        sta WSYNC               ; Resynchronize

.kernel:
;;; 230 kernal scanlines (PAL standard is 228)
        lda #17
        sta T1024T

        ;; Display a few blank lines for smooth scrolling
        ldx hdr_cnt
.header_loop:
        sta WSYNC
        dex
        bpl .header_loop

        lda #31
        sta tmp
.kernel_loop:
        ;; Update display
        sta WSYNC
        lda #0
        sta COLUPF
        sta WSYNC
        lda rng_buf
        sta COLUPF
        lda rng_buf+1
        and mask
        sta PF0
        lda rng_buf+2
        and mask+1
        sta PF1
        lda rng_buf+3
        and mask+2
        sta PF2

        jsr rng_next_4            ; Uses A, X and Y
        dec tmp
        bne .kernel_loop

        lda #$00
        sta COLUPF

        WAIT_TIMINT
        sta WSYNC

.overscan:
;;; 30+4 overscan scanlines (+ vertical sync)
        lda #37
        sta TIM64T
        dec hdr_cnt

	WAIT_TIMINT
	jmp main_loop

;;; Generates 4 random numbers in rng_buf (from rng_buf to rng_buf+3)
;;; From The_First_Book_of_KIM.pdf page 172
;;; Uses A,X and Y registers
rng_next_4:       SUBROUTINE
        ldy #3
.generate_numbers:
        sec
        lda rng_buf+1
        adc rng_buf+4
        adc rng_buf+5
        sta rng_buf
        ldx #4
.rpl    lda rng_buf,X
        sta rng_buf+1,X
        dex
        bpl .rpl
        dey
        bpl .generate_numbers
        rts

scale_table:
        ;; C, Eb, F, Bb, B
        ;dc.b 31, 26, 23, 18, 16, 15, 11,  8
        ;dc.b  7,  5,  3,  2, 18, 23, 26, 31
        ;; C, Eb, F, Bb
        dc.b 31, 26, 23, 18, 15, 11,  8,  7
        dc.b  5,  3, 11, 15, 18, 23, 26, 31


;;; End of Code
;;; ----------------------------------------------------------------------------
	echo "Used bytes: ", (* - $f000)d, "bytes"

	SEG reset
	ORG $FFFC
	DC.W init
	DC.W init

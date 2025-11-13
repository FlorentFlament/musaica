INCDIRS=inc
DFLAGS=$(patsubst %,-I%,$(INCDIRS)) -f3 -d
PRODNAME=musaica256

all: $(PRODNAME)-hardware.bin $(PRODNAME)-stella.bin

$(PRODNAME)-hardware.bin: main.asm
	dasm $< -o$@ -l$(patsubst %.bin,%,$@).lst -s$(patsubst %.bin,%,$@).sym $(DFLAGS) -DHARDWARE_BUILD

$(PRODNAME)-stella.bin: main.asm
	dasm $< -o$@ -l$(patsubst %.bin,%,$@).lst -s$(patsubst %.bin,%,$@).sym $(DFLAGS)

run: $(PRODNAME).bin
	stella $<

clean:
	rm -f \
	$(PRODNAME)-hardware.bin \
	$(PRODNAME)-stella.bin \
	*.lst *.sym

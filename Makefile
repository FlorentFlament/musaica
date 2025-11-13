INCDIRS=inc
DFLAGS=$(patsubst %,-I%,$(INCDIRS)) -f3 -d
PRODNAME=musaica256
VERSION=$(shell git describe --tags)
FULLNAME=$(PRODNAME)-$(VERSION)

all: $(FULLNAME)-hardware.bin $(FULLNAME)-stella.bin

$(FULLNAME)-hardware.bin: main.asm
	dasm $< -o$@ -l$(patsubst %.bin,%,$@).lst -s$(patsubst %.bin,%,$@).sym $(DFLAGS) -DHARDWARE_BUILD

$(FULLNAME)-stella.bin: main.asm
	dasm $< -o$@ -l$(patsubst %.bin,%,$@).lst -s$(patsubst %.bin,%,$@).sym $(DFLAGS)

run: $(FULLNAME)-stella.bin
	stella $<

clean:
	rm -f \
	$(FULLNAME)-hardware.bin \
	$(FULLNAME)-stella.bin \
	*.lst *.sym

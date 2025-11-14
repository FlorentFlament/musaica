INCDIRS=inc
DFLAGS=$(patsubst %,-I%,$(INCDIRS)) -f3 -d
PRODNAME=musaica
VERSION=$(shell git describe --tags)
FULLNAME=$(PRODNAME)-$(VERSION)

all: $(FULLNAME)-hardware.bin $(FULLNAME)-stella.bin

archive: $(FULLNAME)-src.tgz

release: $(FULLNAME)-release.zip

$(FULLNAME)-hardware.bin: main.asm
	dasm $< -o$@ $(DFLAGS) -DHARDWARE_BUILD

$(FULLNAME)-stella.bin: main.asm
	dasm $< -o$@ -l$(patsubst %.bin,%,$@).lst -s$(patsubst %.bin,%,$@).sym $(DFLAGS)

$(FULLNAME)-source.zip:
	git archive -o $@ HEAD

$(FULLNAME)-release.zip: $(FULLNAME)-hardware.bin $(FULLNAME)-stella.bin $(FULLNAME)-source.zip musaica.nfo musaica.png
	mkdir -p $(FULLNAME)-release
	cp $^ $(FULLNAME)-release/
	zip -r $@ $(FULLNAME)-release/

run: $(FULLNAME)-stella.bin
	stella $<

clean:
	rm -rf $(FULLNAME)-release/
	rm -f \
	$(FULLNAME)-hardware.bin \
	$(FULLNAME)-stella.bin \
	$(FULLNAME)-stella.lst \
	$(FULLNAME)-stella.sym \
	$(FULLNAME)-source.zip \
	$(FULLNAME)-release.zip

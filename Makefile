PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin

.PHONY: install uninstall test hooks

install:
	mkdir -p "$(BINDIR)"
	ln -sf "$(CURDIR)/pdfsecret" "$(BINDIR)/pdfsecret"

uninstall:
	rm -f "$(BINDIR)/pdfsecret"

test:
	bats tests/pdfsecret.bats

hooks:
	bash hooks/install.sh

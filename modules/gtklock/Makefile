CC ?= cc
PKG_CONFIG ?= pkg-config

CFLAGS ?= -O2
CFLAGS += -fPIC -Wall -Wextra $(shell $(PKG_CONFIG) --cflags gtk+-3.0)
LIBS = $(shell $(PKG_CONFIG) --libs gtk+-3.0)
# gtklock searches $LIBDIR/gtklock; on Arch this is /usr/lib/gtklock.
MODULEDIR ?= /usr/lib/gtklock
TARGET = gtklock-info.so

all: $(TARGET)

$(TARGET): info-module.c gtklock-module.h
	$(CC) $(CFLAGS) -shared -o $@ info-module.c $(LIBS)

install:
	@test -f $(TARGET) || { echo "error: $(TARGET) is not built; run 'make' first" >&2; exit 1; }
	install -Dm755 $(TARGET) $(MODULEDIR)/$(TARGET)

uninstall:
	rm -f $(MODULEDIR)/$(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all install uninstall clean

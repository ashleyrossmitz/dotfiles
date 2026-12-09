CC ?= cc
PKG_CONFIG ?= pkg-config

CFLAGS ?= -O2
CFLAGS += -fPIC -Wall -Wextra $(shell $(PKG_CONFIG) --cflags gtk+-3.0)
LIBS = $(shell $(PKG_CONFIG) --libs gtk+-3.0)
MODULEDIR ?= $(HOME)/.local/lib/gtklock
TARGET = gtklock-info.so

all: $(TARGET)

$(TARGET): info-module.c gtklock-module.h
	$(CC) $(CFLAGS) -shared -o $@ info-module.c $(LIBS)

install: $(TARGET)
	install -Dm755 $(TARGET) $(MODULEDIR)/$(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all install clean

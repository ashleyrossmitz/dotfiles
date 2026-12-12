CC ?= cc
PKG_CONFIG ?= pkg-config

CFLAGS ?= -O2
CFLAGS += -Wall -Wextra $(shell $(PKG_CONFIG) --cflags gtk+-3.0 gtk-layer-shell-0)
LIBS = $(shell $(PKG_CONFIG) --libs gtk+-3.0 gtk-layer-shell-0)
TARGET = waybar-calendar

all: $(TARGET)

$(TARGET): calendar-popup.c
	$(CC) $(CFLAGS) -o $@ calendar-popup.c $(LIBS)

clean:
	rm -f $(TARGET)

.PHONY: all clean

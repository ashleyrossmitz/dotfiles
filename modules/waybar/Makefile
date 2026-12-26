CC ?= cc
PKG_CONFIG ?= pkg-config

CFLAGS ?= -O2
CFLAGS += -Wall -Wextra $(shell $(PKG_CONFIG) --cflags gtk+-3.0 gtk-layer-shell-0)
LIBS = $(shell $(PKG_CONFIG) --libs gtk+-3.0 gtk-layer-shell-0)
TARGET = waybar-calendar
WORKSPACES_TARGET = waybar-workspaces.so

all: $(TARGET) $(WORKSPACES_TARGET)

$(TARGET): calendar-popup.c
	$(CC) $(CFLAGS) -o $@ calendar-popup.c $(LIBS)

$(WORKSPACES_TARGET): waybar-workspaces.c
	$(CC) $(CFLAGS) -fPIC -shared -o $@ waybar-workspaces.c $(LIBS)

clean:
	rm -f waybar-calendar waybar-workspaces.so

.PHONY: all clean

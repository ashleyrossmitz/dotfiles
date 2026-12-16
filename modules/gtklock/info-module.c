// gtklock-info-module
// Shows the current user and the active niri keyboard layout on the lock screen.

#include <gtk/gtk.h>
#include <glib.h>
#include <string.h>

#include "gtklock-module.h"

#define MODULE_DATA(x) (x->module_data[self_id])

struct info {
    GtkWidget *user_label;
    GtkWidget *layout_label;
};

const gchar module_name[] = "info";
const guint module_major_version = 5;
const guint module_minor_version = 0;

static int self_id;
static guint update_source = 0;

static gchar *get_user_name(void) {
    const gchar *real = g_get_real_name();
    if (real != NULL && *real != '\0' && g_strcmp0(real, "Unknown") != 0)
        return g_strdup(real);
    return g_strdup(g_get_user_name());
}

/* TODO: switch to `niri msg --json keyboard-layouts` instead of parsing text. */
static gchar *get_keyboard_layout(void) {
    gchar *out = NULL;
    GError *error = NULL;
    gint status = 0;
    gchar *result = NULL;

    if (!g_spawn_command_line_sync("niri msg keyboard-layouts", &out, NULL, &status, &error)) {
        if (error != NULL) g_error_free(error);
        return g_strdup("unknown");
    }
    if (error != NULL) g_error_free(error);

    if (out != NULL) {
        gchar **lines = g_strsplit(out, "\n", -1);
        for (gint i = 0; lines[i] != NULL; i++) {
            gchar *mark = strstr(lines[i], "* ");
            if (mark == NULL) continue;
            mark += 2;
            while (*mark == ' ') mark++;
            while (g_ascii_isdigit(*mark)) mark++;
            while (*mark == ' ') mark++;
            if (*mark != '\0') {
                result = g_strdup(mark);
                break;
            }
        }
        g_strfreev(lines);
        g_free(out);
    }

    if (result == NULL) result = g_strdup("unknown");
    return result;
}

static void update_layout_label(struct Window *ctx, const gchar *layout) {
    struct info *inf = MODULE_DATA(ctx);
    if (inf == NULL) return;

    gchar *text = g_strdup_printf("Layout: %s", layout);
    if (g_strcmp0(gtk_label_get_text(GTK_LABEL(inf->layout_label)), text) != 0)
        gtk_label_set_text(GTK_LABEL(inf->layout_label), text);
    g_free(text);
}

static gboolean update_all(gpointer data) {
    struct GtkLock *gtklock = data;
    if (gtklock->windows->len == 0) return G_SOURCE_CONTINUE;

    gchar *layout = get_keyboard_layout();
    for (guint i = 0; i < gtklock->windows->len; i++) {
        struct Window *ctx = g_array_index(gtklock->windows, struct Window *, i);
        update_layout_label(ctx, layout);
    }
    g_free(layout);
    return G_SOURCE_CONTINUE;
}

void on_activation(struct GtkLock *gtklock, int id) {
    self_id = id;
    update_source = g_timeout_add(1000, update_all, gtklock);
}

void on_window_create(struct GtkLock *gtklock, struct Window *ctx) {
    (void)gtklock;

    struct info *inf = g_malloc0(sizeof(struct info));
    MODULE_DATA(ctx) = inf;

    inf->user_label = gtk_label_new(NULL);
    gtk_widget_set_name(inf->user_label, "info-user");
    gtk_widget_set_halign(inf->user_label, GTK_ALIGN_CENTER);
    gchar *user = get_user_name();
    gtk_label_set_text(GTK_LABEL(inf->user_label), user);
    g_free(user);
    gtk_container_add(GTK_CONTAINER(ctx->info_box), inf->user_label);
    gtk_box_reorder_child(GTK_BOX(ctx->info_box), inf->user_label, 1);

    inf->layout_label = gtk_label_new(NULL);
    gtk_widget_set_name(inf->layout_label, "info-layout");
    gtk_widget_set_halign(inf->layout_label, GTK_ALIGN_START);
    gtk_label_set_xalign(GTK_LABEL(inf->layout_label), 0.0);
    /* Row below the password field, aligned with its left edge. */
    gtk_grid_attach(GTK_GRID(ctx->body_grid), inf->layout_label, 1, 3, 2, 1);

    gchar *layout = get_keyboard_layout();
    update_layout_label(ctx, layout);
    g_free(layout);
    gtk_widget_show(inf->user_label);
    gtk_widget_show(inf->layout_label);
}

void on_window_destroy(struct GtkLock *gtklock, struct Window *ctx) {
    (void)gtklock;

    struct info *inf = MODULE_DATA(ctx);
    if (inf == NULL) return;
    gtk_widget_destroy(inf->user_label);
    gtk_widget_destroy(inf->layout_label);
    g_free(inf);
    MODULE_DATA(ctx) = NULL;
}

void g_module_unload(GModule *module) {
    (void)module;
    if (update_source > 0) {
        g_source_remove(update_source);
        update_source = 0;
    }
}

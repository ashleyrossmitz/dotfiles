#include <gdk/gdkkeysyms.h>
#include <gtk-layer-shell.h>
#include <gtk/gtk.h>

/* Placement and CSS below are rendered from style tokens by
 * scripts/personalization_style.py. */
/* BEGIN theme-style:calendar-layout */
#define CALENDAR_TOP_MARGIN 8
#define CALENDAR_CLOCK_OFFSET 0
/* END theme-style:calendar-layout */

static const char *css =
    "/* Palette: palette.toml. */"
    "@define-color cal_bg #1c1c1e;"
    "@define-color cal_bg_alt #242426;"
    "@define-color cal_card #2c2c2e;"
    "@define-color cal_fg #ffffff;"
    "@define-color cal_fg_subtle #8e8e93;"
    "@define-color cal_accent #0a84ff;"
    "@define-color cal_border #48484a;"
    "* {"
    "  font-family: \"Inter\", monospace;"
    "  border-radius: 0;"
    "  box-shadow: none;"
    "  text-shadow: none;"
    "  outline-style: none;"
    "}"
    "window, window.background {"
    "  background-color: transparent;"
    "  background-image: none;"
    "}"
    "/* BEGIN theme-style */"
    ".calendar-frame {"
    "  background-color: alpha(@cal_bg, 0.72);"
    "  border-width: 1px;"
    "  border-style: solid;"
    "  border-color: alpha(@cal_border, 0.72);"
    "  border-radius: 12px;"
    "  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.08), 0 8px 32px rgba(0, 0, 0, 0.40);"
    "}"
    "calendar,"
    "calendar.view {"
    "  background-color: transparent;"
    "}"
    "calendar.view {"
    "  border-color: alpha(@cal_border, 0.72);"
    "}"
    "calendar {"
    "  border-radius: 12px;"
    "  padding: 12px;"
    "  color: @cal_fg;"
    "  font-size: 12.5pt;"
    "}"
    "calendar.header {"
    "  background-color: alpha(@cal_card, 0.76);"
    "  color: @cal_fg;"
    "  border-color: alpha(@cal_border, 0.72);"
    "  border-top-left-radius: 12px;"
    "  border-top-right-radius: 12px;"
    "  border-bottom-width: 1px;"
    "  border-bottom-style: solid;"
    "  border-bottom-color: alpha(@cal_border, 0.72);"
    "  padding: 8px 6px;"
    "}"
    "calendar.button {"
    "  background-color: transparent;"
    "  color: @cal_fg;"
    "  border-radius: 7px;"
    "}"
    "calendar.button:hover {"
    "  background-color: alpha(@cal_fg, 0.07);"
    "}"
    "calendar.highlight {"
    "  background-color: alpha(@cal_card, 0.76);"
    "  color: @cal_accent;"
    "  font-weight: bold;"
    "  border-radius: 7px;"
    "}"
    "calendar:active {"
    "  color: @cal_accent;"
    "  font-weight: bold;"
    "}"
    "calendar:selected {"
    "  background-color: @cal_accent;"
    "  color: @cal_bg;"
    "  border-radius: 7px;"
    "}"
    "calendar:indeterminate {"
    "  color: @cal_fg_subtle;"
    "}"
    "calendar.day-number {"
    "  padding: 3px 4px;"
    "}"
    "/* END theme-style */";

static GtkWidget *popup = NULL;

static void
close_popup(void)
{
    if (popup != NULL)
        gtk_widget_destroy(popup);
}

static void
on_destroy(GtkWidget *widget, gpointer user_data)
{
    (void)widget;
    (void)user_data;
    popup = NULL;
}

static gboolean
on_key_press(GtkWidget *widget, GdkEventKey *event, gpointer user_data)
{
    (void)widget;
    (void)user_data;

    if (event->keyval != GDK_KEY_Escape)
        return FALSE;

    close_popup();
    return TRUE;
}

static gboolean
on_button_press(GtkWidget *widget, GdkEventButton *event, gpointer user_data)
{
    GtkWidget *frame = GTK_WIDGET(user_data);
    GdkWindow *window = event->window;
    GdkWindow *popup_window = gtk_widget_get_window(widget);
    GtkAllocation allocation;
    gdouble x = event->x;
    gdouble y = event->y;
    gint frame_x, frame_y;

    while (window != NULL && window != popup_window) {
        gint wx, wy;

        gdk_window_get_position(window, &wx, &wy);
        x += wx;
        y += wy;
        window = gdk_window_get_parent(window);
    }

    if (window == popup_window &&
        gtk_widget_translate_coordinates(frame, widget, 0, 0, &frame_x,
                                         &frame_y)) {
        gtk_widget_get_allocation(frame, &allocation);
        if (x >= frame_x && x < frame_x + allocation.width && y >= frame_y &&
            y < frame_y + allocation.height)
            return FALSE;
    }

    close_popup();
    return TRUE;
}

static void
activate(GtkApplication *app, gpointer user_data)
{
    (void)user_data;

    if (popup != NULL) {
        close_popup();
        return;
    }

    popup = gtk_application_window_new(app);
    gtk_window_set_title(GTK_WINDOW(popup), "Calendar");
    gtk_window_set_decorated(GTK_WINDOW(popup), FALSE);
    gtk_window_set_resizable(GTK_WINDOW(popup), FALSE);
    gtk_window_set_skip_taskbar_hint(GTK_WINDOW(popup), TRUE);
    gtk_window_set_skip_pager_hint(GTK_WINDOW(popup), TRUE);
    gtk_widget_set_app_paintable(popup, TRUE);

    GdkScreen *screen = gtk_widget_get_screen(popup);
    GdkVisual *visual = gdk_screen_get_rgba_visual(screen);
    if (visual != NULL)
        gtk_widget_set_visual(popup, visual);

    GtkWidget *container = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
    gtk_container_add(GTK_CONTAINER(popup), container);

    GtkWidget *frame = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
    gtk_style_context_add_class(gtk_widget_get_style_context(frame),
                                "calendar-frame");
    gtk_widget_set_halign(frame, GTK_ALIGN_CENTER);
    gtk_widget_set_valign(frame, GTK_ALIGN_START);
    gtk_widget_set_margin_top(frame, CALENDAR_TOP_MARGIN);
    gtk_widget_set_margin_start(frame, CALENDAR_CLOCK_OFFSET);
    gtk_box_pack_start(GTK_BOX(container), frame, FALSE, FALSE, 0);

    GtkWidget *calendar = gtk_calendar_new();
    gtk_calendar_set_display_options(GTK_CALENDAR(calendar),
                                     GTK_CALENDAR_SHOW_HEADING |
                                         GTK_CALENDAR_SHOW_DAY_NAMES);
    gtk_widget_set_size_request(calendar, 280, -1);
    gtk_box_pack_start(GTK_BOX(frame), calendar, TRUE, TRUE, 0);

    gtk_layer_init_for_window(GTK_WINDOW(popup));
    gtk_layer_set_namespace(GTK_WINDOW(popup), "waybar-calendar");
    gtk_layer_set_layer(GTK_WINDOW(popup), GTK_LAYER_SHELL_LAYER_OVERLAY);
    gtk_layer_set_anchor(GTK_WINDOW(popup), GTK_LAYER_SHELL_EDGE_TOP, TRUE);
    gtk_layer_set_anchor(GTK_WINDOW(popup), GTK_LAYER_SHELL_EDGE_BOTTOM, TRUE);
    gtk_layer_set_anchor(GTK_WINDOW(popup), GTK_LAYER_SHELL_EDGE_LEFT, TRUE);
    gtk_layer_set_anchor(GTK_WINDOW(popup), GTK_LAYER_SHELL_EDGE_RIGHT, TRUE);
    gtk_layer_set_exclusive_zone(GTK_WINDOW(popup), 0);
    gtk_layer_set_keyboard_mode(GTK_WINDOW(popup),
                                GTK_LAYER_SHELL_KEYBOARD_MODE_EXCLUSIVE);

    g_signal_connect(popup, "destroy", G_CALLBACK(on_destroy), NULL);
    g_signal_connect(popup, "key-press-event", G_CALLBACK(on_key_press), NULL);
    g_signal_connect(popup, "button-press-event", G_CALLBACK(on_button_press), frame);
    gtk_widget_add_events(popup, GDK_BUTTON_PRESS_MASK);

    gtk_widget_show_all(popup);
}

static void
startup(GtkApplication *app, gpointer user_data)
{
    (void)app;
    (void)user_data;

    GtkCssProvider *provider = gtk_css_provider_new();
    gtk_css_provider_load_from_data(provider, css, -1, NULL);
    gtk_style_context_add_provider_for_screen(gdk_screen_get_default(),
                                              GTK_STYLE_PROVIDER(provider),
                                              GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    g_object_unref(provider);
}

int
main(int argc, char *argv[])
{
    GtkApplication *app =
        gtk_application_new("com.ashley.waybar-calendar", G_APPLICATION_DEFAULT_FLAGS);
    g_signal_connect(app, "startup", G_CALLBACK(startup), NULL);
    g_signal_connect(app, "activate", G_CALLBACK(activate), NULL);

    int status = g_application_run(G_APPLICATION(app), argc, argv);
    g_object_unref(app);
    return status;
}

/*
 * Waybar CFFI workspace pager for niri.
 *
 * Keeps at most four numbered workspaces visible.  When there are more
 * workspaces on the bar's output, the four-workspace window follows the
 * focused workspace and hidden sides collapse into a single dot.  The
 * module talks to niri over its IPC socket, so it needs no extra packages
 * beyond GTK 3.
 */

#include <errno.h>
#include <fcntl.h>
#include <gtk/gtk.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <unistd.h>

#define MAX_VISIBLE 4
#define DOT_GLYPH "\xE2\x80\xA2" /* U+2022 BULLET */
#define OUTPUT_NAME_MAX 128

/* Waybar CFFI ABI v2. */
typedef struct wbcffi_module wbcffi_module;

typedef struct {
  wbcffi_module *obj;
  const char *waybar_version;
  GtkContainer *(*get_root_widget)(wbcffi_module *);
  void (*queue_update)(wbcffi_module *);
} wbcffi_init_info;

typedef struct {
  const char *key;
  const char *value;
} wbcffi_config_entry;

const size_t wbcffi_version = 2;

typedef struct {
  uint64_t id;
  uint32_t idx;
  char output[OUTPUT_NAME_MAX];
  bool is_urgent;
  bool is_active;
  bool is_focused;
  bool has_window;
} WorkspaceInfo;

typedef struct {
  wbcffi_init_info info;
  GtkWidget *root;
  GtkWidget *box;
  GThread *thread;
  GMutex lock;
  GArray *workspaces;
  char bar_output[OUTPUT_NAME_MAX];
  int wake_pipe[2];
  gint running;
} Pager;

/* ------------------------------------------------------------- JSON scanner */

static const char *json_skip_ws(const char *p) {
  while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') {
    p++;
  }
  return p;
}

static const char *json_skip_string(const char *p) {
  if (*p != '"') {
    return NULL;
  }
  p++;
  while (*p != '\0') {
    if (*p == '\\') {
      p++;
      if (*p == '\0') {
        return NULL;
      }
      p++;
    } else if (*p == '"') {
      return p + 1;
    } else {
      p++;
    }
  }
  return NULL;
}

static const char *json_skip_value(const char *p) {
  p = json_skip_ws(p);
  if (*p == '"') {
    return json_skip_string(p);
  }
  if (*p == '{') {
    p = json_skip_ws(p + 1);
    if (*p == '}') {
      return json_skip_ws(p + 1);
    }
    for (;;) {
      p = json_skip_ws(p);
      p = json_skip_string(p);
      if (p == NULL) {
        return NULL;
      }
      p = json_skip_ws(p);
      if (*p != ':') {
        return NULL;
      }
      p = json_skip_value(p + 1);
      if (p == NULL) {
        return NULL;
      }
      p = json_skip_ws(p);
      if (*p == ',') {
        p++;
        continue;
      }
      if (*p == '}') {
        return json_skip_ws(p + 1);
      }
      return NULL;
    }
  }
  if (*p == '[') {
    p = json_skip_ws(p + 1);
    if (*p == ']') {
      return json_skip_ws(p + 1);
    }
    for (;;) {
      p = json_skip_value(p);
      if (p == NULL) {
        return NULL;
      }
      p = json_skip_ws(p);
      if (*p == ',') {
        p++;
        continue;
      }
      if (*p == ']') {
        return json_skip_ws(p + 1);
      }
      return NULL;
    }
  }
  if (strncmp(p, "true", 4) == 0) {
    return p + 4;
  }
  if (strncmp(p, "false", 5) == 0) {
    return p + 5;
  }
  if (strncmp(p, "null", 4) == 0) {
    return p + 4;
  }
  if (*p == '-' || (*p >= '0' && *p <= '9')) {
    if (*p == '-') {
      p++;
    }
    if (*p < '0' || *p > '9') {
      return NULL;
    }
    while (*p >= '0' && *p <= '9') {
      p++;
    }
    if (*p == '.') {
      p++;
      while (*p >= '0' && *p <= '9') {
        p++;
      }
    }
    if (*p == 'e' || *p == 'E') {
      p++;
      if (*p == '+' || *p == '-') {
        p++;
      }
      while (*p >= '0' && *p <= '9') {
        p++;
      }
    }
    return p;
  }
  return NULL;
}

static bool json_key_is(const char *start, const char *end, const char *key) {
  size_t len = (size_t)(end - start - 2);
  return strlen(key) == len && memcmp(start + 1, key, len) == 0;
}

static const char *json_object_get(const char *object, const char *key) {
  const char *p = json_skip_ws(object);
  if (*p != '{') {
    return NULL;
  }
  p = json_skip_ws(p + 1);
  if (*p == '}') {
    return NULL;
  }
  for (;;) {
    p = json_skip_ws(p);
    const char *key_start = p;
    const char *key_end = json_skip_string(p);
    if (key_end == NULL) {
      return NULL;
    }
    p = json_skip_ws(key_end);
    if (*p != ':') {
      return NULL;
    }
    const char *value = json_skip_ws(p + 1);
    if (json_key_is(key_start, key_end, key)) {
      return value;
    }
    p = json_skip_value(value);
    if (p == NULL) {
      return NULL;
    }
    p = json_skip_ws(p);
    if (*p == ',') {
      p++;
      continue;
    }
    if (*p == '}') {
      return NULL;
    }
    return NULL;
  }
}

static bool json_parse_u64(const char *p, uint64_t *out) {
  if (*p < '0' || *p > '9') {
    return false;
  }
  errno = 0;
  char *end = NULL;
  unsigned long long value = strtoull(p, &end, 10);
  if (errno != 0 || end == p) {
    return false;
  }
  *out = (uint64_t)value;
  return true;
}

static bool json_parse_bool(const char *p) {
  return strncmp(p, "true", 4) == 0;
}

static int hex_value(char c) {
  if (c >= '0' && c <= '9') {
    return c - '0';
  }
  if (c >= 'a' && c <= 'f') {
    return c - 'a' + 10;
  }
  if (c >= 'A' && c <= 'F') {
    return c - 'A' + 10;
  }
  return -1;
}

static bool append_utf8(char *out, size_t cap, size_t *len, gunichar c) {
  char buf[6];
  int written = g_unichar_to_utf8(c, buf);
  if (written <= 0) {
    return false;
  }
  for (int i = 0; i < written; i++) {
    if (*len + 1 < cap) {
      out[*len] = buf[i];
    }
    (*len)++;
  }
  return true;
}

/* Decodes a JSON string into out.  Output names are short ASCII connector
 * names, but handling escapes keeps the parser tolerant of any valid JSON. */
static bool json_parse_string(const char *p, char *out, size_t cap) {
  if (*p != '"' || cap == 0) {
    return false;
  }
  p++;
  size_t len = 0;
  while (*p != '\0' && *p != '"') {
    gunichar c;
    if (*p == '\\') {
      p++;
      if (*p == '\0') {
        return false;
      }
      switch (*p) {
        case '"':
        case '\\':
        case '/':
          c = (unsigned char)*p;
          p++;
          break;
        case 'b':
          c = '\b';
          p++;
          break;
        case 'f':
          c = '\f';
          p++;
          break;
        case 'n':
          c = '\n';
          p++;
          break;
        case 'r':
          c = '\r';
          p++;
          break;
        case 't':
          c = '\t';
          p++;
          break;
        case 'u': {
          p++;
          gunichar value = 0;
          for (int i = 0; i < 4; i++) {
            int digit = hex_value(p[i]);
            if (digit < 0) {
              return false;
            }
            value = (value << 4) | (gunichar)digit;
          }
          p += 4;
          c = value;
          break;
        }
        default:
          return false;
      }
    } else {
      const char *next = g_utf8_next_char(p);
      c = g_utf8_get_char_validated(p, next - p);
      if (c == (gunichar)-1 || c == (gunichar)-2) {
        return false;
      }
      p = next;
    }
    if (!append_utf8(out, cap, &len, c)) {
      return false;
    }
  }
  if (*p != '"') {
    return false;
  }
  size_t stored = len < cap - 1 ? len : cap - 1;
  out[stored] = '\0';
  return true;
}

/* Returns the position just after the workspace object, or NULL on error. */
static const char *parse_workspace_object(const char *p, WorkspaceInfo *out) {
  memset(out, 0, sizeof(*out));
  bool have_id = false;
  bool have_idx = false;

  p = json_skip_ws(p);
  if (*p != '{') {
    return NULL;
  }
  p = json_skip_ws(p + 1);
  if (*p == '}') {
    return NULL;
  }
  for (;;) {
    p = json_skip_ws(p);
    const char *key_start = p;
    const char *key_end = json_skip_string(p);
    if (key_end == NULL) {
      return NULL;
    }
    p = json_skip_ws(key_end);
    if (*p != ':') {
      return NULL;
    }
    const char *value = json_skip_ws(p + 1);

    if (json_key_is(key_start, key_end, "id")) {
      uint64_t id = 0;
      if (!json_parse_u64(value, &id)) {
        return NULL;
      }
      out->id = id;
      have_id = true;
    } else if (json_key_is(key_start, key_end, "idx")) {
      uint64_t idx = 0;
      if (!json_parse_u64(value, &idx) || idx > UINT32_MAX) {
        return NULL;
      }
      out->idx = (uint32_t)idx;
      have_idx = true;
    } else if (json_key_is(key_start, key_end, "output")) {
      if (!json_parse_string(value, out->output, sizeof(out->output))) {
        return NULL;
      }
    } else if (json_key_is(key_start, key_end, "is_urgent")) {
      out->is_urgent = json_parse_bool(value);
    } else if (json_key_is(key_start, key_end, "is_active")) {
      out->is_active = json_parse_bool(value);
    } else if (json_key_is(key_start, key_end, "is_focused")) {
      out->is_focused = json_parse_bool(value);
    } else if (json_key_is(key_start, key_end, "active_window_id")) {
      out->has_window = strncmp(value, "null", 4) != 0;
    }

    p = json_skip_value(value);
    if (p == NULL) {
      return NULL;
    }
    p = json_skip_ws(p);
    if (*p == ',') {
      p++;
      continue;
    }
    if (*p == '}') {
      if (!have_id || !have_idx) {
        return NULL;
      }
      return json_skip_ws(p + 1);
    }
    return NULL;
  }
}

static gint workspace_compare(gconstpointer a, gconstpointer b) {
  const WorkspaceInfo *wa = a;
  const WorkspaceInfo *wb = b;
  if (wa->idx != wb->idx) {
    return wa->idx < wb->idx ? -1 : 1;
  }
  if (wa->id != wb->id) {
    return wa->id < wb->id ? -1 : 1;
  }
  return 0;
}

static GArray *parse_workspaces_response(const char *json) {
  const char *root = json_skip_ws(json);
  const char *ok = json_object_get(root, "Ok");
  if (ok == NULL || *ok != '{') {
    return NULL;
  }
  const char *list = json_object_get(ok, "Workspaces");
  if (list == NULL) {
    return NULL;
  }
  const char *p = json_skip_ws(list);
  if (*p != '[') {
    return NULL;
  }
  GArray *result = g_array_new(FALSE, FALSE, sizeof(WorkspaceInfo));
  p = json_skip_ws(p + 1);
  if (*p == ']') {
    return result;
  }
  for (;;) {
    WorkspaceInfo info;
    p = parse_workspace_object(p, &info);
    if (p == NULL) {
      g_array_free(result, TRUE);
      return NULL;
    }
    g_array_append_val(result, info);
    p = json_skip_ws(p);
    if (*p == ',') {
      p++;
      continue;
    }
    if (*p == ']') {
      break;
    }
    g_array_free(result, TRUE);
    return NULL;
  }
  g_array_sort(result, workspace_compare);
  return result;
}

/* ------------------------------------------------------------- Niri IPC */

static int niri_connect(void) {
  const char *path = getenv("NIRI_SOCKET");
  if (path == NULL || *path == '\0') {
    return -1;
  }
  int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
  if (fd < 0) {
    return -1;
  }
  struct sockaddr_un addr;
  memset(&addr, 0, sizeof(addr));
  addr.sun_family = AF_UNIX;
  if (strlen(path) >= sizeof(addr.sun_path)) {
    close(fd);
    return -1;
  }
  strcpy(addr.sun_path, path);
  if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
    close(fd);
    return -1;
  }
  struct timeval timeout = {.tv_sec = 1, .tv_usec = 0};
  setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
  setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
  return fd;
}

static bool send_all(int fd, const char *data, size_t len) {
  while (len > 0) {
    ssize_t written = send(fd, data, len, MSG_NOSIGNAL);
    if (written < 0) {
      if (errno == EINTR) {
        continue;
      }
      return false;
    }
    data += written;
    len -= (size_t)written;
  }
  return true;
}

static char *read_line(int fd) {
  size_t capacity = 4096;
  size_t length = 0;
  char *buffer = g_malloc(capacity);
  for (;;) {
    if (length + 1 >= capacity) {
      if (capacity >= 4 * 1024 * 1024) {
        g_free(buffer);
        return NULL;
      }
      capacity *= 2;
      buffer = g_realloc(buffer, capacity);
    }
    ssize_t received = recv(fd, buffer + length, capacity - length - 1, 0);
    if (received < 0) {
      if (errno == EINTR) {
        continue;
      }
      g_free(buffer);
      return NULL;
    }
    if (received == 0) {
      break;
    }
    length += (size_t)received;
    buffer[length] = '\0';
    char *newline = memchr(buffer, '\n', length);
    if (newline != NULL) {
      *newline = '\0';
      return buffer;
    }
  }
  if (length == 0) {
    g_free(buffer);
    return NULL;
  }
  buffer[length] = '\0';
  return buffer;
}

static GArray *query_workspaces(void) {
  int fd = niri_connect();
  if (fd < 0) {
    return NULL;
  }
  static const char request[] = "\"Workspaces\"\n";
  if (!send_all(fd, request, sizeof(request) - 1)) {
    close(fd);
    return NULL;
  }
  char *line = read_line(fd);
  close(fd);
  if (line == NULL) {
    return NULL;
  }
  GArray *result = parse_workspaces_response(line);
  g_free(line);
  return result;
}

static void send_niri_request(const char *request) {
  int fd = niri_connect();
  if (fd < 0) {
    return;
  }
  send_all(fd, request, strlen(request));
  close(fd);
}

static void focus_workspace(uint64_t id) {
  char request[256];
  int length = snprintf(
      request,
      sizeof(request),
      "{\"Action\":{\"FocusWorkspace\":{\"reference\":{\"Id\":%" G_GUINT64_FORMAT
      "}}}}\n",
      (guint64)id);
  if (length > 0 && (size_t)length < sizeof(request)) {
    send_niri_request(request);
  }
}

static void focus_workspace_direction(const char *action) {
  char request[128];
  int length = snprintf(
      request, sizeof(request), "{\"Action\":{\"%s\":{}}}\n", action);
  if (length > 0 && (size_t)length < sizeof(request)) {
    send_niri_request(request);
  }
}

/* ------------------------------------------------------------- State/UI */

static bool workspaces_equal(GArray *a, GArray *b) {
  if (a == NULL || b == NULL) {
    return a == b;
  }
  if (a->len != b->len) {
    return false;
  }
  const WorkspaceInfo *wa = (const WorkspaceInfo *)a->data;
  const WorkspaceInfo *wb = (const WorkspaceInfo *)b->data;
  for (guint i = 0; i < a->len; i++) {
    if (wa[i].id != wb[i].id || wa[i].idx != wb[i].idx ||
        strcmp(wa[i].output, wb[i].output) != 0 ||
        wa[i].is_urgent != wb[i].is_urgent ||
        wa[i].is_active != wb[i].is_active ||
        wa[i].is_focused != wb[i].is_focused ||
        wa[i].has_window != wb[i].has_window) {
      return false;
    }
  }
  return true;
}

static void refresh_workspaces(Pager *pager) {
  GArray *fresh = query_workspaces();
  if (fresh == NULL) {
    return;
  }
  bool changed = false;
  g_mutex_lock(&pager->lock);
  changed = !workspaces_equal(pager->workspaces, fresh);
  if (changed) {
    if (pager->workspaces != NULL) {
      g_array_free(pager->workspaces, TRUE);
    }
    pager->workspaces = fresh;
    fresh = NULL;
  }
  g_mutex_unlock(&pager->lock);
  if (fresh != NULL) {
    g_array_free(fresh, TRUE);
  }
  if (changed && g_atomic_int_get(&pager->running)) {
    pager->info.queue_update(pager->info.obj);
  }
}

static void set_cloexec_nonblock(int fd) {
  int flags = fcntl(fd, F_GETFL, 0);
  if (flags >= 0) {
    fcntl(fd, F_SETFL, flags | O_NONBLOCK);
  }
  int fd_flags = fcntl(fd, F_GETFD, 0);
  if (fd_flags >= 0) {
    fcntl(fd, F_SETFD, fd_flags | FD_CLOEXEC);
  }
}

static void drain_wake_pipe(Pager *pager) {
  char buffer[32];
  while (read(pager->wake_pipe[0], buffer, sizeof(buffer)) > 0) {
  }
}

/* Waits for a reconnect delay, returning early when shutdown is requested. */
static bool worker_wait(Pager *pager, int timeout_ms) {
  struct pollfd pfd = {.fd = pager->wake_pipe[0], .events = POLLIN};
  int ready;
  do {
    ready = poll(&pfd, 1, timeout_ms);
  } while (ready < 0 && errno == EINTR);
  if (ready > 0) {
    drain_wake_pipe(pager);
  }
  return g_atomic_int_get(&pager->running) != 0;
}

static gpointer worker_main(gpointer data) {
  Pager *pager = data;
  while (g_atomic_int_get(&pager->running)) {
    int fd = niri_connect();
    if (fd < 0) {
      if (!worker_wait(pager, 500)) {
        break;
      }
      continue;
    }
    static const char request[] = "\"EventStream\"\n";
    if (!send_all(fd, request, sizeof(request) - 1)) {
      close(fd);
      if (!worker_wait(pager, 500)) {
        break;
      }
      continue;
    }
    char *hello = read_line(fd);
    g_free(hello);
    refresh_workspaces(pager);

    bool connected = true;
    while (connected && g_atomic_int_get(&pager->running)) {
      struct pollfd pfds[2] = {
          {.fd = fd, .events = POLLIN},
          {.fd = pager->wake_pipe[0], .events = POLLIN},
      };
      int ready = poll(pfds, 2, 1500);
      if (ready < 0) {
        if (errno == EINTR) {
          continue;
        }
        connected = false;
        break;
      }
      if (ready == 0) {
        refresh_workspaces(pager);
        continue;
      }
      if (pfds[1].revents & POLLIN) {
        drain_wake_pipe(pager);
        break;
      }
      if (pfds[0].revents & (POLLIN | POLLHUP | POLLERR)) {
        if (pfds[0].revents & POLLIN) {
          /* Events are only wakeups; any readable data means state may have
           * changed, so query the current workspace list rather than parsing
           * every event line. */
          char buffer[4096];
          ssize_t received = recv(fd, buffer, sizeof(buffer), 0);
          if (received < 0) {
            if (errno == EINTR || errno == EAGAIN || errno == EWOULDBLOCK) {
              continue;
            }
            connected = false;
            break;
          }
          if (received == 0) {
            connected = false;
            break;
          }
          refresh_workspaces(pager);
        } else {
          connected = false;
        }
      }
    }
    close(fd);
    if (!worker_wait(pager, connected ? 300 : 500)) {
      break;
    }
  }
  return NULL;
}

static void on_workspace_pressed(GtkButton *button, gpointer user_data) {
  (void)button;
  uint64_t id = *(uint64_t *)user_data;
  focus_workspace(id);
}

static void free_workspace_id(gpointer data, GClosure *closure) {
  (void)closure;
  g_free(data);
}

static void clear_workspace_box(Pager *pager) {
  GList *children = gtk_container_get_children(GTK_CONTAINER(pager->box));
  for (GList *item = children; item != NULL; item = item->next) {
    gtk_widget_destroy(GTK_WIDGET(item->data));
  }
  g_list_free(children);
}

static void add_workspace_button(Pager *pager,
                                 const WorkspaceInfo *ws,
                                 const char *bar_output) {
  char label[32];
  snprintf(label, sizeof(label), "%u", ws->idx);
  GtkWidget *button = gtk_button_new_with_label(label);
  gtk_button_set_relief(GTK_BUTTON(button), GTK_RELIEF_NONE);
  gtk_widget_set_can_focus(button, FALSE);
  gtk_widget_set_valign(button, GTK_ALIGN_CENTER);

  char name[64];
  snprintf(name, sizeof(name), "niri-workspace-%u", ws->idx);
  gtk_widget_set_name(button, name);

  GtkStyleContext *context = gtk_widget_get_style_context(button);
  gtk_style_context_add_class(context, "niri-workspace");
  if (ws->is_focused) {
    gtk_style_context_add_class(context, "focused");
  }
  if (ws->is_active) {
    gtk_style_context_add_class(context, "active");
  }
  if (ws->is_urgent) {
    gtk_style_context_add_class(context, "urgent");
  }
  if (!ws->has_window) {
    gtk_style_context_add_class(context, "empty");
  }
  if (bar_output[0] != '\0' && strcmp(ws->output, bar_output) == 0) {
    gtk_style_context_add_class(context, "current_output");
  }

  uint64_t *id = g_new(uint64_t, 1);
  *id = ws->id;
  g_signal_connect_data(
      button,
      "pressed",
      G_CALLBACK(on_workspace_pressed),
      id,
      free_workspace_id,
      0);

  gtk_box_pack_start(GTK_BOX(pager->box), button, FALSE, FALSE, 0);
  gtk_widget_show(button);
}

static void add_dot(Pager *pager) {
  GtkWidget *dot = gtk_label_new(DOT_GLYPH);
  GtkStyleContext *context = gtk_widget_get_style_context(dot);
  gtk_style_context_add_class(context, "workspace-dot");
  gtk_widget_set_valign(dot, GTK_ALIGN_CENTER);
  gtk_widget_set_halign(dot, GTK_ALIGN_CENTER);
  gtk_widget_set_size_request(dot, -1, 30);
  gtk_box_pack_start(GTK_BOX(pager->box), dot, FALSE, FALSE, 0);
  gtk_widget_show(dot);
}

/* The CFFI API does not pass the bar output name.  Waybar adds the output
 * name as a CSS class on the bar window, so recover it from the window that
 * contains this module and match it against the workspaces from niri. */
static void resolve_bar_output(Pager *pager,
                               const WorkspaceInfo *workspaces,
                               guint count) {
  if (pager->bar_output[0] != '\0') {
    return;
  }
  GtkWidget *window = gtk_widget_get_ancestor(pager->root, GTK_TYPE_WINDOW);
  if (window == NULL) {
    return;
  }
  GtkStyleContext *context = gtk_widget_get_style_context(window);
  GList *classes = gtk_style_context_list_classes(context);
  for (GList *item = classes; item != NULL; item = item->next) {
    const char *cls = item->data;
    for (guint i = 0; i < count; i++) {
      if (strcmp(cls, workspaces[i].output) == 0) {
        g_strlcpy(pager->bar_output, cls, sizeof(pager->bar_output));
        g_list_free(classes);
        return;
      }
    }
  }
  g_list_free(classes);
}

void *wbcffi_init(
    const wbcffi_init_info *info,
    const wbcffi_config_entry *config,
    size_t config_length) {
  (void)config;
  (void)config_length;

  if (info == NULL || info->get_root_widget == NULL ||
      info->queue_update == NULL) {
    return NULL;
  }
  GtkContainer *root_container = info->get_root_widget(info->obj);
  if (root_container == NULL) {
    return NULL;
  }

  Pager *pager = g_new0(Pager, 1);
  pager->info = *info;
  pager->root = GTK_WIDGET(root_container);
  g_mutex_init(&pager->lock);
  g_atomic_int_set(&pager->running, 1);
  if (pipe(pager->wake_pipe) != 0) {
    g_mutex_clear(&pager->lock);
    g_free(pager);
    return NULL;
  }
  set_cloexec_nonblock(pager->wake_pipe[0]);
  set_cloexec_nonblock(pager->wake_pipe[1]);

  pager->box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
  gtk_widget_set_name(pager->box, "workspaces");
  gtk_style_context_add_class(
      gtk_widget_get_style_context(pager->box), "module");
  gtk_container_add(root_container, pager->box);
  gtk_widget_show(pager->box);

  pager->workspaces = query_workspaces();
  pager->thread = g_thread_new("waybar-workspaces", worker_main, pager);
  return pager;
}

void wbcffi_deinit(void *instance) {
  Pager *pager = instance;
  if (pager == NULL) {
    return;
  }
  g_atomic_int_set(&pager->running, 0);
  char wake = 1;
  ssize_t written = write(pager->wake_pipe[1], &wake, 1);
  (void)written;
  if (pager->thread != NULL) {
    g_thread_join(pager->thread);
  }
  if (pager->box != NULL) {
    gtk_widget_destroy(pager->box);
    pager->box = NULL;
  }
  close(pager->wake_pipe[0]);
  close(pager->wake_pipe[1]);
  if (pager->workspaces != NULL) {
    g_array_free(pager->workspaces, TRUE);
  }
  g_mutex_clear(&pager->lock);
  g_free(pager);
}

void wbcffi_update(void *instance) {
  Pager *pager = instance;
  clear_workspace_box(pager);

  GArray *visible = g_array_new(FALSE, FALSE, sizeof(WorkspaceInfo));
  g_mutex_lock(&pager->lock);
  if (pager->workspaces != NULL && pager->workspaces->len > 0) {
    const WorkspaceInfo *workspaces =
        (const WorkspaceInfo *)pager->workspaces->data;
    guint count = pager->workspaces->len;
    resolve_bar_output(pager, workspaces, count);
    for (guint i = 0; i < count; i++) {
      if (pager->bar_output[0] == '\0' ||
          strcmp(workspaces[i].output, pager->bar_output) == 0) {
        g_array_append_val(visible, workspaces[i]);
      }
    }
  }
  char bar_output[OUTPUT_NAME_MAX];
  g_strlcpy(bar_output, pager->bar_output, sizeof(bar_output));
  g_mutex_unlock(&pager->lock);

  guint count = visible->len;
  if (count > 0) {
    const WorkspaceInfo *workspaces = (const WorkspaceInfo *)visible->data;
    guint start = 0;
    guint shown = count;
    bool left_dot = false;
    bool right_dot = false;

    if (count > MAX_VISIBLE) {
      guint focused = 0;
      bool found = false;
      for (guint i = 0; i < count; i++) {
        if (workspaces[i].is_focused) {
          focused = i;
          found = true;
          break;
        }
      }
      if (!found) {
        for (guint i = 0; i < count; i++) {
          if (workspaces[i].is_active) {
            focused = i;
            break;
          }
        }
      }
      start = focused > MAX_VISIBLE - 1 ? focused - (MAX_VISIBLE - 1) : 0;
      guint max_start = count - MAX_VISIBLE;
      if (start > max_start) {
        start = max_start;
      }
      shown = MAX_VISIBLE;
      left_dot = start > 0;
      right_dot = start + MAX_VISIBLE < count;
    }

    if (left_dot) {
      add_dot(pager);
    }
    for (guint i = 0; i < shown; i++) {
      add_workspace_button(pager, &workspaces[start + i], bar_output);
    }
    if (right_dot) {
      add_dot(pager);
    }
  }
  g_array_free(visible, TRUE);
}

void wbcffi_refresh(void *instance, int signal) {
  (void)instance;
  (void)signal;
}

void wbcffi_doaction(void *instance, const char *name) {
  (void)instance;
  if (name == NULL) {
    return;
  }
  if (strcmp(name, "scroll-up") == 0) {
    focus_workspace_direction("FocusWorkspaceUp");
  } else if (strcmp(name, "scroll-down") == 0) {
    focus_workspace_direction("FocusWorkspaceDown");
  }
}

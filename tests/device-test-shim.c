#include <gio/gio.h>
#include <glib/gstdio.h>

static GObject *fixture_object(void) {
    return g_object_new(G_TYPE_OBJECT, NULL);
}

GList *g_volume_monitor_get_volumes(GVolumeMonitor *monitor) {
    (void) monitor;
    return g_file_test(g_getenv("RATTLE_DEVICE_PRESENT"), G_FILE_TEST_EXISTS)
        ? g_list_append(NULL, fixture_object()) : NULL;
}

GDrive *g_volume_get_drive(GVolume *volume) {
    (void) volume;
    return (GDrive *) fixture_object();
}

gboolean g_drive_is_removable(GDrive *drive) { (void) drive; return TRUE; }
gboolean g_drive_is_media_removable(GDrive *drive) { (void) drive; return TRUE; }
char *g_volume_get_identifier(GVolume *volume, const char *kind) {
    (void) volume;
    return g_strcmp0(kind, "unix-device") == 0 ? g_strdup("/dev/test1") : NULL;
}
char *g_volume_get_name(GVolume *volume) { (void) volume; return g_strdup("Synthetic USB"); }
GMount *g_volume_get_mount(GVolume *volume) {
    (void) volume;
    return g_file_test(g_getenv("RATTLE_DEVICE_MOUNTED"), G_FILE_TEST_EXISTS)
        ? (GMount *) fixture_object() : NULL;
}
GFile *g_mount_get_root(GMount *mount) {
    (void) mount;
    return g_file_new_for_path(g_getenv("RATTLE_DEVICE_ROOT"));
}

void g_volume_mount(GVolume *volume, GMountMountFlags flags, GMountOperation *operation,
                    GCancellable *cancel, GAsyncReadyCallback callback, gpointer data) {
    (void) flags;
    (void) operation;
    GTask *task = g_task_new(volume, cancel, callback, data);
    GError *error = NULL;
    if (g_file_set_contents(g_getenv("RATTLE_DEVICE_MOUNTED"), "", 0, &error))
        g_task_return_boolean(task, TRUE);
    else
        g_task_return_error(task, error);
    g_object_unref(task);
}
gboolean g_volume_mount_finish(GVolume *volume, GAsyncResult *result, GError **error) {
    (void) volume;
    return g_task_propagate_boolean(G_TASK(result), error);
}
GList *g_volume_monitor_get_connected_drives(GVolumeMonitor *monitor) {
    (void) monitor;
    return NULL;
}

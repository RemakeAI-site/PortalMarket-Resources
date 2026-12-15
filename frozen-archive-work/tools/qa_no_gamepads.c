/*
 * Chromium QA fixture only. This cloud worker cannot receive host udev
 * hotplug events. Give the fixture an empty event source so that Chromium
 * can test keyboard and pointer input instead of crashing on initialization.
 * Do not distribute or preload it in the game.
 */
#include <sys/eventfd.h>
#include <stdlib.h>
#include <unistd.h>
struct udev;
struct udev_device;
struct udev_monitor { int fd; };
struct udev_monitor *udev_monitor_new_from_netlink(struct udev *u, const char *n) {
    (void)u; (void)n;
    struct udev_monitor *m = malloc(sizeof *m);
    if (!m) return NULL;
    m->fd = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
    if (m->fd<0) {free(m);return NULL;}
    return m;
}
int udev_monitor_enable_receiving(struct udev_monitor *m) { (void)m; return 0; }
int udev_monitor_get_fd(struct udev_monitor *m) { return m->fd; }
int udev_monitor_filter_add_match_subsystem_devtype(struct udev_monitor *m, const char *a, const char *b) {
    (void)m;(void)a;(void)b;return 0;
}
struct udev_device *udev_monitor_receive_device(struct udev_monitor *m) { (void)m; return NULL; }
struct udev_monitor *udev_monitor_unref(struct udev_monitor *m) {
    if(m){ close(m->fd); free(m); } return NULL;
}

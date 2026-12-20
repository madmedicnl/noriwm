pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../theme"

// The notification daemon.
//
// Two lists come out of this: the log (everything still on file, newest
// first; the overlay's notifications tile) and the popups (the short-lived
// subset showing as toasts). Popups are held by id rather than by object, so
// a notification the sender withdraws drops out of both at once.
Singleton {
    id: root

    // Do-not-disturb: no toasts. Notifications still land in the log.
    property bool dnd: false

    // The notifications tile is latched (shell.qml): no toasts while the
    // full list is on screen.
    property bool listOpen: false

    // Ids currently showing as a toast, newest last.
    property var popupIds: []

    // Arrival times, keyed by id, for the "2m" ages.
    property var stamps: ({})

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true

        onNotification: notification => {
            // Without this the server drops it the moment this handler
            // returns; the log is the tracked list.
            notification.tracked = true;

            const stamps = root.stamps;
            stamps[notification.id] = Date.now();
            root.stamps = stamps;

            if (root.dnd || root.listOpen)
                return;

            root.popupIds = root.popupIds.concat([notification.id]).slice(-Theme.toastMaxVisible);
        }
    }

    readonly property var log: {
        const all = server.trackedNotifications.values.slice();
        all.reverse();
        return all;
    }

    readonly property int count: log.length

    // The toasts, in arrival order, minus anything closed in the meantime.
    readonly property var popups: {
        const live = server.trackedNotifications.values;
        const out = [];
        for (const id of root.popupIds) {
            const notification = live.find(n => n.id === id);
            if (notification)
                out.push(notification);
        }
        return out;
    }

    function stampOf(notification) {
        return notification ? (root.stamps[notification.id] ?? Date.now()) : Date.now();
    }

    // How long a toast stays up. A sender's own timeout wins; critical ones
    // wait for a click (0).
    function timeoutOf(notification) {
        if (!notification)
            return Theme.toastTimeout;
        if (notification.urgency === NotificationUrgency.Critical)
            return 0;
        if (notification.expireTimeout > 0)
            return notification.expireTimeout;
        return Theme.toastTimeout;
    }

    function defaultAction(notification) {
        return notification ? (notification.actions || []).find(a => a.identifier === "default") ?? null : null;
    }

    // Take a toast down without touching the log entry behind it.
    function hidePopup(notification) {
        if (notification)
            root.popupIds = root.popupIds.filter(id => id !== notification.id);
    }

    // Gone for good: toast and log entry.
    function dismiss(notification) {
        if (!notification)
            return;
        root.hidePopup(notification);
        notification.dismiss();
    }

    function clear() {
        // dismiss() mutates the tracked list, so the sweep runs over a copy.
        const all = server.trackedNotifications.values.slice();
        root.popupIds = [];
        root.stamps = ({});
        for (const notification of all)
            notification.dismiss();
    }

    function invoke(notification, action) {
        if (!notification || !action)
            return;
        action.invoke();
        // A resident notification is one the sender updates in place, so
        // only the toast goes.
        if (notification.resident)
            root.hidePopup(notification);
        else
            root.dismiss(notification);
    }

    // ─── formatting ──────────────────────────────────────────────────

    function appLabel(notification) {
        if (!notification)
            return "";
        const name = notification.appName || notification.desktopEntry || "";
        return name.length > 0 ? name : "Notification";
    }

    function summaryOf(notification) {
        if (!notification)
            return "";
        const summary = notification.summary || "";
        return summary.length > 0 ? summary : root.appLabel(notification);
    }

    // The body may arrive as markup; tags are stripped rather than shown raw.
    function bodyOf(notification) {
        if (!notification || !notification.body)
            return "";
        return notification.body.replace(/<[^>]*>/g, "").trim();
    }

    // Icon name for the app (overlay rows, toasts).
    function iconFor(notification) {
        const name = (root.appLabel(notification) + " " + (notification && notification.appIcon ? notification.appIcon : "")).toLowerCase();
        const has = list => list.some(k => name.includes(k));

        if (has(["volume", "audio", "pipewire"])) return "volume-2";
        if (has(["battery", "power", "batsignal"])) return "battery-low";
        if (has(["network", "nm-", "wifi"])) return "wifi";
        if (has(["bluetooth", "blueman"])) return "bluetooth";
        if (has(["taildrop", "tailscale", "download"])) return "download";
        if (has(["screenshot", "grim", "hyprshot"])) return "camera";
        if (has(["spotify", "music", "mpris"])) return "music";
        if (has(["discord", "telegram", "signal", "whatsapp"])) return "message-circle";
        if (has(["mail", "thunderbird"])) return "mail";
        if (has(["firefox", "zen", "chrom", "browser"])) return "globe";
        return "bell";
    }

    // Coarse on purpose: "now", "5m", "3h", "yesterday", "4d".
    function ageOf(notification, now) {
        const s = Math.max(0, (now - root.stampOf(notification)) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + "m";
        if (s < 86400) return Math.floor(s / 3600) + "h";
        return s < 172800 ? "yesterday" : Math.floor(s / 86400) + "d";
    }
}

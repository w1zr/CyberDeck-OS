// CyberDeck notifications: the desktop's own notification server (org.freedesktop.Notifications),
// plus the quick-settings state that lives with it (Do not disturb, Night light).
//   history   every notification still kept (shown in the notification centre, Super+N)
//   popups    the ones on screen right now (NotifPopups.qml), newest first
// A popup that times out stays in the history; dismissing (swipe, ×, Clear) removes it.
// Do not disturb keeps popups away (critical ones still show); history still fills up.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: notifs

    readonly property var history: notifs.list(server.trackedNotifications.values)   // oldest first
    readonly property int count: history.length
    property bool dnd: false
    property bool nightLight: false
    property int nightTemp: 4500                   // kelvin, hyprsunset
    readonly property string home: Quickshell.env("HOME")

    // arrival time per notification id (the server doesn't keep one)
    property var times: ({})
    // popups: a model so the stack can animate each card in and out
    property ListModel popups: ListModel {}

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            const t = Object.assign({}, notifs.times);
            t[n.id] = Date.now();
            notifs.times = t;
            // (next tick: the tracked list has it by then; kept across a reload: history only)
            if (!n.lastGeneration) Qt.callLater(notifs.popup, n);
        }
    }

    // Quickshell's object lists as plain JS arrays
    function list(v) {
        const a = [];
        if (v) for (let i = 0; i < v.length; i++) a.push(v[i]);
        return a;
    }
    function actionsOf(n) { return n ? list(n.actions) : []; }

    function popup(n) {
        if (!n || !n.tracked) return;
        for (let i = 0; i < popups.count; i++)            // a replaced notification: show it again
            if (popups.get(i).nid === n.id) { popups.remove(i); break; }
        if (dnd && n.urgency !== NotificationUrgency.Critical) return;
        popups.insert(0, { nid: n.id });
        while (popups.count > 5) popups.remove(popups.count - 1);
    }
    function byId(id) {
        for (let i = history.length - 1; i >= 0; i--) if (history[i] && history[i].id === id) return history[i];
        return null;
    }
    // a popup leaves the screen (timed out); transient ones aren't kept in the history
    function hidePopup(id) {
        for (let i = 0; i < popups.count; i++)
            if (popups.get(i).nid === id) { popups.remove(i); break; }
        const n = byId(id);
        if (n && n.transient) n.expire();
    }
    function unpop(id) {
        for (let i = 0; i < popups.count; i++)
            if (popups.get(i).nid === id) { popups.remove(i); return true; }
        return false;
    }
    // a popup slides out first, then the notification goes (so the card is still there to animate)
    property var pending: []
    function later(fn) { pending = pending.concat([fn]); laterTimer.restart(); }
    Timer {
        id: laterTimer
        interval: Motion.ms(300) + 30
        onTriggered: { const p = notifs.pending; notifs.pending = []; for (const f of p) { try { f(); } catch (e) {} } }
    }
    function dismiss(n) {
        if (!n) return;
        if (unpop(n.id)) later(() => { if (n) n.dismiss(); });
        else n.dismiss();
    }
    // runs the action (the app does the rest); non-resident notifications close themselves
    function invoke(n, identifier) {
        if (!n) return false;
        let act = null;
        for (const a of actionsOf(n)) if (a.identifier === identifier) act = a;
        if (!act) return false;
        if (unpop(n.id)) later(() => { if (act) act.invoke(); });
        else act.invoke();
        return true;
    }
    function clearAll() {
        popups.clear();
        for (const n of history.slice()) if (n) n.dismiss();
    }
    function clearApp(app) {
        for (const n of history.slice()) if (n && appName(n) === app) dismiss(n);
    }

    // ---------------------------------------------------------------- how to show one
    function appName(n) {
        if (n.appName) return n.appName;
        const e = n.desktopEntry ? DesktopEntries.heuristicLookup(n.desktopEntry) : null;
        return e ? e.name : "Notification";
    }
    function asUrl(p) {
        if (!p) return "";
        if (p.startsWith("/")) return "file://" + p;
        return p;
    }
    // the app's icon: its own (a name or a file), else its .desktop entry's, else "" (a glyph)
    function iconOf(n) {
        if (!n) return "";
        const a = n.appIcon || "";
        if (a.startsWith("/") || a.startsWith("file:") || a.startsWith("image:")) return asUrl(a);
        if (a !== "") {
            const p = Quickshell.iconPath(a, true);
            if (p) return p;
        }
        if ((n.image || "").startsWith("image://icon/")) return n.image;
        const e = n.desktopEntry ? DesktopEntries.heuristicLookup(n.desktopEntry) : null;
        return e && e.icon ? Quickshell.iconPath(e.icon, true) : "";
    }
    // a real picture (photo, cover, screenshot); an icon name sent as the image is the app's icon
    function imageOf(n) {
        const i = n ? (n.image || "") : "";
        return i.startsWith("image://icon/") ? "" : asUrl(i);
    }
    // seconds a popup stays: the app's wish, else by urgency; 0 = until dismissed
    function timeoutOf(n) {
        if (n.urgency === NotificationUrgency.Critical) return 0;
        let t = n.expireTimeout;
        if (t > 120) t = t / 1000;                       // given in milliseconds
        if (t > 0) return Math.max(2, Math.min(60, t));
        return n.urgency === NotificationUrgency.Low ? 4 : 6;
    }
    function ago(id) {
        const t = times[id];
        if (!t) return "";
        const s = (Sys.now.getTime() - t) / 1000;
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min";
        if (s < 86400) return Math.floor(s / 3600) + " h";
        return Qt.formatDate(new Date(t), "MMM d");
    }
    // the history grouped by app, newest group first, newest first inside each
    readonly property var groups: {
        const map = {}, order = [];
        for (let i = history.length - 1; i >= 0; i--) {
            const n = history[i];
            if (!n) continue;
            const app = appName(n);
            if (!map[app]) { map[app] = { app: app, icon: iconOf(n), items: [] }; order.push(map[app]); }
            map[app].items.push(n);
        }
        return order;
    }

    // ---------------------------------------------------------------- Do not disturb, Night light
    function setDnd(on) {
        dnd = on;
        if (on) popups.clear();
        save();
    }
    function setNightLight(on) { nightLight = on; save(); }
    function save() {
        stateFile.setText(JSON.stringify({ dnd: dnd, night_light: nightLight, night_temp: nightTemp }) + "\n");
    }
    FileView {
        id: stateFile
        path: notifs.home + "/.local/state/cyberdeck/quick-settings.json"
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text());
                notifs.dnd = !!s.dnd;
                notifs.nightLight = !!s.night_light;
                notifs.nightTemp = Math.max(2500, Math.min(6000, Number(s.night_temp) || 4500));
            } catch (e) {}
        }
    }
    // hyprsunset tints the screen warmer while it runs (it stops with the desktop)
    Process {
        running: notifs.nightLight
        command: ["hyprsunset", "-t", String(notifs.nightTemp)]
    }

    // ---------------------------------------------------------------- Waybar's bell
    // With Waybar as the bar (Settings > Bar engine) its bell reads this file (cyberdeck-notify
    // --status) and is told to re-read it with signal 8.
    readonly property string waybarStatus: JSON.stringify({
        text: String(count),
        alt: (dnd ? "dnd-" : "") + (count > 0 ? "notification" : "none"),
        tooltip: count === 0 ? "No notifications" : count === 1 ? "1 notification" : count + " notifications",
        class: dnd ? "dnd" : count > 0 ? "notification" : "none"
    })
    onWaybarStatusChanged: if (!Config.desktop) waybarTimer.restart()
    Timer {
        id: waybarTimer
        interval: 100
        onTriggered: {
            statusFile.setText(notifs.waybarStatus + "\n");
            Quickshell.execDetached(["pkill", "-RTMIN+8", "-x", "waybar"]);
        }
    }
    FileView {
        id: statusFile
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/cyberdeck-notify.json"
        printErrors: false
    }
    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", notifs.home + "/.local/state/cyberdeck"]);
        if (!Config.desktop) waybarTimer.restart();
    }
}

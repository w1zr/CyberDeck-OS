// CyberDeck OS desktop sound state, for the sound panel (SoundPanel.qml): outputs, inputs and the
// apps playing, straight from PipeWire (Quickshell's Pipewire service).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: snd

    readonly property bool active: Popups.soundOpen
    signal opened()
    onActiveChanged: if (active) { expanded = ""; opened(); }
    property string expanded: ""        // "out" or "in": the device list that is open

    function g(cp) { return String.fromCodePoint(cp); }
    readonly property string gSpeaker: g(0xF028)
    readonly property string gSpeakerLow: g(0xF027)
    readonly property string gMute: g(0xF026)
    readonly property string gHeadphones: g(0xF025)
    readonly property string gMic: g(0xF130)
    readonly property string gMicOff: g(0xF131)
    readonly property string gCheck: g(0xF00C)
    readonly property string gSliders: g(0xF1DE)
    readonly property string gChevron: g(0xF078)
    readonly property string gTv: g(0xF26C)
    readonly property string gBluetooth: g(0xF294)

    readonly property var nodes: Pipewire.nodes.values
    readonly property var outputs: nodes.filter(n => n.type === PwNodeType.AudioSink)
                                        .sort((a, b) => label(a).localeCompare(label(b)))
    // microphones (Quickshell 0.3.2 has no volume for "Audio/Source/Virtual" nodes, so those are left out)
    readonly property var inputs: nodes.filter(n => n.type === PwNodeType.AudioSource)
                                       .sort((a, b) => label(a).localeCompare(label(b)))
    // apps playing sound (this desktop's own little sounds included)
    readonly property var streams: nodes.filter(n => n.type === PwNodeType.AudioOutStream)
    readonly property var output: Pipewire.defaultAudioSink
    readonly property var input: Pipewire.defaultAudioSource

    // volume and mute only work on nodes something tracks: the defaults always (the bar shows
    // them), everything else while the panel is open
    PwObjectTracker { objects: [snd.output, snd.input].filter(n => n) }
    PwObjectTracker { objects: snd.active ? snd.outputs.concat(snd.inputs, snd.streams) : [] }

    function label(n) {
        if (!n) return "";
        return n.description || n.nickname || n.name || "Unknown device";
    }
    function deviceGlyph(n) {
        const p = n && n.properties ? n.properties : {};
        const s = (label(n) + " " + (p["device.form-factor"] || "") + " " + (p["device.bus"] || "") + " " + (n ? n.name : "")).toLowerCase();
        if (/bluez|bluetooth/.test(s)) return gBluetooth;
        if (/headphone|headset|earbud/.test(s)) return gHeadphones;
        if (/hdmi|displayport|tv/.test(s)) return gTv;
        return gSpeaker;
    }
    function vol(n) { return n && n.audio ? n.audio.volume : 0; }
    function muted(n) { return n && n.audio ? n.audio.muted : false; }
    function setVol(n, v) {
        if (!n || !n.audio) return;
        n.audio.volume = Math.max(0, Math.min(1, v));
        if (v > 0 && n.audio.muted) n.audio.muted = false;
    }
    function toggleMute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted; }
    function volGlyph(n) { return muted(n) || vol(n) === 0 ? gMute : vol(n) < 0.4 ? gSpeakerLow : gSpeaker; }
    function useOutput(n) { Pipewire.preferredDefaultAudioSink = n; expanded = ""; }
    function useInput(n) { Pipewire.preferredDefaultAudioSource = n; expanded = ""; }

    // an app's name and icon from what it tells PipeWire, falling back to its desktop entry
    function appName(n) {
        const p = n && n.properties ? n.properties : {};
        return p["application.name"] || p["node.name"] || (n ? n.name : "") || "App";
    }
    function appDetail(n) {
        const p = n && n.properties ? n.properties : {};
        const m = p["media.name"] || "";
        return m !== appName(n) ? m : "";
    }
    function appIcon(n) {
        const p = n && n.properties ? n.properties : {};
        let icon = p["application.icon-name"] || "";
        if (icon === "") {
            const key = p["application.process.binary"] || p["application.name"] || "";
            const e = key !== "" ? DesktopEntries.heuristicLookup(key) : null;
            if (e && e.icon) icon = e.icon;
        }
        return Quickshell.iconPath(icon !== "" ? icon : "audio-x-generic", "audio-x-generic");
    }

    function advanced() { Quickshell.execDetached(["pavucontrol"]); Popups.soundOpen = false; }
}

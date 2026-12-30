--!strict
local wm = omniwm

-- New windows, matching the existing AeroSpace shortcuts.
wm.keymap.set("Option+Return", wm.act.launch({
    "/bin/bash", "-c",
    "/Applications/Alacritty.app/Contents/MacOS/alacritty msg create-window 2>/dev/null || /usr/bin/open -n -a Alacritty",
}), { label = "New Alacritty window" })

-- Target the foreground (Regular) Chrome process directly by PID so AppleEvents
-- never hit a BackgroundOnly headless Chrome, and avoid `open -n --args --new-window`
-- which triggers the profile picker when multiple profiles exist.
wm.keymap.set("Option+Shift+Return", wm.act.launch({
    "/usr/bin/osascript",
    "-l", "JavaScript",
    "-e", [[
ObjC.import("AppKit");
function fourCC(s) {
    return (s.charCodeAt(0) << 24) | (s.charCodeAt(1) << 16) | (s.charCodeAt(2) << 8) | s.charCodeAt(3);
}
function sendAE(pid, cls, id, params) {
    const target = $.NSAppleEventDescriptor.descriptorWithProcessIdentifier(pid);
    const ae = $.NSAppleEventDescriptor.appleEventWithEventClassEventIDTargetDescriptorReturnIDTransactionID(
        fourCC(cls), fourCC(id), target, -1, 0
    );
    for (const [k, v] of params) {
        ae.setParamDescriptorForKeyword(v, fourCC(k));
    }
    return ae.sendEventWithOptionsTimeoutError(3, 5.0, null);
}
function launchFreshChrome() {
    const task = $.NSTask.alloc.init;
    task.executableURL = $.NSURL.fileURLWithPath("/usr/bin/open");
    task.arguments = ["-n", "-a", "Google Chrome"];
    if (task.launchAndReturnError(null)) {
        task.waitUntilExit;
    }
}
const apps = $.NSRunningApplication.runningApplicationsWithBundleIdentifier("com.google.Chrome");
let gui = null;
for (let i = 0; i < apps.count; i++) {
    const app = apps.objectAtIndex(i);
    if (Number(app.activationPolicy) === 0 && !app.terminated) {
        if (!gui || app.active) gui = app;
    }
}
if (gui) {
    const pid = gui.processIdentifier;
    const reply = sendAE(pid, "core", "crel", [
        ["kocl", $.NSAppleEventDescriptor.descriptorWithTypeCode(fourCC("cwin"))],
    ]);
    if (!reply || reply.isNil()) {
        throw new Error("Chrome make-new-window AppleEvent returned no reply");
    }
    const err = reply.descriptorForKeyword(fourCC("errn"));
    if (err && !err.isNil()) {
        if (Number(err.int32Value) === -600) {
            launchFreshChrome();
        } else {
            throw new Error("Chrome make-new-window AppleEvent failed: " + err.int32Value);
        }
    } else {
        sendAE(pid, "misc", "actv", []);
    }
} else {
    launchFreshChrome();
}
]],
}), { label = "New Chrome window" })

wm.keymap.set("Option+Quote", wm.act.launch({
    "/bin/zsh", "-lc",
    'export PATH="$HOME/Library/pnpm/bin:$HOME/.local/bin:$HOME/.config/emacs/bin:$HOME/.juliaup/bin:$PATH"; exec /opt/homebrew/bin/emacsclient -c -n -a ""',
}), { label = "New Emacs window" })

-- Omarchy-style Option+P: toggle centered pseudo-tiled window.
-- Floats the focused window at a comfortable centered size (remembering manual resizes)
-- and tiles it back on the next press.
type PseudoSize = { width: number, height: number }
type PseudoFrame = { x: number, y: number, width: number, height: number }

local PSEUDO_WIDTH_RATIO = 0.65
local PSEUDO_HEIGHT_RATIO = 0.80
local PSEUDO_MAX_WIDTH = 1440
local PSEUDO_MAX_HEIGHT = 1080
local PSEUDO_MIN_WIDTH = 720
local PSEUDO_MIN_HEIGHT = 540
local PSEUDO_MARGIN = 32

local savedPseudoSizes: { [string]: PseudoSize } = {}
local pendingPseudoFrames: { [string]: PseudoFrame } = {}

local function clamp(value: number, low: number, high: number): number
    if value < low then
        return low
    elseif value > high then
        return high
    end
    return value
end

local function findFocusedWindow(windows: { read [number]: ConfigWindowRow }?, windowId: string): ConfigWindowRow?
    if not windows then
        return nil
    end
    for _, win in windows do
        if win.id == windowId then
            return win
        end
    end
    return nil
end

local function findMonitor(monitors: { read [number]: ConfigMonitorRow }?, monitorKey: string?): ConfigMonitorRow?
    if not monitors then
        return nil
    end
    if monitorKey then
        for _, mon in monitors do
            if mon.id == monitorKey or mon.name == monitorKey then
                return mon
            end
        end
    end
    for _, mon in monitors do
        if mon.current then
            return mon
        end
    end
    for _, mon in monitors do
        if mon.main then
            return mon
        end
    end
    return monitors[1]
end

wm.keymap.set("Option+P", function(ctx: ConfigContext)
    local winId = ctx.windowId
    if not winId then
        return
    end

    local win = findFocusedWindow(ctx.workspaceWindows, winId)
    if not win or win.fullscreen == "native" then
        return
    end

    if win.floating then
        pendingPseudoFrames[winId] = nil
        if win.frame then
            savedPseudoSizes[winId] = {
                width = win.frame.width,
                height = win.frame.height,
            }
        end
        wm.dispatch("window", "toggle-floating", winId)
        return
    end

    local mon = findMonitor(ctx.monitors, win.monitor)
    local area = if mon then (mon.workingFrame or mon.visibleFrame or mon.frame) else nil

    wm.dispatch("window", "toggle-floating", winId)

    if not area then
        return
    end

    local maxW = math.max(1, area.width - PSEUDO_MARGIN)
    local maxH = math.max(1, area.height - PSEUDO_MARGIN)
    local saved = savedPseudoSizes[winId]
    local targetW: number
    local targetH: number

    if saved then
        targetW = clamp(saved.width, math.min(PSEUDO_MIN_WIDTH, maxW), maxW)
        targetH = clamp(saved.height, math.min(PSEUDO_MIN_HEIGHT, maxH), maxH)
    else
        local defaultW = math.min(area.width * PSEUDO_WIDTH_RATIO, PSEUDO_MAX_WIDTH)
        local defaultH = math.min(area.height * PSEUDO_HEIGHT_RATIO, PSEUDO_MAX_HEIGHT)
        targetW = clamp(defaultW, math.min(PSEUDO_MIN_WIDTH, maxW), maxW)
        targetH = clamp(defaultH, math.min(PSEUDO_MIN_HEIGHT, maxH), maxH)
    end

    local frame: PseudoFrame = {
        x = math.floor(area.x + (area.width - targetW) / 2),
        y = math.floor(area.y + (area.height - targetH) / 2),
        width = math.floor(targetW),
        height = math.floor(targetH),
    }

    pendingPseudoFrames[winId] = frame
    wm.dispatch("window", "set-floating-frame", winId, frame)
    wm.timer({ afterSeconds = 1.0 }, function()
        pendingPseudoFrames[winId] = nil
    end)
end, {
    label = "Toggle pseudo window",
    reads = { "workspaceWindows", "monitors", "frames" },
})

wm.on("window.update_state", function(event: ConfigWindowState)
    if not event.floating then
        return
    end
    local frame = pendingPseudoFrames[event.id]
    if frame then
        pendingPseudoFrames[event.id] = nil
        wm.dispatch("window", "set-floating-frame", event.id, frame)
    end
end)

wm.on("window.close", function(event: ConfigWindowEdge)
    savedPseudoSizes[event.id] = nil
    pendingPseudoFrames[event.id] = nil
end)
